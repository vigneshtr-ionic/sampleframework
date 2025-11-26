SELECT
    COALESCE(Sum(Points_Earned), 0)
FROM
    Leaderboard_Log
WHERE
    Event_Identifier = 'onSelfPacedModuleCompleted'
    AND User_Id = @userId
    AND Event_Entity_Id = @moduleId