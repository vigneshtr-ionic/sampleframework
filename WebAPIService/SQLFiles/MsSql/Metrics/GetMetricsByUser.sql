DECLARE @orderBy NVARCHAR(MAX) = CASE 
                                    WHEN @isColumnEncryptionEnabled = 1 THEN '' 
                                    ELSE 'ORDER BY First_Name' 
                                 END;

DECLARE @sqlQuery NVARCHAR(MAX) = N'
SELECT 
    Users.User_Id AS userId,
    First_Name AS firstName,
    Last_Name AS lastName,
    User_Name AS userName,
    MAX(RIGHT(''0000000000'' + CAST(points AS VARCHAR(20)), 10) + ''~'' + CONVERT(VARCHAR, dateCreated, 21)) AS highScoreAndDate,
    SUM(totalAnswered) AS totalAnswered,
    SUM(totalCorrect) AS totalCorrect,
    SUM(totalIncorrect) AS totalIncorrect,
    AVG(time) AS averageTime,
    COUNT(sessionId) AS totalSessions,
    CAST(MAX(pass) AS BIT) AS pass
FROM 
    Users
INNER JOIN
    (
    SELECT 
        User_Id,
        points,
        totalAnswered,
        totalCorrect,
        totalIncorrect,
        dateCreated,
        time,
        sessionId,
        CASE 
            WHEN (CAST(totalCorrect AS DECIMAL) / @questionCount * 100) >= @percentageRequired THEN 1 
            ELSE 0 
        END AS pass
    FROM 
        Learner_Activity_Completion 
    CROSS APPLY 
        OPENJSON(Completion_Metadata, ''$'') 
        WITH 
        (
            sessionId INT ''$.session_id'', 
            points INT ''$.points'', 
            dateCreated DATETIME ''$.date_created'', 
            totalAnswered INT ''$.total_answered'', 
            totalCorrect INT ''$.total_correct'', 
            totalIncorrect INT ''$.total_incorrect'', 
            time INT ''$.time''
        )
    WHERE 
        Activity_Id = @activityId 
        AND Completion_Metadata != '''' 
        AND totalAnswered >= @questionCount
    ) learnerActivityCompletion 
ON 
    Users.User_Id = learnerActivityCompletion.User_Id
GROUP BY 
    Users.User_Id, 
    First_Name, 
    Last_Name, 
    User_Name
' + @orderBy;

EXEC sp_executesql @sqlQuery, N'@questionCount INT, @percentageRequired DECIMAL, @activityId INT', @questionCount, @percentageRequired, @activityId;
