SELECT 
    um.User_Id, 
    um.Manager_Id, 
    um.Manager_Type_Id 
FROM 
    User_Managers um
WHERE 
    um.User_Id = ANY(@userIds);