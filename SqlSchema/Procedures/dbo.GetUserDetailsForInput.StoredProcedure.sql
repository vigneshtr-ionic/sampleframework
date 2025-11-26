/****** Object:  StoredProcedure [dbo].[GetUserDetailsForBulkImport]    Script Date: 24-07-2022 11:05:16 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

CREATE OR ALTER PROCEDURE [dbo].[GetUserDetailsForInput]
(
    @userIds NVARCHAR(MAX),
	@adminUserId INT,
	@excludedUserStatus NVARCHAR(100) = '[2]',
	@filteredUdf NVARCHAR(MAX) = null -- [1,2]
)
AS
BEGIN
	DECLARE @udfSummaryColumnWithAlias NVARCHAR(MAX);
	DECLARE @query NVARCHAR(MAX);
	DECLARE @allowedUserIdsForAdminAccessCount INT;
	
	CREATE TABLE #tblUserStatus
	(
	  userStatus int
	);
	INSERT INTO #tblUserStatus (userStatus) SELECT VALUE FROM OPENJSON(@excludedUserStatus)
    
	CREATE TABLE #tblUserDetails 
	(
	  userId INT
	);
	
	INSERT INTO #tblUserDetails 
		SELECT value from string_split(@userIds, ',')

	CREATE TABLE #tblUserList
	(
		user_Id INT
	);

	SET @allowedUserIdsForAdminAccessCount = (SELECT COUNT(User_Id) FROM GetAllowedUserIdsForAdminAccess(@adminUserId));

	SELECT @udfSummaryColumnWithAlias = ISNULL(@udfSummaryColumnWithAlias + ',','')
    + columnName
	FROM (SELECT Field_Id, CASE WHEN Field_Type = 'String' THEN 'Field_Value_' 
	+ cast(Field_ID AS VARCHAR(10)) ELSE 'List_Item_Value_' + cast(Field_ID AS VARCHAR(10)) END 
	+ ' as [' + REPLACE(Field_Name,' ','_') + ']' 
	AS columnName 
	FROM Organisation_Meta_Data_Definitions omdd
	LEFT JOIN OPENJSON(@filteredUdf) u on u.value = omdd.Field_ID 
	WHERE (@filteredUdf is null OR u.value is not null)
	AND (ISJSON(@filteredUdf) = 1 OR @filteredUdf is null)) AS columnNames

	INSERT INTO #tblUserList
	SELECT DISTINCT u.user_Id
	FROM users u
	JOIN #tblUserDetails ON user_Id = #tblUserDetails.userId
	LEFT JOIN #tblUserStatus us ON u.User_Status = us.userStatus
	WHERE us.userStatus IS NULL AND CHARINDEX('2',User_Contexts) > 0
	AND (@allowedUserIdsForAdminAccessCount = 0 OR u.User_Id IN (SELECT User_Id FROM dbo.GetAllowedUserIdsForAdminAccess(@adminUserId)))
		
	SET @query = N'SELECT #tblUserList.user_ID AS userId, Users.User_Name as userName, Users.Display_Name as userFullName, Users.Email as email, Users.User_Status as userStatus' + 
	+ iif(isnull(@udfSummaryColumnWithAlias, '') <> '', ' , ' + @udfSummaryColumnWithAlias, '')
	+' from #tblUserList INNER JOIN Users ON Users.User_Id = #tblUserList.User_Id LEFT JOIN UDF_Summary on #tblUserList.user_ID = UDF_Summary.User_Id';

	EXEC(@query)
END
GO
