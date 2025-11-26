DECLARE @journeyEntityType INT = 100;
SELECT
    Journey_Id AS entityId,
    Journey_Name AS entityName,
    Journey_MetaData AS metaData,
    @journeyEntityType AS entityType
FROM
    Learner_Journeys
WHERE
    Journey_Id = @entityId