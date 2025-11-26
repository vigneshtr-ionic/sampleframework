DECLARE @points decimal
SET
    @points = (
        SELECT
            TOP 1 ISNULL(Points, 0)
        FROM
            Leaderboard_Points_Overrides
        WHERE
            Event_Entity_Id = @journeyId
            AND Event_Name = 'journeyCompletion'
    ) 
IF @points > 0
SELECT
    CAST(@points AS INT)
    ELSE
SELECT
    CAST(
        JSON_VALUE(Setting_Value, '$.pointsTable.journeyCompletion') AS INT
    )
FROM
    Application_Settings
WHERE
    Setting_Id = 18