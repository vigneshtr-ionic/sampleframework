SELECT
    Batch_id AS batchId,
    Module_Id AS moduleId,
    Module_SessionRecord_Id AS moduleSessionRecordId,
    Session_Start_Date AS sessionStartDate,
    Session_End_Date AS sessionEndDate,
    Session_Name AS sessionName,
    Session_metadata AS iltBatchSessionMeta,
    Module_SessionRecord_Id AS sessionId
FROM
    Batch_Sessions
WHERE
    Module_Id = @moduleId
    AND Batch_id = @batchId