SELECT
    JSON_QUERY(Batch_MetaData, '$.location')
FROM
    Module_Batches
WHERE
    Batch_Id = @batchId
    AND Module_Id = @moduleId