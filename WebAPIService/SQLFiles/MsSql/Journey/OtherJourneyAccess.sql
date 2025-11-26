IF EXISTS(
	SELECT 
		User_Role_Permission_Id
	FROM User_Product_Permissions 
	Where User_Role_Permission_Id IN (34,35,36,37) 
	AND User_Id = @userId
	)
SELECT Cast(1 as bit)
ELSE SELECT Cast(0 as bit)