CREATE TABLE #tblUserIds
(User_Id INT)
INSERT INTO
    #tblUserIds
SELECT
    value
FROM
    OPENJSON(@jsonInput)
INSERT INTO
    BuzzPost_Audience (BuzzPost_Id, User_Id, Updated_On)
SELECT
    @buzzPostId AS BuzzPost_Id,
    #tblUserIds.User_Id as User_Id,
    GETUTCDATE() AS Updated_On
FROM
    #tblUserIds
    LEFT JOIN BuzzPost_Audience ON @buzzPostId = BuzzPost_Audience.BuzzPost_Id
    AND #tblUserIds.User_Id = BuzzPost_Audience.User_Id
WHERE
    BuzzPost_Audience.User_Id IS NULL