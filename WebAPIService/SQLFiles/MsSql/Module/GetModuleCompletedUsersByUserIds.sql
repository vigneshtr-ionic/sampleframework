-- Declare a table variable to store user IDs
DECLARE @tblUserIds TABLE (userId INT);

-- Insert user IDs into the table variable from the JSON input
INSERT INTO @tblUserIds (userId)
SELECT value 
FROM OPENJSON(@userIdsJson);

-- Select user details for users associated with the specified module
SELECT 
    u.Display_Name AS userFullName,
    u.User_Id AS userId,
    u.Email AS email,
    ma.Completed_On AS completedOn,
    ISNULL(u.User_Preferred_Language, 'en') AS preferredLanguage
FROM 
    Module_Audiences ma
JOIN 
    Users u ON ma.User_Id = u.User_Id
JOIN 
    @tblUserIds tblUserIds ON ma.User_Id = tblUserIds.userId
WHERE 
    ma.Module_ID = @moduleId 
    AND u.Email IS NOT NULL 
    AND u.Email <> '';
