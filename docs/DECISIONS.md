# Design Decisions

Choices whose reasons aren't clear from the code. Keep each entry to a few lines: what was chosen, why, and what to watch out for. Leave out implementation details and planned work.

## PII is handled at ingestion, not in dbt

- **In dlt:** staging models are views over the raw tables, so masking in dbt would leave raw PII in the DuckDB file. A hash key in model SQL would also end up in `dbt/target/`, which CI publishes.
- **Allowlist, not blocklist:** a new sensitive field in Airtable stays out until someone classifies it.
- **Keyed hash, not plain SHA-256:** emails are guessable, so anyone with a list of addresses could hash them and match.
- **Still personal data:** a hash plus state, employment status and join date can point to one person. Keep the DuckDB file private and public reporting aggregate-only.

## Monthly meetings share `event_id = 0`

Meetings recur with the same organizers and agenda, so one pseudo-event avoids near-identical event rows. The date therefore has to come from the attendance row, and the check-in form must always capture it.

## Arrays are expanded in marts, not staging

Staging stays 1:1 with Airtable, so the full arrays remain available. The cost is more complex mart SQL.

## Project links are resolved to `email_hash` in dbt

Airtable links hold record IDs, not emails. Looking up the hash in `bridge_project_volunteer` avoids an extra Volunteers fetch on every dlt run.

- `email_hash` isn't unique across volunteer records, so join to `dim_volunteer` on `volunteer_id`. Records that share an email on one project collapse to the earliest created.
- `bridge_project_volunteer` and `fct_volunteer_activity` expose the hash. Keep it out of public reporting.

## Project activity is dated the day the model is built

Project involvement is ongoing and has no activity dates of its own. In `fct_volunteer_activity`:

- Project rows move to the current date on every run, so the table holds no project history. Completed projects count too.
- Several events or projects on one day count once. Use `fct_attendance` and `fct_project_volunteer` for counts.
- Check-ins that match no volunteer are kept with a null `volunteer_id`, which is why the table carries `email_hash`.

## Unmatched check-ins warn instead of failing

They come from Airtable data entry, not our code. `relationships` tests skip nulls, so `warn_orphaned_attendance` reports them separately.

## dbt does full refreshes, with `run` and `test` as separate steps

The data is small, so full refreshes are fast and always correct. Running `dbt run` then `dbt test`, rather than `dbt build`, lets every model finish even if a test fails, which separates data problems from build errors.
