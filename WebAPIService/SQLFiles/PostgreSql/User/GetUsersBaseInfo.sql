WITH cteUserIds AS (
    SELECT string_split(@learnerIds, ',') AS userId
)
SELECT
    First_Name AS FirstName,
    Last_Name AS LastName,
    Email,
    COALESCE(User_Preferred_Language, 'en') AS userPreferredLanguage
FROM
    Users
    JOIN cteUserIds ON Users.User_Id = cteUserIds.userId
WHERE
    Email IS NOT NULL
    AND Email <> @emptyEmail;