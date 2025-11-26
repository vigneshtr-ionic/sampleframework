BEGIN
	-- Create the temporary table
	DROP TABLE IF EXISTS #tmpUsers;

	CREATE TABLE #tmpUsers (
		User_Id INT
	);

	-- Insert distinct User_Id from User_Product_Permissions where User_Role_Permission_Id is 142 or 143
	INSERT INTO #tmpUsers
	SELECT DISTINCT User_Id 
	FROM User_Product_Permissions 
	WHERE User_Role_Permission_Id IN (142, 143);

	-- Insert both permissions (10 and 11) for each user if they don't already exist
	INSERT INTO User_Product_Permissions (User_Id, User_Role_Permission_Id)
	SELECT u.User_Id, p.Permission_Id
	FROM #tmpUsers u
	CROSS JOIN (VALUES (149), (150), (151)) p(Permission_Id)
	WHERE NOT EXISTS (
		SELECT 1
		FROM User_Product_Permissions p1
		WHERE p1.User_Id = u.User_Id
		AND p1.User_Role_Permission_Id = p.Permission_Id
	);
END
GO