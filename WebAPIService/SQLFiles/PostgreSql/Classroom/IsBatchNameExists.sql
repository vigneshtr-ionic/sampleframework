SELECT
    Batch_Id
FROM
    Module_Batches
WHERE
    TRIM(Batch_Name) = @batchName
    AND Module_Id = @moduleId
    AND Batch_Id <> @batchId