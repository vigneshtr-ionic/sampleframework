SELECT
    (Batch_MetaData->> 'isStrictAdherenceForLearners')::boolean AS isStrictAdherenceForLearners
FROM
    Module_Batches
WHERE
    Batch_Id = @batchId
    AND Module_Id = @moduleId