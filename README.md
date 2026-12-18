# Termontology — Databricks Unity Ontology labs

This repository packages the practical labs from the **Termontology** Bricking News article as one flat Databricks Declarative Automation Bundle. The article began with Genie Ontology; the current product name is Unity Ontology.

The layout deliberately follows the small, root-level structure of [The Metric is Mine](https://github.com/SauronShepherd/the-metric-is-mine): one `databricks.yml`, one lab resource include, one small Genie Space definition and every notebook at the repository root. No `labs/` maze. No scavenger hunt before the first SQL cell.

## Labs

1. **Pre-flight and fixture** — verify identity, samples, schema access, and create the run ledger.
2. **Metric View canonical number** — build the governed numerical definition and query it at several grains.
3. **Joins, cardinality, and fanout** — make the grain bug visible before it becomes an Ontology bug report.
4. **Human context** — create the control fixture and exercise the governed Page path.
5. **Domain routing and decoy** — rank an authoritative Finance asset against intentionally tempting alternatives and exercise the Domain path.
6. **Snippet detective** — inspect activity, authority, and repeated business context as a benchmark.
7. **Conflict benchmark** — encode governed-versus-legacy expectations across three visibility personas; identity-specific retrieval remains a separate workspace test.
8. **Permission and revocation** — execute a real explicit `SELECT` grant/revoke transition and record the ACL before/after state.
9. **Genie One MCP consumer** — record the three-route comparison and the expected hand-off between a consumer agent, Unity Ontology and raw SQL.
10. **Freshness and drift** — measure semantic convergence time and surface follow-up checks.
11. **Agentic Ontology ROI scorecard** — keep the published benchmark separate from local quality, token, latency, and billable-usage evidence; leave unmeasured local values visibly pending.
12. **Claims and evidence ledger** — map the article's important claims to reproducible, bounded, manual, or reference-only evidence.
13. **Answerability and evaluation harness** — encode competency questions, expected abstentions, ambiguity, permission denial, and paired baseline/candidate capture rows without inventing observed metrics.
14. **Unity Ontology MCP contract** — record the five-tool contract and the expected initialize, discovery, search, read, feedback, draft, and cleanup lifecycle.

The serial SQL job is the lab path. It owns the fixtures, assertions, evidence tables and deterministic controls inside Databricks. Product-surface checks that require a browser session, an external MCP caller or a second identity are deliberately outside this minimal repository.

## Requirements

- Databricks CLI 1.22 or newer.
- A configured profile with access to the target workspace. The intended local profile is `sda`.
- A SQL Warehouse with permission to run notebook tasks.
- Unity Catalog access to `samples.tpch`.
- Permission to create the lab schema and tables. Lab 01 additionally requires Metric View support and privileges.
- The bundle's Genie Space definition is retained because removing it would make a later deploy delete the existing managed resource.

## Validate, deploy, and run in Databricks

```bash
databricks bundle validate --target dev --profile sda --var="warehouse_id=YOUR_SQL_WAREHOUSE_ID"
databricks bundle deploy --target dev --profile sda --var="warehouse_id=YOUR_SQL_WAREHOUSE_ID"
databricks bundle run termontology_labs --target dev --profile sda --var="warehouse_id=YOUR_SQL_WAREHOUSE_ID"
```

Those commands deploy the bundle and run all fourteen notebooks as a serial Databricks job. The lab evidence is written to the configured catalog and schema. The deploy also preserves the companion Genie Space; it is not an optional evidence file.

The default SQL target writes to `workspace.termontology_lab`. Override the catalog and schema when needed for the bundle commands.

```bash
databricks bundle deploy --target dev --profile sda \
  --var="catalog=your_catalog" \
  --var="schema=your_schema" \
  --var="warehouse_id=YOUR_SQL_WAREHOUSE_ID"
```

Lab 10's local scorecard keeps the published Databricks/Turing rows separate from local evidence. Its pending local rows have slots for pass rate, tokens, wall time, billable usage units, warehouse seconds, tool calls, and citation traceability; leave them `NULL` until a controlled comparison supplies the measurements. Lab 11 adds `ontology_claim_coverage`, which makes unresolved UI, identity, release-surface, and security checks visible instead of silently promoting them to PASS. Lab 12 adds a six-question answerability matrix and twelve pending capture rows, including an outcome class for exact answers, safe abstentions, clarifications, permission denials, wrong answers, and no-output cases, so “the agent should say no” is a test contract rather than a vibes-based footnote. Lab 13 makes the managed Unity Ontology MCP contract visible in the SQL run; live service calls remain an explicit external checkpoint.

The job runs serially so each lab can leave evidence for the next one. The notebooks use named parameters `:catalog` and `:schema`; they do not smuggle a hard-coded workspace into the SQL.

## What counts as a passing run

The Databricks bundle run should finish with fourteen successful tasks, including the fixture, governed assets, evidence ledger, answerability matrix and MCP contract checks. The evidence ledger keeps manual or reference-only claims visible instead of promoting them to PASS. Lab 12 deliberately leaves its paired conversation captures pending until a controlled answerability run populates them.

The notebook path records the safe owner-side ACL transition. A separate-principal denial test still requires an account-level identity outside this repository.

The default warehouse used during local validation was the available `sda` X-Small warehouse; pass its ID explicitly rather than hiding a workspace-specific ID in source control.
