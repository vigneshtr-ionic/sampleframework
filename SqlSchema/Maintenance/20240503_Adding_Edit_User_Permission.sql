BEGIN
   IF NOT EXISTS (SELECT * FROM Constants_Role_Permissions 
                   WHERE User_Role_Permission_Id=143)
   BEGIN
        SET IDENTITY_INSERT Constants_Role_Permissions ON
            INSERT INTO Constants_Role_Permissions 
            (
                User_Role_Permission_Id,
                User_Role_Permission_Name,
                User_Role_Permission_Segment,
                User_Role_Permission_Level,
                User_Role_Permission_Context_Id
            )
            VALUES
            (
                143,
                'Edit Users',
                'Corporate',
                'Product',
                3
            )
        SET IDENTITY_INSERT Constants_Role_Permissions OFF
   END
END
GO




