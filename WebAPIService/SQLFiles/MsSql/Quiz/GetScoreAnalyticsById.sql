SELECT 
    SUM(CASE WHEN UserScorePercentage <= 0 THEN 1 ELSE 0 END) AS range1,
    SUM(CASE WHEN UserScorePercentage <= 25 AND UserScorePercentage > 0 THEN 1 ELSE 0 END) AS range2,
    SUM(CASE WHEN UserScorePercentage <= 50 AND UserScorePercentage > 25 THEN 1 ELSE 0 END) AS range3,
    SUM(CASE WHEN UserScorePercentage <= 75 AND UserScorePercentage > 50 THEN 1 ELSE 0 END) AS range4,
    SUM(CASE WHEN UserScorePercentage <= 99 AND UserScorePercentage > 75 THEN 1 ELSE 0 END) AS range5,
    SUM(CASE WHEN UserScorePercentage = 100 THEN 1 ELSE 0 END) AS range6,
    COUNT(DISTINCT UserId) AS totalCount
FROM 
    QuizScore_View
WHERE 
    ActivityId IN (SELECT value FROM string_split(@quizIdsString, ','));