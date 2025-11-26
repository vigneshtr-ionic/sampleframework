WITH tblUserIds AS (
   SELECT value AS userId
   FROM STRING_SPLIT(@userIds, ',')
)
SELECT
   Users.User_Id AS UserId,
   Users.First_Name AS FirstName,
   CASE 
       WHEN @includeEmptyEmail = true THEN 
           CASE 
               WHEN Users.Email IS NULL THEN @emptyEmail 
               ELSE Users.Email 
           END
       ELSE 
           Users.Email
   END AS Email,
   Users.User_Name AS UserName,
   Users.Last_Name AS LastName,
   Users.Display_Name AS DisplayName,
   COALESCE(User_Preferred_Language, 'en') AS userPreferredLanguage
FROM 
   Users
JOIN 
   tblUserIds ON Users.User_Id = tblUserIds.userId
WHERE
   @includeEmptyEmail = false AND Email IS NOT NULL AND Email <> @emptyEmail
   OR @includeEmptyEmail = true;