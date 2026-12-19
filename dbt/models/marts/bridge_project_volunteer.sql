with links as (
    select
        cast(project_id as integer) as project_id,
        id as project_record_id,
        unnest(from_json(volunteer_record_ids, '["VARCHAR"]')) as volunteer_id
    from {{ ref('stg_projects') }}
),

volunteers as (
    select id as volunteer_id, email_hash, created_time
    from {{ ref('stg_volunteers') }}
)

select
    l.project_id,
    l.project_record_id,
    v.email_hash,
    l.volunteer_id
from links l
left join volunteers v on l.volunteer_id = v.volunteer_id
-- One row per person: volunteer records sharing an email collapse to the earliest.
-- Volunteers without an email fall back to their record ID so they are never merged.
qualify row_number() over (
    partition by l.project_record_id, coalesce(v.email_hash, l.volunteer_id)
    order by v.created_time, l.volunteer_id
) = 1
