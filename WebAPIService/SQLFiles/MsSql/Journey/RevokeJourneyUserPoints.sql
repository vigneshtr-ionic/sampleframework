DELETE L
FROM Leaderboard_Log L
INNER JOIN (SELECT value FROM OPENJSON(@userIds)) as users ON users.value = L.User_Id
WHERE L.Event_Entity_Id = @journeyId AND L.Event_Identifier = 'onJourneyCompleted'
                            
DROP TABLE IF EXISTS #tblUserPoints
CREATE TABLE #tblUserPoints
(
    userId INT,
    points DECIMAL
)
INSERT INTO #tblUserPoints(userId,points)
SELECT 
L.User_Id, SUM(Points_Earned) AS Points
FROM Leaderboard_Log L
INNER JOIN (Select value from openJson(@userIds)) as tblUser on tblUser.value = L.User_Id
GROUP BY L.User_Id

UPDATE L 
SET Score = tbl.points,
Updated_On = GETUTCDATE()
FROM Leaderboard L 
INNER JOIN #tblUserPoints tbl ON tbl.userId = L.User_Id
                            
SELECT  @journeyId as joureyId, LJ.Journey_Name as journeyName,
userDetails.value as userId, JU.Enrollment_Type as enrollmentType,
U.Display_Name as learnerName, U.Email as email
FROM Learner_Journeys LJ
INNER JOIN Journey_Users JU ON JU.Journey_Id = LJ.Journey_Id
INNER JOIN (SELECT value FROM OPENJSON(@userIds)) as userDetails ON userDetails.value = JU.User_Id
INNER JOIN Users U ON U.User_Id = userDetails.value and U.User_Status <> 2
WHERE LJ.Journey_Id = @journeyId