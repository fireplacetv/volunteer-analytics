# AGENTS.md (dbt)

Guidance for working in `dbt/`. The root `AGENTS.md` also applies.

## Layout

- `models/sources.yml`: the `airtable` source, pointing at the `raw_airtable` schema that dlt writes.
- `models/staging/`: `stg_*` models, materialized as views. Each is 1:1 with one Airtable table, and reads `json_blob` from the source. Staging holds no business logic.
- `models/marts/`: `dim_*` and `fct_*` models, materialized as tables under the `marts` schema.
- `models/*/models.yml`: generic tests and column docs.
- `tests/`: singular tests. Each file returns the rows that count as failures. Check `config(severity = ...)` at the top of a file to see whether it warns or fails.
- `macros/`: `generate_schema_name.sql` sets schema names, and `duckdb__deduplicate.sql` is a DuckDB-specific override for dbt_utils.
- `packages.yml`: dbt_utils. Run `dbt deps` after changing it.

## Commands

**Run every dbt command through Docker.** Don't run `dbt` on the host: it may not be installed, and `.env` won't be loaded. Prefix commands with `docker compose run --rm dev`, from the repo root:

```bash
docker compose run --rm dev bash -c "cd dbt && dbt deps && dbt run && dbt test"   # full build and tests
docker compose run --rm dev bash -c "cd dbt && dbt parse"                         # fast YAML and Jinja check
docker compose run --rm dev bash -c "cd dbt && dbt docs generate"                 # build docs into target/ (CI publishes to GitHub Pages)
docker compose run --rm dev bash -c "cd dbt && dbt show --inline \"select count(*) from {{ source('airtable', 'volunteers') }}\""
```

Run `dbt deps` after a fresh clone or any `packages.yml` change.

CI runs `dbt deps && dbt parse && dbt run`, then `dbt test`, then `dbt docs generate`.

## Connection

`profiles.yml` reads the database path from `DUCKDB_PATH` (default `/workspace/artifacts/openoakland.duckdb`). It also reads `DBT_THREADS` (default 1). dbt and dlt must point at the same file, so change `DUCKDB_PATH` in `.env`, not in the profile.

## Rules

- **Keep PII out of models.** Marts join on `email_hash` and record IDs. Never select raw names, emails, or unused fields, and never add a column that wasn't allowlisted in `dlt/airtable_pipeline/airtable_tables.json`.
- **Never put secrets in SQL or YAML.** `dbt/target/` is published to GitHub Pages by CI, so anything written into a model is public.
- **Keep staging 1:1 with Airtable.** Extracting array values like `volunteer_id[0]` and casting types belongs in marts. `docs/DECISIONS.md` has the reasoning.
- **Preserve raw data in staging.** `stg_project_volunteers` keeps the full `json_blob` with arrays intact. Don't flatten it there.
- **Pick the severity on purpose.** Use `warn` for data-quality issues that come from Airtable, and `error` for problems in our own logic (for example, duplicate attendance rows). `models.yml` sets `accepted_values` to `warn`.
- **Use `QUALIFY` and `json_extract_string` for DuckDB SQL.** The dbt_utils default for deduplication drops rows containing nulls on DuckDB, which is why `duckdb__deduplicate.sql` exists.
- **Monthly meetings use `event_id = 0`.** `fct_attendance` takes `occasion_date` from the attendance row, not the event row. Don't change that without updating `docs/DECISIONS.md` and `docs/HANDOFF.md`.
- **Don't commit `target/`, `logs/`, or `dbt_packages/`.** They're gitignored and regenerated.
