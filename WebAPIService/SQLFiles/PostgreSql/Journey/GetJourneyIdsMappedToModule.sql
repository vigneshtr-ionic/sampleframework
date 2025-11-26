WITH cteVariables AS (
    SELECT 1 AS moduleLearningType
)
SELECT
    DISTINCT Journey_Id
FROM
    Journey_Mandatory_Learning
JOIN
    cteVariables ON 1=1
WHERE
    Learning_Item_Id = @moduleId
    AND Learning_Item_Type = cteVariables.moduleLearningType