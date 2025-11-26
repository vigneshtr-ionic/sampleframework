BEGIN
    IF NOT EXISTS (SELECT * FROM Constants_Role_Permissions 
                    WHERE User_Role_Permission_Id=154)
    BEGIN
		
    SET IDENTITY_INSERT Constants_Role_Permissions ON
        
        Insert into Constants_Role_Permissions 
        (
            User_Role_Permission_Id,
            User_Role_Permission_Name,
            User_Role_Permission_Segment,
            User_Role_Permission_Level,
            User_Role_Permission_Context_Id
        )
        Values
        (
            154,
            'View and Edit content created by others',
            'Corporate',
            'Product',
            1
        )
    
    SET IDENTITY_INSERT Constants_Role_Permissions OFF
    
    END

END
GO




