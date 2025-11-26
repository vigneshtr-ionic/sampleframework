SELECT 
    User_Id
FROM 
    Learner_Activity_Completion
CROSS APPLY 
    OPENJSON(Completion_Metadata, '$')
    WITH (
        totalAnswered INT '$.total_answered',
        totalCorrect INT '$.total_correct',
        totalIncorrect INT '$.total_incorrect'
    )
WHERE 
    Activity_Id = @activityId 
    AND Completion_Metadata != ''  
    AND (CAST(totalCorrect AS DECIMAL) / @questionCount * 100) >= @percentageRequired;
