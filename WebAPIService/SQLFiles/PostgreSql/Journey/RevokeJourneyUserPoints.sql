DELETE FROM Leaderboard_Log L
USING json_array_elements(@userIds::json) AS users(user_id)
WHERE L.User_Id = CAST(users.user_id::text AS INT)
AND L.Event_Entity_Id = @journeyId
AND L.Event_Identifier = 'onJourneyCompleted';

CREATE TEMP TABLE tblUserPoints (
    userId INT,
    points DECIMAL
);

INSERT INTO tblUserPoints (userId, points)
SELECT 
    L.User_Id,
    SUM(L.Points_Earned) AS Points
FROM Leaderboard_Log L
JOIN json_array_elements(@userIds::json) AS tblUser ON CAST(tblUser.value::text AS INT) = L.User_Id
GROUP BY L.User_Id;

UPDATE Leaderboard L 
SET Score = tbl.points,
    Updated_On = CURRENT_TIMESTAMP
FROM tblUserPoints tbl 
WHERE tbl.userId = L.User_Id;

SELECT 
    @journeyId AS journeyId,
    LJ.Journey_Name AS journeyName,
    userDetails.user_id AS userId,
    JU.Enrollment_Type AS enrollmentType,
    U.Display_Name AS learnerName,
    U.Email AS email
FROM Learner_Journeys LJ
JOIN Journey_Users JU ON JU.Journey_Id = LJ.Journey_Id
JOIN json_array_elements(@userIds::json) AS userDetails(user_id) ON CAST(userDetails.user_id::text AS INT) = JU.User_Id
JOIN Users U ON U.User_Id = CAST(userDetails.user_id::text AS INT)
WHERE LJ.Journey_Id = @journeyId;