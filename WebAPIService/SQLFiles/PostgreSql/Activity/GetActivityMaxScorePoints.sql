SELECT
    COALESCE(Sum(Points_Earned), 0)
FROM
    Leaderboard_Log
    JOIN Module_Activities_Mapping ON Leaderboard_Log.Event_Entity_Id = Module_Activities_Mapping.Activity_Id
WHERE
    Event_Identifier = 'onMaxScoreCredit'
    AND User_Id = @userId
    AND Module_Activities_Mapping.Module_ID = @moduleId