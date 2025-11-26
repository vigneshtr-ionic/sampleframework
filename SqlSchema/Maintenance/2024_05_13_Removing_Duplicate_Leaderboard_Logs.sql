;WITH cteDuplicateLeaderboardLogs AS (
SELECT 
    user_Id, 
    event_identifier, 
    Event_Entity_Id, 
    points_earned, 
    skill_Id,
    ROW_NUMBER() OVER (PARTITION BY user_Id, event_identifier, Event_Entity_Id, points_earned, skill_Id ORDER BY user_Id, Event_Entity_Id) AS row_num
FROM leaderboard_log
WHERE Event_identifier <> 'onuserlogin'
) DELETE FROM cteDuplicateLeaderboardLogs WHERE row_num > 1

GO

;WITH cteDuplicateLeaderboardMonthlySummary AS (
SELECT 
    user_Id, 
	Year,
	Month,
    points_earned, 
    Skill_Aggregates,
    ROW_NUMBER() OVER (PARTITION BY user_Id, Year, Month, points_earned, Skill_Aggregates ORDER BY user_Id) AS row_num
FROM Leaderboard_Monthly_Summary
) DELETE FROM cteDuplicateLeaderboardMonthlySummary WHERE row_num > 1

GO


-- sync Leaderboard_monthly_summary table based on Leaderboard_log table
-- since admin leaderboard reports uses these tables for some calculations (avoid data discrepancy) 

DROP TABLE IF EXISTS #tblLeaderboardMonthlySummary

CREATE TABLE #tblLeaderboardMonthlySummary
(
	userId INT,
	year INT,
	month INT,
	points DECIMAL(18,2)
);

INSERT INTO #tblLeaderboardMonthlySummary
SELECT 
    user_Id AS userId,
    YEAR(event_date) AS year,
    MONTH(event_date) AS month, 
    SUM(points_earned) AS points
FROM Leaderboard_Log
GROUP BY user_Id, YEAR(event_date), MONTH(event_date);

UPDATE lm
    SET lm.points_earned = t.points
FROM Leaderboard_Monthly_Summary lm
INNER JOIN #tblLeaderboardMonthlySummary t ON lm.User_Id = t.userId AND lm.Month = t.month AND lm.Year = t.year
WHERE lm.Points_Earned <> t.points;

GO