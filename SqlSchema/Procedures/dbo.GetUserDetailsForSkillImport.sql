SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE OR ALTER PROCEDURE [dbo].[GetUserDetailsForSkillImport]
(
	@userDetailsJson NVARCHAR(MAX),
	@roleDetailsJson NVARCHAR(MAX),
	@adminUserId INT,
	@skillId INT = 0
)
AS
BEGIN

CREATE TABLE #tblUserDetails 
(
  userId INT,
  roleName varchar(max)
);

CREATE TABLE #availableRoles
(
  roleName varchar(max),
  contextId int,
  userCount int
)


INSERT INTO #tblUserDetails (userId,roleName)
 SELECT userId,roleName from OPENJSON(@userDetailsJson) WITH 
 (
   userId int,
   roleName varchar(max)
 )

INSERT INTO #availableRoles (roleName,contextId,userCount)
   SELECT roleName,contextId,userCount from OPENJSON(@roleDetailsJson) WITH
   (
		roleName varchar(max),
		contextId int,
		userCount int
	)


 DECLARE @allowedUserIdsForAdminAccessCount INT 

SET @allowedUserIdsForAdminAccessCount = (SELECT COUNT(User_Id) from GetAllowedUserIdsForAdminAccess(@adminUserId));

Select u.user_Id as UserId,User_Name as UserName,First_Name as FirstName,Last_Name as LastName,Email,Display_Name AS userFullName, User_Profile_Links as userProfileLinks,
CASE WHEN sku.User_Id IS NOT NULL 
	THEN
	sku.Skill_User_Role_Name
ELSE
	CASE WHEN EXISTS (Select top 1 roleName from #availableRoles WHERE roleName = tbu.roleName)
		THEN
		(Select top 1 roleName from #availableRoles WHERE roleName = tbu.roleName)
	ELSE
		tbu.roleName
	END
END AS RoleName,	
CASE WHEN sku.User_Id IS NOT NULL 
	THEN
	1 -- User have the rolename
ELSE
	CASE WHEN EXISTS (Select top 1 roleName from #availableRoles WHERE roleName = tbu.roleName)
		THEN
			CASE WHEN (CHARINDEX(cast((Select top 1 contextId from #availableRoles WHERE roleName = tbu.roleName) as varchar(5)),User_Contexts) > 0)
				THEN 2 -- User doesn't have rolename but has context
			ELSE 4 -- No role and Context
		END
	ELSE
		3 -- Input role is not valid
	END
END AS userStatus,
u.User_Status AS reasonCode
from users u
JOIN #tblUserDetails tbu on User_Id = tbu.userId 
LEFT JOIN Skill_Users_Mapping sku on u.User_Id = sku.User_Id AND @skillId = sku.Skill_ID AND tbu.roleName = sku.Skill_User_Role_Name 
where (@allowedUserIdsForAdminAccessCount = 0 OR u.User_Id IN (SELECT User_Id FROM dbo.GetAllowedUserIdsForAdminAccess(@adminUserId))) 
END
GO