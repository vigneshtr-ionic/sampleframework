SELECT 
    ISNULL(Total_Score,0) as totalScore,
    ISNULL(Avg_Score,0) as avgScore
FROM
    [Assignment_Scores_View]
WHERE
    Activity_Id = @assignmentId
    AND User_Id = @userId