SELECT OAS.OJT_Id
FROM 
    OJT_Audience_Summary AS OAS
LEFT JOIN 
    OJT ON OJT.OJT_Id = OAS.OJT_Id
WHERE 
    Audience_User_Id = @userId
    AND Is_Completed = 1
    AND (
        (CAST(COALESCE(JSON_VALUE(PassSetting_Meta_Data, '$.isGrading'), '0') AS BIT) = 0)
        OR 
        (
            CAST(COALESCE(JSON_VALUE(PassSetting_Meta_Data, '$.isGrading'), '0') AS BIT) = 1 
            AND Pass_Criteria_Result = 1
        )
    );