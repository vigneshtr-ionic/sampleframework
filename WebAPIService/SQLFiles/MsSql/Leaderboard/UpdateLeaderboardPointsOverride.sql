DECLARE @updatedPointCount INT = 0;

UPDATE
    Leaderboard_Points_Overrides
SET
    Points = @points
WHERE
    Event_Entity_Id = @eventEntityId
    AND Event_Name = @eventName;

SELECT
    @updatedPointCount = @@ROWCOUNT;

IF @updatedPointCount = 0 
BEGIN
INSERT INTO
    Leaderboard_Points_Overrides (Event_Name, Event_Entity_Id, Points, Updated_On)
VALUES
    (
        @eventName,
        @eventEntityId,
        @points,
        GETUTCDATE()
    )
END