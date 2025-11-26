
DECLARE @UserRoleName NVARCHAR(200)

DECLARE db_cursor CURSOR FOR 
SELECT User_Role_Name FROM User_Roles
WHERE User_Role_Permission_Id = 2

OPEN db_cursor  
FETCH NEXT FROM db_cursor INTO @UserRoleName  

WHILE @@FETCH_STATUS = 0  
BEGIN  
    SELECT @UserRoleName 

	IF NOT EXISTS (SELECT User_Role_Name FROM User_Roles WHERE User_Role_Permission_Id = 27 and User_Role_Name = @UserRoleName)
		INSERT INTO User_Roles ([User_Role_Name],[User_Role_Permission_Id],[Updated_On],[User_Role_Context_Id],[User_Role_Context_Metadata])
		VALUES (@UserRoleName, 27, GETUTCDATE(), 1, '')

	IF NOT EXISTS (SELECT User_Role_Name FROM User_Roles WHERE User_Role_Permission_Id = 31 and User_Role_Name = @UserRoleName)
		INSERT INTO User_Roles ([User_Role_Name],[User_Role_Permission_Id],[Updated_On],[User_Role_Context_Id],[User_Role_Context_Metadata])
		VALUES (@UserRoleName, 31, GETUTCDATE(), 1, '')

    FETCH NEXT FROM db_cursor INTO @UserRoleName 
END 

CLOSE db_cursor  
DEALLOCATE db_cursor 

GO






