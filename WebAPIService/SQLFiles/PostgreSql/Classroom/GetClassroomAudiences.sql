SELECT
    ma.Module_ID AS moduleId,
    ma.User_Id AS userId,
    ma.Is_Complete AS isCompleted,
    ma.Participation_Log AS participationLog,
    ma.Completion_Percentage AS completionPercentage,
    ma.Started_On AS startedOn,
    ma.Completed_On AS completedOn,
    ma.Audience_metadata AS audienceMeta,
    m.Module_Metadata AS moduleMeta,
    m.Skill_ID AS skillId
FROM
    Module_Audiences ma 
     CROSS JOIN LATERAL (
        SELECT 
            (Audience_Metadata->> 'batchId')::INT AS batchId   
        UNION ALL  
        SELECT 
            (value->>'batchId')::INT
        FROM 
            jsonb_array_elements(Audience_Metadata->'additionalBatches') AS additionalBatches(value)
    ) AS audMeta  
    JOIN Modules m ON ma.Module_Id = m.Module_Id
WHERE
    ma.Module_Id = @moduleId
    AND audMeta.batchId = @batchId
    AND Audience_Metadata IS JSON