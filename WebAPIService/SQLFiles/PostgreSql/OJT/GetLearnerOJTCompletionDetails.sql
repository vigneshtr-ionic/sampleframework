WITH cteLearnerIds AS (
    SELECT string_split(@userIds, ',') AS userId
),
OJTGraded AS (
    SELECT
          COALESCE(
                (PassSetting_Meta_Data->> 'isGrading')::boolean,
                false
            ) AS isGraded
    FROM
        OJT
    WHERE
        OJT_Id = @entityId
)
SELECT
    oas.Audience_User_Id AS userId,
    u.First_Name AS userFirstName,
    u.Last_Name AS userLastName,
    u.User_Name AS userName,
    oas.Completed_On AS completedOn
FROM
    OJT_Audience_Summary oas
    JOIN cteLearnerIds tbl ON tbl.userId = oas.Audience_User_Id 
    LEFT JOIN Users u ON u.User_id = tbl.userId
    CROSS JOIN OJTGraded og
WHERE
    OJT_Id = @entityId
    AND Is_Completed = true
    AND (
        (og.isGraded = false)
        OR (
            (og.isGraded = true)
            AND Pass_Criteria_Result = true
        )
    );