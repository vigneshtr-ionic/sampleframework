WITH tblUserIds AS (
    SELECT value::INT AS userId
    FROM json_array_elements_text(@userIdsJson::json)
)

SELECT 
    u.Display_Name AS userFullName,
    u.User_Id AS userId,
    u.Email AS email,
    ma.Completed_On AS completedOn,
    COALESCE(u.User_Preferred_Language, 'en') AS preferredLanguage
FROM 
    Module_Audiences ma
JOIN 
    Users u ON ma.User_Id = u.User_Id
JOIN 
    tblUserIds ON ma.User_Id = tblUserIds.userId
WHERE 
    ma.Module_ID = @moduleId 
    AND u.Email IS NOT NULL 
    AND u.Email <> '';