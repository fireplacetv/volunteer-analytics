# Architecture

How the pieces of the volunteer analytics platform fit together, from Airtable to the published dbt docs. For the reasoning behind individual choices, see [DECISIONS.md](DECISIONS.md). For setup, see [SETUP.md](SETUP.md).

## Overview

```mermaid
flowchart TD
    subgraph AIRTABLE["Airtable (SaaS)"]
        AT[Volunteer, project, and event base]
    end

    subgraph RUNNER["Where the container runs: laptop (Docker) or GitHub Actions runner"]
        DLT[dlt: extract, remove PII, load]
        DEST[(DuckDB file<br/>or Postgres)]
        DBT[dbt: staging, then marts]
        DLT --> DEST --> DBT
    end

    subgraph PAGES_HOST["GitHub Pages"]
        DOCS[dbt docs site]
    end

    AT -->|REST API, incremental| DLT
    DBT --> DOCS
```

The DuckDB file lives on the machine that runs the container. On a laptop it stays in `artifacts/`. In CI it's discarded when the job ends. Only the dbt docs are kept, on GitHub Pages.

The system has two stages, run in order by one container command:

1. **dlt** copies Airtable records into the destination, removing personal data on the way.
2. **dbt** builds the staging and mart models from those records.

## Components

| Component | Location | Responsibility |
|---|---|---|
| Table and field config | `dlt/airtable_pipeline/airtable_tables.json` | Airtable table IDs, and the classification of every field as `allow`, `pseudonymize`, or `unused` |
| Source | `dlt/airtable_pipeline/source.py` | Fetches records from the Airtable API, applies the field classification, and yields rows. Doesn't know about the destination |
| PII handling | `dlt/airtable_pipeline/pii.py` | HMAC hashing, fake names from `wordlists/`, dropping unclassified fields |
| Cursors | `dlt/airtable_pipeline/cursors.py` | Reads the latest `last_modified` from each destination table, so incremental loads match what actually landed |
| Runner | `dlt/airtable_pipeline/run.py` | Chooses the destination from `DESTINATION_TYPE`, builds the dlt pipeline, and runs the load |
| dbt models and tests | `dbt/` | Staging and mart models, plus the tests. See `dbt/AGENTS.md` |
| Container | `Dockerfile`, `docker-compose.yml` | The single runtime environment for dlt, dbt, and tests. Mounts the repo at `/workspace` |
| CI | `.github/workflows/dbt.yml` | Runs the unit tests, dlt, and dbt in the container. Publishes docs to GitHub Pages |

## Data flow

### 1. Extraction and PII removal (dlt)

1. `run.py` loads the table configs from `airtable_tables.json`. Tables whose ID still starts with `YOUR_` are skipped.
2. For each table, `cursors.py` asks the destination for `MAX(last_modified)`. The result becomes the Airtable filter `Last Modified > <cursor>`. If the table doesn't exist yet, the load is a full one.
3. `source.py` pages through the Airtable API. For each record, `pii.py` keeps the `allow` fields, replaces `pseudonymize` fields with hashes or fake names, and drops everything else. Dropped field names are logged. Values are never logged.
4. Each record is written as four columns: `id`, `json_blob` (the filtered fields as JSON), `created_time`, and `last_modified`. The merge uses `id` as the key, so re-fetched records update in place.

Raw personal values never leave the `source.py` step. The destination, dlt's state, and the logs only receive classified or pseudonymized data.

### 2. Transformation (dbt)

dbt reads the raw tables, builds staging views over them, and then builds the mart tables. Marts join on `email_hash` and record IDs, never on personal fields. Model-level details are in `dbt/AGENTS.md`.

## Destinations

`DESTINATION_TYPE` selects where dlt writes. The default is `duckdb`, which uses the file at `DUCKDB_PATH`. Any other dlt destination, such as Postgres, works for the load, and credentials come from dlt's own variables. dbt still reads only DuckDB, so the transformation stage isn't yet portable to other destinations.

## Incremental loading

- Each table's cursor is stored in the destination, not in `.dlt/`. Deleting `.dlt/` doesn't reset a load.
- Emptying a raw table makes its next load a full one. Only records that still exist in Airtable come back.
- A missing dataset or table counts as "nothing loaded yet". Any other error stops the run instead of silently forcing a full reload.

## Security boundaries

| Boundary | Rule |
|---|---|
| Airtable → dlt | Only `allow` and `pseudonymize` fields pass. `PII_HASH_KEY` is required, and the run fails without it |
| dlt → destination | Raw personal values are never written |
| dbt → marts | Marts use `email_hash` and record IDs only |
| dbt → published docs | CI publishes `dbt/target/` to GitHub Pages, so models and YAML must contain no secrets or raw PII |

Pseudonymized data is still personal data. Keep the DuckDB file private, and publish only aggregate reporting.

## CI

On push to `main`, pull requests, and manual runs (when `dbt/`, `dlt/`, `scripts/`, the workflow, or `docker-compose.yml` change), the workflow:

1. Builds the container image.
2. Runs the dlt unit tests, then the dlt load.
3. Runs `dbt deps && dbt parse && dbt run`, then `dbt test`. Test failures are logged but don't fail the job.
4. Generates a data report and posts it to the pull request.
5. Generates the dbt docs and uploads `dbt/target/` as a Pages artifact.
6. Comments on the pull request with the CI status.
7. Deploys to GitHub Pages, on the `deploy-pages` job after `dbt` succeeds.

## Where to look next

- Choices and their reasons: [DECISIONS.md](DECISIONS.md)
- Running the pipeline and recovering from problems: [SETUP.md](SETUP.md)
- Models, columns and tests: [dbt docs](https://fireplacetv.github.io/volunteer-analytics/)
- Environment variables: [ENVIRONMENT.md](ENVIRONMENT.md)
- Rules for agents: `AGENTS.md`, `dlt/AGENTS.md`, `dbt/AGENTS.md`
- Planned work: [GitHub Issues](https://github.com/fireplacetv/volunteer-analytics/issues)
