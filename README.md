# Termontology — Databricks Genie Ontology labs

This repository packages the practical labs from the **Termontology — Wild Databrickers** Bricking News article as one flat Databricks Declarative Automation Bundle.

The layout deliberately follows the small, root-level structure of [The Metric is Mine](https://github.com/SauronShepherd/the-metric-is-mine): one `databricks.yml`, one resource include, and every notebook at the repository root. No `labs/` maze. No scavenger hunt before the first SQL cell.

## Labs

1. **Pre-flight and fixture** — verify identity, samples, schema access, and create the run ledger.
2. **Metric View canonical number** — build the governed numerical definition and query it at several grains.
3. **Joins, cardinality, and fanout** — make the grain bug visible before it becomes an Ontology bug report.
4. **Human context** — create an executable Page/glossary fixture and hand it off to Catalog Explorer.
5. **Domain routing and decoy** — rank an official Finance asset against intentionally tempting alternatives.
6. **Snippet detective** — inspect activity, authority, and repeated business context as a benchmark.
7. **Conflict benchmark** — compare certified and legacy definitions across three visibility personas.
8. **Permission and revocation** — record the controlled identity test for source access and stale context.
9. **Genie One MCP consumer** — keep the MCP client comparison repeatable without pretending MCP is Ontology CRUD.
10. **Freshness and drift** — measure semantic convergence time and surface follow-up checks.

Labs 04–09 contain both executable SQL controls and explicit interactive checkpoints. Pages, Domains, Genie answers, citations, permissions, and MCP calls must be tested in the product surface that owns them; the SQL notebook records the evidence rather than inventing an undocumented administration API.

## Requirements

- Databricks CLI 1.22 or newer.
- A configured profile with access to the target workspace. The intended local profile is `sda`.
- A SQL Warehouse with permission to run notebook tasks.
- Unity Catalog access to `samples.tpch`.
- Permission to create the lab schema and tables. Lab 01 additionally requires Metric View support and privileges.
- A disposable test identity/group for Lab 07. Do not test revocation by locking yourself out of the workspace.

## Validate, deploy, and run

```bash
databricks bundle validate --target dev --profile sda --var="warehouse_id=YOUR_SQL_WAREHOUSE_ID"
databricks bundle deploy --target dev --profile sda --var="warehouse_id=YOUR_SQL_WAREHOUSE_ID"
databricks bundle run termontology_labs --target dev --profile sda --var="warehouse_id=YOUR_SQL_WAREHOUSE_ID"
```

The default target writes to `workspace.termontology_lab`. Override the catalog and schema when needed:

```bash
databricks bundle deploy --target dev --profile sda \
  --var="catalog=your_catalog" \
  --var="schema=your_schema" \
  --var="warehouse_id=YOUR_SQL_WAREHOUSE_ID"
```

The job runs serially so each lab can leave evidence for the next one. The notebooks use named parameters `:catalog` and `:schema`; they do not smuggle a hard-coded workspace into the SQL.

## What counts as a passing run

The bundle run should finish with ten successful tasks. That proves the SQL controls, fixture creation, parameters, and warehouse route work. It does not automatically certify Genie retrieval quality. For that, complete the interactive checkpoints, save the answer/citation evidence, and compare semantic convergence after a controlled change.

The default warehouse used during local validation was the available `sda` X-Small warehouse; pass its ID explicitly rather than hiding a workspace-specific ID in source control.
