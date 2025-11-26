WITH moduleIds AS (
    SELECT
        value AS moduleId
    FROM
        string_split(@moduleIds, ',')
)
SELECT
    Event_Name AS eventName,
    Event_Entity_Id AS entityId,
    Points AS points
FROM
    Leaderboard_Points_Overrides
    JOIN moduleIds ON Leaderboard_Points_Overrides.Event_Entity_Id = moduleIds.moduleId;