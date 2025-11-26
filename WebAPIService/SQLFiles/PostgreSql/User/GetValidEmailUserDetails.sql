DROP TABLE IF EXISTS tblUserIds;
CREATE TEMP TABLE tblUserIds (userId INT);
INSERT INTO tblUserIds 
SELECT unnest(string_to_array(@userIds, ','))::int;

SELECT * FROM Users
JOIN tblUserIds tblUserIds ON Users.User_Id = tblUserIds.userId
WHERE Email IS NOT NULL
AND Email <> @emptyEmail
AND User_Status IN (SELECT unnest(string_to_array(@allowedStatus, ','))::int);
