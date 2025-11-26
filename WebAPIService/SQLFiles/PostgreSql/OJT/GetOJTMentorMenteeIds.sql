SELECT DISTINCT 
    CASE WHEN EA.Evaluatee_User_Id IS NOT NULL THEN EA.Evaluatee_User_Id 
         ELSE EA.Evaluator_User_Id END AS excludeIds
FROM 
    Evaluation_Audiences EA
    JOIN Evaluations E ON E.Evaluation_Id = EA.Evaluation_Id
    JOIN OJT O ON O.OJT_Id = E.Evaluation_Entity_Id
WHERE 
    E.Evaluation_Type = 5
    AND O.OJT_Id = @ojtId;