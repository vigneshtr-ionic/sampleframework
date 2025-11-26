DROP TABLE IF EXISTS #tblLearnerIds;
CREATE TABLE #tblLearnerIds (
userId INT
);

INSERT INTO
    #tblLearnerIds 
SELECT
    value
FROM
    string_split(@userIds, ',');

SELECT
    jus.User_Id AS userId,
    u.First_Name AS userFirstName,
    u.Last_Name AS userLastName,
    u.User_Name AS userName,
    jus.Completed_On AS completedOn
FROM
    Journey_User_Summary jus
    JOIN #tblLearnerIds tbl ON tbl.userId = jus.User_Id 
    LEFT JOIN Users u ON u.User_id = tbl.userId
WHERE
    Journey_Id = @entityId
    AND Is_Complete = 1;