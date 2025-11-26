DROP TABLE IF EXISTS #tblmoduleId
CREATE TABLE #tblmoduleId
(
    moduleId INT
)
INSERT INTO
    #tblmoduleId
SELECT
    Value
FROM
    OPENJSON(@module)
SELECT
    DISTINCT MB.Batch_Id AS batchId,
    MB.Batch_Status AS batchStatus,
    MB.Batch_Start_Date AS batchStartDate,
    MB.Batch_End_Date AS batchEndDate,
    MB.Module_Id AS moduleId,
    MB.Batch_MetaData AS batchMetaData,
    MB.Batch_Name AS batchName,
    MB.Created_By AS createdBy
FROM
    Module_Batches MB
    JOIN #tblmoduleId on #tblmoduleId.moduleId = MB.Module_Id
    LEFT JOIN Module_Batch_Instructors MBI ON MB.Module_Id = MBI.Module_Id
    AND MB.Batch_Id = MBI.Batch_Id
WHERE
    Instructor_User_Id = @trainerId
    OR Created_By = @trainerId + IIF(
        @fetchCount > 0,
        'order by MB.Batch_Id OFFSET @skipCount ROWS FETCH NEXT @fetchCount ROWS ONLY',
        ''
    )