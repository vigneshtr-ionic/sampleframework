--  DECLARE @moduleId INT = 12561;
--  DECLARE @userId INT = 296;

SELECT
    mam.Batch_Id AS batchId,
    mb.Batch_Status AS batchStatus,
    mb.Batch_Start_Date AS batchStartDate,
    mb.Batch_End_Date AS batchEndDate,
    mb.Module_Id AS moduleId,
    mb.Batch_MetaData AS batchMetaData,
    mb.Batch_Name AS batchName,
    mb.Created_By AS createdBy
FROM
    Module_Audience_Metadata mam
    INNER JOIN Module_Batches mb 
        ON mb.Module_Id = mam.Module_Id 
        AND mb.Batch_Id = mam.Batch_Id
WHERE
    mam.Module_Id = @moduleId
    AND mam.User_Id = @userId;