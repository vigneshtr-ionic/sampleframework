DECLARE @eventName nvarchar(100)
SET
    @eventName = ''
SELECT
    @eventName = ISNULL(Event_Name, '')
FROM
    Constants_Leaderboard_Point_Definitions
WHERE
    [Event_Id] = @EventId
UPDATE
    L
SET
    Score = Score - ISNULL(
        (
            SELECT
                SUM(LBL.Points_Earned)
            FROM
                Leaderboard_Log LBL
            WHERE
                LBL.Event_Entity_Id = LL.Event_Entity_Id
                AND LBL.Event_Identifier = LL.Event_Identifier
                AND LBL.User_Id = LL.User_Id
        ),
        0.0
    ),
    Available_Points = (
        (
            ISNULL(Score, 0.0) - ISNULL(
                (
                    SELECT
                        SUM(LBL.Points_Earned)
                    FROM
                        Leaderboard_Log LBL
                    WHERE
                        LBL.Event_Entity_Id = LL.Event_Entity_Id
                        AND LBL.Event_Identifier = LL.Event_Identifier
                        AND LBL.User_Id = LL.User_Id
                ),
                0.0
            )
        ) - ISNULL(Redeemed_Points, 0.0)
    ),
    Updated_On = GETUTCDATE()
FROM
    Leaderboard L
    JOIN Leaderboard_Log LL ON L.User_Id = LL.User_Id
WHERE
    LL.Event_Entity_Id = @eventId
    AND LL.Event_Identifier = @eventName
DELETE FROM
    Leaderboard_Log
WHERE
    Event_Entity_Id = @eventId
    AND Event_Identifier = @eventName
DELETE FROM
    Constants_Leaderboard_Point_Definitions
WHERE
    Event_Id = @eventId
SELECT
    @@ROWCOUNT