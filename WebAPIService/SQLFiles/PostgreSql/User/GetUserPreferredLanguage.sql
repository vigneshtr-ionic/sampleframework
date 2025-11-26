SELECT
    COALESCE(User_Preferred_Language, 'en') AS userPreferredLanguage
FROM
    Users
WHERE
    User_Id = @userId
LIMIT 1;