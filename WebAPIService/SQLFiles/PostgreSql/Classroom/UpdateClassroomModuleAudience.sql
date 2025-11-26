WITH cteModuleAudienceDetails AS (
    SELECT
        (jsonb_data->>'isCompleted')::BOOLEAN AS isCompleted,
        (jsonb_data->>'completionPercentage')::FLOAT AS completionPercentage,
        (jsonb_data->>'audienceMeta')::JSONB AS audienceMeta,
        (jsonb_data->>'participationLog')::JSONB AS participationLog,
        (jsonb_data->>'completedOn')::TIMESTAMP AS completedOn,
        (jsonb_data->>'startedOn')::TIMESTAMP AS startedOn,
        (jsonb_data->>'userId')::INT AS userId,
        (jsonb_data->>'moduleId')::INT AS moduleId
    FROM
        jsonb_array_elements(@updatejson::jsonb) AS jsonb_data
)

UPDATE Module_Audiences
SET
    Is_Complete = mad.isCompleted,
    Completion_Percentage = mad.completionPercentage,
    Audience_Metadata = mad.audienceMeta,
    Participation_Log = mad.participationLog,
    Completed_On = mad.completedOn,
    Started_on = mad.startedOn,
    Updated_On = CURRENT_TIMESTAMP
FROM
    cteModuleAudienceDetails mad
WHERE
    Module_Audiences.User_Id = mad.userId
    AND Module_Audiences.Module_ID = mad.moduleId;