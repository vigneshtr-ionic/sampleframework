WITH tblUserIds AS (
    SELECT value AS userId
    FROM string_split(@userIds, ',')
)
SELECT *
FROM Users
JOIN tblUserIds ON Users.User_Id = tblUserIds.userId
WHERE Email IS NOT NULL 
AND Email <> @emptyEmail;