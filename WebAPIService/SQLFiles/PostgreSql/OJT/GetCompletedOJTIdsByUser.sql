SELECT OAS.OJT_Id
FROM 
    OJT_Audience_Summary AS OAS
LEFT JOIN 
    OJT ON OJT.OJT_Id = OAS.OJT_Id
WHERE 
    Audience_User_Id = @userId
    AND Is_Completed = true
    AND (
        (CAST(COALESCE(OJT.PassSetting_Meta_Data->>'isGrading', '0') AS BOOLEAN) = false)
        OR 
        (
            CAST(COALESCE(OJT.PassSetting_Meta_Data->>'isGrading', '0') AS BOOLEAN) = true 
            AND Pass_Criteria_Result = true
        )
    );