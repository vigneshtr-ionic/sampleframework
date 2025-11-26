DECLARE @completed INT = 7;
SELECT
    CASE
        WHEN ISNULL(EA.Evaluation_Status, 0) = @completed THEN Cast(1 AS bit)
        ELSE Cast(0 AS bit)
    END
FROM
    OJT_Audience_Summary OAS
    INNER JOIN Evaluation_Audiences EA ON EA.Evaluation_Id = OAS.Evaluation_Id
    AND Evaluatee_User_Id = Audience_User_Id
WHERE
    OJT_Id = @ojtId
    AND Audience_User_Id = @userId
    AND EA.Evaluation_Run_Id IS NOT NULL