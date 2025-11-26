SELECT 
    m.Module_Type AS moduleType,
    m.Module_Name AS moduleName,
    m.Module_Metadata AS metaData,
    ma.Completed_On AS completedOn,
    u.First_Name AS firstName,
    u.Last_Name AS lastName
FROM 
    Modules m
LEFT JOIN 
    Module_Audiences ma ON ma.Module_ID = m.Module_ID AND ma.User_Id = :userId
LEFT JOIN 
    Users u ON u.User_Id = ma.User_Id
WHERE 
    m.module_id = :moduleId;