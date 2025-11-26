SELECT DISTINCT
    u.User_Id AS userId,
    u.User_Name AS userName,
    u.Email AS emailId,
    u.User_Status AS userStatus
FROM
    users u
WHERE
    u.user_name IN (SELECT value FROM OPENJSON(@userNames))
UNION
SELECT DISTINCT
    u.User_Id AS userId,
    u.User_Name AS userName,
    u.Email AS emailId,
    u.User_Status AS userStatus
FROM
    users u
WHERE
    Email IN (SELECT value FROM OPENJSON(@emails))
    AND Email <> @emptyString;
