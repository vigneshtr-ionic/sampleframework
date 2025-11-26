DECLARE @moduleLearningType INT = 1;
SELECT
    COUNT(JML.Journey_Id)
FROM
    Journey_Mandatory_Learning JML
    INNER JOIN Journey_User_Summary JUS ON JUS.Journey_Id = JML.Journey_Id
WHERE
    Learning_Item_Id = @moduleId
    AND Learning_Item_Type = @moduleLearningType
    AND JUS.Is_Complete = 1
GROUP BY
    JUS.User_Id