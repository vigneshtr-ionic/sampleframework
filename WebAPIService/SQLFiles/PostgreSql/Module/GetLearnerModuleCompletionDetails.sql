WITH cteLearnerIds AS (
    SELECT
        value AS userId
    FROM
        string_split(@userIds, ',')
)
SELECT
    ma.User_Id AS userId,
    u.First_Name AS userFirstName,
    u.Last_Name AS userLastName,
    u.User_Name AS userName,
    ma.Completed_On AS completedOn
FROM
    Module_Audiences ma
    JOIN cteLearnerIds tbl ON tbl.userId = ma.User_Id
    LEFT JOIN Users u ON u.User_id = tbl.userId
WHERE
    Module_ID = @entityId
    AND Is_Complete = TRUE;