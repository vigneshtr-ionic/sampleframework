-- Create a temporary table to store user details
CREATE TEMP TABLE tmpUsers (
    userId INT,
    newResult VARCHAR(10)
);

-- Sample JSON input
WITH json_data AS (
    SELECT jsonb_array_elements(:userDetailsJson::jsonb) AS data
)
INSERT INTO tmpUsers (userId, newResult)
SELECT 
    (data->>'userId')::INT AS userId,
    data->>'newResult' AS newResult
FROM 
    json_data;

-- Delete records from Leaderboard_Log for users who failed
DELETE FROM Leaderboard_Log fLog
USING tmpUsers u
WHERE 
    fLog.User_Id = u.userId
    AND u.newResult = 'Fail'
    AND fLog.Event_Identifier = 'onQuizActivityPassCompleted'
    AND fLog.Event_Entity_Id = @eventEntityId;

-- Delete records from Leaderboard_Log for users who passed
DELETE FROM Leaderboard_Log fLog
USING tmpUsers u
WHERE 
    fLog.User_Id = u.userId
    AND u.newResult = 'Pass'
    AND fLog.Event_Identifier = 'onQuizActivityFailCompleted'
    AND fLog.Event_Entity_Id = @eventEntityId;