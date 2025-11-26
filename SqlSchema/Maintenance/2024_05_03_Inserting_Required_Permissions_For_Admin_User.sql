BEGIN

DECLARE @userId INT
DECLARE @countAccessRestriction INT
DECLARE @IsAppTeamsEnabled BIT
DECLARE @IsWebTeamsEnabled BIT


SET @IsAppTeamsEnabled = ISNULL((SELECT JSON_VALUE(Setting_Value,'$.appEntitlements.teamsEnabled') FROM Application_Settings where Setting_Id=33),0)

Set @IsWebTeamsEnabled = ISNULL((SELECT JSON_VALUE(Setting_Value,'$.webEntitlements.isLearningTeamsEnabled') FROM Application_Settings where Setting_Id=33),0)




DECLARE users_cursor CURSOR FOR 
SELECT User_Id 
FROM Users
WHERE User_Contexts LIKE '%3%'

OPEN users_cursor  
FETCH NEXT FROM users_cursor INTO @userId  

WHILE @@FETCH_STATUS = 0  
BEGIN  
      SET @countAccessRestriction = (SELECT COUNT(*) FROM Admin_User_Data_Access_Restrictions WHERE Admin_User_Id=@userId)
	  
	  IF NOT EXISTS (SELECT * FROM User_Product_Permissions WHERE User_Id=@userId AND User_Role_Permission_Id=142)
	  BEGIN
			--INSERTING CREATE USER PERMISSION
			INSERT INTO User_Product_Permissions (User_Id,User_Role_Permission_Id) VALUES (@userId,142)
	  END

	  IF NOT EXISTS (SELECT * FROM User_Product_Permissions WHERE User_Id=@userId AND User_Role_Permission_Id=143)
	  BEGIN
			--INSERTING EDIT USER PERMISSION
			INSERT INTO User_Product_Permissions (User_Id,User_Role_Permission_Id) VALUES (@userId,143)
	  END

	  IF NOT EXISTS (SELECT * FROM User_Product_Permissions WHERE User_Id=@userId AND User_Role_Permission_Id=144)
	  BEGIN
			--INSERTING DELETE USER PERMISSION
			INSERT INTO User_Product_Permissions (User_Id,User_Role_Permission_Id) VALUES (@userId,144)
	  END

	  IF NOT EXISTS (SELECT * FROM User_Product_Permissions WHERE User_Id=@userId AND User_Role_Permission_Id=145)
	  BEGIN
			--INSERTING VIEW USER PERMISSION
			INSERT INTO User_Product_Permissions (User_Id,User_Role_Permission_Id) VALUES (@userId,145)
	  END

	  IF NOT EXISTS (SELECT * FROM User_Product_Permissions WHERE User_Id=@userId AND User_Role_Permission_Id=147)
	  BEGIN
			--INSERTING MANAGE USER-DEVICES PERMISSION
			INSERT INTO User_Product_Permissions (User_Id,User_Role_Permission_Id) VALUES (@userId,147)
	  END

	  IF(@countAccessRestriction=0 AND NOT EXISTS (SELECT * FROM User_Product_Permissions WHERE User_Id=@userId AND User_Role_Permission_Id=146))
	  BEGIN
			--INSERTING MANAGE USER-DEFINED FIELDS PERMISSION
			INSERT INTO User_Product_Permissions (User_Id,User_Role_Permission_Id) VALUES (@userId,146)
	  END

	  IF(@IsAppTeamsEnabled=1 OR @IsWebTeamsEnabled=1 AND NOT EXISTS (SELECT * FROM User_Product_Permissions WHERE User_Id=@userId AND User_Role_Permission_Id=148))
	  BEGIN
			--INSERTING MANAGE TEAMS PERMISSION
			INSERT INTO User_Product_Permissions (User_Id,User_Role_Permission_Id) VALUES (@userId,148)
	  END

	  FETCH NEXT FROM users_cursor INTO @userId  
END 

CLOSE users_cursor  
DEALLOCATE users_cursor

END
GO



