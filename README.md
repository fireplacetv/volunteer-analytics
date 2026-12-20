# Volunteer Analytics Platform

A data pipeline and analytics platform for Open Oakland to track volunteer engagement, project participation, and event attendance.

## What is this?

This project extracts volunteer data from Airtable, transforms it with dlt and dbt, and loads it into DuckDB for analysis and reporting.

## Getting started

See `docs/SETUP.md` for how to set up and run the pipeline, and `docs/ARCHITECTURE.md` for how the components fit together. The [dbt docs](https://fireplacetv.github.io/volunteer-analytics/) describe every model, column and test.

## Project structure

- `dlt/`: extracts data from Airtable, removes or pseudonymizes personal data, and loads it into DuckDB
- `dbt/`: transforms the loaded data into staging and mart models, with tests
- `docs/`: setup, architecture, environment variables and design decisions
- `scripts/`: helper scripts, such as the data report posted on pull requests
- `.github/`: the CI workflow, which tests the pipeline and publishes the dbt docs

## Planned work

Open tasks, questions and ideas are in [GitHub Issues](https://github.com/fireplacetv/volunteer-analytics/issues), grouped by [milestone](https://github.com/fireplacetv/volunteer-analytics/milestones). Issues labeled `needs-decision` are waiting on an answer rather than code.

## Data sources

- **Airtable**: Source of truth for volunteer, project, and event data

## Data output

Data is loaded into a local DuckDB database at `artifacts/openoakland.duckdb`.

## Questions or issues?

See `docs/SETUP.md` for troubleshooting.
