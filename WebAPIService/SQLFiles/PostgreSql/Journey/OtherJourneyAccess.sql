SELECT CASE 
         WHEN EXISTS (
           SELECT User_Role_Permission_Id 
           FROM User_Product_Permissions 
           WHERE User_Role_Permission_Id IN (34,35,36,37) 
           AND User_Id = @userId
         ) THEN CAST(1 AS BIT)
         ELSE CAST(0 AS BIT)
       END;