SELECT
    Event_Name as eventName,
    Event_Entity_Id as entityId,
    Points as points
FROM
    Leaderboard_Points_Overrides
WHERE
    Event_Entity_Id = @eventEntityId
    AND Event_Name = @eventName
LIMIT 1;