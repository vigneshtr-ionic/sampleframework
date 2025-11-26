BEGIN
   IF NOT EXISTS (SELECT * FROM Constants_Role_Permissions 
                   WHERE User_Role_Permission_Id=141)
   BEGIN
		SET IDENTITY_INSERT Constants_Role_Permissions ON

		INSERT INTO Constants_Role_Permissions 
		(User_Role_Permission_Id,
		User_Role_Permission_Name,
		User_Role_Permission_Segment,
		User_Role_Permission_Level,
		User_Role_Permission_Context_Id
		)
		VALUES 
		(141,
		 'View Billing',
		 'Corporate',
		 'Product',
		 3
		)

		SET IDENTITY_INSERT Constants_Role_Permissions OFF
   END
   ELSE
   BEGIN
		PRINT '141 PERMISSION ID ALREADY EXISTS'
   END
END
GO




