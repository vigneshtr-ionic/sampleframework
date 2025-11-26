CREATE TABLE #tblUserIds
(
    userId INT
);

INSERT INTO
    #tblUserIds
SELECT
    value
FROM
    OPENJSON(@memberIds)

DELETE M
FROM
    Team_Members M
    JOIN #tblUserIds T ON M.Member_Id = T.userId 
WHERE
    M.Team_Id = @teamId