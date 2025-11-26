DECLARE @tblUserIds TABLE (userId INT);
INSERT INTO @tblUserIds 
    SELECT value FROM string_split(@userIds, ',');

SELECT * 
FROM Users 
JOIN @tblUserIds tblUserIds ON Users.User_Id = tblUserIds.userId
WHERE 
    Email IS NOT NULL 
    AND Email <> @emptyEmail
    AND User_Status IN (SELECT value FROM string_split(@allowedStatus, ','));