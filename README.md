# Volunteer Analytics Platform

A data pipeline and analytics platform for Open Oakland to track volunteer engagement, project participation, and event attendance.

## What is this?

This project extracts volunteer data from Airtable, transforms it with dlt and dbt, and loads it into DuckDB for analysis and reporting.

## Getting started

See `docs/SETUP.md` for how to set up and run the pipeline, and `docs/ARCHITECTURE.md` for how the components fit together. The [dbt docs](https://fireplacetv.github.io/volunteer-analytics/) describe every model, column and test.

## Project structure

```
├── dlt/airtable_pipeline/          # dlt pipeline to extract data from Airtable
│   ├── source.py                   # Airtable resources and PII filtering (no destination code)
│   ├── cursors.py                  # incremental cursors read from the destination
│   ├── run.py                      # entry point: builds the pipeline for the configured destination
│   └── requirements.txt             # Python dependencies for dlt
├── dbt/                            # dbt transformations
│   ├── dbt_project.yml             # dbt project config
│   ├── profiles.yml                # dbt connection config
│   ├── requirements.txt            # Python dependencies for dbt
│   └── models/                     # dbt staging and mart models
├── docs/
│   ├── ARCHITECTURE.md             # How the components fit together
│   ├── DECISIONS.md                # Design decisions and their reasons
│   ├── ENVIRONMENT.md              # Environment variables
│   └── SETUP.md                    # Setup and troubleshooting guide
└── README.md                       # This file
```

## Planned work

Open tasks, questions and ideas are in [GitHub Issues](https://github.com/fireplacetv/volunteer-analytics/issues), grouped by [milestone](https://github.com/fireplacetv/volunteer-analytics/milestones). Issues labeled `needs-decision` are waiting on an answer rather than code.

## Data sources

- **Airtable**: Source of truth for volunteer, project, and event data

## Data output

Data is loaded into a local DuckDB database at `artifacts/openoakland.duckdb`.

## Questions or issues?

See `docs/SETUP.md` for troubleshooting.
