WITH cteVariables AS (
    SELECT 1 AS standardJourney
)
SELECT
    JU.Journey_Id AS journeyId,
    LJ.Journey_Name AS journeyName
FROM
    Journey_Users JU
    JOIN cteVariables ON 1=1
    JOIN Learner_journeys LJ ON JU.Journey_Id = LJ.Journey_Id
    JOIN Journey_Mandatory_Learning JML ON LJ.Journey_Id = JML.Journey_Id
    AND JML.Learning_Item_Id = @itemId
    AND JML.Learning_Item_Type = @learningItemType
    JOIN Journey_User_Summary JUS ON JML.Journey_Id = JUS.Journey_Id
WHERE
    JU.User_id = @userId
    AND JUS.Is_Complete = false
    AND JUS.User_Id = @userId
    AND LJ.Journey_Type = cteVariables.standardJourney