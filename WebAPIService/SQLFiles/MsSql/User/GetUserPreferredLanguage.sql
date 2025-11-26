SELECT
    TOP 1 
    ISNULL(User_Preferred_Language, 'en') AS userPreferredLanguage
FROM
    Users
WHERE
    User_Id = @userId