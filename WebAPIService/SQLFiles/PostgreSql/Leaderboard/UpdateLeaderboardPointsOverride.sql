WITH updated AS (
    UPDATE Leaderboard_Points_Overrides
    SET Points = @points
    WHERE Event_Entity_Id = @eventEntityId
      AND Event_Name = @eventName
    RETURNING 1
)
INSERT INTO Leaderboard_Points_Overrides (Event_Name, Event_Entity_Id, Points, Updated_On)
SELECT
    @eventName,
    @eventEntityId,
    @points,
    CURRENT_TIMESTAMP
WHERE NOT EXISTS (
    SELECT 1 FROM updated
);

SELECT COUNT(1) AS updated_point_count;