WITH tblUserIds AS (
    SELECT value::INT AS userId
    FROM json_array_elements_text(@userIds::json)
)
SELECT 
    u.User_Id AS userId,
    u.Email AS email,
    u.First_Name AS firstName,
    u.Last_Name AS lastName,
    u.User_Name AS userName,
    COALESCE(u.User_Preferred_Language, 'en') AS userPreferredLanguage
FROM 
    Users u
JOIN 
    tblUserIds t ON t.userId = u.User_Id;