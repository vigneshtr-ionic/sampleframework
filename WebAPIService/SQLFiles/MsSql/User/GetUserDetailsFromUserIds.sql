CREATE TABLE #tblUserIds 
(
    userId INT
);

INSERT INTO
    #tblUserIds 
SELECT
    value
FROM
    string_split(@userIds, ',')
SELECT
    *
FROM
    Users
    JOIN #tblUserIds 
    ON Users.User_Id = #tblUserIds.userId