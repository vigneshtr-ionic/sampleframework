SELECT 
    MAX(COALESCE(Version_Number, 0)) 
FROM 
    Modules 
WHERE 
    Parent_Module_Id = @parentModuleId 
GROUP BY 
    Parent_Module_Id;