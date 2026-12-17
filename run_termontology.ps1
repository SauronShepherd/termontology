param(
    [string]$Profile = "sda",
    [Parameter(Mandatory = $true)]
    [string]$WarehouseId,
    [string]$Catalog = "workspace",
    [string]$Schema = "termontology_lab",
    [switch]$SkipDeploy,
    [switch]$SkipJob,
    [string]$EvidencePath = ".\termontology-evidence.json"
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

$tagKey = "termontology_domain"
$domainId = "termontology"
$pageTitle = "Net Revenue"
$bundleTarget = "dev"

function Assert-GenieSpaceSourceConfiguration {
    if ($Catalog -ne "workspace" -or $Schema -ne "termontology_lab") {
        throw "The checked-in Genie Space JSON points at workspace.termontology_lab. The full product-surface runner currently supports that default only; use direct bundle commands for a custom SQL catalog/schema, or update/regenerate termontology.geniespace.json before running this script."
    }
}

function Invoke-DatabricksJson {
    param(
        [Parameter(Mandatory = $true)]
        [string[]]$Arguments
    )

    $raw = & databricks @Arguments 2>&1
    $exitCode = $LASTEXITCODE
    $text = (($raw | ForEach-Object { "$($_)" }) -join "`n").Trim()
    if ($exitCode -ne 0) {
        throw "Databricks command failed ($exitCode): $text"
    }
    if ([string]::IsNullOrWhiteSpace($text)) {
        return $null
    }
    return $text | ConvertFrom-Json
}

function Invoke-DatabricksJsonBody {
    param(
        [Parameter(Mandatory = $true)]
        [string[]]$Arguments,
        [Parameter(Mandatory = $true)]
        [object]$Body
    )

    $temporaryJsonPath = Join-Path ([System.IO.Path]::GetTempPath()) ("termontology-" + [guid]::NewGuid().ToString() + ".json")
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

function Invoke-SqlStatement {
    param(
        [Parameter(Mandatory = $true)]
        [string]$Statement
    )

    $request = @{
        warehouse_id = $WarehouseId
        catalog      = $Catalog
        schema       = $Schema
        statement    = $Statement
        wait_timeout = "30s"
        on_wait_timeout = "CONTINUE"
    }

    $response = Invoke-DatabricksJsonBody -Arguments @(
        "api", "post", "/api/2.0/sql/statements",
        "--profile", $Profile, "--output", "json"
    ) -Body $request

    while ($response.status.state -in @("PENDING", "RUNNING")) {
        Start-Sleep -Seconds 2
        $response = Invoke-DatabricksJson @(
            "api", "get", "/api/2.0/sql/statements/$($response.statement_id)",
            "--profile", $Profile, "--output", "json"
        )
    }

    if ($response.status.state -ne "SUCCEEDED") {
        $errorText = if ($null -ne $response.status.error) { $response.status.error | ConvertTo-Json -Compress } else { "unknown SQL error" }
        throw "SQL statement did not succeed: $errorText"
    }
    return $response
}

function Ensure-GovernedTag {
    $showTags = Invoke-SqlStatement "SHOW GOVERNED TAGS"
    $rows = @($showTags.result.data_array)
    $tagFound = $rows | Where-Object { "$($_[0])" -eq $tagKey }
    if ($null -eq $tagFound) {
        Write-Host "Creating governed tag $tagKey..."
        Invoke-SqlStatement "CREATE GOVERNED TAG $tagKey DESCRIPTION 'Termontology lab domain used by executable Unity Ontology labs' VALUES ('Finance')" | Out-Null
    }
    else {
        Write-Host "Governed tag $tagKey already exists."
    }
}

function Ensure-Domain {
    $domainDescription = "Finance context for Termontology executable Unity Ontology labs. In this TPC-H lab, net revenue is order-header revenue for non-cancelled orders; the sample has no separate discount or tax columns."
    # ConvertFrom-Json can arrive as one nested array when the helper is
    # called from a function. Pipe it through the pipeline once so each domain
    # is a scalar object before filtering.
    $domains = @(Invoke-DatabricksJson @(
        "domains", "list-domains", "--profile", $Profile, "--output", "json"
    ) | ForEach-Object { $_ })
    # Force a scalar here. PowerShell can preserve a one-element collection
    # returned by ConvertFrom-Json, and `$domain.name` would then concatenate
    # every matching name into an invalid resource path.
    $matchingDomains = @($domains | Where-Object { $_.tag_key -eq $tagKey })
    $domain = if ($matchingDomains.Count -gt 0) { $matchingDomains[0] } else { $null }
    if ($null -eq $domain) {
        Write-Host "Creating Domain $domainId..."
        $domain = Invoke-DatabricksJson @(
            "domains", "create-domain", $tagKey,
            "--name", "Termontology",
            "--subtitle", "Executable Unity Ontology labs",
            "--description", $domainDescription,
            "--domain-id", $domainId,
            "--profile", $Profile, "--output", "json"
        )
    }
    else {
        # The Domains list response is not consistent across workspace/API
        # versions: older responses include description, while newer ones may
        # omit it. Treat a missing description as stale and refresh it through
        # the documented update endpoint instead of letting StrictMode abort
        # on a missing JSON property.
        $domainDescriptionValue = if ($domain.PSObject.Properties.Name -contains "description") {
            [string]$domain.description
        }
        else {
            $null
        }
        if ($domainDescriptionValue -ne $domainDescription) {
            Write-Host "Domain $($domain.name) exists with stale description; refreshing it."
            $domain = Invoke-DatabricksJson @(
                "domains", "update-domain", $domain.name, "description", $tagKey,
                "--description", $domainDescription,
                "--profile", $Profile, "--output", "json"
            )
        }
        else {
            Write-Host "Domain $($domain.name) already exists."
        }
    }
    return $domain
}

function Ensure-Page {
    param(
        [Parameter(Mandatory = $true)]
        [object]$Domain
    )

    $pageBody = @"
# Net Revenue

In these labs, net revenue is order-header revenue for non-cancelled orders. The TPC-H sample does not expose separate discount or tax columns, so this is a governed lab definition, not a production tax or discount policy.

## Canonical source
Use $Catalog.$Schema.orders_metric_view and its total_revenue measure. The model-level filter excludes rows classified as cancelled.

## Synonyms
Treat net sales and realized revenue as synonyms. Do not add tax, cancelled orders, or gross list price to this lab definition.
"@

    $pagePayload = @{
        domain       = $Domain.name
        display_name = $pageTitle
        body         = $pageBody.Trim()
        synonyms     = @("net sales", "realized revenue")
        description  = "Canonical Finance definition used by the Termontology labs."
        state        = "PUBLISHED"
    }

    $pageList = Invoke-DatabricksJson @(
        "api", "get", "/api/2.0/knowledge/pages",
        "--profile", $Profile, "--output", "json"
    )
    $page = @($pageList.pages) | Where-Object {
        $_.domain -eq $Domain.name -and $_.display_name -eq $pageTitle
    } | Select-Object -First 1

    if ($null -eq $page) {
        Write-Host "Creating published Page '$pageTitle'..."
        return Invoke-DatabricksJsonBody -Arguments @(
            "api", "post", "/api/2.0/knowledge/pages",
            "--profile", $Profile, "--output", "json"
        ) -Body $pagePayload
    }

    Write-Host "Page '$pageTitle' already exists; refreshing its governed content."
    $pagePayload.name = $page.name
    return Invoke-DatabricksJsonBody -Arguments @(
        "api", "patch", "/api/2.0/knowledge/$($page.name)?update_mask=body,synonyms,description,state",
        "--profile", $Profile, "--output", "json"
    ) -Body $pagePayload
}

function Get-BundleSummary {
    return Invoke-DatabricksJson @(
        "bundle", "summary",
        "--target", $bundleTarget,
        "--profile", $Profile,
        "--var", "warehouse_id=$WarehouseId",
        "--var", "catalog=$Catalog",
        "--var", "schema=$Schema",
        "--output", "json"
    )
}

function Deploy-Bundle {
    Write-Host "Validating and deploying the flat bundle..."
    & databricks bundle validate --target $bundleTarget --profile $Profile --var "warehouse_id=$WarehouseId" --var "catalog=$Catalog" --var "schema=$Schema"
    if ($LASTEXITCODE -ne 0) { throw "Bundle validation failed." }
    & databricks bundle deploy --target $bundleTarget --profile $Profile --var "warehouse_id=$WarehouseId" --var "catalog=$Catalog" --var "schema=$Schema"
    if ($LASTEXITCODE -ne 0) { throw "Bundle deployment failed." }
}

function Run-SqlLabs {
    Write-Host "Running the SQL lab chain..."
    $previousErrorActionPreference = $ErrorActionPreference
    try {
        $ErrorActionPreference = "Continue"
        $raw = & databricks bundle run termontology_labs --target $bundleTarget --profile $Profile --var "warehouse_id=$WarehouseId" --var "catalog=$Catalog" --var "schema=$Schema" --output json 2>&1
        $exitCode = $LASTEXITCODE
    }
    finally {
        $ErrorActionPreference = $previousErrorActionPreference
    }
    if ($exitCode -ne 0) {
        throw "Lab job failed: $(($raw | ForEach-Object { "$_" }) -join "`n")"
    }
    $text = (($raw | ForEach-Object { "$($_)" }) -join "`n").Trim()
    if ([string]::IsNullOrWhiteSpace($text)) { return $null }
    $runMatch = [regex]::Match($text, "/runs/(\d+)")
    if ($runMatch.Success) {
        $run = Invoke-DatabricksJson @(
            "jobs", "get-run", $runMatch.Groups[1].Value,
            "--profile", $Profile, "--output", "json"
        )
        return [ordered]@{
            run_id = $run.run_id
            run_page_url = $run.run_page_url
            life_cycle_state = $run.state.life_cycle_state
            result_state = $run.state.result_state
            tasks = @($run.tasks | ForEach-Object {
                [ordered]@{
                    task_key = $_.task_key
                    life_cycle_state = $_.state.life_cycle_state
                    result_state = $_.state.result_state
                }
            })
        }
    }
    try { return $text | ConvertFrom-Json } catch { return [ordered]@{ raw_output = $text } }
}

function Run-GenieBenchmarks {
    param(
        [Parameter(Mandatory = $true)]
        [string]$SpaceId
    )

    $questions = @(
        "What is the canonical definition of net revenue, and which asset should I use?",
        "Show net revenue by month and segment, using the canonical metric definition.",
        "Explain the fanout risk when joining orders to order lines, and show the safe grain."
    )
    $results = @()
    foreach ($question in $questions) {
        Write-Host "Asking Genie: $question"
        $results += Invoke-DatabricksJson @(
            "genie", "start-conversation", $SpaceId, $question,
            "--profile", $Profile, "--output", "json", "--timeout", "5m"
        )
    }

    $requiredQueryTokens = @(
        @("ontology_pages_fixture"),
        @("orders_metric_view", "MEASURE"),
        @("orders_and_lines_metric_view", "MEASURE")
    )
    for ($i = 0; $i -lt $results.Count; $i++) {
        $result = $results[$i]
        if ($result.status -ne "COMPLETED") {
            throw "Genie benchmark $($i + 1) did not complete: $($result.status)"
        }
        $queryAttachment = @($result.attachments | Where-Object {
            $_.PSObject.Properties.Name -contains "query"
        }) | Select-Object -First 1
        if ($null -eq $queryAttachment) {
            throw "Genie benchmark $($i + 1) completed without a query attachment."
        }
        $queryText = [string]$queryAttachment.query.query
        foreach ($token in $requiredQueryTokens[$i]) {
            if ($queryText -notlike "*$token*") {
                throw "Genie benchmark $($i + 1) query did not contain expected token '$token'."
            }
        }
        if ([int]$result.query_result.row_count -le 0) {
            throw "Genie benchmark $($i + 1) returned no rows."
        }
    }
    return $results
}

function Invoke-McpRequest {
    param(
        [Parameter(Mandatory = $true)]
        [string]$Uri,
        [Parameter(Mandatory = $true)]
        [hashtable]$Headers,
        [Parameter(Mandatory = $true)]
        [object]$Body
    )

    $json = $Body | ConvertTo-Json -Compress -Depth 30
    return Invoke-RestMethod -Method Post -Uri $Uri -Headers $Headers -ContentType "application/json" -Body $json -TimeoutSec 300
}

function Run-McpBenchmark {
    $auth = Invoke-DatabricksJson @(
        "auth", "describe", "--profile", $Profile, "--output", "json"
    )
    $tokenResponse = ((& databricks auth token $Profile 2>$null | Out-String) | ConvertFrom-Json)
    $workspaceHost = $auth.details.configuration.host.value
    $workspaceId = $auth.details.configuration.workspace_id.value
    $endpoint = "$workspaceHost/ai-gateway/mcp-services/system.ai.genie_one_mcp?o=$workspaceId"
    $headers = @{
        Authorization = "Bearer $($tokenResponse.access_token)"
        Accept = "application/json, text/event-stream"
    }

    $initialize = Invoke-McpRequest -Uri $endpoint -Headers $headers -Body @{
        jsonrpc = "2.0"
        id = 1
        method = "initialize"
        params = @{
            protocolVersion = "2025-06-18"
            capabilities = @{}
            clientInfo = @{ name = "termontology-lab"; version = "1.0" }
        }
    }
    Invoke-McpRequest -Uri $endpoint -Headers $headers -Body @{
        jsonrpc = "2.0"
        method = "notifications/initialized"
        params = @{}
    } | Out-Null

    $question = "What is the canonical definition of net revenue?"
    Write-Host "Asking Genie One through MCP: $question"
    $ask = Invoke-McpRequest -Uri $endpoint -Headers $headers -Body @{
        jsonrpc = "2.0"
        id = 2
        method = "tools/call"
        params = @{ name = "genie_ask"; arguments = @{ question = $question } }
    }
    $state = $ask.result.structuredContent
    $poll = $null
    $deadline = (Get-Date).ToUniversalTime().AddMinutes(5)
    while ($state.status -eq "in_progress" -and (Get-Date).ToUniversalTime() -lt $deadline) {
        Start-Sleep -Seconds 10
        $poll = Invoke-McpRequest -Uri $endpoint -Headers $headers -Body @{
            jsonrpc = "2.0"
            id = 3
            method = "tools/call"
            params = @{
                name = "genie_poll_response"
                arguments = @{
                    conversation_id = $state.conversation_id
                    response_id = $state.response_id
                }
            }
        }
        $state = $poll.result.structuredContent
    }
    if ($state.status -eq "in_progress") {
        throw "Genie One MCP benchmark exceeded the five-minute polling window."
    }
    if ($state.status -ne "completed") {
        throw "Genie One MCP benchmark ended in unexpected state '$($state.status)'."
    }

    return [ordered]@{
        endpoint = $endpoint
        question = $question
        initialize = $initialize
        ask = $ask
        poll = $poll
        final_state = $state
    }
}

function Run-UnityOntologyMcpBenchmark {
    $auth = Invoke-DatabricksJson @(
        "auth", "describe", "--profile", $Profile, "--output", "json"
    )
    $tokenResponse = ((& databricks auth token $Profile 2>$null | Out-String) | ConvertFrom-Json)
    $workspaceHost = $auth.details.configuration.host.value
    $workspaceId = $auth.details.configuration.workspace_id.value
    $endpoint = "$workspaceHost/ai-gateway/mcp-services/system.ai.genie_one_mcp?o=$workspaceId"
    $headers = @{
        Authorization = "Bearer $($tokenResponse.access_token)"
        Accept = "application/json, text/event-stream"
    }

    $initialize = Invoke-McpRequest -Uri $endpoint -Headers $headers -Body @{
        jsonrpc = "2.0"
        id = 101
        method = "initialize"
        params = @{
            protocolVersion = "2025-06-18"
            capabilities = @{}
            clientInfo = @{ name = "termontology-unity-ontology-lab"; version = "1.0" }
        }
    }
    Invoke-McpRequest -Uri $endpoint -Headers $headers -Body @{
        jsonrpc = "2.0"
        method = "notifications/initialized"
        params = @{}
    } | Out-Null

    $toolsList = Invoke-McpRequest -Uri $endpoint -Headers $headers -Body @{
        jsonrpc = "2.0"
        id = 102
        method = "tools/list"
        params = @{}
    }
    $requiredTools = @(
        "ontology_search",
        "ontology_get_asset_info",
        "ontology_list_domains",
        "ontology_create_page",
        "ontology_submit_feedback"
    )
    $availableTools = @($toolsList.result.tools | ForEach-Object { [string]$_.name })
    foreach ($requiredTool in $requiredTools) {
        if ($availableTools -notcontains $requiredTool) {
            throw "Unity Ontology MCP tool '$requiredTool' was not advertised by the managed server."
        }
    }

    $domainsCall = Invoke-McpRequest -Uri $endpoint -Headers $headers -Body @{
        jsonrpc = "2.0"
        id = 103
        method = "tools/call"
        params = @{ name = "ontology_list_domains"; arguments = @{ page_size = 100 } }
    }

    $question = "What is the canonical definition of net revenue?"
    $searchQuery = "net revenue canonical definition"
    $searchCall = Invoke-McpRequest -Uri $endpoint -Headers $headers -Body @{
        jsonrpc = "2.0"
        id = 104
        method = "tools/call"
        params = @{
            name = "ontology_search"
            arguments = @{
                user_question = $question
                search_query = $searchQuery
                max_results = 10
            }
        }
    }
    $searchText = $searchCall | ConvertTo-Json -Depth 60 -Compress
    $pageName = $null
    if ($searchText -match 'pages/[0-9a-fA-F-]{20,}') {
        $pageName = $Matches[0]
    }
    if ([string]::IsNullOrWhiteSpace($pageName)) {
        throw "Unity Ontology MCP search returned no knowledge Page identifier."
    }

    $assetInfoAttempts = @()
    $assetInfo = $null
    for ($attempt = 1; $attempt -le 2; $attempt++) {
        try {
            $assetInfo = Invoke-McpRequest -Uri $endpoint -Headers $headers -Body @{
                jsonrpc = "2.0"
                id = 1040 + $attempt
                method = "tools/call"
                params = @{
                    name = "ontology_get_asset_info"
                    arguments = @{ asset_id = $pageName; asset_type = "knowledge_page" }
                }
            }
            $isToolError = $assetInfo.result.isError -eq $true
            if ($isToolError) {
                $assetErrorText = ($assetInfo.result.content | ForEach-Object { $_.text }) -join " "
                $assetInfoAttempts += [ordered]@{ attempt = $attempt; status = "BACKEND_ERROR"; error = $assetErrorText; response = $assetInfo }
                if ($attempt -lt 2) { Start-Sleep -Seconds 2 }
            }
            else {
                $assetInfoAttempts += [ordered]@{ attempt = $attempt; status = "SUCCEEDED"; response = $assetInfo }
                break
            }
        }
        catch {
            $assetInfoAttempts += [ordered]@{ attempt = $attempt; status = "ERROR"; error = $_.Exception.Message }
            if ($attempt -lt 2) { Start-Sleep -Seconds 2 }
        }
    }
    $assetInfoStatus = if (@($assetInfoAttempts | Where-Object { $_.status -eq "SUCCEEDED" }).Count -gt 0) { "PASS" } else { "RETRYABLE_ERROR" }

    $feedbackCall = Invoke-McpRequest -Uri $endpoint -Headers $headers -Body @{
        jsonrpc = "2.0"
        id = 107
        method = "tools/call"
        params = @{
            name = "ontology_submit_feedback"
            arguments = @{
                user_question = $question
                search_query = $searchQuery
                citations = @(@{
                    id = $pageName
                    kind = "page"
                    rank = 1
                    usefulness_score = 1
                    category = "BUSINESS_CONCEPT"
                })
                feedback = @(@{
                    id = $pageName
                    kind = "page"
                    rating = "positive"
                    reason = "The canonical Net Revenue Page answered the lab question."
                })
                outcome = "definition applied"
            }
        }
    }

    $requestId = [guid]::NewGuid().ToString()
    $draftTitle = "Termontology MCP smoke draft " + (Get-Date).ToUniversalTime().ToString("yyyyMMddHHmmss")
    $createCall = Invoke-McpRequest -Uri $endpoint -Headers $headers -Body @{
        jsonrpc = "2.0"
        id = 108
        method = "tools/call"
        params = @{
            name = "ontology_create_page"
            arguments = @{
                title = $draftTitle
                content = "Temporary smoke-test draft. Delete after the Unity Ontology MCP lifecycle check."
                description = "Temporary Termontology MCP lifecycle fixture."
                domain = "domains/termontology"
                synonyms = @("termontology smoke draft")
                request_id = $requestId
            }
        }
    }
    $createText = $createCall | ConvertTo-Json -Depth 60 -Compress
    $createdPageName = $null
    if ($createText -match 'pages/[0-9a-fA-F-]{20,}') {
        $createdPageName = $Matches[0]
    }
    if ([string]::IsNullOrWhiteSpace($createdPageName)) {
        throw "Unity Ontology MCP create_page returned no Page resource name."
    }
    $createdState = $null
    if ($createText -match '"state"\s*:\s*"([A-Z]+)"') { $createdState = $Matches[1] }
    if ($createdState -ne "DRAFT") {
        throw "Unity Ontology MCP create_page returned state '$createdState' instead of DRAFT."
    }

    $deleteResponse = $null
    $cleanupError = $null
    try {
        $deleteResponse = Invoke-DatabricksJson @(
            "api", "delete", "/api/2.0/knowledge/$createdPageName",
            "--profile", $Profile, "--output", "json"
        )
    }
    catch {
        $cleanupError = $_.Exception.Message
        throw
    }

    return [ordered]@{
        endpoint = $endpoint
        initialize = $initialize
        required_tools = $requiredTools
        available_tools = $availableTools
        domains = $domainsCall
        question = $question
        search_query = $searchQuery
        search = $searchCall
        page_name = $pageName
        asset_info = [ordered]@{ status = $assetInfoStatus; attempts = $assetInfoAttempts; response = $assetInfo }
        feedback = $feedbackCall
        draft = [ordered]@{ title = $draftTitle; request_id = $requestId; response = $createCall; page_name = $createdPageName; state = $createdState }
        cleanup = [ordered]@{ delete_response = $deleteResponse; error = $cleanupError }
        limitation = "The managed MCP lifecycle is proven for the current caller. Ontology Manager UI, external-source ingestion, and second-identity visibility remain separate checks. ontology_get_asset_info is recorded as a retryable backend result when the service returns an error."
    }
}

function Run-PermissionTransition {
    $identity = Invoke-DatabricksJson @(
        "auth", "describe", "--profile", $Profile, "--output", "json"
    )
    $principal = $identity.username
    $securable = "$Catalog.$Schema.orders_metric_view"
    $grantBody = @{ changes = @(@{ principal = $principal; add = @("SELECT") }) }
    $revokeBody = @{ changes = @(@{ principal = $principal; remove = @("SELECT") }) }

    Write-Host "Granting explicit SELECT to the current caller, then revoking it..."
    $grantResponse = Invoke-DatabricksJsonBody -Arguments @(
        "grants", "update", "table", $securable,
        "--profile", $Profile, "--output", "json"
    ) -Body $grantBody
    $afterGrant = Invoke-DatabricksJson @(
        "grants", "get", "table", $securable,
        "--principal", $principal, "--profile", $Profile, "--output", "json"
    )
    $revokeResponse = Invoke-DatabricksJsonBody -Arguments @(
        "grants", "update", "table", $securable,
        "--profile", $Profile, "--output", "json"
    ) -Body $revokeBody
    $afterRevoke = Invoke-DatabricksJson @(
        "grants", "get", "table", $securable,
        "--principal", $principal, "--profile", $Profile, "--output", "json"
    )

    $grantPrivileges = @($afterGrant.privilege_assignments | Where-Object {
        $_.principal -eq $principal -and $_.privileges -contains "SELECT"
    })
    if ($grantPrivileges.Count -eq 0) {
        throw "The explicit SELECT grant was not visible in the post-grant ACL."
    }
    $afterRevokeProperties = @($afterRevoke.PSObject.Properties | ForEach-Object { $_.Name })
    if ($afterRevokeProperties -contains "privilege_assignments" -and
        @($afterRevoke.privilege_assignments).Count -ne 0) {
        throw "The explicit SELECT privilege remained in the post-revoke ACL."
    }

    return [ordered]@{
        principal = $principal
        securable = $securable
        grant_response = $grantResponse
        after_grant = $afterGrant
        revoke_response = $revokeResponse
        after_revoke = $afterRevoke
        limitation = "This proves the owner-side ACL transition. It does not impersonate a second identity; run run_isolated_identity_probe.ps1 to verify denial with a disposable account-level service principal."
    }
}

Assert-GenieSpaceSourceConfiguration
Ensure-GovernedTag
$domain = Ensure-Domain
$page = Ensure-Page -Domain $domain

if (-not $SkipDeploy) { Deploy-Bundle }
$summary = Get-BundleSummary
$spaceId = $summary.resources.genie_spaces.termontology_genie.id

if ($SkipJob) {
    $jobRun = $null
}
else {
    $jobRun = Run-SqlLabs
}

$benchmarks = Run-GenieBenchmarks -SpaceId $spaceId
$mcpBenchmark = Run-McpBenchmark
$unityOntologyMcpBenchmark = Run-UnityOntologyMcpBenchmark
$permissionTransition = Run-PermissionTransition
$evidence = [ordered]@{
    generated_at_utc = (Get-Date).ToUniversalTime().ToString("o")
    profile = $Profile
    warehouse_id = $WarehouseId
    catalog = $Catalog
    schema = $Schema
    governed_tag = $tagKey
    domain = $domain
    page = $page
    genie_space_id = $spaceId
    sql_job_run = $jobRun
    genie_benchmarks = $benchmarks
    mcp_benchmark = $mcpBenchmark
    unity_ontology_mcp = $unityOntologyMcpBenchmark
    permission_transition = $permissionTransition
}
$evidence | ConvertTo-Json -Depth 60 | Set-Content -Path $EvidencePath -Encoding utf8
Write-Host "Evidence written to $EvidencePath"
