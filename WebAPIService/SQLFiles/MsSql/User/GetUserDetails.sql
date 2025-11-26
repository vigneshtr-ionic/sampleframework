SELECT
    TOP 1 User_Id AS userId,
    Display_Name AS DisplayName,
    Email AS Email,
    ISNULL(User_Preferred_Language, 'en') AS userPreferredLanguage
FROM
    Users
WHERE
    User_Id = @userId