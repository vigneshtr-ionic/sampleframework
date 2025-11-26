WITH batchNames AS (
    SELECT
        unnest(string_to_array(@batchNames, ',')) AS batchName
)
SELECT
    DISTINCT mb.Batch_Name
FROM
    Module_Batches mb
    JOIN batchNames bn ON TRIM(mb.Batch_Name) = TRIM(bn.batchName)
WHERE
    mb.Module_Id = @moduleID;