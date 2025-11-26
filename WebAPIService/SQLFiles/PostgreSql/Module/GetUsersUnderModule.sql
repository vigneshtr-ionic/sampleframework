SELECT
    DISTINCT modAud.User_Id AS userId,
    module.Module_Name AS moduleName,
    module.Module_Image_URL AS moduleImageUrl
FROM
    Module_Audiences AS modAud
    JOIN Modules AS module ON modAud.Module_ID = module.Module_ID
    JOIN Users AS u ON modAud.User_Id = u.User_Id
    AND (
        u.User_Status = @activeStatus
        OR u.User_Status = @lockedStatus
    )
WHERE
    modAud.Module_ID = @moduleId