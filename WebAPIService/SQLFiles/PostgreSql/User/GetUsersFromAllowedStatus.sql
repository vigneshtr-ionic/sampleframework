WITH tblUserIds AS (
    SELECT unnest(string_to_array(@userIds, ','))::int AS userId
)
SELECT * 
FROM Users 
JOIN tblUserIds ON Users.User_Id = tblUserIds.userId
WHERE 
    Email IS NOT NULL 
    AND Email <> @emptyEmail
    AND User_Status IN (SELECT unnest(string_to_array(@allowedStatus, ','))::int);