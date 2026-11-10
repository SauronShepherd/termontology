# Validation record

## Local checks

- [x] `databricks bundle validate --target dev --profile sda --var="warehouse_id=7c640666d4d3eb61"`
- [x] Every root notebook is valid JSON and has SQL language metadata.
- [x] No notebook path contains a subfolder.
- [x] The resource graph contains ten serial tasks.

## Workspace checks

- [x] `databricks current-user me --profile sda`
- [x] `databricks catalogs list --profile sda`
- [x] `databricks bundle deploy --target dev --profile sda ...`
- [x] `databricks bundle run termontology_labs --target dev --profile sda ...`
- [x] All ten tasks finish successfully.
- [x] Governed tag and `domains/termontology` verified through SQL/Domain APIs.
- [x] Published `Net Revenue` Page verified through the Knowledge Page API.
- [x] Bundle-managed Genie Space created and verified.
- [x] Three Genie conversations completed with real SQL/answer attachments.
- [x] Genie One MCP initialized, asked, polled, and completed.
- [x] Explicit `SELECT` grant/revoke transition verified through Unity Catalog grants.

## 2026-11-10 workspace run

- Profile: `sda`
- Catalog/schema: `workspace.termontology_lab`
- Warehouse: `7c640666d4d3eb61` (`dirt_off_your_cluster_serverless_x_small`)
- Job: `termontology_labs`
- Run: [800674860027664](https://dbc-916267ef-3b9b.cloud.databricks.com/jobs/295367565436404/runs/800674860027664?o=7474654810500477)
- Result: `SUCCESS`
- Tasks: 10/10 successful, serial dependency chain intact.
- Created controls: `ontology_lab_runs`, `ontology_pages_fixture`, `ontology_domain_candidates`, `ontology_activity_fixture`, `ontology_conflict_benchmark`, `ontology_permission_checklist`, `ontology_mcp_test_matrix`, `ontology_drift_fixture`.
- Created Metric Views: `orders_metric_view`, `orders_and_lines_metric_view`, `orders_discount_metric_view`.
- Ontology resources: governed tag `termontology_domain`, Domain `domains/termontology`, published Page `pages/da9d744f-6fba-4585-bd48-663c43d32233`, Genie Space `01f1dd34b4451031b9dd448de3b0673c`.
- Evidence: `termontology-evidence.json` contains the Domain, Page, Genie, MCP, and permission API responses from the full runner.

## Interpretation boundary

A green SQL job proves that the fixtures and deterministic controls ran. The full runner goes further and proves the real product-surface calls. The permission transition still needs a separate account-level disposable identity for a genuine negative-access test; the current `sda` caller owns the lab assets, so the runner explicitly does not claim that denial test.
