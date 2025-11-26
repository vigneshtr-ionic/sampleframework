SELECT 
    1 
FROM 
    Module_Audiences ma
JOIN 
    Modules m 
    ON m.Module_Id = ma.Module_Id
WHERE 
    m.Parent_Module_Id = @parentModuleId
    AND ma.User_Id = @userId
    AND ma.Is_Complete = true;