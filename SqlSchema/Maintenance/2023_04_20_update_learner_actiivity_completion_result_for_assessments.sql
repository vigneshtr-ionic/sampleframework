UPDATE lac
    SET lac.Activity_Score = agv.UserScorePercentage, lac.Activity_Result = agv.Result
FROM Assignment_Grades_view agv
JOIN Learner_Activity_Completion lac ON lac.Activity_Id = agv.ActivityId AND lac.User_Id = agv.UserId
GO
