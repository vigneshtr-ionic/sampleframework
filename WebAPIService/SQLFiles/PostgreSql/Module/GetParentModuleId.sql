SELECT 
    COALESCE(Parent_Module_Id, 0) 
FROM 
    Modules 
WHERE 
    Module_Id = @moduleId;