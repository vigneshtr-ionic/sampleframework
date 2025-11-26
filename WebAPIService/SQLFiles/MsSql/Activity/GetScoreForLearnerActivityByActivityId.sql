SELECT 
    COUNT(sessionId) AS totalPlay,
    ISNULL(MAX(points), 0) AS highScore,
    ISNULL(AVG(time), 0) AS averagePlayDuration
FROM 
    Learner_Activity_Completion
CROSS APPLY 
    OPENJSON(Completion_Metadata, '$')
    WITH (
        sessionId INT '$.session_id',
        points INT '$.points',
        dateCreated DATETIME '$.date_created',
        totalAnswered INT '$.total_answered',
        totalCorrect INT '$.total_correct',
        totalIncorrect INT '$.total_incorrect',
        time FLOAT '$.time'
    )
WHERE 
    Activity_Id = @activityId 
    AND Completion_Metadata != '' 
    AND totalAnswered >= @questionCount;
