UPDATE Leaderboard L
SET
    Score = Score - COALESCE(
        (
            SELECT SUM(LBL.Points_Earned)
            FROM Leaderboard_Log LBL
            WHERE
                LBL.Event_Entity_Id = LL.Event_Entity_Id
                AND LBL.Event_Identifier = LL.Event_Identifier
                AND LBL.User_Id = LL.User_Id
        ),
        0.0
    ),
    Available_Points = (
        (
            COALESCE(Score, 0.0) - COALESCE(
                (
                    SELECT SUM(LBL.Points_Earned)
                    FROM Leaderboard_Log LBL
                    WHERE
                        LBL.Event_Entity_Id = LL.Event_Entity_Id
                        AND LBL.Event_Identifier = LL.Event_Identifier
                        AND LBL.User_Id = LL.User_Id
                ),
                0.0
            )
        ) - COALESCE(Redeemed_Points, 0.0)
    ),
    Updated_On = CURRENT_TIMESTAMP
FROM
    Leaderboard_Log LL,
    (SELECT COALESCE(Event_Name, '') AS eventName FROM Constants_Leaderboard_Point_Definitions WHERE Event_Id = @eventId) AS C
WHERE
    L.User_Id = LL.User_Id
    AND LL.Event_Entity_Id = @eventId
    AND LL.Event_Identifier = C.eventName;

WITH DeletedRows AS (
    DELETE FROM Leaderboard_Log
    WHERE Event_Entity_Id = @eventId
    AND Event_Identifier = (SELECT COALESCE(Event_Name, '') FROM Constants_Leaderboard_Point_Definitions WHERE Event_Id = @eventId)
    RETURNING *
)
SELECT COUNT(*) AS deleted_log_rows FROM DeletedRows;

WITH DeletedRows AS (
    DELETE FROM Constants_Leaderboard_Point_Definitions
    WHERE Event_Id = @eventId
    RETURNING *
)
SELECT COUNT(*) AS deleted_constants_rows FROM DeletedRows;