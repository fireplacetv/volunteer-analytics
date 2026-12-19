# AGENTS.md (dlt)

Guidance for working in `dlt/airtable_pipeline/`. The root `AGENTS.md` also applies.

## Layout

- `run.py`: entry point. Picks the destination from `DESTINATION_TYPE`, then runs an incremental load.
- `source.py`: Airtable fetching and yielding rows. It doesn't know about the destination.
- `pii.py`: field filtering, pseudonymization, and the fake-name word lists.
- `cursors.py`: reads each table's latest `last_modified` from the destination.
- `airtable_tables.json`: per-table Airtable IDs and field classifications. This is the source of truth for what gets loaded.
- `wordlists/`: `adjectives.txt`, `animals.txt`, and `verbs.txt`, used to build fake names.
- `list_tables.py`: helper for listing Airtable tables.
- `test_pii.py`, `test_pipeline.py`: unit tests.

## Commands

**Run every dlt command through Docker.** Don't run Python on the host: dlt may not be installed, and `.env` won't be loaded. Prefix commands with `docker compose run --rm dev`, from the repo root:

```bash
docker compose run --rm dev python dlt/airtable_pipeline/run.py                                      # load from Airtable
docker compose run --rm dev python -m unittest discover -s dlt/airtable_pipeline -p 'test_*.py' -v   # unit tests
```

Both need the variables in `.env` (see `docs/ENVIRONMENT.md`), including `PII_HASH_KEY`. CI runs the unit tests on every change under `dbt/` or `.github/workflows/dbt.yml`.

## Field classification

Every Airtable field in a table must be in one of three lists in `airtable_tables.json`:

- `allow`: passed through unchanged. Only add a field here if it isn't personal data.
- `pseudonymize`: replaced in memory before the record is written. `"hash"` produces `<field>_hash`. `first_name`, `last_name`, and `full_name` produce a fake name.
- `unused`: known fields that are deliberately dropped. Each entry needs a one-line reason, such as `"PII: identifies the person"`.

Anything not listed is dropped, and its name (never its value) is logged as `Dropped unclassified fields from <table>`. When you add a new Airtable field, classify it in this file before you load it. Don't use `allow` for anything that could identify someone.

Some `unused` entries are secrets, such as `Profile Update Link`. Keep them out of every output.

## PII rules

- **Pseudonymize in memory.** `source.py` filters each record before yielding it, so raw values must not reach DuckDB, dlt's state, or logs. Don't add a code path that writes the raw record anywhere.
- **Keep `PII_HASH_KEY` secret and stable.** The pipeline refuses to run without it. Hashes are HMAC-SHA256 keyed with it, so the same email matches across tables. Changing the key changes every hash and fake name, and requires a full reload.
- **Fake names are for display only.** Two people can share a fake name. Join on `email_hash` or record IDs.
- **Editing `wordlists/` also changes fake names** on the next full reload. Treat it like a key change.
- **Log field names, never values.**

## Incremental loading

- The cursor is the latest `last_modified` already in the destination (`cursors.py`). It is not read from `.dlt/` state.
- Deleting `dlt/airtable_pipeline/.dlt/` doesn't reset a load. Emptying the raw table (`DELETE FROM`, not `DROP TABLE`) does, and that forces a full reload of that table.
- `cursors.py` treats only a missing dataset or table as "nothing loaded yet". Other errors must fail the run, not trigger a silent full reload. Don't weaken that.
- Merges use `primary_key="id"`, so reloads update rows in place.

## Destinations

- `DESTINATION_TYPE` (default `duckdb`) selects the destination. Non-DuckDB destinations take their credentials from dlt's own variables, such as `DESTINATION__POSTGRES__CREDENTIALS`.
- Don't hard-code a database path or destination in `source.py` or `run.py`. Keep destination details in `run.py`.
- The pipeline dataset is `raw_airtable`, and dbt's `sources.yml` reads it. Renaming the dataset breaks dbt.

## Working conventions

- Keep `source.py` free of destination code, so the same source works for any destination.
- Pin dependency versions in `requirements.txt`. The image builds from these exact versions.
- Don't commit `.dlt/` or any `*.duckdb` file. Both are gitignored.
