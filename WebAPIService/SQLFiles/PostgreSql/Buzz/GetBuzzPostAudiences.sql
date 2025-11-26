SELECT
    Users.User_Id AS UserId,
    User_Name AS UserName,
    Users.First_Name AS FirstName,
    Users.Last_Name AS LastName,
    Users.Email AS Email,
    Users.User_Profile_Links AS userProfileLinks,
    json_agg(json_build_object(
        'User_Id', User_Meta_Data.User_Id,
        'Field_Id', User_Meta_Data.Field_Id,
        'Field_Value', User_Meta_Data.Field_Value,
        'Updated_On', User_Meta_Data.Updated_On
    )) AS userMetaDataItemsJson
FROM
    BuzzPost_Audience
    INNER JOIN Users ON BuzzPost_Audience.User_Id = Users.User_Id
    LEFT JOIN User_Meta_Data ON Users.User_Id = User_Meta_Data.User_Id
WHERE
    BuzzPost_Audience.BuzzPost_Id = @buzzPostId
GROUP BY
    Users.User_Id,
    User_Name,
    Users.First_Name,
    Users.Last_Name,
    Users.Email,
    Users.User_Profile_Links;