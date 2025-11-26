WITH constants AS (
    SELECT 
        1 AS LEARNING_ITEM_TYPE__MODULE,
        2 AS LEARNING_ITEM_TYPE__ARTIFACT
),
parsed_learning_items AS (
    SELECT 
        items.*
    FROM 
        jsonb_to_recordset(@learningItems::jsonb) AS items(
            Id TEXT,
            LearningItemType TEXT
        )
)
SELECT 
    pli.Id,
    pli.LearningItemType
FROM 
    parsed_learning_items pli
    INNER JOIN Module_Audiences ma 
        ON ma.Module_ID::TEXT = pli.Id 
        AND ma.User_Id = @userId

UNION

SELECT 
    pli.Id,
    pli.LearningItemType
FROM 
    parsed_learning_items pli
    INNER JOIN Artifact_Audiences aa 
        ON aa.Artifact_Id::TEXT = pli.Id 
        AND aa.User_Id = @userId;