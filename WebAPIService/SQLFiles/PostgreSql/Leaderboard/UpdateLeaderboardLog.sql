UPDATE Leaderboard_Log
SET Points_Earned = @pointsEarned
WHERE Event_Entity_Id = @entityId
  AND Event_Identifier = @eventName;

WITH tblUserPoints AS (
    SELECT
        L.User_Id,
        COALESCE(SUM(Points_Earned), 0) AS points
    FROM
        Leaderboard_Log L
        INNER JOIN Module_Audiences ma ON ma.User_Id = L.User_Id
    WHERE
        ma.Module_Id = @entityId
    GROUP BY
        L.User_Id
)

UPDATE Leaderboard L
SET
    Score = tbl.points,
    Available_Points = (tbl.points - L.Redeemed_Points),
    Updated_On = CURRENT_TIMESTAMP
FROM
    tblUserPoints tbl
WHERE
    L.User_Id = tbl.User_Id;