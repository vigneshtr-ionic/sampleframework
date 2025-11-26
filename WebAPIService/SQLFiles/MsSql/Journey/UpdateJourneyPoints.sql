DECLARE @journeyEventName nvarchar(max) = 'journeyCompletion' 
IF EXISTS
(
    SELECT
        1
    FROM
        Leaderboard_Points_Overrides
    WHERE
        Event_Entity_Id = @journeyId
        AND Event_Name = @journeyEventName
) 
    BEGIN
        UPDATE
            Leaderboard_Points_Overrides
        SET
            Points = CAST(@points AS decimal),
            Updated_On = GETUTCDATE()
        WHERE
            Event_Entity_Id = @journeyId
            AND Event_Name = @journeyEventName
    END
ELSE 
    BEGIN
        INSERT INTO
            Leaderboard_Points_Overrides(Event_Name, Event_Entity_Id, Points, Updated_On)
        VALUES
        (
                @journeyEventName,
                @journeyId,
                CAST(@points AS decimal),
                GETUTCDATE()
        )
    END