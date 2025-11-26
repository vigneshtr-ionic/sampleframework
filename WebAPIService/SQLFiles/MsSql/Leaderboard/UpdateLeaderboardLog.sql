UPDATE
    Leaderboard_Log
SET
    Points_Earned = @pointsEarned
WHERE
    Event_Entity_Id = @entityId
    AND Event_Identifier = @eventName

DROP TABLE IF EXISTS #tblUserPoints 
CREATE TABLE #tblUserPoints
(
    userId INT,
    points DECIMAL
)
INSERT INTO
    #tblUserPoints(userId,points)
SELECT
    L.User_Id,
    SUM(Points_Earned) AS Points
FROM
    Leaderboard_Log L
    INNER JOIN Module_Audiences ma ON ma.User_Id = L.User_Id
WHERE
    ma.Module_Id = @entityId
GROUP BY
    L.User_Id

UPDATE
    L
SET
    Score = tbl.points,
    Available_Points = (tbl.points - L.Redeemed_Points),
    Updated_On = GETUTCDATE()
FROM
    Leaderboard L
    INNER JOIN #tblUserPoints tbl ON tbl.userId = L.User_Id