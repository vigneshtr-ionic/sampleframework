DECLARE @ojtLearningType INT = 5;
SELECT
    O.OJT_Id AS ojtId,
    O.OJT_Name AS ojtName,
    E.Evaluation_Id AS evaluationId
FROM
    Journey_Mandatory_Learning JML
    INNER JOIN OJT O ON O.OJT_Id = JML.Learning_Item_Id
    AND JML.Learning_Item_Type = @ojtLearningType
    INNER JOIN Evaluations E ON E.Evaluation_Entity_Id = O.OJT_Id
    AND E.Evaluation_Type = 5
WHERE
    JML.Journey_Id = @journeyId