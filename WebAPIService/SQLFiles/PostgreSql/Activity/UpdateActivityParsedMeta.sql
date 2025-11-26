UPDATE Activities
SET Activity_Meta_Information = jsonb_set(
    COALESCE(NULLIF(Activity_Meta_Information, '{}'::jsonb), '{}'::jsonb),
    '{activityParsingStatus}',
    to_jsonb(@activityParsingStatus)::jsonb
)
WHERE Activity_ID = ANY(@activityIds);