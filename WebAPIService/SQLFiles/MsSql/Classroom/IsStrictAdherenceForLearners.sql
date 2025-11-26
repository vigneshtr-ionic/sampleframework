SELECT
    JSON_VALUE(Batch_MetaData, '$.isStrictAdherenceForLearners')
FROM
    Module_Batches
WHERE
    Batch_Id = @batchId
    AND Module_Id = @moduleId