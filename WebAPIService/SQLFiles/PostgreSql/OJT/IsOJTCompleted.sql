WITH cteVariables AS (
    SELECT 7 AS completed
)
SELECT
    CASE
        WHEN COALESCE(EA.Evaluation_Status, 0) = cteVariables.completed THEN TRUE
        ELSE FALSE
    END AS isOJTCompleted
FROM
    OJT_Audience_Summary OAS
    JOIN cteVariables ON 1=1
    JOIN Evaluation_Audiences EA ON EA.Evaluation_Id = OAS.Evaluation_Id
    AND Evaluatee_User_Id = Audience_User_Id
WHERE
    OJT_Id = @ojtId
    AND Audience_User_Id = @userId
    AND EA.Evaluation_Run_Id IS NOT NULL