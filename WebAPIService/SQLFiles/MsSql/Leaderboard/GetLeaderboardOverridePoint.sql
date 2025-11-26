SELECT
    TOP 1 Points
FROM
    Leaderboard_Points_Overrides
WHERE
    Event_Entity_Id = @eventEntityId
    AND Event_Name = @eventName