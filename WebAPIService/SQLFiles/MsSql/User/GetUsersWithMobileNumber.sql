CREATE TABLE #tblUserIds ( userId INT );
INSERT INTO
    #tblUserIds 
SELECT
    value
FROM
    string_split(@learnerIds, ',')
SELECT
    *
FROM
    Users
    JOIN #tblUserIds 
    ON Users.User_Id = #tblUserIds.userId 
WHERE
    Mobile_Number IS NOT NULL
    AND Mobile_Number != ''