WITH cteVariables AS (
    SELECT 1 AS moduleLearningType
)
SELECT
    COUNT(JML.Journey_Id)
FROM
    Journey_Mandatory_Learning JML
    JOIN Journey_User_Summary JUS ON JUS.Journey_Id = JML.Journey_Id
	JOIN cteVariables ON 1=1
WHERE
    Learning_Item_Id = @moduleId
    AND Learning_Item_Type = cteVariables.moduleLearningType
    AND JUS.Is_Complete = true
GROUP BY
    JUS.User_Id