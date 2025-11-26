SELECT
    BuzzPost_Views.BuzzPost_Id AS buzzPostId,
    BuzzPost_Views.Viewed_On AS viewedOn,
    Users.Display_Name AS viewedUserName,
    Users.Profile_Pic AS viewedUserImage,
    BuzzPost_Views.User_Id AS userId
FROM
    BuzzPost_Views
    INNER JOIN BuzzPosts ON Created_By <> BuzzPost_Views.User_Id
    AND BuzzPosts.BuzzPost_Id = BuzzPost_Views.BuzzPost_Id
    INNER JOIN Users ON Users.User_Id = BuzzPost_Views.User_Id
WHERE
    BuzzPosts.BuzzPost_Id = @buzzPostId
ORDER BY
    BuzzPost_Views.Viewed_On DESC