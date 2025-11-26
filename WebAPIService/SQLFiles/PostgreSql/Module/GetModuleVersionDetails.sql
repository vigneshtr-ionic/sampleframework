SELECT 
    COALESCE(Module_Id, 0) AS moduleId, 
    Parent_Module_Id AS parentModuleId,
    Version_Number AS versionNumber, 
    Version_Name AS versionName 
FROM 
    Modules 
WHERE 
    Module_Id = @moduleId;