SELECT 
    COALESCE(Total_Score, 0) AS totalScore, 
    COALESCE(Avg_Score, 0) AS avgScore
FROM
    Assignment_Scores_View
WHERE
    Activity_Id = @assignmentId
    AND User_Id = @userId