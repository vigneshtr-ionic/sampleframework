-- Create a temporary table to store user details
CREATE TABLE #tblUsers (
    userId INT,
    newResult NVARCHAR(10)
);

-- Insert user details into the temporary table from the JSON input
INSERT INTO #tblUsers (userId, newResult)
SELECT userId, newResult 
FROM OPENJSON(@userDetailsJson)
WITH (
    userId INT,
    newResult NVARCHAR(10)
);

-- Delete records from Leaderboard_Log for users who failed
DELETE fLog 
FROM Leaderboard_Log fLog
JOIN #tblUsers ON fLog.User_Id = #tblUsers.userId AND #tblUsers.newResult = 'Fail'
WHERE 
    fLog.Event_Identifier = 'onQuizActivityPassCompleted' 
    AND fLog.Event_Entity_Id = @eventEntityId 
    AND fLog.User_Id = #tblUsers.userId;

-- Delete records from Leaderboard_Log for users who passed
DELETE fLog 
FROM Leaderboard_Log fLog
JOIN #tblUsers ON fLog.User_Id = #tblUsers.userId AND #tblUsers.newResult = 'Pass'
WHERE 
    fLog.Event_Identifier = 'onQuizActivityFailCompleted' 
    AND fLog.Event_Entity_Id = @eventEntityId 
    AND fLog.User_Id = #tblUsers.userId;
