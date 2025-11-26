SELECT 
    Modules.Module_Id AS moduleId,
    Audience_Metadata AS audienceMeta,
    Participation_Log AS participationLog,
    Modules.Module_Name AS moduleName,
    Is_Complete AS isCompleted,
    Module_Type AS moduleType,
    Completed_On AS completedOn,
    Batch_Id AS batchId,
    Batch_Status AS batchStatus,
    Batch_Name AS batchName,
    CASE 
        WHEN (Module_Metadata::jsonb ->> 'surveyId' IS NOT NULL) 
        THEN Module_Metadata::jsonb ->> 'surveyId'
        ELSE '' 
    END AS surveyId
FROM 
    Module_Audiences
JOIN 
    Modules ON Module_Audiences.Module_ID = Modules.Module_ID
LEFT JOIN 
    Module_Batches ON Modules.Module_ID = Module_Batches.Module_Id
WHERE 
    Module_Audiences.User_Id =  @userId
    AND Module_Type IN (2, 4) 
	AND (Module_Metadata::jsonb ->> 'surveyId' IS NOT NULL)
	AND ( Audience_Metadata::Jsonb ->> 'webhookResponse' = '')
    AND (
        (Module_Type = 2 AND Module_Audiences is not null and Module_Audiences.Is_Complete = true) 
        OR (Module_Type = 4 AND Batch_Status = 3)
    );