select
    id,
    created_time,
    -- Airtable no longer has a join_id field; the record ID is the key
    id as join_id,
    -- Despite its name, "Volunteer Email" is a linked-record field holding record IDs
    json_extract_string(json_blob, '$."Volunteer Email"[0]') as volunteer_id,
    json_extract_string(json_blob, '$.Project[0]') as project_record_id,
    json_extract_string(json_blob, '$.role') as role,
    try_cast(json_extract_string(json_blob, '$.commitment_date') as date) as commitment_date,
    try_cast(json_extract_string(json_blob, '$.end_date') as date) as end_date,
    json_extract_string(json_blob, '$.status') as status,
    try_cast(json_extract_string(json_blob, '$.outreach_1_date') as date) as outreach_1_date,
    try_cast(json_extract_string(json_blob, '$.outreach_2_date') as date) as outreach_2_date,
    try_cast(json_extract_string(json_blob, '$.outreach_3_date') as date) as outreach_3_date,
    json_extract_string(json_blob, '$.outreach_1_status') as outreach_1_status,
    json_extract_string(json_blob, '$.outreach_2_status') as outreach_2_status,
    json_extract_string(json_blob, '$.outreach_3_status') as outreach_3_status,
    json_extract_string(json_blob, '$.declined') as declined,
    created_time as airtable_created_at,
    created_time as airtable_modified_at
from {{ source('airtable', 'project_volunteers') }}
