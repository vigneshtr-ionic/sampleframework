CREATE TABLE #batchNames
(
    batchName NVARCHAR(500)
)
INSERT INTO
    #batchNames
SELECT
    value
FROM
    string_split(@batchNames, ',')
SELECT
    DISTINCT Batch_Name
FROM
    Module_Batches
    JOIN #batchNames on TRIM(Batch_Name) = #batchNames.batchName
WHERE
    Module_Id = @moduleID