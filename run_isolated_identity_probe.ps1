param(
    [string]$AccountProfile = "ACCOUNT-d17e8191-3d30-4d7f-aa14-e84f2cf6aef4",
    [string]$WorkspaceProfile = "sda",
    [string]$WorkspaceId = "7474654810500477",
    [string]$ServicePrincipalId = "",
    [string]$ApplicationId = "",
    [string]$DisplayName = "termontology-revocation-probe",
    [string]$WarehouseId = "7c640666d4d3eb61",
    [string]$Catalog = "workspace",
    [string]$Schema = "termontology_lab",
    [string]$Table = "ontology_pages_fixture",
    [string]$EvidencePath = ".\termontology-isolated-identity-evidence.json"
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

$workspaceHost = ""
$createdSecretId = $null
$bearerHeaders = $null
$grantsTouched = @()
$warehouseAclTouched = $false
$warehouseAclRestored = $false
$originalWarehouseAcl = @()
$createdIdentity = $false
$probeServicePrincipalId = $ServicePrincipalId
$probeApplicationId = $ApplicationId
$probeDisplayName = $null

if (-not [string]::IsNullOrWhiteSpace($ServicePrincipalId) -or
    -not [string]::IsNullOrWhiteSpace($ApplicationId)) {
    throw "This probe creates its own disposable service principal. Do not pass an existing identity."
}

function Invoke-DatabricksJson {
    param([Parameter(Mandatory = $true)][string[]]$Arguments)

    $raw = & databricks @Arguments 2>&1
    $exitCode = $LASTEXITCODE
    $text = (($raw | ForEach-Object { "$($_)" }) -join "`n").Trim()
    if ($exitCode -ne 0) {
        throw "Databricks command failed ($exitCode): $text"
    }
    if ([string]::IsNullOrWhiteSpace($text)) { return $null }
    return $text | ConvertFrom-Json
}

function Invoke-DatabricksJsonBody {
    param(
        [Parameter(Mandatory = $true)][string[]]$Arguments,
        [Parameter(Mandatory = $true)][object]$Body
    )

    $temporaryJsonPath = Join-Path ([System.IO.Path]::GetTempPath()) ("termontology-probe-" + [guid]::NewGuid().ToString() + ".json")
    try {
        $jsonText = $Body | ConvertTo-Json -Compress -Depth 20
        [System.IO.File]::WriteAllText($temporaryJsonPath, $jsonText, [System.Text.UTF8Encoding]::new($false))
        return Invoke-DatabricksJson ($Arguments + @("--json", "@$temporaryJsonPath"))
    }
    finally {
        if (Test-Path -LiteralPath $temporaryJsonPath) {
            Remove-Item -LiteralPath $temporaryJsonPath -Force
        }
    }
}

function Invoke-ServicePrincipalSql {
    param([Parameter(Mandatory = $true)][string]$Statement)

    $body = @{
        warehouse_id = $WarehouseId
        catalog = $Catalog
        schema = $Schema
        statement = $Statement
        wait_timeout = "30s"
        on_wait_timeout = "CONTINUE"
    } | ConvertTo-Json -Compress

    try {
        $response = Invoke-RestMethod -Method Post -Uri "$workspaceHost/api/2.0/sql/statements" -Headers $bearerHeaders -ContentType "application/json" -Body $body -TimeoutSec 60
    }
    catch {
        return [pscustomobject]@{ transport_error = $_.Exception.Message }
    }

    while ($null -ne $response.PSObject.Properties["status"] -and $response.status.state -in @("PENDING", "RUNNING")) {
        Start-Sleep -Seconds 2
        $response = Invoke-RestMethod -Method Get -Uri "$workspaceHost/api/2.0/sql/statements/$($response.statement_id)" -Headers $bearerHeaders -TimeoutSec 60
    }
    return $response
}

function Update-Grant {
    param(
        [Parameter(Mandatory = $true)][string]$SecurableType,
        [Parameter(Mandatory = $true)][string]$FullName,
        [string[]]$Add = @(),
        [string[]]$Remove = @()
    )

    $change = @{ principal = $probeApplicationId }
    if ($Add.Count -gt 0) { $change.add = $Add }
    if ($Remove.Count -gt 0) { $change.remove = $Remove }
    $body = @{ changes = @($change) }
    $previousPreference = $ErrorActionPreference
    try {
        $ErrorActionPreference = "Continue"
        $result = Invoke-DatabricksJsonBody -Arguments @(
            "grants", "update", $SecurableType, $FullName,
            "--profile", $WorkspaceProfile, "--output", "json"
        ) -Body $body
    }
    finally {
        $ErrorActionPreference = $previousPreference
    }
    return $result
}

function Remove-GrantSafely {
    param(
        [Parameter(Mandatory = $true)][string]$SecurableType,
        [Parameter(Mandatory = $true)][string]$FullName,
        [Parameter(Mandatory = $true)][string]$Privilege
    )
    try {
        Update-Grant -SecurableType $SecurableType -FullName $FullName -Remove @($Privilege) | Out-Null
    }
    catch {
        Write-Host "Cleanup warning for $SecurableType $FullName ${Privilege}: $($_.Exception.Message)"
    }
}

function Get-CompactSqlResult {
    param([Parameter(Mandatory = $true)][object]$Response)
    $result = [ordered]@{}
    if ($null -ne $Response.PSObject.Properties["status"] -and $null -ne $Response.status) {
        $result.state = $Response.status.state
        if ($null -ne $Response.status.PSObject.Properties["error"] -and $Response.status.error) { $result.error = $Response.status.error }
    }
    if ($null -ne $Response.PSObject.Properties["result"] -and $null -ne $Response.result -and $null -ne $Response.result.PSObject.Properties["data_array"] -and $Response.result.data_array) { $result.data = $Response.result.data_array }
    if ($null -ne $Response.PSObject.Properties["transport_error"] -and $Response.transport_error) { $result.transport_error = $Response.transport_error }
    return $result
}

function Set-WarehouseAcl {
    param([Parameter(Mandatory = $true)][object[]]$AccessControlList)
    Invoke-DatabricksJsonBody -Arguments @(
        "permissions", "set", "warehouses", $WarehouseId,
        "--profile", $WorkspaceProfile, "--output", "json"
    ) -Body @{ access_control_list = @($AccessControlList) } | Out-Null
}

$catalogName = $Catalog
$schemaName = "$Catalog.$Schema"
$tableName = "$Catalog.$Schema.$Table"
$results = [ordered]@{}

try {
    if ([string]::IsNullOrWhiteSpace($probeServicePrincipalId) -or [string]::IsNullOrWhiteSpace($probeApplicationId)) {
        $probeDisplayName = "$DisplayName-$(Get-Date -Format 'yyyyMMddHHmmss')"
        $createdSp = Invoke-DatabricksJson @(
            "account", "service-principals", "create",
            "--display-name", $probeDisplayName, "--active",
            "--profile", $AccountProfile, "--output", "json"
        )
        $probeServicePrincipalId = $createdSp.id
        $probeApplicationId = $createdSp.applicationId
        $createdIdentity = $true
    }

    $auth = Invoke-DatabricksJson @("auth", "describe", "--profile", $WorkspaceProfile, "--output", "json")
    $workspaceHost = $auth.details.configuration.host.value

    $assignmentBody = @{ permissions = @("USER") }
    Invoke-DatabricksJsonBody -Arguments @(
        "account", "workspace-assignment", "update", $WorkspaceId, $probeServicePrincipalId,
        "--profile", $AccountProfile, "--output", "json"
    ) -Body $assignmentBody | Out-Null
    Start-Sleep -Seconds 10

    $warehousePermissions = Invoke-DatabricksJson @(
        "permissions", "get", "warehouses", $WarehouseId,
        "--profile", $WorkspaceProfile, "--output", "json"
    )
    foreach ($entry in @($warehousePermissions.access_control_list)) {
        $explicit = @($entry.all_permissions | Where-Object { -not $_.inherited } | Select-Object -First 1)
        if ($explicit.Count -eq 0) { continue }
        $restorable = [ordered]@{ permission_level = $explicit[0].permission_level }
        if ($entry.user_name) { $restorable.user_name = $entry.user_name }
        elseif ($entry.group_name) { $restorable.group_name = $entry.group_name }
        elseif ($entry.service_principal_name) { $restorable.service_principal_name = $entry.service_principal_name }
        $originalWarehouseAcl += [pscustomobject]$restorable
    }
    $probeWarehouseAcl = @($originalWarehouseAcl + [pscustomobject]@{
        service_principal_name = $probeApplicationId
        permission_level = "CAN_USE"
    })
    Set-WarehouseAcl -AccessControlList $probeWarehouseAcl
    $warehouseAclTouched = $true

    $secret = Invoke-DatabricksJson @(
        "account", "service-principal-secrets", "create", $probeServicePrincipalId,
        "--lifetime", "3600s",
        "--profile", $AccountProfile, "--output", "json"
    )
    $createdSecretId = $secret.id

    $basic = [Convert]::ToBase64String([Text.Encoding]::ASCII.GetBytes("$probeApplicationId`:$($secret.secret)"))
    $token = Invoke-RestMethod -Method Post -Uri "$workspaceHost/oidc/v1/token" -Headers @{ Authorization = "Basic $basic" } -ContentType "application/x-www-form-urlencoded" -Body @{ grant_type = "client_credentials"; scope = "all-apis" } -TimeoutSec 60
    $bearerHeaders = @{ Authorization = "Bearer $($token.access_token)" }

    $results.before_grant = Get-CompactSqlResult (Invoke-ServicePrincipalSql "SELECT COUNT(*) AS n FROM $tableName")

    $results.catalog_grant = Update-Grant -SecurableType "catalog" -FullName $catalogName -Add @("USE_CATALOG")
    $grantsTouched += @{ type = "catalog"; name = $catalogName; privilege = "USE_CATALOG" }
    $results.schema_grant = Update-Grant -SecurableType "schema" -FullName $schemaName -Add @("USE_SCHEMA")
    $grantsTouched += @{ type = "schema"; name = $schemaName; privilege = "USE_SCHEMA" }
    $results.table_grant = Update-Grant -SecurableType "table" -FullName $tableName -Add @("SELECT")
    $grantsTouched += @{ type = "table"; name = $tableName; privilege = "SELECT" }

    Start-Sleep -Seconds 5
    $results.after_grant = Get-CompactSqlResult (Invoke-ServicePrincipalSql "SELECT COUNT(*) AS n FROM $tableName")

    $results.table_revoke = Update-Grant -SecurableType "table" -FullName $tableName -Remove @("SELECT")
    Start-Sleep -Seconds 5
    $results.after_revoke = Get-CompactSqlResult (Invoke-ServicePrincipalSql "SELECT COUNT(*) AS n FROM $tableName")
}
finally {
    foreach ($grant in $grantsTouched) {
        Remove-GrantSafely -SecurableType $grant.type -FullName $grant.name -Privilege $grant.privilege
    }
    if ($warehouseAclTouched) {
        try {
            Set-WarehouseAcl -AccessControlList $originalWarehouseAcl
            $warehouseAclRestored = $true
        }
        catch { Write-Host "Cleanup warning restoring SQL Warehouse permissions: $($_.Exception.Message)" }
    }
    $previousPreference = $ErrorActionPreference
    try {
        $ErrorActionPreference = "Continue"
        if ($createdSecretId) {
            & databricks account service-principal-secrets delete $probeServicePrincipalId $createdSecretId --profile $AccountProfile *> $null
        }
        & databricks account workspace-assignment delete $WorkspaceId $probeServicePrincipalId --profile $AccountProfile *> $null
        if ($createdIdentity) {
            & databricks account service-principals delete $probeServicePrincipalId --profile $AccountProfile *> $null
        }
    }
    finally {
        $ErrorActionPreference = $previousPreference
    }
}

$evidence = [ordered]@{
    generated_at_utc = (Get-Date).ToUniversalTime().ToString("o")
    service_principal_id = $probeServicePrincipalId
    application_id = $probeApplicationId
    display_name = $probeDisplayName
    workspace_id = $WorkspaceId
    warehouse_id = $WarehouseId
    securable = $tableName
    results = $results
    warehouse_acl_restored = $warehouseAclRestored
    cleanup = "service principal, secret, workspace assignment, test grants removed, and temporary warehouse CAN_USE restored"
}
$evidence | ConvertTo-Json -Depth 30 | Set-Content -LiteralPath $EvidencePath -Encoding utf8
$evidence | ConvertTo-Json -Depth 30
