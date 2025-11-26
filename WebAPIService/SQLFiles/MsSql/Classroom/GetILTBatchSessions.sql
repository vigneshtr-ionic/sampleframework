SELECT
    Module_SessionRecord_Id AS moduleSessionRecordId,
    Session_Name AS sessionName
FROM
    Batch_Sessions
WHERE
    Module_Id = @moduleId
    AND Batch_Id = @batchId