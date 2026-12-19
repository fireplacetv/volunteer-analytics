with source as (
    select * from {{ source('airtable', 'projects') }}
)

select
    id,
    created_time,
    last_modified,
    json_extract_string(json_blob, '$.project_id') as project_id,
    json_extract_string(json_blob, '$.project_number') as project_number,
    json_extract_string(json_blob, '$.name') as project_name,
    json_extract(json_blob, '$.Volunteers') as volunteer_record_ids,
    json_extract_string(json_blob, '$.status') as status,
    json_extract_string(json_blob, '$.stakeholder') as stakeholder,
    json_extract_string(json_blob, '$.description') as description,
    try_cast(json_extract_string(json_blob, '$.start_date') as date) as start_date,
    try_cast(json_extract_string(json_blob, '$.end_date') as date) as end_date,
    json_extract_string(json_blob, '$.Technology') as technology,
    json_extract_string(json_blob, '$."Slack Channel"') as slack_channel,
    json_extract_string(json_blob, '$."Do We Want to Work On This?"') as work_interest,
    json_extract_string(json_blob, '$."Resource Type"') as resource_type
from source
