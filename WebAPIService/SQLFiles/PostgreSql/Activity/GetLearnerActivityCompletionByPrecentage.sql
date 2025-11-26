SELECT 
    User_Id
FROM 
    Learner_Activity_Completion
WHERE 
    Activity_Id = @activityId 
    AND Completion_Metadata IS NOT NULL  
    AND (
        (Completion_Metadata ->> 'total_correct')::DECIMAL / @questionCount * 100
    ) >= @percentageRequired;