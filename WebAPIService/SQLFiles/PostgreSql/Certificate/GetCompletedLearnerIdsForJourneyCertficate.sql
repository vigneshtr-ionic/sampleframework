SELECT
    jus.User_Id
FROM
    Journey_User_Summary jus
WHERE
    jus.Journey_Id = @entityId
    AND jus.Is_Complete = true
    AND NOT EXISTS (
        SELECT
            1
        FROM
            User_Certificates uc
        WHERE
            uc.User_Id = jus.User_Id
            AND uc.Certificate_Type = @certificateType
            AND uc.Certificate_Entity_Id = @entityId
    );