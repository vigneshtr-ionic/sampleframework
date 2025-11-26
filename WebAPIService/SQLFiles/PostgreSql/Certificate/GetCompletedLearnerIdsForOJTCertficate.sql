SELECT
    oas.Audience_User_Id
FROM
    OJT_Audience_Summary oas
LEFT JOIN OJT ON oas.OJT_Id = OJT.OJT_Id
LEFT JOIN (
    SELECT 
        User_Id, 
        Certificate_Type, 
        Certificate_Entity_Id
    FROM 
        User_Certificates 
    WHERE 
        Certificate_Type = @certificateType
) AS uc ON uc.User_Id = oas.Audience_User_Id AND uc.Certificate_Entity_Id = OJT.OJT_Id
WHERE
    oas.OJT_Id = @entityId
    AND oas.Is_Completed = true
    AND (
        (COALESCE((PassSetting_Meta_Data->> 'isGrading')::BOOLEAN, false) = false)
        OR (
            (COALESCE((PassSetting_Meta_Data->> 'isGrading')::BOOLEAN, false) = true)
            AND oas.Pass_Criteria_Result = true
        )
    )
    AND uc.User_Id IS NULL;