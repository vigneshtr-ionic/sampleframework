SELECT
    Users.User_Id AS UserId,
    User_Name AS UserName,
    Users.First_Name AS FirstName,
    Users.Last_Name AS LastName,
    Users.Email AS Email,
    Users.User_Profile_Links AS userProfileLinks,
    (
        SELECT
            User_Id,
            Field_Id,
            Field_Value,
            Updated_On
        FROM
            User_Meta_Data
        WHERE
            User_Meta_Data.User_Id = Users.User_Id FOR JSON PATH
    ) AS userMetaDataItemsJson
FROM
    BuzzPost_Audience
    INNER JOIN Users ON BuzzPost_Audience.User_Id = Users.User_Id
WHERE
    BuzzPost_Audience.BuzzPost_Id = @buzzPostId