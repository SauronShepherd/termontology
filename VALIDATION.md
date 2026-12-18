# Validation record

This repository intentionally contains only the reproducible Databricks bundle, its fourteen root-level notebooks and the documentation needed to run them. Browser sessions, external MCP callers and disposable account identities are separate product-surface tests and are not shipped as scripts or generated JSON artifacts.

## Current minimal bundle validation

- [x] `databricks bundle validate --target dev --profile sda --var="warehouse_id=7c640666d4d3eb61"`
- [x] Every root notebook is valid JSON and has SQL language metadata.
- [x] No notebook path contains a subfolder.
- [x] The resource graph contains fourteen serial tasks.
- [x] Standard bundle run [1021267916584038](https://dbc-916267ef-3b9b.cloud.databricks.com/jobs/295367565436404/runs/1021267916584038?o=7474654810500477) finished `SUCCESS` with fourteen successful tasks.

The SQL job proves the fixtures, assertions and deterministic control tables. It does not claim that a notebook execution is a live Genie UI conversation or a second-identity authorization test.

## Historical workspace runs

The entries below preserve dated workspace evidence from before the repository was reduced to its minimal Databricks-first shape. Any external audit output mentioned there was produced outside the current checkout.

## 2026-11-10 workspace run

- Profile: `sda`
- Catalog/schema: `workspace.termontology_lab`
- Warehouse: `7c640666d4d3eb61` (`dirt_off_your_cluster_serverless_x_small`)
- Job: `termontology_labs`
- Run: [910617674097495](https://dbc-916267ef-3b9b.cloud.databricks.com/jobs/295367565436404/runs/910617674097495?o=7474654810500477)
- Result: `SUCCESS`
- Tasks: 10/10 successful, serial dependency chain intact.
- Created controls: `ontology_lab_runs`, `ontology_pages_fixture`, `ontology_domain_candidates`, `ontology_activity_fixture`, `ontology_conflict_benchmark`, `ontology_permission_checklist`, `ontology_mcp_test_matrix`, `ontology_drift_fixture`.
- Created Metric Views: `orders_metric_view`, `orders_and_lines_metric_view`, `orders_discount_metric_view`.
- Ontology resources: governed tag `termontology_domain`, Domain `domains/termontology`, published Page `pages/da9d744f-6fba-4585-bd48-663c43d32233`, Genie Space `01f1dd34b4451031b9dd448de3b0673c`.
- Evidence: `external product-surface run output` contains the Domain, Page, Genie, MCP, and permission API responses from the full runner.
- Isolated evidence: `external isolated-identity run output` contains the separate-principal before/after SQL results.

## Interpretation boundary

A green SQL job proves that the fixtures and deterministic controls ran. The full runner proves the real product-surface calls, and the isolated identity probe proves the negative-access path using a temporary service principal that is removed during cleanup. Lab 06's three-persona rows are an executable expectation matrix, not three impersonated Genie conversations.

## 2026-11-14 GA update, ROI scorecard, and full product-surface run

- Profile: `sda`
- Catalog/schema: `workspace.termontology_lab`
- Warehouse: `7c640666d4d3eb61` (`dirt_off_your_cluster_serverless_x_small`)
- Job run: [843660517943465](https://dbc-916267ef-3b9b.cloud.databricks.com/?o=7474654810500477#job/295367565436404/run/843660517943465)
- Result: `SUCCESS`, 11/11 tasks successful.
- Product surfaces: governed tag already present; Domain `domains/termontology` and Page `Net Revenue` refreshed; three Genie conversations completed with non-empty 1, 220, and 3 result rows; Genie One MCP completed; owner-side `SELECT` grant/revoke ended with an empty ACL.
- Spark teaching checkpoint: Lab 02 runs `EXPLAIN FORMATTED` on the naive header-to-line-item join and completes successfully; the plan is documented as execution evidence, not semantic proof.
- Agentic ROI checkpoint: Lab 10 stores the Databricks/Turing benchmark as external reference data, asserts its arithmetic, and keeps local baseline/candidate metrics explicitly pending until a controlled evaluation is run.
- Regression fixed before this run: the external runner flattened the Domains list response and safely handled API versions that omitted `description`, preventing an invalid concatenated resource name.

## 2026-11-14 editorial/regression pass and rerun

- Lab 10 now carries explicit local-evaluation columns for billable usage units, warehouse seconds, exploratory tool calls, and citation traceability, plus a derived billable-units-per-correct-answer view. Values remain `NULL` until a controlled local comparison supplies them.
- The former external runner propagated `catalog` and `schema` variables to bundle validate/deploy/run commands. Its historical Genie Space definition was intentionally wired to `workspace.termontology_lab`, so it failed fast for a custom catalog/schema instead of producing a misleading benchmark.
- Bundle validation passed after the changes with profile `sda` and warehouse `7c640666d4d3eb61`.
- Bundle run `261946750701950`: `SUCCESS`, 11/11 tasks successful, including the revised Lab 10.
- Full runner rerun generated fresh evidence at `2026-11-14T12:14:22Z`: SQL run `942016454596431` with 11/11 successful tasks, three completed Genie conversations with 1, 220, and 3 result rows, completed Genie One MCP response, and empty owner-side ACL after revoke.
- All root notebooks parse as JSON and the external runner parsed successfully. No browser gameplay claim was added: the pinned game remains statically syntax-checked and its prior visual/runtime checks remain the available evidence boundary.

## 2026-11-14 repeat verification with `sda`

- `databricks current-user me --profile sda` succeeded for `angel.alvarez.pascua@gmail.com`.
- `databricks bundle validate --target dev --profile sda --var="warehouse_id=7c640666d4d3eb61"` passed.
- Full runner execution completed with SQL run `759353459526509`: `SUCCESS`, 11/11 tasks successful.
- The real product-surface checks completed again: Domain `domains/termontology`, published Page `pages/da9d744f-6fba-4585-bd48-663c43d32233`, three Genie conversations `COMPLETED` with 1, 220, and 3 result rows, Genie One MCP `completed`, and owner-side ACL `{}` after revoke.
- Fresh machine-readable evidence was written at `2026-11-14T13:22:32Z` to `external product-surface run output`.

## 2026-11-13 isolated identity run

- Probe: `external isolated-identity probe` with account profile `ACCOUNT-d17e8191-3d30-4d7f-aa14-e84f2cf6aef4`.
- Before grant: failed with `INSUFFICIENT_PERMISSIONS` because the disposable principal lacked `USE SCHEMA`.
- After grants: succeeded and returned `2` rows from `workspace.termontology_lab.ontology_pages_fixture`.
- After revoking `SELECT`: failed with `INSUFFICIENT_PERMISSIONS` on the table.
- Cleanup: the temporary service principal, secret, workspace assignment, catalog/schema/table grants, and temporary warehouse `CAN_USE` permission were removed or restored; `warehouse_acl_restored` is `true`.

## 2026-11-11 semantic-correction run

- The Metric View definition now states the TPC-H limitation precisely: lab net revenue is order-header revenue for non-cancelled orders; the sample has no separate discount or tax columns.
- Genie Space examples were corrected from nonexistent row-level columns and `SUM(net_revenue)` to the actual dimensions and `MEASURE(total_revenue)` syntax.
- Added executable `assert_true` controls for sample pre-flight, grain uniqueness, AOV and fulfilled-revenue reconciliation, fanout protection, Domain routing, snippet ranking, conflict matrix, permission matrix, MCP matrix, and drift scorecard.
- Final bundle run `1094519938163606`: 10/10 tasks `SUCCESS` after the corrected assertions and Lab 06 coverage clarification.
- Final full product-surface rerun refreshed the Page and produced three completed Genie answers, 220 monthly/segment rows, a completed MCP answer, and a successful owner-side grant/revoke transition. The latest machine-readable evidence is in `external product-surface run output`.
- All declared Genie Space example and benchmark SQL statements were also executed directly through Statement Execution: 4/4 `SUCCEEDED` (220, 50, 1, and 1 rows respectively); the customer example is deliberately capped at 50 rows.
- Isolated identity rerun completed at `2026-11-11T09:58:50Z`: before grant failed on missing `USE SCHEMA`; after grant returned 2 rows; after table `SELECT` revoke failed on missing `SELECT`; temporary service principal was deleted, table grants were `{}`, and warehouse ACL restoration was verified.
- A second iteration corrected stale Domain descriptions and shell-quoting corruption in the published Page; the final evidence shows the Domain, Page, Genie answer, and Metric View all using the same TPC-H definition.
- The isolated probe was rerun at `2026-11-11T15:30:22Z` after its safety guard was added; it again failed before grant, succeeded after grant, failed after revoke, and restored the warehouse ACL.

## 2026-11-11 isolated identity run

- Probe: `external isolated-identity probe` with account profile `ACCOUNT-d17e8191-3d30-4d7f-aa14-e84f2cf6aef4`.
- Before grant: query failed with `INSUFFICIENT_PERMISSIONS` because the probe principal lacked `USE SCHEMA`.
- After grants: query succeeded and returned `2` rows from `workspace.termontology_lab.ontology_pages_fixture`.
- After revoking `SELECT`: query failed with `INSUFFICIENT_PERMISSIONS` on the table.
- Cleanup: service principal, OAuth secret, workspace assignment, catalog/schema/table grants, and temporary warehouse `CAN_USE` permission removed/restored.

## 2026-11-18 editorial, GA-refresh, and evidence-ledger run

- Sources reviewed: Databricks' 11 November GA announcement, Genie One autonomous-cowork announcement, Genie plugin announcement, November release notes, current Genie Ontology documentation, Pages, Domains, MCP, and Genie Search documentation.
- Editorial corrections: separated core Ontology GA from surface-specific GA/Beta/Preview states; marked Ontology Manager as coming soon in Beta; added the November Genie One/Search/plugins/Unity Gateway update; added the time-bounded Genie One free-for-users statement through 31 January 2027; removed unsupported local uses of `certified` from the fixtures.
- Lab changes: Lab 09 now records a dynamic capture template with pending convergence values instead of fictional timings; Lab 11 adds `ontology_claim_coverage` with `PROVEN`, `PROVEN_WITH_BOUNDARY`, `MANUAL`, and `REFERENCE_ONLY` evidence classes.
- Local checks: 12 notebooks parse as JSON; bundle validation passed with profile `sda` and warehouse `7c640666d4d3eb61`; the flat bundle uploaded 12 notebooks and updated the Genie Space.
- SQL job run `1101013874590171`: `SUCCESS`, 12/12 tasks successful, including the new claims-and-evidence ledger.
- Full product-surface runner: three Genie conversations `COMPLETED`, Genie One MCP `completed`, and owner-side ACL `SELECT` after grant / `{}` after revoke.
- Isolated identity probe at `2026-11-18T03:39:05Z`: disposable service principal failed before grants with `INSUFFICIENT_PERMISSIONS`, returned `2` rows after grants, failed after `SELECT` revoke with `INSUFFICIENT_PERMISSIONS`, and restored the warehouse ACL during cleanup.
- Interpretation boundary: the run proves the documented fixture, API, MCP, and source-permission paths. It does not certify learned-snippet refresh, cached-answer invalidation, three identity-specific Genie conversations, native Slack/Teams/plugins, Genie Search indexing, Workday directories, Unity Gateway budgets, or Ontology Manager availability; Lab 11 records those as manual or reference-only.

## 2026-11-29 semantic-contract and answerability run

- Editorial additions: incorporated the semantic-contract distinction from the NVIDIA Auto Ontology discussion, the six-element concept/mapping/relationship/metric/lineage/certification model, the controlled-vocabulary-to-knowledge-graph maturity ladder, the Genie-vs-OntoBricks boundary, the three demo-audit questions (export, review effect, definition reuse), Databricks' six operational layers, the Ontology-vs-Skills boundary, and explicit agent-loop guardrails. These are cited in the article as external context, not presented as Genie internals.
- Documentation refresh: captured the 25 November Genie Ontology documentation update, modeled-over-learned precedence, conflict clarification, non-editable learned snippets, external-knowledge account scope, CMK limitation, Genie Search/Genie Code boundary, Pages audit/API surface, Domain curator scope, and the 30 November 2026 Genie One MCP Beta retirement.
- Lab changes: Lab 11 now tracks answerability, formal-graph interoperability, semantic maturity, export breadth, review effect, definition reuse, operational maturity, Skills separation, release boundaries, and loop-guardrail claims; Lab 12 creates `ontology_competency_questions` with six positive/negative cases and `ontology_evaluation_capture` with twelve paired pending rows.
- Local checks: both new/changed notebooks parse as JSON; `git diff --check` passed; bundle validation passed with profile `sda` and warehouse `7c640666d4d3eb61`.
- SQL job run `796245263822758`: `SUCCESS`, 13/13 tasks successful, including the revised 25-claim Lab 11 ledger and `lab_12_answerability_and_evaluation_harness`.
- Full product-surface runner: Page refreshed, three Genie conversations `COMPLETED`, Genie One MCP `completed`, and owner-side ACL `SELECT` after grant / `{}` after revoke. Evidence timestamp: `2026-11-29T07:00:09Z`.
- Interpretation boundary: Lab 12 proves the competency-question matrix, negative cases, capture schema, and anti-fabrication assertions. It does not claim that Genie UI has already been observed abstaining on ROAS, asking for clarification, or refusing a restricted customer query; those fields remain `PENDING_CONTROLLED_RUN` until a graded conversation fills them.

## 2026-12-16 Unity Ontology refresh

- Documentation refresh: Genie Ontology is now Unity Ontology; Genie Search is now Unity Search; Ontology Manager is documented as GA; external knowledge sources document Power BI metadata as account-wide learned snippets; the managed MCP contract exposes five Unity Ontology tools.
- Lab changes: the bundle now has 14 serial tasks, including `lab_13__unity_ontology_mcp_contract.ipynb`; Lab 11 expands to 31 claims and explicitly separates managed Unity Ontology, Unity Search, external knowledge, Ontology Manager, and Unity Catalog OSS boundaries.
- Runner changes: `external product-surface runner` now discovers the five Unity Ontology MCP tools, lists domains, searches for the real Net Revenue Page, attempts asset read with retry classification, submits feedback, creates a uniquely named draft Page, verifies `DRAFT`, and deletes the temporary Page.
- Important negative evidence: the `sda` workspace previously returned a backend read error for `ontology_get_asset_info`; the new runner records that result as `PASS` or `RETRYABLE_ERROR` instead of hiding it or failing the entire unrelated lab circuit.
- Remaining manual/reference checks: Ontology Manager browser UI and health/review queue, Unity Search source ingestion, external Power BI connection, second-identity MCP visibility, Unity Catalog OSS smoke test, and managed/OSS parity. RDF/OWL claims remain separate from managed-workspace proof.
- Final full run: SQL job `701481178387248`, `SUCCESS`, 14/14 tasks successful. Product-surface evidence was regenerated at `2026-12-16T15:21:08Z`; Genie conversations and Genie One MCP completed, owner-side grant/revoke ended with the expected empty ACL, and Unity Ontology MCP completed domain listing, search, feedback, draft creation (`DRAFT`), and cleanup.
- `ontology_get_asset_info` returned `isError: true` twice with `Unable to read the asset. Try again.`; the runner records `RETRYABLE_ERROR` and does not promote it to a pass.
- The existing isolated-principal evidence remains valid from `2026-11-18`: query succeeded after grants and failed with `INSUFFICIENT_PERMISSIONS` after `SELECT` revoke, with cleanup verified. A new rerun was attempted on 2026-12-16 but stopped before any mutation because the account profile refresh token was invalid; no temporary identity was created by that attempt.

## 2026-12-18 repeat verification with `sda`

- `databricks bundle validate --target dev --profile sda --var="warehouse_id=7c640666d4d3eb61"` passed.
- The flat bundle deployed successfully and uploaded the five changed files without changing the resource graph.
- SQL job run [64656057657639](https://dbc-916267ef-3b9b.cloud.databricks.com/?o=7474654810500477#job/295367565436404/run/64656057657639) finished `SUCCESS`, with all fourteen serial tasks successful.
- The full runner refreshed the governed tag, Domain and published Page, then completed three Genie conversations with non-empty results and expected governed SQL attachments.
- Genie One MCP completed. Unity Ontology MCP domain listing, search, asset read, feedback, draft creation (`DRAFT`) and cleanup completed successfully in this run.
- The owner-side permission transition ended with an empty ACL after revoke.
- Fresh machine-readable evidence was written to `external product-surface run output` at `2026-12-18T06:40:42Z`.
- The separate-principal probe was attempted again but did not start because the account-level profile refresh token is invalid. It performed no identity, grant or workspace mutation. The last successful disposable-principal evidence remains the run recorded on `2026-11-18`.

## 2026-12-18 full rerun after article and game review

- `databricks bundle validate --target dev --profile sda --var="warehouse_id=7c640666d4d3eb61"` passed, and the flat bundle deployed with two uploaded files and no resource changes.
- SQL job run [145156169153723](https://dbc-916267ef-3b9b.cloud.databricks.com/?o=7474654810500477#job/295367565436404/run/145156169153723) finished `SUCCESS`; all fourteen serial tasks succeeded.
- The full runner completed three Genie conversations, Genie One MCP, and the Unity Ontology MCP lifecycle: domain listing, search, asset read, feedback accepted, draft Page created as `DRAFT`, and cleanup completed without error.
- The owner-side permission transition ended with an empty ACL after revoke. This is not a second-identity denial test; the last successful disposable-principal evidence remains the run recorded on `2026-11-18`.
- Fresh machine-readable evidence was written to `external product-surface run output` at `2026-12-18T07:53:30.2798318Z`.

## 2026-12-18 standard Databricks rerun

- `databricks bundle validate --target dev --profile sda --var="warehouse_id=7c640666d4d3eb61"` passed before the rerun.
- SQL job run [1021267916584038](https://dbc-916267ef-3b9b.cloud.databricks.com/?o=7474654810500477#job/295367565436404/run/1021267916584038) finished `SUCCESS`; all fourteen serial notebook tasks succeeded with the `workspace.termontology_lab` parameters and warehouse `7c640666d4d3eb61`.
- This was the standard Databricks bundle path. The optional product-surface audit and disposable-identity probe were not rerun here; their evidence remains dated in the entries above.

The Databricks bundle and its fourteen notebooks are the supported lab execution path. External API/MCP and second-identity checks are separate workspace procedures and are not part of this minimal repository.
