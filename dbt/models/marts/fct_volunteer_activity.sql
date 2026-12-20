with volunteers as (
    select id as volunteer_id, email_hash, joined_date, created_time
    from {{ ref('stg_volunteers') }}
),

-- email_hash is not guaranteed unique, so match check-ins to the earliest record
volunteers_by_email as (
    select volunteer_id, email_hash
    from volunteers
    where email_hash is not null
    qualify row_number() over (
        partition by email_hash
        order by created_time, volunteer_id
    ) = 1
),

signups as (
    select
        volunteer_id,
        email_hash,
        joined_date as date,
        'signup' as activity_type
    from volunteers
    where joined_date is not null
),

-- Check-ins that match no volunteer record keep their email_hash
events as (
    select
        v.volunteer_id,
        a.email_hash,
        a.date,
        'event' as activity_type
    from {{ ref('stg_event_attendance') }} a
    left join volunteers_by_email v on a.email_hash = v.email_hash
    where a.email_hash is not null
),

-- Project work is ongoing, so it is dated the day the model is built
projects as (
    select
        pv.volunteer_id,
        v.email_hash,
        current_date as date,
        'project' as activity_type
    from {{ ref('stg_project_volunteers') }} pv
    left join volunteers v on pv.volunteer_id = v.volunteer_id
    where pv.volunteer_id is not null
)

-- "union" (not "union all") keeps one row per volunteer, date and activity type
select * from signups
union
select * from events
union
select * from projects
