WITH inputBatch AS (
    SELECT 
        (jsonb_array_elements(@batchIds::jsonb))::INT AS value
)
SELECT
    BS.Batch_Id AS batchId,
    BS.Module_Id AS moduleId,
    BS.Module_SessionRecord_Id AS moduleSessionRecordId,
    BS.Session_Start_Date AS sessionStartDate,
    BS.Session_End_Date AS sessionEndDate,
    BS.Session_Name AS sessionName,
    BS.Session_metadata AS iltBatchSessionMeta
FROM
    Batch_Sessions BS
JOIN
    inputBatch ON BS.Batch_Id = inputBatch.value
WHERE
    BS.Module_Id = @moduleId;