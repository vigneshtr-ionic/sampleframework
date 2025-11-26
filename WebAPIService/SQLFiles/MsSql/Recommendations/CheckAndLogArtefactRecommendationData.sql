SELECT 
    JSON_VALUE(Meta_Data, '$.viewSource') AS viewSource,
    JSON_VALUE(Meta_Data, '$.category') AS category,
    Cumulative_Time_Spent AS timespent
FROM 
    Artifact_Audiences
WHERE 
    Artifact_Id = @artefactId 
    AND user_id = @userId;