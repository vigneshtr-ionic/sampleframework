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
    oas.Audience_User_Id
FROM
    OJT_Audience_Summary oas
WHERE
    oas.OJT_Id = @entityId
    AND oas.Is_Completed = 1
    AND (
        (@isGraded = 0)
        OR (
            @isGraded = 1
            AND oas.Pass_Criteria_Result = 1
        )
    )
    AND NOT EXISTS (
        SELECT
            1
        FROM
            User_Certificates uc
        WHERE
            uc.User_Id = oas.Audience_User_Id
            AND uc.Certificate_Type = @certificateType
            AND uc.Certificate_Entity_Id = @entityId
    );