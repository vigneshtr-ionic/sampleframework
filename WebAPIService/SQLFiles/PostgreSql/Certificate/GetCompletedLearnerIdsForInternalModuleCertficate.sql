SELECT
    ma.User_Id
FROM
    Module_Audiences ma
WHERE
    ma.Module_ID = @entityId
    AND Is_Complete = true
    AND NOT EXISTS (
        SELECT
            1
        FROM
            User_Certificates uc
        WHERE
            uc.User_Id = ma.User_Id
            AND uc.Certificate_Type = @certificateType
            AND uc.Certificate_Entity_Id = @entityId
    );