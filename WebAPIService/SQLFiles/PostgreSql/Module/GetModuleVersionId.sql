SELECT 
    COALESCE(Module_Id, 0) 
FROM 
    Modules 
WHERE 
    Parent_Module_Id = @parentModuleId 
    AND Version_Number = @versionNumber;