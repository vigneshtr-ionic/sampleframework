SELECT
    Batch_MetaData->> 'location' AS location
FROM
    Module_Batches
WHERE
    Batch_Id = @batchId
    AND Module_Id = @moduleId