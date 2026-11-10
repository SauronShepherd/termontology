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
- [ ] Interactive Genie checkpoints completed for Pages, Domains, citations, permissions, MCP, and drift.

## 2026-11-10 workspace run

- Profile: `sda`
- Catalog/schema: `workspace.termontology_lab`
- Warehouse: `7c640666d4d3eb61` (`dirt_off_your_cluster_serverless_x_small`)
- Job: `termontology_labs`
- Run: [1112077060793039](https://dbc-916267ef-3b9b.cloud.databricks.com/jobs/295367565436404/runs/1112077060793039?o=7474654810500477)
- Result: `SUCCESS`
- Tasks: 10/10 successful, serial dependency chain intact.
- Created controls: `ontology_lab_runs`, `ontology_pages_fixture`, `ontology_domain_candidates`, `ontology_activity_fixture`, `ontology_conflict_benchmark`, `ontology_permission_checklist`, `ontology_mcp_test_matrix`, `ontology_drift_fixture`.
- Created Metric Views: `orders_metric_view`, `orders_and_lines_metric_view`, `orders_discount_metric_view`.
- Remaining manual work: Genie UI/MCP/security checkpoints are intentionally not marked complete by a SQL warehouse run.

## Interpretation boundary

A green SQL job proves that the fixtures and deterministic controls ran. It does not prove that Genie Ontology selected the intended context. The interactive checkpoints are part of the lab, not optional marketing garnish.
