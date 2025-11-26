SELECT
    M.Member_Id userId,
    M.Member_Role memberRole,
    M.Member_Status memberStatus,
    U.Profile_Pic ProfilePic,
    U.Display_Name AS userFullName
FROM
    Team_Members M
INNER JOIN 
    Users U 
    ON M.Member_Id = U.User_Id
WHERE
    M.Team_Id = @teamId
    AND M.Member_Id = @memberId