UPDATE Modules 
SET 
Parent_Module_Id = @moduleId, 
Latest_Version_Id = @moduleId 
WHERE 
Module_Id = @moduleId