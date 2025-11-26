SELECT 
    User_id AS userId, 
    ISNULL(User_Preferred_Language, 'en') AS userPreferredLanguage
FROM Users
JOIN (
    SELECT value AS userId 
    FROM OPENJSON(@userIdsJson)
) a ON a.userId = User_Id;
