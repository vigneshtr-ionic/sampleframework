DECLARE @tblUserIds TABLE (userId INT);

INSERT INTO
    @tblUserIds
SELECT
    value
FROM
    string_split(@learnerIds, ',')
SELECT
    First_Name AS FirstName,
    Last_Name AS LastName,
    Email,
    ISNULL(User_Preferred_Language, 'en') AS userPreferredLanguage
FROM
    Users
    JOIN @tblUserIds tblUserIds ON Users.User_Id = tblUserIds.userId
WHERE
    Email IS NOT NULL
    AND Email <> @emptyEmail