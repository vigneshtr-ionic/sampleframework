WITH update_data AS (
    SELECT
        jsonb_array_elements(@updateModuleAudience::jsonb) AS data
)
UPDATE
    module_audiences ma
SET
    Audience_Metadata = COALESCE((ud.data->>'Audience_Metadata')::jsonb, ma.Audience_Metadata),
    Updated_On = to_timestamp(COALESCE(ud.data->>'Updated_On', to_char(ma.Updated_On, 'YYYY-MM-DD"T"HH24:MI:SS"Z"')), 'YYYY-MM-DD"T"HH24:MI:SS"Z"'),
    Started_On = to_timestamp(COALESCE(ud.data->>'Started_On', to_char(ma.Started_On, 'YYYY-MM-DD"T"HH24:MI:SS"Z"')), 'YYYY-MM-DD"T"HH24:MI:SS"Z"'),
    Completed_On = to_timestamp(COALESCE(ud.data->>'Completed_On', to_char(ma.Completed_On, 'YYYY-MM-DD"T"HH24:MI:SS"Z"')), 'YYYY-MM-DD"T"HH24:MI:SS"Z"'),
    Is_Complete = (ud.data->>'Is_Complete')::boolean,
    Completion_Percentage = (ud.data->>'Completion_Percentage')::float,
    Cumulative_Time_Spent = (ud.data->>'Cumulative_Time_Spent')::int,
    Participation_Log = COALESCE((ud.data->>'Participation_Log')::jsonb, ma.Participation_Log)
FROM
    update_data ud
WHERE
    ma.module_id = (ud.data->>'Module_Id')::int
    AND ma.user_id = (ud.data->>'User_Id')::int;