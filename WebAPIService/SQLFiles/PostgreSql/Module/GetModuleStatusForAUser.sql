SELECT
    ma.Is_Complete,
    ma.Module_Type
FROM
    Module_Audiences ma
    JOIN Modules m ON m.module_Id = ma.module_Id
WHERE
    m.module_Id = @moduleId
    AND ma.user_id = @userId;