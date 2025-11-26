SELECT 
m.Module_Type as moduleType,
m.Module_Name as moduleName,
m.Module_Metadata as metaData,
ma.Completed_On as completedOn,
u.First_Name as firstName,
u.Last_Name as lastName
FROM Modules m
LEFT JOIN Module_Audiences ma on ma.Module_ID = m.Module_ID AND ma.User_Id = @userId
LEFT JOIN Users u on u.User_Id = ma.User_Id
where m.module_id = @moduleId