SELECT DISTINCT exclude[excludeIds]
FROM
(
    SELECT
        EA.Evaluatee_User_Id AS excludeMenteeId,
        EA.Evaluator_User_Id AS excludeMentorId
    FROM
        Evaluation_Audiences EA
        JOIN Evaluations E ON E.Evaluation_Id = EA.Evaluation_Id
        JOIN OJT O ON O.OJT_Id = E.Evaluation_Entity_Id
    WHERE
        E.Evaluation_Type = 5
        AND O.OJT_Id = @ojtId
) s
UNPIVOT (exclude FOR col IN (excludeMenteeId, excludeMentorId)) AS t2