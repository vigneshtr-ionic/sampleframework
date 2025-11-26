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

DECLARE @isGraded BIT = (
    SELECT
        CAST(
            COALESCE(
                JSON_VALUE(PassSetting_Meta_Data, '$.isGrading'),
                '0'
            ) AS BIT
        )
    FROM
        OJT
    WHERE
        OJT_Id = @entityId
);

SELECT
    oas.Audience_User_Id AS userId,
    u.First_Name AS userFirstName,
    u.Last_Name AS userLastName,
    u.User_Name AS userName,
    oas.Completed_On AS completedOn
FROM
    OJT_Audience_Summary oas
    JOIN #tblLearnerIds tbl ON tbl.userId = oas.Audience_User_Id 
    LEFT JOIN Users u ON u.User_id = tbl.userId
WHERE
    OJT_Id = @entityId
    AND Is_Completed = 1
    AND (
        (@isGraded = 0)
        OR (
            @isGraded = 1
            AND Pass_Criteria_Result = 1
        )
    );