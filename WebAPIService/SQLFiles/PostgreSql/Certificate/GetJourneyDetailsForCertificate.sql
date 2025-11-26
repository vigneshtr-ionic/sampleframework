WITH cteVariables AS (
    SELECT 100 AS journeyEntityType
)
SELECT
    Journey_Id AS entityId,
    Journey_Name AS entityName,
    Journey_MetaData AS metaData,
    cteVariables.journeyEntityType AS entityType
FROM
    Learner_Journeys
JOIN 
    cteVariables ON 1=1
WHERE
    Journey_Id = @entityId