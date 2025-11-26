-- DECLARE @moduleId INT = 39329
-- DECLARE @batchId INT = 24054

SELECT
    User_Id
FROM
    Module_Audience_Metadata
WHERE
    Module_Id = @moduleId
    AND (@batchId = 0 OR Batch_Id = @batchId);