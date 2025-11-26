SELECT DISTINCT
    u.User_Id AS userId,
    u.User_Name AS userName,
    u.Email AS emailId,
    u.User_Status AS userStatus
FROM
    users u
WHERE
    u.user_name IN (SELECT json_array_elements_text(@userNames::json))
UNION
SELECT DISTINCT
    u.User_Id AS userId,
    u.User_Name AS userName,
    u.Email AS emailId,
    u.User_Status AS userStatus
FROM
    users u
WHERE
    Email IN (SELECT json_array_elements_text(@emails::json))
    AND Email <> @emptyString;
