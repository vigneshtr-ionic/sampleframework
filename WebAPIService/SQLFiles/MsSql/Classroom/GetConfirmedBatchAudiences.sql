SELECT DISTINCT
    User_Id
FROM Module_Audience_Metadata mam
WHERE mam.Module_Id = @moduleId
    AND (@batchId = 0 OR mam.Batch_Id = @batchId)
    AND mam.Batch_Id IS NOT NULL;