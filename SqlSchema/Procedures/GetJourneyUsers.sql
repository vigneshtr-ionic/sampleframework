CREATE OR ALTER   PROCEDURE [dbo].[GetJourneyUsers]
	@udfFilterJson NVARCHAR(MAX),
	@journeyId INT = null,
	@offset INT,
	@fetchCount INT,
	@adminUserId INT,
	@firstName NVARCHAR(100),
	@lastName NVARCHAR(100),
	@userName NVARCHAR(150),
	@email NVARCHAR(150),
	@searchText NVARCHAR(150),
	@includeInActiveUsers BIT,
	@journeyLaunchDateFilter NVARCHAR(MAX),
	@userNameForEncryption NVARCHAR(150) =  null,
	@emailForEncryption NVARCHAR(150) = null,
	@searchStringForEncryption NVARCHAR(150) = null
AS

BEGIN

-- DROP TABLE IF EXISTS #tblFilteredUserIds

CREATE TABLE #tblFilteredUserIds
(
	User_Id INT
)

DECLARE @ColumnEncrytpionEnabled BIT
DECLARE @isSubAdmin BIT = 0;
DECLARE @isFilterApplied BIT = 0;

/*Declaring the user status types*/
DECLARE @userStatusActive INT = 1,
		@userStatusInActive INT = 2,
		@userStatusLocked INT = 3,
		@userStatusGuest INT = 4

SET @ColumnEncrytpionEnabled = (SELECT JSON_VALUE(Setting_Value,'$.piiDataEncyrpted') FROM Application_Settings WHERE Setting_Id = 41)

/*Check whether the user is a subadmin user*/
IF EXISTS(SELECT 1 FROM Admin_User_Data_Access_Restrictions WHERE Admin_User_Id  = @adminUserId)
BEGIN
	SET @isSubAdmin = 1
END

/*Check whether any filter is applied*/
IF  (@isSubAdmin = 1 OR 
		(
			@firstName IS NOT NULL OR 
			@lastName IS NOT NULL OR 
			@userNameForEncryption IS NOT NULL OR 
			@emailForEncryption IS NOT NULL OR 
			@searchStringForEncryption IS NOT NULL OR 
			@userName IS NOT NULL OR 
			@email IS NOT NULL OR 
			@searchText IS NOT NULL OR 
			@udfFilterJson IS NOT NULL OR
			@journeyLaunchDateFilter IS NOT NULL
		)
	)
BEGIN
	SET @isFilterApplied = 1
END

/*Fetching the filtered users from FilterUsersIds/FilterUserIdsForEncryptedDB SP if any filters applied*/
IF @isFilterApplied = 1
BEGIN
	IF(ISNULL(@ColumnEncrytpionEnabled,0) = 1)
	BEGIN
		INSERT INTO #tblFilteredUserIds
		EXEC FilterUserIdsForEncryptedDB @udfFilterJson,null,null,null,null,@adminUserId,@firstName,@lastName,@userNameForEncryption,@emailForEncryption,null,null,@journeyId,@includeInActiveUsers,@searchStringForEncryption,null,null,null,@journeyLaunchDateFilter
	END
	ELSE
	BEGIN
		INSERT INTO #tblFilteredUserIds
		EXEC FilterUserIds @udfFilterJson,null,null,null,null,@adminUserId,@firstName,@lastName,@userName,@email,null,null,@journeyId,@includeInActiveUsers,@searchText,null,null,null,@journeyLaunchDateFilter
	END
END

DECLARE @totalCount INT;
SET @totalCount = 
	CASE 
		WHEN @isFilterApplied = 0 
			THEN (SELECT COUNT(1) FROM Journey_Users WHERE Journey_Id = @journeyId)
			ELSE (SELECT COUNT(1) FROM #tblFilteredUserIds)
	END

DECLARE @Query NVARCHAR(MAX)

/*Fetching users from Journey_users if no filters applied*/
SET @Query = 'SELECT
u.User_id AS dbId,
u.User_Name AS userId,
u.User_Status AS userStatus,
'+CAST(@totalCount AS NVARCHAR(max))+' AS totalCount,
u.Display_Name AS userName
from Users u INNER JOIN '+ IIF( @isFilterApplied = 0,' Journey_Users ju ON u.User_Id = ju.User_Id AND ju.Journey_Id = '+CAST(@journeyId AS NVARCHAR(100))+' ',
' #tblFilteredUserIds tfu ON u.User_Id = tfu.User_Id ') +'
'+IIF(@isFilterApplied = 0 AND @includeInActiveUsers = 0, 'WHERE u.User_status <> '+CAST(@userStatusInActive AS NVARCHAR(100))+'', ' ')+'
ORDER BY '+IIF(ISNULL(@ColumnEncrytpionEnabled,0)=1,' totalCount ',' userName ')
+' ASC
OFFSET ISNULL('+CAST(@offset AS NVARCHAR(100))+',0) ROWS
FETCH NEXT ISNULL('+CAST(@fetchCount AS NVARCHAR(100))+',2000000000) ROWS ONLY'

EXEC(@Query)

END
GO