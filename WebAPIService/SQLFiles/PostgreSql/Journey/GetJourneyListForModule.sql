WITH tblVariables AS (
	SELECT 1 AS moduleLearningType
)
SELECT
    lj.Journey_Id AS journeyId,
    Journey_Name AS journeyName,
    Display_Name AS createdByUserName
FROM
    Learner_Journeys lj
    JOIN Journey_Mandatory_Learning jml ON lj.journey_Id = jml.journey_Id
    JOIN users u ON u.user_Id = lj.created_by
WHERE
    Learning_Item_Id = @moduleId
    AND Learning_Item_Type = (SELECT moduleLearningType FROM tblVariables)