# Termontology — Databricks Unity Ontology labs

This repository packages the practical labs from the **Termontology — Wild Databrickers** Bricking News article as one flat Databricks Declarative Automation Bundle. The article began with Genie Ontology; the current product name is Unity Ontology.

The layout deliberately follows the small, root-level structure of [The Metric is Mine](https://github.com/SauronShepherd/the-metric-is-mine): one `databricks.yml`, two small resource includes, and every notebook at the repository root. No `labs/` maze. No scavenger hunt before the first SQL cell.

## Labs

1. **Pre-flight and fixture** — verify identity, samples, schema access, and create the run ledger.
2. **Metric View canonical number** — build the governed numerical definition and query it at several grains.
3. **Joins, cardinality, and fanout** — make the grain bug visible before it becomes an Ontology bug report.
4. **Human context** — create the control fixture and let the runner create/update the real published Page.
5. **Domain routing and decoy** — rank an authoritative Finance asset against intentionally tempting alternatives and create/update the real Domain.
6. **Snippet detective** — inspect activity, authority, and repeated business context as a benchmark.
7. **Conflict benchmark** — encode governed-versus-legacy expectations across three visibility personas; use separate principals for identity-specific Genie retrieval.
8. **Permission and revocation** — execute a real explicit `SELECT` grant/revoke transition and record the ACL before/after state.
9. **Genie One MCP consumer** — call the real Genie One MCP endpoint, initialize the protocol, ask Genie, poll the response, and save the final answer/deep link.
10. **Freshness and drift** — measure semantic convergence time and surface follow-up checks.
11. **Agentic Ontology ROI scorecard** — keep the published benchmark separate from local quality, token, latency, and billable-usage evidence; leave unmeasured local values visibly pending.
12. **Claims and evidence ledger** — map the article's important claims to reproducible, bounded, manual, or reference-only evidence.
13. **Answerability and evaluation harness** — encode competency questions, expected abstentions, ambiguity, permission denial, and paired baseline/candidate capture rows without inventing observed metrics.
14. **Unity Ontology MCP contract** — record the five-tool contract in SQL while the runner performs the live initialize, discovery, search, read, feedback, draft, and cleanup lifecycle.

The SQL job is still the reproducible control layer, but the root-level runner now exercises the product surfaces that SQL cannot own: governed tag, Domain API, Knowledge Page API, Genie Space API, Genie conversation API, Genie One MCP, Unity Ontology MCP, and Unity Catalog grants.

## Requirements

- Databricks CLI 1.22 or newer.
- A configured profile with access to the target workspace. The intended local profile is `sda`.
- A SQL Warehouse with permission to run notebook tasks.
- Unity Catalog access to `samples.tpch`.
- Permission to create the lab schema and tables. Lab 01 additionally requires Metric View support and privileges.
- Account-level admin access if you want the isolated identity probe; it creates and removes its own temporary service principal.

## Validate, deploy, and run

```bash
databricks bundle validate --target dev --profile sda --var="warehouse_id=YOUR_SQL_WAREHOUSE_ID"
databricks bundle deploy --target dev --profile sda --var="warehouse_id=YOUR_SQL_WAREHOUSE_ID"
databricks bundle run termontology_labs --target dev --profile sda --var="warehouse_id=YOUR_SQL_WAREHOUSE_ID"
```

To run the complete lab circuit, including the real Ontology resources, Genie conversations, MCP call, permission transition, and evidence capture:

```powershell
powershell -ExecutionPolicy Bypass -File .\run_termontology.ps1 `
  -Profile sda `
  -WarehouseId YOUR_SQL_WAREHOUSE_ID
```

The runner is idempotent for the `termontology_domain` tag, `domains/termontology`, the `Net Revenue` Page, and the bundle-managed Genie Space. It writes the machine-readable proof to `termontology-evidence.json`.

To prove denial from a genuinely separate identity, run the account-level probe after authenticating the account profile:

```powershell
powershell -ExecutionPolicy Bypass -File .\run_isolated_identity_probe.ps1
```

That probe creates a temporary service principal, assigns it as a workspace user, grants warehouse and Unity Catalog access, verifies a successful query, revokes `SELECT`, verifies the query fails with `INSUFFICIENT_PERMISSIONS`, and removes the identity, secret, assignment, grants, and warehouse permission changes. Evidence is written to `termontology-isolated-identity-evidence.json`.

The default SQL target writes to `workspace.termontology_lab`. Override the catalog and schema when needed for the SQL-only bundle commands. The checked-in Genie Space JSON intentionally points at the default catalog/schema; the full product-surface runner therefore fails fast for a custom catalog/schema instead of quietly benchmarking a Genie Space wired to the wrong tables. If you deploy the Genie resource elsewhere, update or regenerate its `data_sources` identifiers before asking Genie.

```bash
databricks bundle deploy --target dev --profile sda \
  --var="catalog=your_catalog" \
  --var="schema=your_schema" \
  --var="warehouse_id=YOUR_SQL_WAREHOUSE_ID"
```

Lab 10's local scorecard keeps the published Databricks/Turing rows separate from local evidence. Its pending local rows have slots for pass rate, tokens, wall time, billable usage units, warehouse seconds, tool calls, and citation traceability; leave them `NULL` until a controlled comparison supplies the measurements. Lab 11 adds `ontology_claim_coverage`, which makes unresolved UI, identity, release-surface, and security checks visible instead of silently promoting them to PASS. Lab 12 adds a six-question answerability matrix and twelve pending capture rows, including an outcome class for exact answers, safe abstentions, clarifications, permission denials, wrong answers, and no-output cases, so “the agent should say no” is a test contract rather than a vibes-based footnote. Lab 13 makes the managed Unity Ontology MCP contract visible in the SQL run; only the companion runner can prove the live service calls.

The job runs serially so each lab can leave evidence for the next one. The notebooks use named parameters `:catalog` and `:schema`; they do not smuggle a hard-coded workspace into the SQL. The runner passes the same catalog, schema, warehouse, and caller through the REST/CLI checks.

## What counts as a passing run

The bundle run should finish with fourteen successful tasks. The full runner additionally requires: a published Page, a Domain linked to the governed tag, a bundle-managed Genie Space, three completed Genie benchmark conversations with non-empty result sets and expected source/query tokens, one completed Genie One MCP response, a Unity Ontology MCP contract check, and an ACL that is present after grant and empty after revoke. Those results are saved in `termontology-evidence.json`; the evidence ledger separately records which article claims remain manual or reference-only. Lab 12 deliberately leaves its paired conversation captures pending until a controlled answerability run populates them, while the live `ontology_get_asset_info` call remains explicitly classified if the service returns a backend error.

The ordinary runner records the safe owner-side ACL transition. The isolated identity probe provides the separate-principal denial test without locking the bundle owner out.

The default warehouse used during local validation was the available `sda` X-Small warehouse; pass its ID explicitly rather than hiding a workspace-specific ID in source control.
