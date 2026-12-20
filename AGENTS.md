# AGENTS.md

Guidance for coding agents working in this repository.

## What this project is

Volunteer Analytics Platform for Open Oakland. It extracts volunteer, project, and event data from Airtable with dlt, transforms it with dbt, and loads it into DuckDB (`artifacts/openoakland.duckdb`) for analysis and reporting.

Subprojects:
- `dlt/airtable_pipeline/`: Airtable extraction, PII filtering and pseudonymization, incremental cursors, and the entry point `run.py`.
- `dbt/`: staging and mart models, tests, and dbt docs.
- `docker-compose.yml` and `Dockerfile`: the dev container, which is the supported way to run everything.
- `.github/`: CI, which runs the tests, builds the pipeline and dbt, and publishes the dbt docs site.
- `scripts/`: helper scripts.

## Subproject guides

- `dlt/AGENTS.md`: field classification, PII handling, incremental loading, and destinations. Read it before touching `dlt/`.
- `dbt/AGENTS.md`: model layers, tests, the DuckDB connection, and the rules for marts. Read it before touching `dbt/`.

Subproject files add to the rules here. They don't replace them.

## Docs to read before changing related code

- `README.md`: project structure.
- `docs/ARCHITECTURE.md`: how the components fit together, from Airtable to the published docs. Read it first if you're new to the repo.
- `docs/SETUP.md`: Docker setup, running the pipeline, backfills, and troubleshooting.
- `docs/ENVIRONMENT.md`: environment variables, including `DUCKDB_PATH` and `DESTINATION_TYPE`.
- `docs/DECISIONS.md`: reasons behind design choices. Read it only when you're changing or questioning one; the everyday rules are in the subproject guides.
- `docs/HANDOFF.md`: operational runbook for the marts.

## Commands

Run everything inside the dev container. Docker Desktop is the only host requirement.

```bash
docker compose build
docker compose run --rm dev bash -c "python dlt/airtable_pipeline/run.py && cd dbt && dbt deps && dbt run && dbt test"
docker compose run --rm dev bash    # interactive shell
```

The `.env` file in the repo root must define `AIRTABLE_API_KEY`, `AIRTABLE_BASE_ID`, and `PII_HASH_KEY`. Copy `.env.example` as a starting point.

## Rules that apply everywhere

- **Never commit secrets.** `.env` and `.env.local` are gitignored, but `.env.prod` (described in `docs/ENVIRONMENT.md`) is not, so check `git status` before committing any env file. Never print or paste secret values, and never add real keys to any file.
- **Don't hand-edit generated output.** `artifacts/`, `dbt/target/`, `dbt/logs/`, `dbt/dbt_packages/`, and `dlt/airtable_pipeline/.dlt/` are generated and gitignored.
- **Keep raw PII out of the outputs.** Raw personal data must never reach the DuckDB file, the marts, or the published docs. Classification and pseudonymization rules are in `dlt/AGENTS.md`.
- **Don't reset the database casually.** Deleting the DuckDB file loses all historical data. Emptying a raw table forces a full reload, which only brings back records that still exist in Airtable.

## Working conventions

- Planned work lives in [GitHub Issues](https://github.com/fireplacetv/volunteer-analytics/issues), not in docs. Check for an existing issue before starting, and put `Closes #N` in the PR. Issues are public, so never put personal data or Airtable record details in them.
- Add to `docs/DECISIONS.md` only when the reason for a choice isn't clear from the code, and keep it to a few lines.
- Before opening a PR, run the full pipeline and `dbt test` in the container. CI builds the dbt docs from the same code.
- Keep documentation in sync with behavior. If you change a command, variable, or model, update the matching file under `docs/` rather than duplicating its content here.
