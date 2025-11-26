SELECT 
    COUNT(metadata.sessionId) AS totalPlay,
    COALESCE(MAX(metadata.points), 0) AS highScore,
    COALESCE(AVG(metadata.time), 0) AS averagePlayDuration
FROM 
    Learner_Activity_Completion,
    LATERAL jsonb_to_recordset(Completion_Metadata) AS metadata(
        sessionId INT, 
        points INT, 
        dateCreated TIMESTAMP, 
        totalAnswered INT, 
        totalCorrect INT, 
        totalIncorrect INT, 
        time FLOAT
    )
WHERE 
    Activity_Id = @activityId 
    AND Completion_Metadata::text != '' 
    AND metadata.totalAnswered >= @questionCount;