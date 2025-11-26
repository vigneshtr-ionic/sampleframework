SELECT Is_Complete, Module_Type 
FROM Module_Audiences ma                                            
JOIN Modules m on m.module_Id = ma.module_Id
WHERE m.module_Id= @moduleId and user_id = @userId