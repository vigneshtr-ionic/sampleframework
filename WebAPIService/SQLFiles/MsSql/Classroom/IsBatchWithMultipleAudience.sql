SELECT 
    CASE 
        WHEN COUNT(DISTINCT User_Id) > 1 THEN CAST(1 AS BIT)
        ELSE CAST(0 AS BIT)
    END
FROM Module_Audience_Metadata mam
WHERE mam.Module_Id = @moduleId
    AND mam.Batch_Id = @batchId
    AND mam.Batch_Id IS NOT NULL;