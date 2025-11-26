

IF COL_LENGTH('User_Password_History', 'Attribute_Updated') IS NULL
BEGIN
	ALTER TABLE dbo.User_Password_History ADD
		Attribute_Updated nvarchar(150) NOT NULL CONSTRAINT DF_User_Password_History_Attribute_Updated DEFAULT N'Password'
	ALTER TABLE dbo.User_Password_History SET (LOCK_ESCALATION = TABLE)
END
GO

IF COL_LENGTH('User_Password_History_Deleted', 'Attribute_Updated') IS NULL
BEGIN
	ALTER TABLE dbo.User_Password_History_Deleted ADD
		Attribute_Updated nvarchar(150) NOT NULL CONSTRAINT DF_User_Password_History_Deleted_Attribute_Updated DEFAULT N'Password'
	ALTER TABLE dbo.User_Password_History_Deleted SET (LOCK_ESCALATION = TABLE)
END
GO

---- End of Script 1


IF NOT EXISTS(Select TOP 1 * FROM Constants_Email_Types Where Email_Type_Id = 75)
BEGIN
INSERT INTO Constants_Email_Types VALUES(75,'User ID is updated for a User','https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/NewUserWelcomeEmail.html','FirstName,LastName,newUserName,oldUserName',
'New User ID issued on your learning platform',
'Dear {{FirstName}} {{LastName}} ,<br/><br/>As part of a user management exercise, the Administrator of your learning platform has issued you a new User ID.<br/><br/> <b> Your new User ID: {{newUserName}}</b><br/><br/>Continue learning on your learning platform with your new User ID and your existing password. Your previous User ID ( {{oldUserName}} ) is no longer valid. If you have trouble accessing your account or if you have any questions, please speak with your HR manager.',
'<br/><br/>Regards,<br/>Administrator<br/><br/><i> Please do not reply back to this automated email.</i>',
'https://disprzblobindia.blob.core.windows.net/skilltronassetspublic/logo/disprzlogo.png',
'{"category":"General","categoryOrder":1}',
NULL)
END
GO
---- End of Script 2


 



IF EXISTS (SELECT 1 FROM Application_Settings where Setting_Id = 33 AND JSON_VALUE(Setting_Value, '$.webEntitlements.enableIntelligentDeviceLinks') IS NOT NULL)
BEGIN
	PRINT 'Now Removing --- "webEntitlements.enableIntelligentDeviceLinks" property'; 
	UPDATE Application_Settings 
	SET Setting_Value = JSON_MODIFY(Setting_Value, '$.webEntitlements.enableIntelligentDeviceLinks', NULL)
	where Setting_Id = 33 
	AND JSON_VALUE(Setting_Value, '$.webEntitlements.enableIntelligentDeviceLinks') IS NOT NULL;
END
ELSE 
	PRINT 'Already Removed --- "webEntitlements.enableIntelligentDeviceLinks" property';
	
GO
---- End of Script 4


IF COL_LENGTH('Journey_Mandatory_Learning', 'Order_No') IS  NULL
BEGIN
	ALTER TABLE Journey_Mandatory_Learning ADD Order_No int;
END	
GO

IF COL_LENGTH('Journey_Mandatory_Learning', 'Launch_Day') IS  NULL
BEGIN
	ALTER TABLE Journey_Mandatory_Learning ADD Launch_Day int;
END	
GO
---- End of Script 5


IF (SELECT CAST(JSON_QUERY(Setting_Value, '$.contestsConfiguration') AS NVARCHAR(500)) FROM Application_settings WHERE Setting_Id = 42) IS NULL
BEGIN
	PRINT 'Adding new setting for Contest and Badges under Setting_Id = 42';
	UPDATE Application_settings
	SET Setting_Value = JSON_MODIFY(Setting_Value, '$.contestsConfiguration', 
		JSON_QUERY(N'{ "enabled":false ,"contestsWebUrl": "https://contest-mfe.disprz.com/" }')
	)
	WHERE Setting_Id = 42;
END
ELSE 
	PRINT 'Setting for Contest and Badges already present under Setting_Id = 42';
GO
---- End of Script 6


	/****** Object:  UserDefinedFunction [dbo].[GetAllowedUserIdsForAdminAccess]    Script Date: 1/30/2020 2:43:25 PM ******/
	/* In this function we are taking the allowed users from Both Users and Users_Deleted tables. For Billing count */
	DROP FUNCTION IF EXISTS [dbo].[GetAllAllowedUserIdsForAdminAccess]
	GO
	/****** Object:  UserDefinedFunction [dbo].[GetAllowedUserIdsForAdminAccess]    Script Date: 1/30/2020 2:43:25 PM ******/
	SET ANSI_NULLS ON
	GO
	SET QUOTED_IDENTIFIER ON
	GO

	CREATE FUNCTION [dbo].[GetAllAllowedUserIdsForAdminAccess](
		  @adminUserId INT
	)

	RETURNS @Users TABLE (
		  User_Id INT
	)

	AS
	BEGIN

		DECLARE @fieldIdCount INT
		DECLARE @loopCounter INT = 1
		DECLARE @udfUsers TABLE 
		(
			User_Id INT
		)

		SET @fieldIdCount = (select COUNT(DISTINCT Field_Id) from Admin_User_Data_Access_Restrictions where Admin_User_Id = @adminUserId);

		IF @fieldIdCount = 0
			RETURN

		DECLARE @tblFieldIds TABLE
		(
		Field_Id INT,
		RowNo INT
		)

		insert into @tblFieldIds
		select  
		Field_Id,
		ROW_NUMBER() OVER (ORDER BY Field_Id) AS RowNo
		from
		(
			select DISTINCT Field_Id from Admin_User_Data_Access_Restrictions where Admin_User_Id = @adminUserId
		)a


		WHILE (@loopCounter <= @fieldIdCount)
		BEGIN
					
		
				insert into @udfUsers 
				SELECT DISTINCT User_Id FROM User_Meta_Data 
				where Field_Id =  (select Field_Id from @tblFieldIds where RowNo = @loopCounter)
				and Field_Value in 
				(
					select 
					cast(List_Item_Id as varchar(10))
					from Admin_User_Data_Access_Restrictions 
					where Admin_User_Id = @adminUserId and 
					Field_Id = (select Field_Id from @tblFieldIds where RowNo = @loopCounter)
				)
				UNION ALL
				SELECT DISTINCT User_Id FROM User_Meta_Data_DELETED
				where Field_Id =  (select Field_Id from @tblFieldIds where RowNo = @loopCounter)
				and Field_Value in 
				(
					select 
					cast(List_Item_Id as varchar(10))
					from Admin_User_Data_Access_Restrictions 
					where Admin_User_Id = @adminUserId and 
					Field_Id = (select Field_Id from @tblFieldIds where RowNo = @loopCounter)
				)
			SET @loopCounter = @loopCounter + 1
		END

		INSERT INTO @Users select User_Id from @udfUsers
		group by User_Id having COUNT(User_Id) = @fieldIdCount

		IF NOT EXISTS
		(
			select 1 from @Users
		)
		BEGIN
			INSERT INTO @Users select -1
		END

		RETURN

	END

	GO
---- End of Script 7


CREATE OR ALTER  PROCEDURE GetLoginAnalyticsOfAllUser
@startTime DATETIME,
@endTime DATETIME,
@offset INT,
@fetchCount INT,
@isReport BIT,
@fetchTotalCount BIT,
@orderBy NVARCHAR(300),
@orderByType NVARCHAR(300),
@timezoneOffsetInMins INT,
@adminUserId int,
@managerId int,
@managerTypeId int,
@searchText NVARCHAR(150)
AS

BEGIN

--DROP TABLE IF EXISTS #tblUserSessionDetails
--DROP TABLE IF EXISTS #tblUserIds
--DROP TABLE IF EXISTS #tblFilteredUserIds
--DROP TABLE IF EXISTS #tblTempSessionsTable

DECLARE @UdfSummaryColumnName AS NVARCHAR(MAX)
DECLARE @Query AS NVARCHAR(MAX)
DECLARE @totalCount INT

SET @timezoneOffsetInMins = @timezoneOffsetInMins * -1

SELECT @UdfSummaryColumnName = ISNULL(@UdfSummaryColumnName + ',','')
+ columnName
FROM (SELECT Field_Id, case when Field_Type = 'String' then 'Field_Value_' + cast(Field_ID as varchar(10)) else 'List_Item_Value_' + cast(Field_ID as varchar(10)) end + ' as [' +  IIF(ISNULL(@isReport,0) = 0, REPLACE(Field_Name,' ','_'),Field_Name) + ']' as columnName FROM Organisation_Meta_Data_Definitions) AS columnNames

CREATE TABLE #tblUserSessionDetails
(
	User_Id INT,
	TimeSpent INT,
	Webcount INT,
	Appcount INT,
	LastLoginTime DATETIME
)

CREATE TABLE #tblTempSessionsTable
(
	userId INT,
	UserName NVARCHAR(200),
	UserFullName NVARCHAR(500),
	UserStatus NVARCHAR(100)
)

CREATE TABLE #tblUserIds
(
	User_Id INT
)
CREATE TABLE #tblFilteredUserIds
(
	User_Id INT
)
insert into #tblFilteredUserIds
	SELECT User_Id FROM dbo.GetAllAllowedUserIdsForAdminAccess(@adminUserId)

DECLARE @allowedUserCount INT = (SELECT COUNT(user_Id) FROM #tblFilteredUserIds);

IF(@allowedUserCount = 0)
BEGIN
insert into #tblFilteredUserIds
  SELECT DISTINCT User_ID from User_Sessions where Login_Time >= @startTime and Login_Time <= @endTime
  UNION ALL
  SELECT DISTINCT User_ID from User_Sessions_DELETED where Login_Time >= @startTime and Login_Time <= @endTime
END


IF @orderBy is null
	SET @orderBy = 'UserFullName'

IF @orderByType is null
	SET @orderByType = 'asc'

IF @isReport = 1
BEGIN
	SET @fetchCount = null
	SET @orderBy = 'User Name'
	SET @orderByType = 'asc'
	SET @fetchTotalCount = 0
END
IF @fetchTotalCount = 1 and @offset = 0
BEGIN
	SET @totalCount =
	(
		select COUNT(DISTINCT User_Sessions.User_Id) from Users
		inner join User_Sessions on Users.User_Id = User_Sessions.User_Id
		inner join #tblFilteredUserIds on User_Sessions.User_Id = #tblFilteredUserIds.User_Id
		where Login_Time >= @startTime and Login_Time <= @endTime
	) 
	+ 
	(
		select COUNT(DISTINCT User_Sessions_DELETED.User_Id) from Users_DELETED
		inner join User_Sessions_DELETED on Users_DELETED.User_Id = User_Sessions_DELETED.User_Id
		inner join #tblFilteredUserIds on User_Sessions_DELETED.User_Id = #tblFilteredUserIds.User_Id
		where Login_Time >= @startTime and Login_Time <= @endTime
	)
END

INSERT INTO #tblTempSessionsTable
select
distinct Users.User_Id as userId,
User_Name as UserName,
CONCAT(First_Name,' ',Last_Name) as UserFullName,
case when User_Status = 1 then 'Active' when User_Status = 2 then 'Inactive' when User_Status = 3 then 'Locked' else 'Active' end as UserStatus
from
Users
inner join User_Sessions on Users.User_Id = User_Sessions.User_Id
inner join #tblFilteredUserIds on User_Sessions.User_Id = #tblFilteredUserIds.User_Id
where Login_Time >= ''+ cast(@startTime as varchar(100)) + '' and Login_Time <= '' + cast(@endTime as varchar(100)) + ''

UNION ALL

select
distinct Users_DELETED.User_Id as userId,
User_Name as UserName,
CONCAT(First_Name,' ',Last_Name) as UserFullName,
case when User_Status = 1 then 'Active' when User_Status = 2 then 'Inactive' when User_Status = 3 then 'Locked' else 'Active' end as UserStatus
from
Users_DELETED
inner join User_Sessions_DELETED on Users_DELETED.User_Id = User_Sessions_DELETED.User_Id
inner join #tblFilteredUserIds on User_Sessions_DELETED.User_Id = #tblFilteredUserIds.User_Id
where Login_Time >= ''+ cast(@startTime as varchar(100)) + '' and Login_Time <= '' + cast(@endTime as varchar(100)) + ''

-- Based on the order by we select the necessary userids and do the whole computation for the selected userIds only. This will avaoid doing all computations for all users.
IF @orderBy not in ('TimeSpent','Webcount','Appcount','LastLoginTime') and  ISNULL(@isReport,0) = 0
BEGIN
	IF @orderBy in ('UserId','UserName','UserFullName','UserStatus')
	BEGIN
		SET @Query = N'
		insert into #tblUserIds
		select userId from
		(
			select * from #tblTempSessionsTable
			ORDER BY [' + ISNULL(@orderBy,'userFullName') + '] '  + ISNULL(@orderByType,'Asc')  + '
			OFFSET ' + ISNULL(cast(@offset as varchar(20)),'0') + ' ROWS
			FETCH NEXT ' +ISNULL(cast(@fetchCount as varchar(20)),'2000000000')  + ' ROWS ONLY
		)a
		'

		EXEC(@Query)
	END
	ELSE
	BEGIN
		SET @Query = N'
		insert into #tblUserIds
		select User_Id from
		(
			select * from #tblTempSessionsTable
			ORDER BY [' + ISNULL(@orderBy,'userFullName') + '] '  + ISNULL(@orderByType,'Asc')  + ',UserFullName
			OFFSET ' + ISNULL(cast(@offset as varchar(20)),'0') + ' ROWS
			FETCH NEXT ' +ISNULL(cast(@fetchCount as varchar(20)),'2000000000')  + ' ROWS ONLY
		)a
		'
		EXEC(@Query)
	END
END
ELSE IF @orderBy in ('TimeSpent','Webcount','Appcount') and  ISNULL(@isReport,0) = 0
BEGIN
	SET @Query = N'
	insert into #tblUserIds
	select userId from
	(
		select * from #tblTempSessionsTable
		ORDER BY [' + ISNULL(@orderBy,'userFullName') + '] '  + ISNULL(@orderByType,'Asc')  + '
		OFFSET ' + ISNULL(cast(@offset as varchar(20)),'0') + ' ROWS
		FETCH NEXT ' +ISNULL(cast(@fetchCount as varchar(20)),'2000000000')  + ' ROWS ONLY
	)a
	'
	EXEC(@Query)
END
ELSE IF @orderBy = 'LastLoginTime'
BEGIN
	SET @Query = N'
	insert into #tblUserIds
	select * from #tblTempSessionsTable
	ORDER BY MAX(Login_Time) '  + ISNULL(@orderByType,'Asc')  + '
	OFFSET ' + ISNULL(cast(@offset as varchar(20)),'0') + ' ROWS
	FETCH NEXT ' +ISNULL(cast(@fetchCount as varchar(20)),'2000000000')  + ' ROWS ONLY
	'
	EXEC(@Query)
END
ELSE
BEGIN
	insert into #tblUserIds
	select Users.User_Id from Users
	inner join #tblFilteredUserIds on Users.User_Id = #tblFilteredUserIds.User_Id
	UNION ALL
	select Users_DELETED.User_Id from Users_DELETED
	inner join #tblFilteredUserIds on Users_DELETED.User_Id = #tblFilteredUserIds.User_Id
END

insert into #tblUserSessionDetails
select
User_Sessions.User_Id,
SUM(DATEDIFF(MINUTE,Login_Time,Logout_Time)),
COUNT(case when LOWER(Browser_Details) not like '%disprzapp%' then 1 else null end),
COUNT(case when LOWER(Browser_Details) like '%disprzapp%' then 1 else null end),
MAX(Login_Time) as LastLoginTime
from
User_Sessions
inner join #tblUserIds on User_Sessions.User_Id = #tblUserIds.User_Id
where Login_Time >= @startTime and Login_Time <= @endTime
group by User_Sessions.User_Id

UNION ALL

select
User_Sessions_DELETED.User_Id,
SUM(DATEDIFF(MINUTE,Login_Time,Logout_Time)),
COUNT(case when LOWER(Browser_Details) not like '%disprzapp%' then 1 else null end),
COUNT(case when LOWER(Browser_Details) like '%disprzapp%' then 1 else null end),
MAX(Login_Time) as LastLoginTime
from
User_Sessions_DELETED
inner join #tblUserIds on User_Sessions_DELETED.User_Id = #tblUserIds.User_Id
where Login_Time >= @startTime and Login_Time <= @endTime
group by User_Sessions_DELETED.User_Id


SET @Query = N'
select '
+ IIF(ISNULL(@fetchTotalCount,0) = 1 and @offset = 0, cast(@totalCount as varchar(10)) + ' as TotalCount,','')
+ IIF(ISNULL(@isReport,0) = 0, 'Users.User_Id as userId,','') + '
CONCAT(First_Name,'' '',Last_Name) as ' + IIF(ISNULL(@isReport,0) = 0, 'userFullName','[User Name]') + ',
User_Name as ' + IIF(ISNULL(@isReport,0) = 0, 'userName','[User Id]') + ',
case when User_Status = 1 then ''Active'' when User_Status = 2 then ''Inactive'' when User_Status = 3 then ''Locked'' else ''Active'' end as ' + IIF(ISNULL(@isReport,0) = 0, 'userStatus','[User Status]') + ',
TimeSpent as ' + IIF(ISNULL(@isReport,0) = 0, 'TimeSpent','[Time Spent (in mins)]') + ',
Webcount as ' + IIF(ISNULL(@isReport,0) = 0, 'Webcount','[# Web sign-ins]') + ',
Appcount as ' + IIF(ISNULL(@isReport,0) = 0, 'Appcount','[# App sign-ins]') + ',
CAST(SWITCHOFFSET(LastLoginTime,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS DATETIME) as ' + IIF(ISNULL(@isReport,0) = 0, 'LastLoginTime','[Recent Login Date]') + ',
' + @UdfSummaryColumnName + '
from
Users
inner join #tblUserSessionDetails on Users.User_Id = #tblUserSessionDetails.User_Id
left join UDF_Summary on Users.User_Id = UDF_Summary.User_Id ' +
' UNION ALL 
select '
+ IIF(ISNULL(@fetchTotalCount,0) = 1 and @offset = 0, cast(@totalCount as varchar(10)) + ' as TotalCount,','')
+ IIF(ISNULL(@isReport,0) = 0, 'Users_DELETED.User_Id as userId,','') + '
CONCAT(First_Name,'' '',Last_Name) as ' + IIF(ISNULL(@isReport,0) = 0, 'userFullName','[User Name]') + ',
User_Name as ' + IIF(ISNULL(@isReport,0) = 0, 'userName','[User Id]') + ',
''Deleted'' as ' + IIF(ISNULL(@isReport,0) = 0, 'userStatus','[User Status]') + ',
TimeSpent as ' + IIF(ISNULL(@isReport,0) = 0, 'TimeSpent','[Time Spent (in mins)]') + ',
Webcount as ' + IIF(ISNULL(@isReport,0) = 0, 'Webcount','[# Web sign-ins]') + ',
Appcount as ' + IIF(ISNULL(@isReport,0) = 0, 'Appcount','[# App sign-ins]') + ',
CAST(SWITCHOFFSET(LastLoginTime,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS DATETIME) as ' + IIF(ISNULL(@isReport,0) = 0, 'LastLoginTime','[Recent Login Date]') + ',
' + @UdfSummaryColumnName + '
from
Users_DELETED
inner join #tblUserSessionDetails on Users_DELETED.User_Id = #tblUserSessionDetails.User_Id
left join UDF_Summary on Users_DELETED.User_Id = UDF_Summary.User_Id
ORDER BY [' + ISNULL(@orderBy,'userFullName') + '] '  + ISNULL(@orderByType,'Asc')  + IIF(@orderBy not in ('userFullName','User Name'), ',userFullName ','')


EXEC(@Query)

END

GO
---- End of Script 8


/****** Object:  View [dbo].[Modules_View]    Script Date: 1/30/2020 2:44:02 PM ******/
DROP VIEW [dbo].[Modules_View]
GO
/****** Object:  View [dbo].[Modules_View]    Script Date: 1/30/2020 2:44:02 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO


CREATE VIEW [dbo].[Modules_View] AS      

SELECT 
  P.Program_Id,    
  P.Program_name,    
  M.Skill_Id,    
  S.Skill_Name,    
  M.Module_Id,    
  M.Module_Name,    
  Module_Description,    
  MT.Type_Name Module_Type,  
  M.Search_Keywords,
  M.Search_Priority,
  CASE
  when M.Module_Type=3  THEN     
	   (SELECT  Partner_Name FROM MOOC_PARTNERS     
	   WHERE Partner_Id in (SELECT Partner_Id from MOOC_Course_Catalog    
	   where MOOC_Course_ID = M.Module_LessonId))      
  WHEN M.Module_Type=1 and ltrim(rtrim(isnull(M.Module_Metadata, ''))) != '' THEN     
   isnull((Select Partner_Name from MOOC_Partners where Partner_Id = JSON_VALUE(M.Module_Metadata,'$.moduleCourseType')), isnull(MT.pluralForm, MT.type_name))
  ELSE isnull(MT.pluralForm, MT.type_name)
  END AS Partner_Name,
  U.UDF_Associations AS UDF_Associations,
  MF.UDF_Fields_With_Restriction AS UDF_Fields_With_Restriction,
  CASE
  WHEN  ISJSON(Module_Metadata) = 1 AND JSON_VALUE(Module_Metadata, '$.targetAudienceFor') = 2 THEN
		0
	ELSE
		1
	END AS Check_Learner_Discoverability, 
  MTAG.Module_Tags,
  MTAG.Primary_Module_Tags,
  MTAG.Secondary_Module_Tags,
  CASE
  --A Module is searchable provided
  --1. It is a published classroom module and Allow_Self_Enrollment is True and the classroom is self enrollable
  --	For a classroom to be self enrollable there should be a batch record in Module_Batches which
  --	should either be a nomination batch with future registrationClosingDate and having infinite waitlist or waitlistCapacity > current waitlistedUsersCount
  --	or for normal batch both batchEndDate and registrationClosingDate should be future date
  --	and either enrollment type is "always waitlist" having infinite waitlist or waitlistCapacity > current waitlistedUsersCount
  --	or if enrollment type is "enroll if capacity available" having infinite capacity or capacity > confirmed participant count
  --2. It is either a Live Module or published non-classroom Module having Allow_Self_Enrollment set to true
  WHEN M.Module_Type = 4 and M.Module_State in (2,4) and M.Allow_Self_Enrollment = 1 and 
	EXISTS (
		Select distinct moduleId from (
			Select Module_Id as moduleId,
			Batch_Id as batchId,
			Batch_MetaData as batchMeta,
			CASE
			WHEN JSON_VALUE(Batch_MetaData,'$.registrationClosingDate') IS NOT NULL AND JSON_VALUE(Batch_MetaData,'$.registrationClosingDate') != ''
			THEN
			JSON_VALUE(Batch_MetaData,'$.registrationClosingDate')
			ELSE NULL END as registrationClosingDate,
			JSON_VALUE(Batch_MetaData,'$.allowedEnrollmentType') as allowedEnrollmentType,
			CAST(JSON_VALUE(Batch_MetaData,'$.allowWaitList') AS BIT) as allowWaitList,
			JSON_VALUE(Batch_MetaData,'$.capacity') AS capacity,
			JSON_VALUE(Batch_MetaData,'$.waitlistCapacity') AS waitlistCapacity,
			CAST(JSON_VALUE(Batch_MetaData,'$.isNominationBatch') AS BIT) AS isNominationBatch,
			Batch_End_Date as batchEndDate,
			ISNULL(waitlistedUsersCount, 0) waitlistedUsersCount,
			ISNULL(confirmedUsersCount, 0) confirmedUsersCount
			from Module_Batches 
			left join (
				Select Batch_Id as Classroom_Batch_Id, 
					SUM(
						CASE 
						WHEN Batch_user_status = 2 THEN 1
						ELSE 0
						END
					) as waitlistedUsersCount,
					SUM(
						CASE 
						WHEN Batch_user_status = 1 THEN 1
						ELSE 0
						END 
					) as confirmedUsersCount
				From Classroom_Module_Users
				Where Batch_user_status in (1, 2)
				Group By Batch_Id
			) as b on b.Classroom_Batch_Id = Batch_Id
			where Module_Id = M.Module_ID
			AND Batch_Status != 3
			AND Batch_MetaData IS NOT NULL 
			AND LEN(Batch_MetaData) > 0 
			AND ISJSON(Batch_MetaData) > 0
		  ) as module_batches
		  where 
		  (
				-- Nomination Batches--
			  (
				 isNominationBatch = 1
				 AND
				 ISNULL(registrationClosingDate, cast(0 as datetime)) > GETUTCDATE()
				 AND
				 (ISNULL(waitlistCapacity, 0) = 0 OR waitlistCapacity > waitlistedUsersCount)
			  )
			  OR
			  -- Normal Batches --
			  (
				  ISNULL(registrationClosingDate, cast(0 as datetime)) > GETUTCDATE()
				  AND 
				  ISNULL(batchEndDate, cast(0 as datetime)) > GETUTCDATE()
				  AND 
				  (
					 (
						  allowedEnrollmentType = 0
						  AND
						  (
							allowWaitList = 1
							AND 
							(
								(ISNULL(capacity, 0) = 0 OR capacity > confirmedUsersCount)
								OR
								(ISNULL(waitlistCapacity, 0) = 0 OR waitlistCapacity > waitlistedUsersCount)
							)
						  )	
						  OR
						  (
							allowWaitList = 0
							AND 
							(ISNULL(capacity, 0) = 0 OR capacity > confirmedUsersCount)
						  )
					)
					OR
					(
							allowedEnrollmentType = 1
							AND
							(ISNULL(waitlistCapacity, 0) = 0 OR waitlistCapacity > waitlistedUsersCount)
					)
				)
			)
		)
	) THEN
	1
  WHEN ( M.Module_Type = 2 or (M.Module_State in (2,4) AND M.Module_Type != 4)) and M.Allow_Self_Enrollment = 1 THEN
	1
  ELSE 0
  END AS Is_Learner_Searchable,
  CASE 
  WHEN M.Module_Type = 2 AND 
	   (M.Module_Metadata IS NOT NULL AND LEN(M.Module_Metadata) > 0) AND ISJSON(M.Module_Metadata) > 0  AND ISNULL(JSON_VALUE(M.Module_Metadata,'$.scheduledDate'), '') != ''
  THEN 1
  ELSE 
	CASE 
	WHEN M.Module_State in (2,4) THEN 
	1
	ELSE 0
	END
  END 	AS Is_Trainer_Searchable,		
  (
	select concat('[', string_agg(module_dates, ','), ']') from (
		select distinct  
			CASE
			WHEN Batch_Start_date is null and Batch_End_Date is not null THEN
				concat('"',FORMAT(Batch_End_date, 'yyyyMM'),'"')
			WHEN Batch_Start_date is not null and Batch_End_Date is null THEN
				concat('"',FORMAT(Batch_Start_date, 'yyyyMM'),'"')
			WHEN Batch_Start_date is null and Batch_End_Date is null THEN
				null
			WHEN FORMAT(Batch_Start_date, 'yyyyMM') = FORMAT(Batch_End_date, 'yyyyMM') THEN
				concat('"',FORMAT(Batch_Start_date, 'yyyyMM'),'"')
			ELSE
				concat('"',FORMAT(Batch_Start_date, 'yyyyMM') ,'"')
			END as Module_Dates,
			Module_Id
		from module_batches
		where module_id = M.module_id
	) MD group by module_id
  ) Module_Dates,
  M.Updated_On,
  CASE
  WHEN B.Batch_Count is null AND M.Module_Type = 4 THEN
	datefromparts(1970, 1, 1)
  WHEN B.Batch_End_Date_Count != B.Batch_Count AND M.Module_Type = 4 THEN
	null
  ELSE
	B.Batch_End_Date
  END AS Batch_End_Date,
  M.Module_Author,
  isnull(ma.Self_Enrollment_Count, 0) Self_Enrollment_Count,
  ma.Enrolled_User_Ids,
  CASE
  -- other than MOOC courses all will have multi lingual activities
  WHEN M.Module_Type != 3 THEN
	(
		select concat('[', ISNULL(string_agg(concat('"',ISNULL(ActivityLanguages.language_code, 'en'),'"'), ','), '"en"'), ']') from
		(
			select distinct JSON_VALUE(mapping_meta_data, '$.contentLanguage') language_code from Module_Activities_Mapping 
			where module_id = M.Module_ID
		) as ActivityLanguages
	)
  WHEN ltrim(rtrim(isnull(M.Module_Metadata, ''))) != '' AND ISJSON(ltrim(rtrim(isnull(M.Module_Metadata, '')))) = 1 THEN
	concat('["', isnull(JSON_VALUE(M.Module_Metadata, '$.language'), 'en'), '"]')
  ELSE
	'["en"]'
  END AS Languages,

  CASE 
  WHEN m.Module_Type = 1 or m.Module_Type = 3 THEN 
	cast(NULLIF(Module_Est_Time,0) as float)
  WHEN m.Module_Type = 4 THEN 
	cast(B.Estimated_Duration as float)
  WHEN m.Module_Type = 2 and Module_Metadata is not null and Module_Metadata <> '''' and ISJSON(Module_Metadata) > 0 THEN 
	cast(NULLIF(cast(COALESCE(JSON_VALUE(Module_Metadata,'$.actualSessionDuration'), JSON_VALUE(Module_Metadata,'$.sessionDuration')) as decimal(18,2)),0) as float)
  ELSE 
	null 
  END as Estimated_Duration,

  CASE 
  WHEN m.Module_Type = 2 and Module_Metadata is not null and Module_Metadata <> '''' and ISJSON(Module_Metadata) > 0 THEN  -- for Live take the session scheduled date
	cast(JSON_VALUE(m.Module_Metadata, '$.scheduledDate') as datetime2)
  WHEN m.Module_Type = 4 THEN --for ILT module take the latest batch date
	ISNULL(B.Batch_Start_date, B.Batch_End_date)
  ELSE
	m.Module_Publish_Date
  END as Module_Publish_Date,

  CASE
  WHEN m.Module_Type = 1 and Module_Metadata is not null and Module_Metadata <> '''' and ISJSON(Module_Metadata) > 0 THEN
	--check if lock due date is enabled
	IIF((CAST(ISNULL(JSON_VALUE(m.Module_Metadata, '$.isFixedDueDate'), 0) as bit) = 1 AND CAST(ISNULL(JSON_VALUE(m.Module_Metadata,'$.isDueLockNeeded'),0) as bit) = 1), m.Module_Due_date, null)
  ELSE
	null
  END as Fixed_Due_Date

FROM Modules M
inner join Skills S on S.Skill_ID = m.Skill_Id
inner join Programs p on S.Program_Id = P.Program_Id
left join (
	select module_id,
	concat('[', string_agg(CONCAT('"',field_id,':', list_item_id,'"'), ','), ']') UDF_Associations
	from Module_User_Defined_Field_Associations
	group by module_id
) U on M.Module_ID = U.Module_Id 
LEFT JOIN (
	select module_id, concat('[', string_agg(concat('"',field_id,'"'), ','), ']') UDF_Fields_With_Restriction from 
	(
		select distinct field_id, module_id from Module_User_Defined_Field_Associations
	) Module_Field_With_Restriction
	group by module_id
) MF on M.Module_Id = MF.Module_id
LEFT JOIN (
	select	module_id, 
			concat('[', string_agg(CONCAT('"', MT.Tag_Id,'"'), ','), ']') Module_Tags,
			concat('[', string_agg(IIF(MT.Is_Primary = 1, CONCAT('"', MT.Tag_Name,'"'), null), ','), ']') Primary_Module_Tags,
			concat('[', string_agg(IIF(MT.Is_Primary = 1, null, CONCAT('"', MT.Tag_Name,'"')), ','), ']') Secondary_Module_Tags
	from Module_Tag_Mapping MTM
	join Module_Tags MT on MT.Tag_Id = MTM.Tag_id
	group by module_id
) MTAG on M.Module_Id = MTAG.Module_Id
LEFT JOIN (
	select modules.Module_Id, 
		max(batch_end_date) Batch_End_Date, 
		max(batch_start_date) Batch_Start_Date,
		count(*) batch_count,
		count(batch_end_date) batch_end_date_count,
		(sum(NULLIF(dbo.GetEstimatedDurationForClassroom(modules.Module_Id, batch_id, tzone.[value],cast(fdhrs.[value] as varchar(10))),0)) / count(1)) Estimated_Duration
	from module_batches, modules 
	left join (
		select setting_value [value] from Application_Settings where Setting_Id = 13
	) tzone on 1 = 1
	left join (
		select cast(JSON_Value(Setting_Value,'$.classroomModuleConfig.fullDayHours') as DECIMAL) [value] from Application_Settings where Setting_Id = 44 and Setting_Value is not null and Setting_Value <> '' and ISJSON(Setting_Value) > 0
	) as fdhrs on 1 = 1
	where module_batches.module_id = modules.module_id
	and module_type = 4
	and Batch_Status in (
		2, --published
		3, --completed
		4 --republished
	)
	group by modules.Module_Id
) B on M.Module_Id = B.Module_Id
inner join (
	select en_terminology.*, MT.* from (
		select Type_Id, Type_Name,
		CASE
			WHEN TYPE_ID = 1 THEN
				'term_selfpaced_module'
			WHEN TYPE_ID = 2 THEN
				'term_live_module'
			WHEN TYPE_ID = 3 THEN
				'term_mooc_module'
			WHEN TYPE_ID = 4 THEN
				'term_classroom_module'
			END as item_identifier
		from constants_module_types ) MT
	left join (
		select en_terminology.* from Organization_Information O
		cross apply
		openjson(O.terminology_information) as terminologies
		cross apply 
		openjson(terminologies.[value]) 
		with (
			itemIdentifier nvarchar(200),
			itemName nvarchar(200),
			pluralForm nvarchar(200)
		) as en_terminology
		where [key] = 'en'
	) as en_terminology on MT.item_identifier = en_terminology.itemIdentifier
) MT on M.Module_Type = Mt.Type_Id
left join (
	select sum(
			 case 
			 when Enrollment_Type = 2 then
				1
			 else 0 end
			) Self_Enrollment_Count, 
		   Module_Id,
		   -- casting has to be done if not then 
		   -- EntityFramework takes the maximum length of column values
		   -- instead of taking varchar(MAX)
		   concat('[', string_agg(concat('"', cast(User_Id as nvarchar(max)), '"'), ','), ']') Enrolled_User_Ids,
		   max(Audience_Metadata) Audience_Metadata
	from Module_Audiences
	group by Module_ID
) ma on m.Module_ID = ma.Module_ID
GO
---- End of Script 9


-- Disable Add Skills Button
WITH cte AS (
	SELECT *
	FROM Application_Settings
	CROSS APPLY OPENJSON(Setting_Value,'$.learnerLandingPage.default.widgets') s
	WHERE Setting_Id = 34
	AND (JSON_VALUE(s.value, '$.componentId') = 'skillsView' OR JSON_VALUE(s.value, '$.componentId') = 'categorizedSkillsView')
)
UPDATE cte
SET Setting_Value = JSON_MODIFY(Setting_Value, '$.learnerLandingPage.default.widgets[' + cte.[key] + '].disableAddSkills', CAST(0 as BIT))
GO

-- Disable Program Category Column
WITH cte AS (
	SELECT *
	FROM Application_Settings
	CROSS APPLY OPENJSON(Setting_Value,'$.learnerLandingPage.default.widgets') s
	WHERE Setting_Id = 34
	AND (JSON_VALUE(s.value, '$.componentId') = 'skillsView' OR JSON_VALUE(s.value, '$.componentId') = 'categorizedSkillsView')
)
UPDATE cte
SET Setting_Value = JSON_MODIFY(Setting_Value, '$.learnerLandingPage.default.widgets[' + cte.[key] + '].disableProgramCategoryColumn', CAST(0 as BIT))
GO
---- End of Script 10


IF NOT EXISTS(Select TOP 1 * FROM Constants_Email_Types Where Email_Type_Id = 77)
BEGIN
INSERT INTO Constants_Email_Types VALUES (77,'When a {term_learner_1} self-enrols to a {term_selfpaced_module_1}',
'https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/SelfPacedModuleSelfenrollmentNotification.html',
'skillName,learnerName,selfpacedModuleName,courseTypeName,dueDate,moduleDescription,moduleTerminology',
'Enrolled to - {{selfpacedModuleName}}!!',
'Dear {{learnerName}},<br/><br/>Thank you for enrolling to the {{moduleTerminology}} <b>''{{selfpacedModuleName}}''</b> under the {{courseTypeName}} <b>{{skillName}}</b>.',
'Please complete the {{moduleTerminology}} by {{dueDate}}.<br/><br/>Happy Learning!',
'https://heuristixapac.blob.core.windows.net/skilltronassets/logo/Learntron_200px.png',
'{"category":"{term_selfpaced_module_1}","categoryOrder":2}',NULL)
END
---- End of Script 11


IF COL_LENGTH('Learner_Activity_Completion', 'Activity_Result') IS NULL
BEGIN
	ALTER TABLE Learner_Activity_Completion
	ADD Activity_Result NVARCHAR(20)
END
GO

IF COL_LENGTH('Learner_Activity_Completion_DELETED', 'Activity_Result') IS NULL
BEGIN
	ALTER TABLE Learner_Activity_Completion_DELETED
	ADD Activity_Result NVARCHAR(20)
END
GO
---- End of Script 12


IF COL_LENGTH('Journey_Modules', 'Added_On') IS NULL
BEGIN
	ALTER TABLE Journey_Modules 
    ADD Added_On DATETIME NULL
END

IF COL_LENGTH('Journey_Modules_DELETED', 'Added_On') IS NULL
BEGIN
	ALTER TABLE Journey_Modules_DELETED 
    ADD Added_On DATETIME NULL
END
GO

UPDATE Journey_Modules
SET Added_On = 
    (
        SELECT TOP 1 Updated_On
        FROM Journey_Users
        WHERE Journey_Id = Journey_Modules.Journey_Id
        ORDER BY Updated_On ASC
    )
WHERE Added_On IS NULL
    AND EXISTS 
        (
            SELECT TOP 1 *
            FROM Journey_Users
            WHERE Journey_Id = Journey_Modules.Journey_Id
        )

GO
---- End of Script 13


IF COL_LENGTH('Journey_Modules', 'Added_On') IS NULL
BEGIN
	ALTER TABLE Journey_Modules 
    ADD Added_On DATETIME NULL
END

IF COL_LENGTH('Journey_Modules_DELETED', 'Added_On') IS NULL
BEGIN
	ALTER TABLE Journey_Modules_DELETED 
    ADD Added_On DATETIME NULL
END
GO

UPDATE Journey_Modules
SET Added_On = 
    (
        SELECT TOP 1 Updated_On
        FROM Journey_Users
        WHERE Journey_Id = Journey_Modules.Journey_Id
        ORDER BY Updated_On ASC
    )
WHERE Added_On IS NULL
    AND EXISTS 
        (
            SELECT TOP 1 *
            FROM Journey_Users
            WHERE Journey_Id = Journey_Modules.Journey_Id
        )

GO
---- End of Script 14


SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO

-- ======================================================
-- Author:      Arun Jayaraman
-- Create Date: 22nd March 2021
-- Description: Gets learner time spent summary analytics
-- ======================================================
CREATE OR ALTER PROCEDURE [dbo].[GetLearnerTimeSpentSummaryAnalytics]
(
    @udfFilterJson NVARCHAR(MAX),
    @offset INT,
    @fetchCount INT,
    @adminUserId INT,
    @firstName NVARCHAR(100),
    @lastName NVARCHAR(100),
    @userName NVARCHAR(150),
    @email NVARCHAR(150),
    @userStatus INT,
    @orderBy NVARCHAR(50),
    @orderByType NVARCHAR(50),
    @fromTimePeriod DATETIME,
    @toTimePeriod DATETIME,
    @searchText NVARCHAR(150),
    @isReport BIT,
	@includeTotalCount BIT,
    @outputColumnNames NVARCHAR(MAX) = ''
)
AS
BEGIN
    set @fromTimePeriod = ISNULL(@fromTimePeriod, DATEADD(DAY, -30, GETUTCDATE()));
    set @toTimePeriod = ISNULL(@toTimePeriod, GETUTCDATE());

    declare @totalCount bigint = 0;
    declare @udfSummaryColumn nvarchar(max);
    declare @udfSummaryColumnWithAlias nvarchar(max);
    declare @subAdminFilter nvarchar(max);

    declare @whereQuery nvarchar(max) = '';
    declare @query nvarchar(max);
    declare @isGo1Available bit = (select cast(isnull(JSON_VALUE(Setting_Value,'$.webEntitlements.isGo1Enabled'), 0) as bit)
    from Application_Settings
    where  Setting_Id = 33);
    declare @isArtifactAvailable bit = iif(exists (select 1 from Application_Settings where Setting_Id = 44 and JSON_VALUE(Setting_Value, '$.artifactModuleConfig.enabled') = 'true'), 1, 0);

    declare @moduleTerminology VARCHAR(300) = (select PluralForm
    from Terminology_View
    where ItemIdentifier = 'term_module' and Language = 'en')
    declare @artifactTerminology VARCHAR(300) = (select PluralForm
    from Terminology_View
    where ItemIdentifier = 'term_artefact' and Language = 'en')
    declare @spTerminology VARCHAR(300) = (select PluralForm
    from Terminology_View
    where ItemIdentifier = 'term_selfpaced_module' and Language = 'en')
    declare @iltTerminology VARCHAR(300) = (select PluralForm
    from Terminology_View
    where ItemIdentifier = 'term_classroom_module' and Language = 'en')
    declare @moocTerminology VARCHAR(300) = (select PluralForm
    from Terminology_View
    where ItemIdentifier = 'term_mooc_module' and Language = 'en')

    declare @artifactTimeSpentAlias VARCHAR(300) = iif(@isReport = 1, '[Time Spent On ' + @artifactTerminology + ' (mins)]', 'timeSpentArtifacts')
    declare @iltPrePostTimeSpentAlias VARCHAR(300) = iif(@isReport = 1, '[Time Spent On ' + @iltTerminology + ' Materials (mins)]', 'timeSpentILTPrePostReads')
    declare @iltTimeSpentAlias VARCHAR(300) = iif(@isReport = 1, '[Time Spent On ' + @iltTerminology + ' (mins)]', 'timeSpentILT')
    declare @spTimeSpentAlias VARCHAR(300) = iif(@isReport = 1, '[Time Spent On ' + @spTerminology + ' (mins)]', 'timeSpentSP')
    declare @go1TimeSpentAlias VARCHAR(300) = iif(@isReport = 1, '[Time Spent On Go1 ' + @moduleTerminology + ' (mins)]', 'timeSpentGo1')
    declare @moocTimeSpentAlias VARCHAR(300) = iif(@isReport = 1, '[Time Spent On ' + @moocTerminology + ' (mins)]', 'timeSpentMooc')
    declare @totalTimeSpentHeaderAlias VARCHAR(300) = iif(@isReport = 1, '[Total Time Spent (mins)]', 'totalTimeSpent')
    declare @userIdHeaderAlias VARCHAR(300) = iif(@isReport = 1, '[User ID]', 'userId')
    declare @userNameHeaderAlias VARCHAR(300) = iif(@isReport = 1, '[User Name]', 'userName')
    declare @emailHeaderAlias VARCHAR(300) = iif(@isReport = 1, '[Email]', 'email')
    declare @userStatusAlias VARCHAR(300) = iif(@isReport = 1, '[User Status]', 'userStatus')

CREATE TABLE #tblTimeSpentQueries
(
    header nvarchar(200),
    column_name nvarchar(200),
    query nvarchar(max)
)

CREATE TABLE #tblSummaryReport
(
    User_Id int,
    Time_Spent_Artifact decimal(18, 2),
    Time_Spent_ILT_PrePostReads decimal(18, 2),
    Time_Spent_ILT decimal(18, 2),
    Time_Spent_SP decimal(18, 2),
    Time_Spent_Go1 decimal(18, 2),
    Time_Spent_Mooc decimal(18, 2),
    Total_Time_Spent decimal(18, 2)
)

    -- default order by field
    SET  @orderBy = ISNULL(@orderBy,'userName')

    -- Sub Admin Filter
    set @whereQuery += iif(@whereQuery <> '', ' and ', '') + isnull(
            (select string_agg(' udf_summary.Field_Value_' + cast(Field_Id as nvarchar(max)) + ' in (' + cast(in_clause as nvarchar(max)) + ')', ' and ')
    from ( select field_id, cast(string_agg(cast(List_Item_Id as nvarchar(max)), ', ') as nvarchar(max)) in_clause
        from Admin_User_Data_Access_Restrictions
        where Admin_user_id = @adminUserId
        group by admin_user_id, field_id
                  ) as tmp)
        , '');

-- udf filter
IF @udfFilterJson is not null
begin
        set @whereQuery += iif(@whereQuery <> '', ' and ', '') + isnull(
                    (
                        select
            string_agg(
                                    case when fieldValue is null
                                             then
                                                 'udf_summary.Field_Value_' + cast(fieldId as varchar(10)) + ' is null '
                                         else
                                                 'udf_summary.Field_Value_' + cast(fieldId as varchar(10)) + ' in ( select Item from dbo.UTIL_SplitString(''' + ISNULL(fieldValue,'null') + ''','','') ' + ')'
                                        end,
                                    ' and '
                                )
        from OPENJSON(@udfFilterJson)
                                      WITH
                                          (
                                          fieldId   NVARCHAR(20)   '$.fieldId',
                                          fieldValue  NVARCHAR(300)  '$.fieldValue'
                                          )as udfFilter
                    )
                , '')
end

    -- first name filter
    if ISNULL(@firstName, '') <> ''
        set @whereQuery += iif(@whereQuery <> '', ' and ', '') + ' Users.First_Name like ''%' + @firstName + '%'''

    -- last name filter
    if ISNULL(@lastName, '') <> ''
        set @whereQuery += iif(@whereQuery <> '', ' and ', '') + ' Users.Last_Name like ''%' + @lastName + '%'''

    -- user name filter
    if ISNULL(@userName, '') <> ''
        set @whereQuery += iif(@whereQuery <> '', ' and ', '') + ' Users.User_Name like ''%' + @userName + '%'''

    -- email filter
    if ISNULL(@email, '') <> ''
        set @whereQuery += iif(@whereQuery <> '', ' and ', '') + ' Users.Email like ''%' + @email + '%'''

    -- user status filter
    if ISNULL(@userStatus, '') <> ''
        set @whereQuery += iif(@whereQuery <> '', ' and ', '') + ' Users.User_Status = ' + cast(@userStatus as nvarchar(10))

    print(@whereQuery)

    if ISNULL(@searchText, '') <> ''
        set @whereQuery += iif(@whereQuery <> '', ' and ', '') + N' 
        (
            Users.First_Name like ''%' + @searchText + '%''
            or Users.Last_Name like ''%' + @searchText + '%''
            or Users.User_Name like ''%' + @searchText + '%''
            or Users.Email like ''%' + @searchText + '%''
        )
        '

    IF isnull(@includeTotalCount, 0) = 1 and isnull(@isReport, 0) <> 1
BEGIN
        set @query = N'
            select @totalCount = count(1) 
            from Users
            inner join UDF_Summary on Users.User_Id = UDF_Summary.User_Id
            ' + iif(@whereQuery <> '', ' where ', '') + @whereQuery;
exec sp_executesql @query, N'@totalCount bigint out', @totalCount out
END

    if @isArtifactAvailable = 1
begin
insert into #tblTimeSpentQueries
(header, column_name, query)
values( @artifactTimeSpentAlias, 'Time_Spent_Artifact', N'
            select user_id, sum(timeSpent) timeSpent
            from 
            (
                select 
                    cast(
                        dbo.MinOfTwo(
                            sum(Learner_Artifact_Analytics.Time_Spent), 
                            1.5 * max(Artifacts.Estimated_Duration_Seconds)
                        ) / 60.0 
                    as decimal(18,2)) as timeSpent,
                    Learner_Artifact_Analytics.User_Id
                from Learner_Artifact_Analytics
                inner join Artifacts on Learner_Artifact_Analytics.Artifact_Id = Artifacts.Artifact_Id
                where Learner_Artifact_Analytics.Viewed_On >= ''' + cast(@fromTimePeriod as varchar(100)) + '''
                and Learner_Artifact_Analytics.Viewed_On <= ''' + cast(@toTimePeriod as varchar(100)) + '''
                group by Artifacts.Artifact_Id, Learner_Artifact_Analytics.User_Id
            ) as tmp
            group by user_id
        ');
end

insert into #tblTimeSpentQueries
(header, column_name, query)
values( @iltPrePostTimeSpentAlias, 'Time_Spent_ILT_PrePostReads', N'
        select user_id, sum(timeSpent) timeSpent
        from 
        (
            select 
                cast(
                    dbo.MinOfTwo(
                        sum(DATEDIFF(second, Learner_Activity_Analytics.start_time, Learner_Activity_Analytics.end_time)), 
                        (2 * MAX(Activities.Estimated_Duration))
                    ) / 60.0
                as decimal(18,2)) timeSpent,
                Learner_Activity_Analytics.User_Id
            from Learner_Activity_Analytics
            inner join Module_Activities_Mapping on Module_Activities_Mapping.Activity_ID = Learner_Activity_Analytics.Activity_Id
            inner join Modules on Modules.Module_ID = Module_Activities_Mapping.Module_Id
            inner join Activities on Activities.Activity_ID = Learner_Activity_Analytics.Activity_Id
            where Learner_Activity_Analytics.start_time >= ''' + cast(@fromTimePeriod as varchar(100)) + '''
            and Learner_Activity_Analytics.start_time <= ''' + cast(@toTimePeriod as varchar(100)) + '''
            and Modules.Module_Type = 4 -- ILT
            group by Activities.Activity_Id, Learner_Activity_Analytics.User_Id
        ) tmp
        group by user_id
    ');


insert into #tblTimeSpentQueries
(header, column_name, query)
values( @iltTimeSpentAlias, 'Time_Spent_ILT', N'
        select user_id, sum(timeSpent) timeSpent
        from 
        (
            select 
                cast(SUM(dbo.GetTimeSpentOnModuleByLearner(Module_Audiences.User_Id, Module_Audiences.Module_ID)) as decimal(18,2)) timeSpent,
                Module_Audiences.User_Id
            FROM Module_Audiences
            INNER JOIN Modules ON Modules.Module_ID = Module_Audiences.Module_ID
            INNER JOIN Module_Batches on Module_Batches.Module_Id = Module_Audiences.Module_ID 
                AND Module_Batches.Batch_Id = JSON_VALUE(Audience_Metadata, ''$.batchId'')
            WHERE Modules.Module_Type = 4
            AND Audience_Metadata IS NOT NULL and Audience_Metadata <> ''''
            and Module_Audiences.Is_Complete = 1
            and Module_Batches.Batch_Start_Date >= ''' + cast(@fromTimePeriod as varchar(100)) + '''
            and Module_Batches.Batch_Start_Date <= ''' + cast(@toTimePeriod as varchar(100)) + '''
            group by Modules.Module_Id, Module_Audiences.User_Id
        ) as tmp
        group by user_id
    ');

insert into #tblTimeSpentQueries
(header, column_name, query)
values( @spTimeSpentAlias, 'Time_Spent_SP', N'
        select user_id, sum(timeSpent) timeSpent
        from 
        (
            select
                cast(dbo.MinOfTwo(
                    sum(DATEDIFF(second, Learner_Activity_Analytics.start_time, Learner_Activity_Analytics.end_time)), 
                    2 * MAX(Activities.Estimated_Duration)
                ) / 60.0 as decimal(18,2)) timeSpent,
                Learner_Activity_Analytics.User_Id
            from Learner_Activity_Analytics
            inner join Module_Activities_Mapping on  Module_Activities_Mapping.Activity_ID = Learner_Activity_Analytics.Activity_Id
            inner join Modules on Modules.Module_ID = Module_Activities_Mapping.Module_Id
            inner join Activities on Activities.Activity_Id = Learner_Activity_Analytics.Activity_Id
            left join Document_Activity_Details on Document_Activity_Details.Activity_Id = Learner_Activity_Analytics.Activity_Id
                and Document_Activity_Details.file_extn=''zip''
                and isnumeric(substring(reverse(Original_File_Url), 4, charindex(''/'', reverse(Original_File_Url)) - 4)) = 1
            where Learner_Activity_Analytics.start_time >= ''' + cast(@fromTimePeriod as varchar(100)) + '''
            and Learner_Activity_Analytics.start_time <= ''' + cast(@toTimePeriod as varchar(100)) + '''
            and Modules.Module_Type=1 -- SP
            and Document_Activity_Details.Activity_Id is null -- ignore go1 courses
            group by Activities.Activity_ID, Learner_Activity_Analytics.User_Id
        ) as tmp
        group by user_id
    ')

    if @isGo1Available = 1
begin
insert into #tblTimeSpentQueries
(header, column_name, query)
values( @go1TimeSpentAlias, 'Time_Spent_Go1', N'
            select user_id, sum(timeSpent) timeSpent
            from 
            (
                select 
                    cast(dbo.MinOfTwo(
                        sum(DATEDIFF(second, Learner_Activity_Analytics.start_time, Learner_Activity_Analytics.end_time)), 
                        2 * MAX(Activities.Estimated_Duration)
                    ) / 60.0 as decimal(18,2)) timeSpent,
                    Learner_Activity_Analytics.User_Id 
                from Learner_Activity_Analytics
                inner join Module_Activities_Mapping on Learner_Activity_Analytics.Activity_ID = Module_Activities_Mapping.Activity_Id
                inner join Activities ON Activities.Activity_ID = Learner_Activity_Analytics.Activity_Id
                inner join Modules on Modules.Module_ID = Module_Activities_Mapping.Module_Id
                inner join Document_Activity_Details on Document_Activity_Details.Activity_Id = Learner_Activity_Analytics.Activity_Id
                where Learner_Activity_Analytics.start_time >= ''' + cast(@fromTimePeriod as varchar(100)) + '''
                and Learner_Activity_Analytics.start_time <= ''' + cast(@toTimePeriod as varchar(100)) + '''
                and Modules.Module_Type=1 -- SP
                and Document_Activity_Details.file_extn=''zip''
                and isnumeric(substring(reverse(Original_File_Url), 4, charindex(''/'', reverse(Original_File_Url)) - 4)) = 1
                group by Activities.Activity_ID, Learner_Activity_Analytics.User_Id
            ) as tmp
            group by user_id
        ');
end

insert into #tblTimeSpentQueries
(header, column_name, query)
values(@moocTimeSpentAlias, 'Time_Spent_Mooc', N'
        select
            cast(sum(
                case when Module_Audiences.Cumulative_Time_Spent > 0 then
                    dbo.MinOfTwo(Module_Audiences.Cumulative_Time_Spent, 2 * Modules.Module_Est_Time)
                else 
                    (Modules.Module_Est_Time * Module_Audiences.Completion_Percentage) / 100.0
                end
            )
            as decimal(18,2)) timeSpent,
            Module_Audiences.User_Id
        from Module_Audiences
        inner join Modules on Modules.Module_ID = Module_Audiences.Module_Id
        where Modules.Module_Type=3 -- MOOC
        and Module_Audiences.Published_On >= ''' + cast(@fromTimePeriod as varchar(100)) + '''
        and Module_Audiences.Published_On <= ''' + cast(@toTimePeriod as varchar(100)) + '''
        group by Module_Audiences.User_Id
    ');

SELECT @udfSummaryColumnWithAlias = ISNULL(@udfSummaryColumnWithAlias + ',','')
    + columnName
	FROM (SELECT Field_Id, case when Field_Type = 'String' then 'Field_Value_' + cast(Field_ID as varchar(10)) else 'List_Item_Value_' + cast(Field_ID as varchar(10)) end + ' as [' + IIF(ISNULL(@isReport,0) = 0, REPLACE(Field_Name,' ','_'),Field_Name) + ']' as columnName FROM Organisation_Meta_Data_Definitions) AS columnNames

SELECT @udfSummaryColumn = ISNULL(@udfSummaryColumn + ',','')
    + columnName
	FROM (SELECT Field_Id, case when Field_Type = 'String' then 'Field_Value_' + cast(Field_ID as varchar(10)) else 'List_Item_Value_' + cast(Field_ID as varchar(10)) end as columnName FROM Organisation_Meta_Data_Definitions) AS columnNames

    if (not exists(select 1
        from #tblTimeSpentQueries
        where header = @orderBy) and @orderBy != @totalTimeSpentHeaderAlias) or isnull(@isReport, 0) = 1
begin
        set @query = N'
            insert into #tblSummaryReport (User_id) 
            select user_id from (
                select 
                    Users.User_Id,
                    Users.User_Name ' + @userIdHeaderAlias + ',
                    Users.First_Name + '' '' + Users.Last_Name ' + @userNameHeaderAlias + ',
                    Users.Email ' + @emailHeaderAlias + ',
                    case
                        when Users.User_Status = 1 then
                            ''Active''
                        when Users.User_Status = 2 then
                            ''Inactive''
                        when Users.User_Status = 3 then
                            ''Locked''
                        when Users.User_Status = 4 then
                            ''Guest''
                        else ''Unknown''
                    end as ' + @userStatusAlias + '
                    ' + iif(isnull(@udfSummaryColumnWithAlias, '') <> '', ' , ' + @udfSummaryColumnWithAlias, '') + '
                from users 
                left join UDF_Summary on Users.User_Id = UDF_Summary.User_Id
                ' + iif(@whereQuery <> '', ' where ', '') + @whereQuery +
                         ' ) tmp ' +
                         iif(@isReport = 1, ' order by [User Name] ',
                             iif(@orderBy = @totalTimeSpentHeaderAlias, '', 'order by [' + @orderBy + '] ' + ISNULL(@orderByType,'asc ') + '
                 OFFSET ' + ISNULL(cast(@offset as varchar(20)),'0') + ' ROWS
                 FETCH NEXT ' +ISNULL(cast(@fetchCount as varchar(20)),'2000000000')  + ' ROWS ONLY'
                                 )
                             )
        exec(@query)
end

    if @orderBy = @totalTimeSpentHeaderAlias
begin
        set @query = N'
            insert into #tblSummaryReport (User_id) 
            select users.user_id 
            from users 
            left join UDF_Summary on Users.User_Id = UDF_Summary.User_Id
            ' + iif(@whereQuery <> '', ' where ', '') + @whereQuery
        exec(@query)
end

    if isnull(@isReport, 0) <> 1 and exists(select 1
        from #tblTimeSpentQueries
        where header = @orderBy)
begin
        set @query = N'
            insert into #tblSummaryReport (user_id, ' + (select column_name
        from #tblTimeSpentQueries
        where header = @orderBy) + ') 
            select users.user_id,  tmp.timeSpent
            from users 
            left join (
                ' + (select query
        from #tblTimeSpentQueries
        where header = @orderBy) + '
            ) tmp on tmp.user_id = users.user_id
            left join UDF_Summary on Users.User_Id = UDF_Summary.User_Id
            ' + iif(@whereQuery <> '', ' where ', '') + @whereQuery +
                         'order by tmp.timeSpent ' + ISNULL(@orderByType,'asc ') + '
            OFFSET ' + ISNULL(cast(@offset as varchar(20)),'0') + ' ROWS
            FETCH NEXT ' +ISNULL(cast(@fetchCount as varchar(20)),'2000000000')  + ' ROWS ONLY'
        exec(@query)
end


    declare @timeSpentQuery nvarchar(max)
    declare @column nvarchar(200) = (select column_name
    from #tblTimeSpentQueries
    where header = @orderBy)

    --loop through other columns and then update the column values
    declare query_cursor cursor for
select column_name, query
from #tblTimeSpentQueries
where header != @orderBy

    open query_cursor

    fetch next from query_cursor into @column, @timeSpentQuery

    while @@FETCH_STATUS = 0
begin
        set @query = N'
            update t1
                set t1.' + @column + ' = t2.timeSpent
            from #tblSummaryReport t1 
            inner join (
            ' + @timeSpentQuery + '
            ) as t2 on t1.user_id = t2.user_id'

        exec(@query)

        fetch next from query_cursor into @column, @timeSpentQuery
end

update #tblSummaryReport
set Total_Time_Spent = ISNULL(Time_Spent_Artifact, 0)
    + ISNULL(Time_Spent_Go1, 0)
    + ISNULL(Time_Spent_ILT, 0)
    + ISNULL(Time_Spent_ILT_PrePostReads, 0)
    + ISNULL(Time_Spent_Mooc, 0)
    + ISNULL(Time_Spent_SP, 0)

    set @query = N'
        select 
            ' + iif(isnull(@includeTotalCount, 0) = 1 and isnull(@isReport, 0) <> 1, cast(@totalCount as nvarchar(200)) + ' as TotalCount,', '') + '
            Users.User_Name ' + @userIdHeaderAlias + ',
            Users.First_Name + '' '' + Users.Last_Name ' + @userNameHeaderAlias + ',
            Users.Email ' + @emailHeaderAlias + ',
            case
                when Users.User_Status = 1 then
                    ''Active''
                when Users.User_Status = 2 then
                    ''Inactive''
                when Users.User_Status = 3 then
                    ''Locked''
                when Users.User_Status = 4 then
                    ''Guest''
                else ''Unknown''
            end as ' + @userStatusAlias + ',
            ' + iif(@isArtifactAvailable = 1, '#tblSummaryReport.Time_Spent_Artifact ' + @artifactTimeSpentAlias + ',', '') + '
            #tblSummaryReport.Time_Spent_ILT_PrePostReads ' + @iltPrePostTimeSpentAlias + ',
            #tblSummaryReport.Time_Spent_ILT ' + @iltTimeSpentAlias + ',
            #tblSummaryReport.Time_Spent_SP ' + @spTimeSpentAlias + ',
             ' + iif(@isGo1Available = 1, '#tblSummaryReport.Time_Spent_Go1 ' + @go1TimeSpentAlias + ',', '') + '
            #tblSummaryReport.Time_Spent_Mooc ' + @moocTimeSpentAlias + ',
            #tblSummaryReport.Total_Time_Spent ' + @totalTimeSpentHeaderAlias + '
            ' + iif(isnull(@udfSummaryColumnWithAlias, '') <> '', ' , ' + @udfSummaryColumnWithAlias, '') + '
        from Users
        inner join #tblSummaryReport on #tblSummaryReport.User_Id = Users.User_Id
        left join UDF_Summary on Users.User_Id = UDF_Summary.User_Id'
        + iif(@orderBy = @totalTimeSpentHeaderAlias,
              ' order by #tblSummaryReport.Total_Time_Spent ' + ISNULL(@orderByType,'asc ') + '
            OFFSET ' + ISNULL(cast(@offset as varchar(20)),'0') + ' ROWS
            FETCH NEXT ' +ISNULL(cast(@fetchCount as varchar(20)),'2000000000')  + ' ROWS ONLY'
                     , iif(@isReport = 1, ' order by [User Name] ', ''))

SET @query = IIF(ISNULL(@outputColumnNames, '') <> '' , ' select ' + @outputColumnNames +' from ('+ @query +') as U ', @query)
    exec(@query)
END
GO

---- End of Script 15


IF (Select JSON_VALUE(Setting_Value,'$.toDisableLeaderboardView') from Application_Settings where Setting_Id = 18) IS NULL
	And (Select JSON_VALUE(Setting_Value,'$.defaultViewState') from Application_Settings where Setting_Id = 18) IS NULL 
BEGIN
    PRINT 'Adding new setting toDisableLeaderboardView and defaultViewState under Setting_Id = 18'
    UPDATE Application_Settings set Setting_Value = JSON_MODIFY(JSON_MODIFY(Setting_Value,'$.defaultViewState','badges'), '$.toDisableLeaderboardView', CAST(0 AS BIT)) where Setting_Id = 18
END
ELSE
    PRINT 'toDisableLeaderboardView and defaultViewState is already exists under Setting_Id = 18'
GO

---- End of Script 16


ALTER TABLE MOOC_Course_Catalog
ALTER COLUMN Course_Poster_Image nvarchar(500) NOT NULL
Go
ALTER TABLE MOOC_Course_Catalog
ALTER COLUMN Course_Poster_Mobile_Image nvarchar(500) NOT NULL
Go
---- End of Script 17


IF OBJECT_ID('Contest_Badge_Mapping', 'U') IS NULL
    BEGIN
        CREATE TABLE [dbo].[Contest_Badge_Mapping]
        (
            [Mapping_Id] [int] IDENTITY (1,1) NOT NULL,
            [Contest_Id] [int]                NOT NULL,
            [Badge_Id]   [int]                NOT NULL,
            [Job_Id]     [uniqueidentifier]   NOT NULL,
            CONSTRAINT [PK_Contest_Badge_Mapping] PRIMARY KEY CLUSTERED
                (
                 [Mapping_Id] ASC
                    ) WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON) ON [PRIMARY]
        ) ON [PRIMARY]
    END
GO

IF OBJECT_ID('Contest_Badges', 'U') IS NULL
    BEGIN
        CREATE TABLE [dbo].[Contest_Badges]
        (
            [Badge_Id]               [int] IDENTITY (1,1) NOT NULL,
            [Badge_Name]             [nvarchar](300)      NOT NULL,
            [Periodicity]            [nvarchar](50)       NOT NULL,
            [Winner_Allocation]      [int]                NOT NULL,
            [Evaluation_Criteria_Id] [int]                NOT NULL,
            [Badge_Image_Url]        [nvarchar](max)      NULL,
            [Created_On]             [datetime]           NOT NULL,
            [Created_By]             [int]                NOT NULL,
            [Updated_On]             [datetime]           NOT NULL,
            [Updated_By]             [int]                NOT NULL,
            CONSTRAINT [PK_Contest_Badges] PRIMARY KEY CLUSTERED
                (
                 [Badge_Id] ASC
                    ) WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON) ON [PRIMARY]
        ) ON [PRIMARY] TEXTIMAGE_ON [PRIMARY]

        ALTER TABLE [dbo].[Contest_Badges]
            ADD CONSTRAINT [DF_Contest_Badges_Created_On] DEFAULT (getutcdate()) FOR [Created_On]

        ALTER TABLE [dbo].[Contest_Badge_Mapping]
            WITH CHECK ADD CONSTRAINT [FK_Contest_Badge_Mapping_Contest_Badges] FOREIGN KEY ([Badge_Id])
                REFERENCES [dbo].[Contest_Badges] ([Badge_Id])
        ALTER TABLE [dbo].[Contest_Badge_Mapping]
            CHECK CONSTRAINT [FK_Contest_Badge_Mapping_Contest_Badges]
    END
GO

IF OBJECT_ID('Contest_Criteria_Definitions', 'U') IS NULL
    BEGIN
        CREATE TABLE [dbo].[Contest_Criteria_Definitions]
        (
            [Contest_Criteria_Definition_Id] [int]           NOT NULL,
            [Name]                           [nvarchar](300) NOT NULL,
            [Description]                    [nvarchar](max) NOT NULL,
            CONSTRAINT [PK_Contest_Criteria_Definitions] PRIMARY KEY CLUSTERED
                (
                 [Contest_Criteria_Definition_Id] ASC
                    ) WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON) ON [PRIMARY]
        ) ON [PRIMARY] TEXTIMAGE_ON [PRIMARY]

        ALTER TABLE [dbo].[Contest_Badges]
            WITH CHECK ADD CONSTRAINT [FK_Contest_Badges_Contest_Criteria_Definitions] FOREIGN KEY ([Evaluation_Criteria_Id])
                REFERENCES [dbo].[Contest_Criteria_Definitions] ([Contest_Criteria_Definition_Id])
        ALTER TABLE [dbo].[Contest_Badges]
            CHECK CONSTRAINT [FK_Contest_Badges_Contest_Criteria_Definitions]
    END
GO

IF OBJECT_ID('Contest_Scoring_Types', 'U') IS NULL
    BEGIN
        CREATE TABLE [dbo].[Contest_Scoring_Types]
        (
            [Scoring_Type_Id]   [int]           NOT NULL,
            [Scoring_Type_Name] [nvarchar](300) NOT NULL,
            [Description]       [nvarchar](max) NOT NULL,
            CONSTRAINT [PK_Contest_Scoring_Types] PRIMARY KEY CLUSTERED
                (
                 [Scoring_Type_Id] ASC
                    ) WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON) ON [PRIMARY]
        ) ON [PRIMARY] TEXTIMAGE_ON [PRIMARY]
    END
GO

IF OBJECT_ID('Contest_Themes', 'U') IS NULL
    BEGIN
        CREATE TABLE [dbo].[Contest_Themes]
        (
            [Contest_Theme_Id]   [int]           NOT NULL,
            [Contest_Theme_Name] [nvarchar](300) NOT NULL,
            [Theme_Data]         [nvarchar](max) NOT NULL,
            CONSTRAINT [PK_Contest_Themes] PRIMARY KEY CLUSTERED
                (
                 [Contest_Theme_Id] ASC
                    ) WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON) ON [PRIMARY]
        ) ON [PRIMARY] TEXTIMAGE_ON [PRIMARY]
    END
GO

IF OBJECT_ID('Contests', 'U') IS NULL
    BEGIN
        CREATE TABLE [dbo].[Contests]
        (
            [Contest_Id]      [int] IDENTITY (1,1) NOT NULL,
            [Contest_Name]    [nvarchar](300)      NOT NULL,
            [Start_Date]      [datetime]           NOT NULL,
            [End_Date]        [datetime]           NOT NULL,
            [Theme_Id]        [int]                NOT NULL,
            [Scoring_Type_Id] [int]                NOT NULL,
            [Created_On]      [datetime]           NOT NULL,
            [Created_By]      [nchar](10)          NOT NULL,
            [Updated_On]      [datetime]           NOT NULL,
            [Updated_By]      [int]                NOT NULL,
            CONSTRAINT [PK_Contests] PRIMARY KEY CLUSTERED
                (
                 [Contest_Id] ASC
                    ) WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON) ON [PRIMARY]
        ) ON [PRIMARY]

        ALTER TABLE [dbo].[Contests]
            ADD CONSTRAINT [DF_Table_1_Created_On] DEFAULT (getutcdate()) FOR [Created_On]

        ALTER TABLE [dbo].[Contest_Badge_Mapping]
            WITH CHECK ADD CONSTRAINT [FK_Contest_Badge_Mapping_Contests] FOREIGN KEY ([Contest_Id])
                REFERENCES [dbo].[Contests] ([Contest_Id])
        ALTER TABLE [dbo].[Contest_Badge_Mapping]
            CHECK CONSTRAINT [FK_Contest_Badge_Mapping_Contests]
    END
GO

IF OBJECT_ID('Contest_User_Badges', 'U') IS NULL
    BEGIN
        CREATE TABLE [dbo].[Contest_User_Badges]
        (
            [Contest_Id]      [int]           NOT NULL,
            [User_Id]         [int]           NOT NULL,
            [Badge_Id]        [int]           NOT NULL,
            [Badge_Earned_On] [datetime]      NOT NULL,
            [MetaData]        [nvarchar](max) NULL
        ) ON [PRIMARY] TEXTIMAGE_ON [PRIMARY]

        ALTER TABLE [dbo].[Contest_User_Badges]
            ADD CONSTRAINT [DF_Contest_User_Badges_Badge_Earned_On] DEFAULT (getutcdate()) FOR [Badge_Earned_On]

        ALTER TABLE [dbo].[Contest_User_Badges]
            WITH CHECK ADD CONSTRAINT [FK_Contest_User_Badges_Contest_Badges] FOREIGN KEY ([Badge_Id])
                REFERENCES [dbo].[Contest_Badges] ([Badge_Id])

        ALTER TABLE [dbo].[Contest_User_Badges]
            CHECK CONSTRAINT [FK_Contest_User_Badges_Contest_Badges]

        ALTER TABLE [dbo].[Contest_User_Badges]
            WITH CHECK ADD CONSTRAINT [FK_Contest_User_Badges_Contests] FOREIGN KEY ([Contest_Id])
                REFERENCES [dbo].[Contests] ([Contest_Id])

        ALTER TABLE [dbo].[Contest_User_Badges]
            CHECK CONSTRAINT [FK_Contest_User_Badges_Contests]

    END
GO

IF OBJECT_ID('Contest_User_Points', 'U') IS NULL
    BEGIN
        CREATE TABLE [dbo].[Contest_User_Points]
        (
            [Contest_Id]        [int]            NOT NULL,
            [User_Id]           [int]            NOT NULL,
            [Points_Earned]     [decimal](18, 2) NOT NULL,
            [Contest_User_Rank] [int]            NOT NULL,
            [Created_On]        [datetime]       NOT NULL,
            [Updated_On]        [datetime]       NOT NULL,
            CONSTRAINT [PK_Contest_User_Points] PRIMARY KEY CLUSTERED
                (
                 [Contest_Id] ASC,
                 [User_Id] ASC
                    ) WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON) ON [PRIMARY]
        ) ON [PRIMARY]

        ALTER TABLE [dbo].[Contest_User_Points]
            ADD CONSTRAINT [DF_Contest_User_Points_Created_On] DEFAULT (getutcdate()) FOR [Created_On]

        ALTER TABLE [dbo].[Contest_User_Points]
            WITH CHECK ADD CONSTRAINT [FK_Contest_User_Points_Contests] FOREIGN KEY ([Contest_Id])
                REFERENCES [dbo].[Contests] ([Contest_Id])

        ALTER TABLE [dbo].[Contest_User_Points]
            CHECK CONSTRAINT [FK_Contest_User_Points_Contests]
    END
GO

IF NOT EXISTS(SELECT 1
              FROM Contest_Criteria_Definitions)
    BEGIN
        INSERT [dbo].[Contest_Criteria_Definitions] ([Contest_Criteria_Definition_Id], [Name], [Description])
        VALUES (1, N'Completed all pushed Modules till the end of the previous week', N'')

        INSERT [dbo].[Contest_Criteria_Definitions] ([Contest_Criteria_Definition_Id], [Name], [Description])
        VALUES (2, N'Taking maximum Modules and Artefacts outside one''s Skills', N'')

        INSERT [dbo].[Contest_Criteria_Definitions] ([Contest_Criteria_Definition_Id], [Name], [Description])
        VALUES (3, N'Maximum learning hours on the weekend', N'')

        INSERT [dbo].[Contest_Criteria_Definitions] ([Contest_Criteria_Definition_Id], [Name], [Description])
        VALUES (4, N'A Learner has spent at least 15 minutes on the platform on every day of the week.', N'')

    END
GO

IF NOT EXISTS(SELECT 1
              FROM Contest_Badges)
    BEGIN
        SET IDENTITY_INSERT [dbo].[Contest_Badges] ON

        INSERT [dbo].[Contest_Badges] ([Badge_Id], [Badge_Name], [Periodicity], [Winner_Allocation],
                                       [Evaluation_Criteria_Id],
                                       [Badge_Image_Url], [Created_On], [Created_By], [Updated_On], [Updated_By])
        VALUES (1, N'Serial Winners Award', N'Weekly', 100, 1,
                N'https://disprzblobindia.blob.core.windows.net/skilltronassetspublic/appassets/disprzproductassets/contentfeature/romantheme/assets/images/badge-1.svg',
                GETUTCDATE(), 0, GETUTCDATE(), 0)


        INSERT [dbo].[Contest_Badges] ([Badge_Id], [Badge_Name], [Periodicity], [Winner_Allocation],
                                       [Evaluation_Criteria_Id],
                                       [Badge_Image_Url], [Created_On], [Created_By], [Updated_On], [Updated_By])
        VALUES (2, N'Explorers Shield', N'Weekly', 25, 2,
                N'https://disprzblobindia.blob.core.windows.net/skilltronassetspublic/appassets/disprzproductassets/contentfeature/romantheme/assets/images/badge-2.svg',
                GETUTCDATE(), 0, GETUTCDATE(), 0)

        INSERT [dbo].[Contest_Badges] ([Badge_Id], [Badge_Name], [Periodicity], [Winner_Allocation],
                                       [Evaluation_Criteria_Id],
                                       [Badge_Image_Url], [Created_On], [Created_By], [Updated_On], [Updated_By])
        VALUES (3, N'Weekend Giants Medal', N'Weekly', 25, 3,
                N'https://disprzblobindia.blob.core.windows.net/skilltronassetspublic/appassets/disprzproductassets/contentfeature/romantheme/assets/images/badge-3.svg',
                GETUTCDATE(), 0, GETUTCDATE(), 0)

        INSERT [dbo].[Contest_Badges] ([Badge_Id], [Badge_Name], [Periodicity], [Winner_Allocation],
                                       [Evaluation_Criteria_Id],
                                       [Badge_Image_Url], [Created_On], [Created_By], [Updated_On], [Updated_By])
        VALUES (4, N'Energiser Bunny Award', N'Weekly', 100, 4,
                N'https://disprzblobindia.blob.core.windows.net/skilltronassetspublic/appassets/disprzproductassets/contentfeature/romantheme/assets/images/badge-4.svg',
                GETUTCDATE(), 0, GETUTCDATE(), 0)

        SET IDENTITY_INSERT [dbo].[Contest_Badges] OFF
    END

GO

IF NOT EXISTS(SELECT 1
              FROM Contest_Scoring_Types)
    BEGIN
        INSERT [dbo].[Contest_Scoring_Types] ([Scoring_Type_Id], [Scoring_Type_Name], [Description])
        VALUES (1, N'Ease Out High',
                N'Very easy to climb or fall in lower ranks; Very hard to climb or fall in higher ranks')

        INSERT [dbo].[Contest_Scoring_Types] ([Scoring_Type_Id], [Scoring_Type_Name], [Description])
        VALUES (2, N'Ease Out Moderate',
                N'Moderately easy to climb or fall in lower ranks; Moderately hard to climb or fall in higher ranks')

        INSERT [dbo].[Contest_Scoring_Types] ([Scoring_Type_Id], [Scoring_Type_Name], [Description])
        VALUES (3, N'Linear', N'Equally easy to climb or fall in all ranks')

        INSERT [dbo].[Contest_Scoring_Types] ([Scoring_Type_Id], [Scoring_Type_Name], [Description])
        VALUES (4, N'Ease In Moderate',
                N'Moderately easy to climb or fall in higher ranks; Moderately hard to climb or fall in lower ranks')

        INSERT [dbo].[Contest_Scoring_Types] ([Scoring_Type_Id], [Scoring_Type_Name], [Description])
        VALUES (5, N'Ease In High',
                N'Very easy to climb or fall in higher ranks; Very hard to climb or fall in lower ranks')
    END
GO

IF NOT EXISTS(SELECT 1
              FROM Contest_Themes)
    BEGIN
        INSERT [dbo].[Contest_Themes] ([Contest_Theme_Id], [Contest_Theme_Name], [Theme_Data])
        VALUES (1, N'Roman Army Rank',
                N'{"url":"https://disprzcdn.disprz.com/skilltronassetspublic/appassets/disprzproductassets/contentfeature/romantheme/badge-learner.mustache?v=1","ranks":[{"id":1,"title":"Commander","description":"CONGRATULATIONS! You are the now the overall legion commander. You are at the highest rank and the most respected. This post is filled by a senator and appointed by the emperor himself."},{"id":2,"title":"Lieutenant","description":"The position of a legate is a highly lucrative one. Not only do you receive very large shares of military rewards, you will also influence high-ranking political figures in Roman politics."},{"id":3,"title":"Quaestor","description":"You enjoy unrestricted access and command to the public treasury, the military chest and the supplies."},{"id":4,"title":"Cohors Pretoria","description":"The Praetorian Guard is an elite unit of the Imperial Roman Army. As a member of this, you serve as the personal bodyguard and intelligence for Roman Emperors."},{"id":5,"title":"Tribuni Militum","description":"Achieving a military tribune''s rank is a great stepping stone to the Senate. You are now a commander of a legion of 3000. Congratulations!"},{"id":6,"title":"Centurion","description":"You are in an important role in the Roman Army and will have a 100 men in your command."},{"id":7,"title":"Immunes","description":"Finally, a respectable position! The higher officials think you have special skills. You will be immune from combat and have a specialised role in the army."},{"id":8,"title":"Beneficiarii","description":"Your confidential reference note reads, \"The bearer of this letter is an orderly assigned to run errands and perform various services for higher army officials and their families. Not for combat.\""},{"id":9,"title":"Conicen","description":"As a Musician er.. Horn-blower, you have a critical role in the century. It''s a rare position where everyone''s waiting to hear from you."},{"id":10,"title":"Munifex","description":"Being a Private in the Roman Army, you are entitled to a basic pay and fatigue duties. Don''t feel shy to ask for your entitlements!"}]}')
    END
GO

---- End of Script 18


CREATE OR ALTER PROCEDURE [dbo].[SelfPacedAudienceBulkReset]
	-- Add the parameters for the stored procedure here
	@userIdsJson NVARCHAR(MAX),
	@moduleId INT,
	@isAutoReset BIT = 0,
	@isUnenrollment BIT = 0
AS
BEGIN
	DECLARE @now datetime = GETUTCDATE();
	DECLARE @error nvarchar(max) = NULL;
	DECLARE @resetDelayInDays int;
	
	SET @resetDelayInDays = (SELECT JSON_VALUE(Module_Metadata, '$.resetDelayInDays') FROM Modules WHERE Module_Id = @moduleId);
	
	CREATE TABLE #tblInputUserIds
	(
	  User_Id INT
	);

	CREATE TABLE #tblModuleActivities
	(
		Activity_Id int,
		Activity_Type_Id int
	);

	CREATE TABLE #blobAssetsToDelete
	(
		Blob_Url nvarchar(1000)
	);

	CREATE TABLE #assignmentIdsToRemoveNotifications
	(
		Assignment_Id int
	);

	CREATE TABLE #surveyResponseTokens
	(
		Token nvarchar(500)
	);

	IF EXISTS(SELECT 1 FROM Modules WHERE Module_ID = @moduleId)
	BEGIN TRY
 
      BEGIN TRANSACTION

			-- users to reset module who exists in module_audience table
			INSERT INTO #tblInputUserIds 
			SELECT DISTINCT value 
			FROM OPENJSON(@userIdsJson,'$')
			INNER JOIN Module_Audiences
				on Module_Audiences.User_Id = value
			WHERE Module_Audiences.Module_ID = @moduleId;

			--Activities of the module
			INSERT INTO #tblModuleActivities
				 ( Activity_Id, Activity_Type_Id )
			SELECT distinct Activities.Activity_Id, Activities.Activity_Type_ID FROM Activities
			INNER JOIN Module_Activities_Mapping on Activities.Activity_ID = Module_Activities_Mapping.Activity_ID 
			WHERE Module_ID = @moduleId;

			INSERT INTO #assignmentIdsToRemoveNotifications
				( Assignment_Id )
			SELECT distinct #tblModuleActivities.Activity_Id
			FROM #tblModuleActivities
			WHERE #tblModuleActivities.Activity_Type_Id = 2 -- Activity Type Id 2 is for ASSIGNMENT

			--Archive Module_Audiences record
			IF @isAutoReset = 1
			BEGIN
				INSERT INTO Module_Audiences_Archive
					 ( Module_ID, User_Id, Completion_Due_Date, Published_On, Is_Complete, Completed_On, Updated_On, Is_Replay_Accessible, Participant_Duration, Participation_Log, Audience_Metadata, Completion_Percentage, Cumulative_Time_Spent, Enrollment_Type, Archived_On, Started_On, Last_Accessed_On, Average_Score )
				SELECT Module_ID, Module_Audiences.User_Id, Completion_Due_Date, Published_On, Is_Complete, Completed_On, Updated_On, Is_Replay_Accessible, Participant_Duration, Participation_Log, Audience_Metadata, Completion_Percentage, Cumulative_Time_Spent, Enrollment_Type, @now, Started_On, Last_Accessed_On, Average_Score
				FROM Module_Audiences
				INNER JOIN #tblInputUserIds
					on #tblInputUserIds.User_Id = Module_Audiences.User_Id
				WHERE Module_Audiences.Module_ID = @moduleId
			END

			--removing module usage entries for users
			--tables to remove records
	
			--1. Participant_Activity_Engagement_Analytics
			INSERT INTO Participant_Activity_Engagement_Analytics_DELETED
				 ( Participant_Id, Participant_Session_Id, Activity_Id, Activity_Engagement_Metadata, Activity_Current_Engagement_Metadata, Updated_On )
			SELECT Participant_Id, Participant_Session_Id, Participant_Activity_Engagement_Analytics.Activity_Id, Activity_Engagement_Metadata, Activity_Current_Engagement_Metadata, @now
			FROM  Participant_Activity_Engagement_Analytics
			INNER JOIN #tblModuleActivities on Participant_Activity_Engagement_Analytics.Activity_Id = #tblModuleActivities.Activity_Id
			INNER JOIN #tblInputUserIds on Participant_Activity_Engagement_Analytics.Participant_Id = #tblInputUserIds.User_Id

			DELETE Participant_Activity_Engagement_Analytics
			FROM  Participant_Activity_Engagement_Analytics
			INNER JOIN #tblModuleActivities on Participant_Activity_Engagement_Analytics.Activity_Id = #tblModuleActivities.Activity_Id
			INNER JOIN #tblInputUserIds on Participant_Activity_Engagement_Analytics.Participant_Id = #tblInputUserIds.User_Id

			--2. Learner_Activity_Completion
			INSERT INTO Learner_Activity_Completion_DELETED
				 ( Activity_Id, User_Id, Completion_Metadata, Is_Complete, Completed_On, Cumulative_Time_Spent, Updated_On )
			SELECT Learner_Activity_Completion.Activity_Id, Learner_Activity_Completion.User_Id, Completion_Metadata, Is_Complete, Completed_On, Cumulative_Time_Spent,  @now
			FROM  Learner_Activity_Completion
			INNER JOIN #tblModuleActivities on Learner_Activity_Completion.Activity_Id = #tblModuleActivities.Activity_Id
			INNER JOIN #tblInputUserIds on Learner_Activity_Completion.User_Id = #tblInputUserIds.User_Id

			DELETE Learner_Activity_Completion
			FROM  Learner_Activity_Completion
			INNER JOIN #tblModuleActivities on Learner_Activity_Completion.Activity_Id = #tblModuleActivities.Activity_Id
			INNER JOIN #tblInputUserIds on Learner_Activity_Completion.User_Id = #tblInputUserIds.User_Id

			--3. Learner_Activity_Analytics
			INSERT INTO Learner_Activity_Analytics_DELETED
				 ( Analytics_Id, User_Id, Activity_Id, Start_Time, End_Time, Meta_Data, Updated_On )
			SELECT Analytics_Id, Learner_Activity_Analytics.User_Id, Learner_Activity_Analytics.Activity_Id, Start_Time, End_Time, Meta_Data,  @now	
			FROM  Learner_Activity_Analytics
			INNER JOIN #tblModuleActivities on Learner_Activity_Analytics.Activity_Id = #tblModuleActivities.Activity_Id
			INNER JOIN #tblInputUserIds on Learner_Activity_Analytics.User_Id = #tblInputUserIds.User_Id

			DELETE Learner_Activity_Analytics
			FROM  Learner_Activity_Analytics
			INNER JOIN #tblModuleActivities on Learner_Activity_Analytics.Activity_Id = #tblModuleActivities.Activity_Id
			INNER JOIN #tblInputUserIds on Learner_Activity_Analytics.User_Id = #tblInputUserIds.User_Id

			--4. Learner_Module_Summary
			INSERT INTO Learner_Module_Summary_DELETED
				 ( Module_Id, User_Id, Completed_Activities, Updated_On )
			SELECT Module_Id, Learner_Module_Summary.User_Id, Completed_Activities, @now
			FROM  Learner_Module_Summary
			INNER JOIN #tblInputUserIds on Learner_Module_Summary.User_Id = #tblInputUserIds.User_Id
			WHERE Learner_Module_Summary.Module_Id = @moduleId

			DELETE Learner_Module_Summary
			FROM  Learner_Module_Summary
			INNER JOIN #tblInputUserIds on Learner_Module_Summary.User_Id = #tblInputUserIds.User_Id
			WHERE Learner_Module_Summary.Module_Id = @moduleId

			--5. Quiz_Participants
			INSERT INTO Quiz_Participants_DELETED
				 ( Quiz_ID, Participant_User_Id, Participant_Status, Updated_On, Timespent )
			SELECT Quiz_ID, Participant_User_Id, Participant_Status, @now, Timespent
			FROM  Quiz_Participants
			INNER JOIN #tblModuleActivities on Quiz_Participants.Quiz_ID = #tblModuleActivities.Activity_Id
			INNER JOIN #tblInputUserIds on Quiz_Participants.Participant_User_Id = #tblInputUserIds.User_Id
			WHERE #tblModuleActivities.Activity_Type_Id = 3 -- Activity Type Id 3 is for QUIZ

			DELETE Quiz_Participants
			FROM  Quiz_Participants
			INNER JOIN #tblModuleActivities on Quiz_Participants.Quiz_ID = #tblModuleActivities.Activity_Id
			INNER JOIN #tblInputUserIds on Quiz_Participants.Participant_User_Id = #tblInputUserIds.User_Id
			WHERE #tblModuleActivities.Activity_Type_Id = 3 -- Activity Type Id 3 is for QUIZ

			--6 Quiz_Participant_Answers
			INSERT INTO Quiz_Participant_Answers_DELETED
				 ( Quiz_Id, Question_No, Participant_User_Id, Participant_Answer, Is_Correct, Participant_Workings, Updated_On, Participant_Answer_Data )
			SELECT Quiz_Id, Question_No, Participant_User_Id, Participant_Answer, Is_Correct, Participant_Workings, @now, Participant_Answer_Data
			FROM  Quiz_Participant_Answers
			INNER JOIN #tblModuleActivities on Quiz_Participant_Answers.Quiz_ID = #tblModuleActivities.Activity_Id
			INNER JOIN #tblInputUserIds on Quiz_Participant_Answers.Participant_User_Id = #tblInputUserIds.User_Id
			WHERE #tblModuleActivities.Activity_Type_Id = 3 -- Activity Type Id 3 is for QUIZ

			DELETE Quiz_Participant_Answers
			FROM  Quiz_Participant_Answers
			INNER JOIN #tblModuleActivities on Quiz_Participant_Answers.Quiz_ID = #tblModuleActivities.Activity_Id
			INNER JOIN #tblInputUserIds on Quiz_Participant_Answers.Participant_User_Id = #tblInputUserIds.User_Id
			WHERE #tblModuleActivities.Activity_Type_Id = 3 -- Activity Type Id 3 is for QUIZ

			--7. Quiz_Participants_Past_Attempts 
			INSERT INTO Quiz_Participants_Past_Attempts_DELETED
				 ( Quiz_ID, Participant_User_Id, Participant_Status, Updated_On, Timespent, Attempt_Number )
			SELECT Quiz_ID, Participant_User_Id, Participant_Status, @now, Timespent, Attempt_Number
			FROM  Quiz_Participants_Past_Attempts
			INNER JOIN #tblModuleActivities on Quiz_Participants_Past_Attempts.Quiz_ID = #tblModuleActivities.Activity_Id
			INNER JOIN #tblInputUserIds on Quiz_Participants_Past_Attempts.Participant_User_Id = #tblInputUserIds.User_Id
			WHERE #tblModuleActivities.Activity_Type_Id = 3 -- Activity Type Id 3 is for QUIZ

			DELETE Quiz_Participants_Past_Attempts
			FROM  Quiz_Participants_Past_Attempts
			INNER JOIN #tblModuleActivities on Quiz_Participants_Past_Attempts.Quiz_ID = #tblModuleActivities.Activity_Id
			INNER JOIN #tblInputUserIds on Quiz_Participants_Past_Attempts.Participant_User_Id = #tblInputUserIds.User_Id
			WHERE #tblModuleActivities.Activity_Type_Id = 3 -- Activity Type Id 3 is for QUIZ
	
			--8. Quiz_Participant_Answers_Past_Attempts
			INSERT INTO Quiz_Participant_Answers_Past_Attempts_DELETED
				 ( Quiz_Id, Question_No, Participant_User_Id, Participant_Answer, Is_Correct, Participant_Workings, Updated_On, Attempt_Number, Participant_Answer_Data )
			SELECT Quiz_Id, Question_No, Participant_User_Id, Participant_Answer, Is_Correct, Participant_Workings, @now, Attempt_Number, Participant_Answer_Data
			FROM  Quiz_Participant_Answers_Past_Attempts
			INNER JOIN #tblModuleActivities on Quiz_Participant_Answers_Past_Attempts.Quiz_ID = #tblModuleActivities.Activity_Id
			INNER JOIN #tblInputUserIds on Quiz_Participant_Answers_Past_Attempts.Participant_User_Id = #tblInputUserIds.User_Id
			WHERE #tblModuleActivities.Activity_Type_Id = 3 -- Activity Type Id 3 is for QUIZ

			DELETE Quiz_Participant_Answers_Past_Attempts
			FROM  Quiz_Participant_Answers_Past_Attempts
			INNER JOIN #tblModuleActivities on Quiz_Participant_Answers_Past_Attempts.Quiz_ID = #tblModuleActivities.Activity_Id
			INNER JOIN #tblInputUserIds on Quiz_Participant_Answers_Past_Attempts.Participant_User_Id = #tblInputUserIds.User_Id
			WHERE #tblModuleActivities.Activity_Type_Id = 3 -- Activity Type Id 3 is for QUIZ

			--9. Question_User_Responses --FLAHSCARD
			INSERT INTO Question_User_Responses_DELETED
				 ( Question_Id, User_Id, User_Response, User_Response_MetaData, Updated_On )
			SELECT Question_User_Responses.Question_Id, Question_User_Responses.User_Id, User_Response, User_Response_MetaData, @now
			FROM  Question_User_Responses
			INNER JOIN #tblInputUserIds 
				on Question_User_Responses.User_Id = #tblInputUserIds.User_Id
			INNER JOIN Question_Collection 
				on Question_Collection.Question_Id = Question_User_Responses.Question_Id 
				and Question_Collection.Question_Context_Type = 3 -- Question_Context_Type 3 is for FLASHCARD
			INNER JOIN #tblModuleActivities 
				on Question_Collection.Question_Context_Id = #tblModuleActivities.Activity_Id
			WHERE #tblModuleActivities.Activity_Type_Id = 12 -- Activity Type Id 12 is for FLASHCARD

			DELETE Question_User_Responses
			FROM  Question_User_Responses
			INNER JOIN #tblInputUserIds 
				on Question_User_Responses.User_Id = #tblInputUserIds.User_Id
			INNER JOIN Question_Collection 
				on Question_Collection.Question_Id = Question_User_Responses.Question_Id 
				and Question_Collection.Question_Context_Type = 3 -- Question_Context_Type 3 is for FLASHCARD
			INNER JOIN #tblModuleActivities 
				on Question_Collection.Question_Context_Id = #tblModuleActivities.Activity_Id
			WHERE #tblModuleActivities.Activity_Type_Id = 12 -- Activity Type Id 12 is for FLASHCARD

			--10. File_Attachment_Pages - ASSIGNMENT
			INSERT INTO #blobAssetsToDelete
				 ( Blob_Url )
			SELECT File_Attachment_Pages.Page_Url 
			FROM File_Attachment_Pages
			INNER JOIN File_Attachments 
				on File_Attachments.Attachment_Id = File_Attachment_Pages.Attachment_Id
				and File_Attachments.Attachment_Context_Type in (4, 15) -- Attachment_Contect_Type for ASSIGNMENT_QUESTION_RESPONSE is 4 and ASSIGNMENT_RESPONSE_FEEDBACK is 15
			INNER JOIN Question_User_Responses
				on Question_User_Responses.Question_Id = File_Attachments.Attachment_Context_Id
				and (
					Question_User_Responses.User_Id = File_Attachments.Uploaded_By
					or Question_User_Responses.User_Id = File_Attachments.Uploaded_For
				)
			INNER JOIN Question_Collection
				on Question_Collection.Question_Id = Question_User_Responses.Question_Id
				and Question_Collection.Question_Context_Type = 2 -- Question_Context_Type 2 is for ASSIGNMENT
			INNER JOIN #tblModuleActivities
				on Question_Collection.Question_Context_Id = #tblModuleActivities.Activity_Id
				and #tblModuleActivities.Activity_Type_Id = 2 -- Activity Type Id 2 is for ASSIGNMENT
			INNER JOIN #tblInputUserIds 
				on #tblInputUserIds.User_Id = Question_User_Responses.User_Id

			INSERT INTO File_Attachment_Pages_DELETED 
				 ( Attachment_Id, Page_Sequence, Page_Url, Page_Size, Updated_On )
			SELECT File_Attachment_Pages.Attachment_Id, Page_Sequence, Page_Url, Page_Size, @now
			FROM File_Attachment_Pages
			INNER JOIN File_Attachments 
				on File_Attachments.Attachment_Id = File_Attachment_Pages.Attachment_Id
				and File_Attachments.Attachment_Context_Type in (4, 15) -- Attachment_Contect_Type for ASSIGNMENT_QUESTION_RESPONSE is 4 and ASSIGNMENT_RESPONSE_FEEDBACK is 15
			INNER JOIN Question_User_Responses
				on Question_User_Responses.Question_Id = File_Attachments.Attachment_Context_Id
				and (
					Question_User_Responses.User_Id = File_Attachments.Uploaded_By
					or Question_User_Responses.User_Id = File_Attachments.Uploaded_For
				)
			INNER JOIN Question_Collection
				on Question_Collection.Question_Id = Question_User_Responses.Question_Id
				and Question_Collection.Question_Context_Type = 2 -- Question_Context_Type 2 is for ASSIGNMENT
			INNER JOIN #tblModuleActivities
				on Question_Collection.Question_Context_Id = #tblModuleActivities.Activity_Id
				and #tblModuleActivities.Activity_Type_Id = 2 -- Activity Type Id 2 is for ASSIGNMENT
			INNER JOIN #tblInputUserIds 
				on #tblInputUserIds.User_Id = Question_User_Responses.User_Id

			DELETE File_Attachment_Pages
			FROM  File_Attachment_Pages
			INNER JOIN File_Attachments 
				on File_Attachments.Attachment_Id = File_Attachment_Pages.Attachment_Id
				and File_Attachments.Attachment_Context_Type in (4, 15) -- Attachment_Contect_Type for ASSIGNMENT_QUESTION_RESPONSE is 4 and ASSIGNMENT_RESPONSE_FEEDBACK is 15
			INNER JOIN Question_User_Responses
				on Question_User_Responses.Question_Id = File_Attachments.Attachment_Context_Id
				and (
					Question_User_Responses.User_Id = File_Attachments.Uploaded_By
					or Question_User_Responses.User_Id = File_Attachments.Uploaded_For
				)
			INNER JOIN Question_Collection
				on Question_Collection.Question_Id = Question_User_Responses.Question_Id
				and Question_Collection.Question_Context_Type = 2 -- Question_Context_Type 2 is for ASSIGNMENT
			INNER JOIN #tblModuleActivities
				on Question_Collection.Question_Context_Id = #tblModuleActivities.Activity_Id
				and #tblModuleActivities.Activity_Type_Id = 2 -- Activity Type Id 2 is for ASSIGNMENT
			INNER JOIN #tblInputUserIds 
				on #tblInputUserIds.User_Id = Question_User_Responses.User_Id

			--11. File_Attachments
			INSERT INTO #blobAssetsToDelete
				 ( Blob_Url )
			SELECT File_Attachments.Orginal_File_Url
			FROM File_Attachments
			INNER JOIN Question_User_Responses
				on Question_User_Responses.Question_Id = File_Attachments.Attachment_Context_Id
				and (
					Question_User_Responses.User_Id = File_Attachments.Uploaded_By
					or Question_User_Responses.User_Id = File_Attachments.Uploaded_For
				)
			INNER JOIN Question_Collection
				on Question_Collection.Question_Id = Question_User_Responses.Question_Id
				and Question_Collection.Question_Context_Type = 2 -- Question_Context_Type 2 is for ASSIGNMENT
			INNER JOIN #tblModuleActivities
				on Question_Collection.Question_Context_Id = #tblModuleActivities.Activity_Id
				and #tblModuleActivities.Activity_Type_Id = 2 -- Activity Type Id 2 is for ASSIGNMENT
			INNER JOIN #tblInputUserIds 
				on #tblInputUserIds.User_Id = Question_User_Responses.User_Id
			WHERE File_Attachments.Attachment_Context_Type in (4, 15) -- Attachment_Contect_Type for ASSIGNMENT_QUESTION_RESPONSE is 4 and ASSIGNMENT_RESPONSE_FEEDBACK is 15

			INSERT INTO File_Attachments_DELETED 
				 ( Attachment_Context_Type, Attachment_Context_Id, Attachment_Id, Orginal_File_Url, File_Extn, Attachment_MetaData, Is_Downloadable, Updated_On, Uploaded_By, Uploaded_For )
			SELECT Attachment_Context_Type, Attachment_Context_Id, Attachment_Id, Orginal_File_Url, File_Extn, Attachment_MetaData, Is_Downloadable, @now, Uploaded_By, Uploaded_For
			FROM File_Attachments
			INNER JOIN Question_User_Responses
				on Question_User_Responses.Question_Id = File_Attachments.Attachment_Context_Id
				and (
					Question_User_Responses.User_Id = File_Attachments.Uploaded_By
					or Question_User_Responses.User_Id = File_Attachments.Uploaded_For
				)
			INNER JOIN Question_Collection
				on Question_Collection.Question_Id = Question_User_Responses.Question_Id
				and Question_Collection.Question_Context_Type = 2 -- Question_Context_Type 2 is for ASSIGNMENT
			INNER JOIN #tblModuleActivities
				on Question_Collection.Question_Context_Id = #tblModuleActivities.Activity_Id
				and #tblModuleActivities.Activity_Type_Id = 2 -- Activity Type Id 2 is for ASSIGNMENT
			INNER JOIN #tblInputUserIds 
				on #tblInputUserIds.User_Id = Question_User_Responses.User_Id
			WHERE File_Attachments.Attachment_Context_Type in (4, 15) -- Attachment_Contect_Type for ASSIGNMENT_QUESTION_RESPONSE is 4 and ASSIGNMENT_RESPONSE_FEEDBACK is 15

			DELETE File_Attachments
			FROM  File_Attachments
			INNER JOIN Question_User_Responses
				on Question_User_Responses.Question_Id = File_Attachments.Attachment_Context_Id
				and (
					Question_User_Responses.User_Id = File_Attachments.Uploaded_By
					or Question_User_Responses.User_Id = File_Attachments.Uploaded_For
				)
			INNER JOIN Question_Collection
				on Question_Collection.Question_Id = Question_User_Responses.Question_Id
				and Question_Collection.Question_Context_Type = 2 -- Question_Context_Type 2 is for ASSIGNMENT
			INNER JOIN #tblModuleActivities
				on Question_Collection.Question_Context_Id = #tblModuleActivities.Activity_Id
				and #tblModuleActivities.Activity_Type_Id = 2 -- Activity Type Id 2 is for ASSIGNMENT
			INNER JOIN #tblInputUserIds 
				on #tblInputUserIds.User_Id = Question_User_Responses.User_Id
			WHERE File_Attachments.Attachment_Context_Type in (4, 15) -- Attachment_Contect_Type for ASSIGNMENT_QUESTION_RESPONSE is 4 and ASSIGNMENT_RESPONSE_FEEDBACK is 15

			--12. Question_User_Responses - ASSIGNMENT
			INSERT INTO Question_User_Responses_DELETED
				 ( Question_Id, User_Id, User_Response, User_Response_MetaData, Updated_On )
			SELECT Question_User_Responses.Question_Id, Question_User_Responses.User_Id, User_Response, User_Response_MetaData, @now
			FROM  Question_User_Responses
			INNER JOIN #tblInputUserIds
				on #tblInputUserIds.User_Id = Question_User_Responses.User_Id
			INNER JOIN Question_Collection
				on Question_Collection.Question_Id = Question_User_Responses.Question_Id
				and Question_Collection.Question_Context_Type = 2 -- Question_Context_Type 2 is for ASSIGNMENT
			INNER JOIN #tblModuleActivities
				on Question_Collection.Question_Context_Id = #tblModuleActivities.Activity_Id
				and #tblModuleActivities.Activity_Type_Id = 2 -- Activity Type Id 2 is for ASSIGNMENT

			DELETE Question_User_Responses
			FROM  Question_User_Responses
			INNER JOIN #tblInputUserIds
				on #tblInputUserIds.User_Id = Question_User_Responses.User_Id
			INNER JOIN Question_Collection
				on Question_Collection.Question_Id = Question_User_Responses.Question_Id
				and Question_Collection.Question_Context_Type = 2 -- Question_Context_Type 2 is for ASSIGNMENT
			INNER JOIN #tblModuleActivities
				on Question_Collection.Question_Context_Id = #tblModuleActivities.Activity_Id
				and #tblModuleActivities.Activity_Type_Id = 2 -- Activity Type Id 2 is for ASSIGNMENT

			--13. Assignment_Participants
			INSERT INTO Assignment_Participants_DELETED
				 ( Assignment_Id, Participant_User_Id, Participant_Status, Submitted_On, Timespent, Updated_On )
			SELECT Assignment_Id, Participant_User_Id, Participant_Status, Submitted_On, Timespent, Updated_On
			FROM Assignment_Participants
			INNER JOIN #tblInputUserIds 
				on #tblInputUserIds.User_Id = Assignment_Participants.Participant_User_Id
			INNER JOIN #tblModuleActivities
				on #tblModuleActivities.Activity_Id = Assignment_Participants.Assignment_Id
			WHERE #tblModuleActivities.Activity_Type_Id = 2 -- Activity Type Id 2 is for ASSIGNMENT

			DELETE Assignment_Participants
			FROM Assignment_Participants
			INNER JOIN #tblInputUserIds 
				on #tblInputUserIds.User_Id = Assignment_Participants.Participant_User_Id
			INNER JOIN #tblModuleActivities
				on #tblModuleActivities.Activity_Id = Assignment_Participants.Assignment_Id
			WHERE #tblModuleActivities.Activity_Type_Id = 2 -- Activity Type Id 2 is for ASSIGNMENT

			--14. Question_User_Responses - INTERACTIVE_VIDEO
			INSERT INTO Question_User_Responses_DELETED
				 ( Question_Id, User_Id, User_Response, User_Response_MetaData, Updated_On )
			SELECT Question_User_Responses.Question_Id, Question_User_Responses.User_Id, User_Response, User_Response_MetaData, @now
			FROM Question_User_Responses
			INNER JOIN Question_Collection
				on Question_Collection.Question_Id = Question_User_Responses.Question_Id
				and Question_Collection.Question_Context_Type = 1 -- Question Context Type 1 is for INTERACTIVE_VIDEO
			INNER JOIN #tblInputUserIds
				on #tblInputUserIds.User_Id = Question_User_Responses.User_Id
			INNER JOIN #tblModuleActivities
				on #tblModuleActivities.Activity_Id = Question_Collection.Question_Context_Id
			WHERE #tblModuleActivities.Activity_Type_Id = 8 -- Activity Type Id 8 is for VIDEO

			DELETE Question_User_Responses
			FROM Question_User_Responses
			INNER JOIN Question_Collection
				on Question_Collection.Question_Id = Question_User_Responses.Question_Id
				and Question_Collection.Question_Context_Type = 1 -- Question Context Type 1 is for INTERACTIVE_VIDEO
			INNER JOIN #tblInputUserIds
				on #tblInputUserIds.User_Id = Question_User_Responses.User_Id
			INNER JOIN #tblModuleActivities
				on #tblModuleActivities.Activity_Id = Question_Collection.Question_Context_Id
			WHERE #tblModuleActivities.Activity_Type_Id = 8 -- Activity Type Id 8 is for VIDEO
			
			--15. User_Preference			
			INSERT INTO User_Preference
				 ( User_Id, User_Preference, Updated_On )
			SELECT #tblInputUserIds.User_Id, CAST('{"lastLoggedInMode":0,"viewPreference":0,"unEnrolledModulesCumulativeTimeSpent":' + CAST(IsNull(Module_Audiences.Cumulative_Time_Spent, 0) as nvarchar(100)) + ' }' as nvarchar(max)), @now
			FROM #tblInputUserIds
			INNER JOIN Module_Audiences 
				on Module_Audiences.User_Id = #tblInputUserIds.User_Id
				and Module_Audiences.Module_ID = @moduleId
			LEFT JOIN User_Preference 
				on #tblInputUserIds.User_Id = User_Preference.User_Id
			WHERE User_Preference.User_Id is null


			UPDATE User_Preference
				SET User_Preference.User_Preference = IIF(
					ISNULL(ISJSON(User_Preference.User_Preference), 0) = 0,
					CAST('{"lastLoggedInMode":0,"viewPreference":0,"unEnrolledModulesCumulativeTimeSpent":' + IsNull(Module_Audiences.Cumulative_Time_Spent, 0) + ' }' as nvarchar(max)),
					CAST(JSON_MODIFY(User_Preference.User_Preference, '$.unEnrolledModulesCumulativeTimeSpent', CAST(ISNULL(JSON_VALUE(User_Preference.User_Preference, '$.unEnrolledModulesCumulativeTimeSpent'), 0) AS int) + IsNull(Module_Audiences.Cumulative_Time_Spent, 0)) as nvarchar(max))
				)
			FROM User_Preference
			INNER JOIN #tblInputUserIds
				on #tblInputUserIds.User_Id = User_Preference.User_Id
			INNER JOIN Module_Audiences
				on Module_Audiences.User_Id = #tblInputUserIds.User_Id
				and Module_Audiences.Module_ID = @moduleId


			--16. User_Certificates
			INSERT INTO User_Certificates_DELETED
				 ( User_Certificate_Id, User_Id, Certificate_Type, Certificate_Entity_Id, Certificate_Image_Url, Issuing_Authority, Course_Accreditation_Name, Issued_On, Valid_Until, Updated_On, MetaData, Certificate_PDF_Url )
			SELECT User_Certificate_Id, User_Certificates.User_Id, Certificate_Type, Certificate_Entity_Id, Certificate_Image_Url, Issuing_Authority, Course_Accreditation_Name, Issued_On, Valid_Until, @now, MetaData, Certificate_PDF_Url
			FROM User_Certificates
			INNER JOIN #tblInputUserIds
				on #tblInputUserIds.User_Id = User_Certificates.User_Id
			WHERE User_Certificates.Certificate_Entity_Id = @moduleId
			AND User_Certificates.Certificate_Type = 1 -- Certificate_Type 1 is for INTERNAL_MODULE

			DELETE User_Certificates
			FROM User_Certificates
			INNER JOIN #tblInputUserIds
				on #tblInputUserIds.User_Id = User_Certificates.User_Id
			WHERE User_Certificates.Certificate_Entity_Id = @moduleId
			AND User_Certificates.Certificate_Type = 1 -- Certificate_Type 1 is for INTERNAL_MODULE

			--17. Mark Quizzes draft if there are no submissions post delete
			UPDATE Quizzes
			SET Quizzes.Quiz_Status = 1, -- DRAFT
				Quizzes.Is_Published = 0
			FROM Quizzes
			INNER JOIN #tblModuleActivities
				on #tblModuleActivities.Activity_Id = Quizzes.Quiz_ID
				and #tblModuleActivities.Activity_Type_Id = 3 -- Activity Id 3 is for QUIZ
			WHERE (
				SELECT COUNT(1) 
				FROM Quiz_Participants
				WHERE Quiz_Participants.Quiz_ID = Quizzes.Quiz_ID
				AND Quiz_Participants.Participant_Status = 2 -- Participant_Status 2 is for SUBMITTED
			) = 0

			--18. Mark Assignment draft if there are no submissions post delete
			UPDATE Assignments
			SET Assignments.Assignment_Status = 1 -- DRAFT
			FROM Assignments
			INNER JOIN #tblModuleActivities
				on #tblModuleActivities.Activity_Id = Assignments.Assignment_Id
				and #tblModuleActivities.Activity_Type_Id = 2 -- Activity Id 2 is for ASSIGNMENT
			WHERE (
				SELECT COUNT(1) 
				FROM Assignment_Participants
				WHERE Assignment_Participants.Assignment_Id = Assignments.Assignment_Id
				AND Assignment_Participants.Participant_Status = 2 -- Participant_Status 2 is for SUBMITTED
			) = 0


			--capture response tokens
			INSERT INTO #surveyResponseTokens
			SELECT distinct JSON_VALUE(JSON_VALUE(Audience_Metadata, '$.webhookResponse'), '$.form_response.token')
			FROM Module_Audiences
			INNER JOIN #tblInputUserIds
				on #tblInputUserIds.User_Id = Module_Audiences.User_Id
			WHERE Module_Audiences.Module_ID = @moduleId
			AND ISJSON(Audience_Metadata) = 1 
			AND JSON_VALUE(Audience_Metadata, '$.webhookResponse') is not null
			AND ISJSON(JSON_VALUE(Audience_Metadata, '$.webhookResponse')) = 1
			AND JSON_QUERY(JSON_VALUE(Audience_Metadata, '$.webhookResponse'), '$.form_response') is not null

			IF @isUnenrollment <> 1
			BEGIN
			--Update the module_audience table with changed due date
				UPDATE Module_Audiences
				SET Module_Audiences.Is_Complete = 0,
					Module_Audiences.Completed_On = null,
					Module_Audiences.Completion_Percentage = 0,
					Module_Audiences.Updated_On = @now,
					Module_Audiences.Cumulative_Time_Spent = 0,
					Module_Audiences.Completion_Due_Date = IIF(@isAutoReset = 1 and @resetDelayInDays is not null, DATEADD(DAY, @resetDelayInDays, @now), Module_Audiences.Completion_Due_Date),
					Audience_Metadata = IIF(ISJSON(Audience_Metadata) = 1 and JSON_VALUE(Audience_Metadata, '$.webhookResponse') is not null, JSON_MODIFY(Audience_Metadata, '$.webhookResponse', ''), Audience_Metadata)
				FROM Module_Audiences
				INNER JOIN #tblInputUserIds
					on #tblInputUserIds.User_Id = Module_Audiences.User_Id
				WHERE Module_Audiences.Module_ID = @moduleId
			END

			IF @isUnenrollment = 1
			BEGIN

				INSERT INTO Module_Audiences_DELETED
					 ( Module_ID, User_Id, Completion_Due_Date, Published_On, Is_Complete, Completed_On, Updated_On, Is_Replay_Accessible, Participant_Duration, Participation_Log, Audience_Metadata, Completion_Percentage, Cumulative_Time_Spent, Enrollment_Type, Started_On, Last_Accessed_On, Average_Score )
				SELECT Module_ID, Module_Audiences.User_Id, Completion_Due_Date, Published_On, Is_Complete, Completed_On, Updated_On, Is_Replay_Accessible, Participant_Duration, Participation_Log, Audience_Metadata, Completion_Percentage, Cumulative_Time_Spent, Enrollment_Type, Started_On, Last_Accessed_On, Average_Score
				FROM Module_Audiences
				INNER JOIN #tblInputUserIds
					on #tblInputUserIds.User_Id = Module_Audiences.User_Id
				WHERE Module_Audiences.Module_ID = @moduleId

				DELETE ma from Module_Audiences ma
				INNER JOIN #tblInputUserIds
					on #tblInputUserIds.User_Id = ma.User_Id
				WHERE ma.Module_Id = @moduleId
			END

		IF @@TRANCOUNT > 0
         COMMIT
		
   END TRY

   BEGIN CATCH 

      IF @@TRANCOUNT > 0
         ROLLBACK
	 SELECT @error = ERROR_MESSAGE()

   END CATCH
   SELECT @error
	SELECT distinct Assignment_Id FROM #assignmentIdsToRemoveNotifications
	SELECT distinct Blob_Url FROM #blobAssetsToDelete
	SELECT distinct Token FROM #surveyResponseTokens
END
GO
---- End of Script 19


IF (SELECT JSON_VALUE(Setting_Value, '$.peopleEvaluationConfiguration.isFrontlineUsecase') FROM Application_settings WHERE Setting_Id = 42) IS NULL
BEGIN
    PRINT 'Adding isFrontlineUsecase property in peopleEvaluationConfiguration under Setting_Id = 42';
    UPDATE Application_Settings 
	SET Setting_Value = JSON_MODIFY(Setting_Value, '$.peopleEvaluationConfiguration.isFrontlineUsecase', CAST(0 AS BIT))
	where Setting_Id = 42
END
ELSE
    PRINT 'isFrontlineUsecase property is already exists in peopleEvaluationConfiguration under Setting_Id = 42';
GO
---- End of Script 20


Update Constants_Language SET Language_Name = N'Español' WHERE Disprz_Language_Code = 'es'
GO
---- End of Script 21


-- New App Setting for feature walkthrough configuration under System Settings JSON - Setting 42
-- By Vignesh

-- Sample configuration for slides given below
--{"trainer":{"allowNextOnVideoCompletion":"true","id":1,"dismissable":true,"slides":[{"orientationTitle":"We are so excited to introduce you to your brand new learning homepage!","message":"Here is a quick walkthrough of what to look out for on your new page.","title":"Welcome {0} {1}"},{"message":"Look out for exciting courses, events and promotions from your company.","image":"https://disprzblobindia.blob.core.windows.net/skilltronassetspublic/Images/screenshots/banner.png"},{"message":"","video":"https://disprzblobindia.blob.core.windows.net/skilltronassetspublic/Images/screenshots/petronas/demo.mp4","videoThumbnailUrl":"https://disprzblobindia.blob.core.windows.net/skilltronassetspublic/Images/screenshots/whats-new.png"},{"image":"https://disprzblobindia.blob.core.windows.net/skilltronassetspublic/Images/screenshots/my-learning-progress.png","message":"Your learning overview has a new look, plus we added your rank, your individual analytics and more about your skills and social learning!"}]},"admin":{},"learner":{"allowNextOnVideoCompletion":"true","id":1,"dismissable":true,"orientationMessage":"","slides":[{"message":"","video":"https://disprzblobindia.blob.core.windows.net/skilltronassetspublic/Images/screenshots/petronas/demo.mp4","videoThumbnailUrl":"https://disprzblobindia.blob.core.windows.net/skilltronassetspublic/Images/screenshots/whats-new.png"}]}}

IF (SELECT CAST(JSON_QUERY(Setting_Value, '$.walkthroughSlidesConfig') AS NVARCHAR(500)) FROM Application_settings WHERE Setting_Id = 42) IS NULL
BEGIN
	PRINT 'Adding new setting for feature walkthrough configuration under Setting_Id = 42';
	UPDATE Application_settings
	SET Setting_Value = JSON_MODIFY(Setting_Value, '$.walkthroughSlidesConfig', 
			JSON_QUERY('{"trainer":{},"admin":{},"learner":{}}}')
		)
	WHERE Setting_Id = 42;
END
ELSE 
	PRINT 'Setting for disprz workflow already present under Setting_Id = 42';
GO
---- End of Script 22


-- Adding new widget config for customModules
IF NOT EXISTS(select 1 FROM Application_Settings where Setting_Id = 34 
	AND JSON_QUERY(Setting_Value, '$.learnerLandingPage.default.widgets') LIKE '%customModulesView%')
BEGIN
	Declare @apiParams nvarchar(max) = JSON_QUERY('{"toExcludeEnrolledModules":true,"skillId":9694}');
	Declare @customModuleConfig nvarchar(max) = JSON_QUERY('{"apiToInvoke":"api/module/nlpSearch","apiCallType":"POST","apiParams":' + @apiParams + '}');
	UPDATE Application_Settings 
	SET Setting_Value = 
		JSON_MODIFY(Setting_Value, 'append $.learnerLandingPage.default.widgets', 
			JSON_QUERY('{ "componentId": "customModulesView", "title": "Custom Modules", "customModuleConfig":' + @customModuleConfig + '}')
		) 
	where Setting_Id = 34
END
GO

-- Adding new widgetorder config for customModules
/* IF NOT EXISTS(select 1 FROM Application_Settings where Setting_Id = 34 
AND JSON_QUERY(Setting_Value, '$.learnerLandingPage.default.widgetsOrdering') LIKE '%customModulesView%')
BEGIN
UPDATE Application_Settings 
	SET Setting_Value = 
		JSON_MODIFY(Setting_Value, 'append $.learnerLandingPage.default.widgetsOrdering', 'customModulesView') 
	where Setting_Id = 34
END
GO*/
---- End of Script 23


IF OBJECT_ID('Contest_Badge_Mapping', 'U') IS NULL
    BEGIN
        CREATE TABLE [dbo].[Contest_Badge_Mapping]
        (
            [Mapping_Id] [int] IDENTITY (1,1) NOT NULL,
            [Contest_Id] [int]                NOT NULL,
            [Badge_Id]   [int]                NOT NULL,
            [Job_Id]     [uniqueidentifier]   NOT NULL,
            CONSTRAINT [PK_Contest_Badge_Mapping] PRIMARY KEY CLUSTERED
                (
                 [Mapping_Id] ASC
                    ) WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON) ON [PRIMARY]
        ) ON [PRIMARY]
    END
GO

IF OBJECT_ID('Contest_Badges', 'U') IS NULL
    BEGIN
        CREATE TABLE [dbo].[Contest_Badges]
        (
            [Badge_Id]               [int] IDENTITY (1,1) NOT NULL,
            [Badge_Name]             [nvarchar](300)      NOT NULL,
            [Periodicity]            [nvarchar](50)       NOT NULL,
            [Winner_Allocation]      [int]                NOT NULL,
            [Evaluation_Criteria_Id] [int]                NOT NULL,
            [Badge_Image_Url]        [nvarchar](max)      NULL,
            [Created_On]             [datetime]           NOT NULL,
            [Created_By]             [int]                NOT NULL,
            [Updated_On]             [datetime]           NOT NULL,
            [Updated_By]             [int]                NOT NULL,
            CONSTRAINT [PK_Contest_Badges] PRIMARY KEY CLUSTERED
                (
                 [Badge_Id] ASC
                    ) WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON) ON [PRIMARY]
        ) ON [PRIMARY] TEXTIMAGE_ON [PRIMARY]

        ALTER TABLE [dbo].[Contest_Badges]
            ADD CONSTRAINT [DF_Contest_Badges_Created_On] DEFAULT (getutcdate()) FOR [Created_On]

        ALTER TABLE [dbo].[Contest_Badge_Mapping]
            WITH CHECK ADD CONSTRAINT [FK_Contest_Badge_Mapping_Contest_Badges] FOREIGN KEY ([Badge_Id])
                REFERENCES [dbo].[Contest_Badges] ([Badge_Id])
        ALTER TABLE [dbo].[Contest_Badge_Mapping]
            CHECK CONSTRAINT [FK_Contest_Badge_Mapping_Contest_Badges]
    END
GO

IF OBJECT_ID('Contest_Criteria_Definitions', 'U') IS NULL
    BEGIN
        CREATE TABLE [dbo].[Contest_Criteria_Definitions]
        (
            [Contest_Criteria_Definition_Id] [int]           NOT NULL,
            [Name]                           [nvarchar](300) NOT NULL,
            [Description]                    [nvarchar](max) NOT NULL,
            CONSTRAINT [PK_Contest_Criteria_Definitions] PRIMARY KEY CLUSTERED
                (
                 [Contest_Criteria_Definition_Id] ASC
                    ) WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON) ON [PRIMARY]
        ) ON [PRIMARY] TEXTIMAGE_ON [PRIMARY]

        ALTER TABLE [dbo].[Contest_Badges]
            WITH CHECK ADD CONSTRAINT [FK_Contest_Badges_Contest_Criteria_Definitions] FOREIGN KEY ([Evaluation_Criteria_Id])
                REFERENCES [dbo].[Contest_Criteria_Definitions] ([Contest_Criteria_Definition_Id])
        ALTER TABLE [dbo].[Contest_Badges]
            CHECK CONSTRAINT [FK_Contest_Badges_Contest_Criteria_Definitions]
    END
GO

IF OBJECT_ID('Contest_Scoring_Types', 'U') IS NULL
    BEGIN
        CREATE TABLE [dbo].[Contest_Scoring_Types]
        (
            [Scoring_Type_Id]   [int]           NOT NULL,
            [Scoring_Type_Name] [nvarchar](300) NOT NULL,
            [Description]       [nvarchar](max) NOT NULL,
            CONSTRAINT [PK_Contest_Scoring_Types] PRIMARY KEY CLUSTERED
                (
                 [Scoring_Type_Id] ASC
                    ) WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON) ON [PRIMARY]
        ) ON [PRIMARY] TEXTIMAGE_ON [PRIMARY]
    END
GO

IF OBJECT_ID('Contest_Themes', 'U') IS NULL
    BEGIN
        CREATE TABLE [dbo].[Contest_Themes]
        (
            [Contest_Theme_Id]   [int]           NOT NULL,
            [Contest_Theme_Name] [nvarchar](300) NOT NULL,
            [Theme_Data]         [nvarchar](max) NOT NULL,
            CONSTRAINT [PK_Contest_Themes] PRIMARY KEY CLUSTERED
                (
                 [Contest_Theme_Id] ASC
                    ) WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON) ON [PRIMARY]
        ) ON [PRIMARY] TEXTIMAGE_ON [PRIMARY]
    END
GO

IF OBJECT_ID('Contests', 'U') IS NULL
    BEGIN
        CREATE TABLE [dbo].[Contests]
        (
            [Contest_Id]      [int] IDENTITY (1,1) NOT NULL,
            [Contest_Name]    [nvarchar](300)      NOT NULL,
            [Start_Date]      [datetime]           NOT NULL,
            [End_Date]        [datetime]           NOT NULL,
            [Theme_Id]        [int]                NOT NULL,
            [Scoring_Type_Id] [int]                NOT NULL,
            [Created_On]      [datetime]           NOT NULL,
            [Created_By]      [nchar](10)          NOT NULL,
            [Updated_On]      [datetime]           NOT NULL,
            [Updated_By]      [int]                NOT NULL,
            CONSTRAINT [PK_Contests] PRIMARY KEY CLUSTERED
                (
                 [Contest_Id] ASC
                    ) WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON) ON [PRIMARY]
        ) ON [PRIMARY]

        ALTER TABLE [dbo].[Contests]
            ADD CONSTRAINT [DF_Table_1_Created_On] DEFAULT (getutcdate()) FOR [Created_On]

        ALTER TABLE [dbo].[Contest_Badge_Mapping]
            WITH CHECK ADD CONSTRAINT [FK_Contest_Badge_Mapping_Contests] FOREIGN KEY ([Contest_Id])
                REFERENCES [dbo].[Contests] ([Contest_Id])
        ALTER TABLE [dbo].[Contest_Badge_Mapping]
            CHECK CONSTRAINT [FK_Contest_Badge_Mapping_Contests]
    END
GO

IF OBJECT_ID('Contest_User_Badges', 'U') IS NULL
    BEGIN
        CREATE TABLE [dbo].[Contest_User_Badges]
        (
            [Contest_Id]      [int]           NOT NULL,
            [User_Id]         [int]           NOT NULL,
            [Badge_Id]        [int]           NOT NULL,
            [Badge_Earned_On] [datetime]      NOT NULL,
            [MetaData]        [nvarchar](max) NULL
        ) ON [PRIMARY] TEXTIMAGE_ON [PRIMARY]

        ALTER TABLE [dbo].[Contest_User_Badges]
            ADD CONSTRAINT [DF_Contest_User_Badges_Badge_Earned_On] DEFAULT (getutcdate()) FOR [Badge_Earned_On]

        ALTER TABLE [dbo].[Contest_User_Badges]
            WITH CHECK ADD CONSTRAINT [FK_Contest_User_Badges_Contest_Badges] FOREIGN KEY ([Badge_Id])
                REFERENCES [dbo].[Contest_Badges] ([Badge_Id])

        ALTER TABLE [dbo].[Contest_User_Badges]
            CHECK CONSTRAINT [FK_Contest_User_Badges_Contest_Badges]

        ALTER TABLE [dbo].[Contest_User_Badges]
            WITH CHECK ADD CONSTRAINT [FK_Contest_User_Badges_Contests] FOREIGN KEY ([Contest_Id])
                REFERENCES [dbo].[Contests] ([Contest_Id])

        ALTER TABLE [dbo].[Contest_User_Badges]
            CHECK CONSTRAINT [FK_Contest_User_Badges_Contests]

    END
GO

IF OBJECT_ID('Contest_User_Points', 'U') IS NULL
    BEGIN
        CREATE TABLE [dbo].[Contest_User_Points]
        (
            [Contest_Id]        [int]            NOT NULL,
            [User_Id]           [int]            NOT NULL,
            [Points_Earned]     [decimal](18, 2) NOT NULL,
            [Contest_User_Rank] [int]            NOT NULL,
            [Created_On]        [datetime]       NOT NULL,
            [Updated_On]        [datetime]       NOT NULL,
            CONSTRAINT [PK_Contest_User_Points] PRIMARY KEY CLUSTERED
                (
                 [Contest_Id] ASC,
                 [User_Id] ASC
                    ) WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON) ON [PRIMARY]
        ) ON [PRIMARY]

        ALTER TABLE [dbo].[Contest_User_Points]
            ADD CONSTRAINT [DF_Contest_User_Points_Created_On] DEFAULT (getutcdate()) FOR [Created_On]

        ALTER TABLE [dbo].[Contest_User_Points]
            WITH CHECK ADD CONSTRAINT [FK_Contest_User_Points_Contests] FOREIGN KEY ([Contest_Id])
                REFERENCES [dbo].[Contests] ([Contest_Id])

        ALTER TABLE [dbo].[Contest_User_Points]
            CHECK CONSTRAINT [FK_Contest_User_Points_Contests]
    END
GO

IF NOT EXISTS(SELECT 1
              FROM Contest_Criteria_Definitions)
    BEGIN
        INSERT [dbo].[Contest_Criteria_Definitions] ([Contest_Criteria_Definition_Id], [Name], [Description])
        VALUES (1, N'Completed all pushed Modules till the end of the previous week', N'')

        INSERT [dbo].[Contest_Criteria_Definitions] ([Contest_Criteria_Definition_Id], [Name], [Description])
        VALUES (2, N'Taking maximum Modules and Artefacts outside one''s Skills', N'')

        INSERT [dbo].[Contest_Criteria_Definitions] ([Contest_Criteria_Definition_Id], [Name], [Description])
        VALUES (3, N'Maximum learning hours on the weekend', N'')

        INSERT [dbo].[Contest_Criteria_Definitions] ([Contest_Criteria_Definition_Id], [Name], [Description])
        VALUES (4, N'A Learner has spent at least 15 minutes on the platform on every day of the week.', N'')

    END
GO

IF NOT EXISTS(SELECT 1
              FROM Contest_Badges)
    BEGIN
        SET IDENTITY_INSERT [dbo].[Contest_Badges] ON

        INSERT [dbo].[Contest_Badges] ([Badge_Id], [Badge_Name], [Periodicity], [Winner_Allocation],
                                       [Evaluation_Criteria_Id],
                                       [Badge_Image_Url], [Created_On], [Created_By], [Updated_On], [Updated_By])
        VALUES (1, N'Serial Winners Award', N'Weekly', 100, 1,
                N'https://disprzblobindia.blob.core.windows.net/skilltronassetspublic/appassets/disprzproductassets/contentfeature/romantheme/assets/images/badge-1.svg',
                GETUTCDATE(), 0, GETUTCDATE(), 0)


        INSERT [dbo].[Contest_Badges] ([Badge_Id], [Badge_Name], [Periodicity], [Winner_Allocation],
                                       [Evaluation_Criteria_Id],
                                       [Badge_Image_Url], [Created_On], [Created_By], [Updated_On], [Updated_By])
        VALUES (2, N'Explorers Shield', N'Weekly', 25, 2,
                N'https://disprzblobindia.blob.core.windows.net/skilltronassetspublic/appassets/disprzproductassets/contentfeature/romantheme/assets/images/badge-2.svg',
                GETUTCDATE(), 0, GETUTCDATE(), 0)

        INSERT [dbo].[Contest_Badges] ([Badge_Id], [Badge_Name], [Periodicity], [Winner_Allocation],
                                       [Evaluation_Criteria_Id],
                                       [Badge_Image_Url], [Created_On], [Created_By], [Updated_On], [Updated_By])
        VALUES (3, N'Weekend Giants Medal', N'Weekly', 25, 3,
                N'https://disprzblobindia.blob.core.windows.net/skilltronassetspublic/appassets/disprzproductassets/contentfeature/romantheme/assets/images/badge-3.svg',
                GETUTCDATE(), 0, GETUTCDATE(), 0)

        INSERT [dbo].[Contest_Badges] ([Badge_Id], [Badge_Name], [Periodicity], [Winner_Allocation],
                                       [Evaluation_Criteria_Id],
                                       [Badge_Image_Url], [Created_On], [Created_By], [Updated_On], [Updated_By])
        VALUES (4, N'Energiser Bunny Award', N'Weekly', 100, 4,
                N'https://disprzblobindia.blob.core.windows.net/skilltronassetspublic/appassets/disprzproductassets/contentfeature/romantheme/assets/images/badge-4.svg',
                GETUTCDATE(), 0, GETUTCDATE(), 0)

        SET IDENTITY_INSERT [dbo].[Contest_Badges] OFF
    END

GO

IF NOT EXISTS(SELECT 1
              FROM Contest_Scoring_Types)
    BEGIN
        INSERT [dbo].[Contest_Scoring_Types] ([Scoring_Type_Id], [Scoring_Type_Name], [Description])
        VALUES (1, N'Ease Out High',
                N'Very easy to climb or fall in lower ranks; Very hard to climb or fall in higher ranks')

        INSERT [dbo].[Contest_Scoring_Types] ([Scoring_Type_Id], [Scoring_Type_Name], [Description])
        VALUES (2, N'Ease Out Moderate',
                N'Moderately easy to climb or fall in lower ranks; Moderately hard to climb or fall in higher ranks')

        INSERT [dbo].[Contest_Scoring_Types] ([Scoring_Type_Id], [Scoring_Type_Name], [Description])
        VALUES (3, N'Linear', N'Equally easy to climb or fall in all ranks')

        INSERT [dbo].[Contest_Scoring_Types] ([Scoring_Type_Id], [Scoring_Type_Name], [Description])
        VALUES (4, N'Ease In Moderate',
                N'Moderately easy to climb or fall in higher ranks; Moderately hard to climb or fall in lower ranks')

        INSERT [dbo].[Contest_Scoring_Types] ([Scoring_Type_Id], [Scoring_Type_Name], [Description])
        VALUES (5, N'Ease In High',
                N'Very easy to climb or fall in higher ranks; Very hard to climb or fall in lower ranks')
    END
GO

IF NOT EXISTS(SELECT 1
              FROM Contest_Themes)
    BEGIN
        INSERT [dbo].[Contest_Themes] ([Contest_Theme_Id], [Contest_Theme_Name], [Theme_Data])
        VALUES (1, N'Roman Army Rank',
                N'{"url":"https://disprzcdn.disprz.com/skilltronassetspublic/appassets/disprzproductassets/contentfeature/romantheme/badge-learner.mustache?v=1","ranks":[{"id":1,"title":"Commander","description":"CONGRATULATIONS! You are the now the overall legion commander. You are at the highest rank and the most respected. This post is filled by a senator and appointed by the emperor himself."},{"id":2,"title":"Lieutenant","description":"The position of a legate is a highly lucrative one. Not only do you receive very large shares of military rewards, you will also influence high-ranking political figures in Roman politics."},{"id":3,"title":"Quaestor","description":"You enjoy unrestricted access and command to the public treasury, the military chest and the supplies."},{"id":4,"title":"Cohors Pretoria","description":"The Praetorian Guard is an elite unit of the Imperial Roman Army. As a member of this, you serve as the personal bodyguard and intelligence for Roman Emperors."},{"id":5,"title":"Tribuni Militum","description":"Achieving a military tribune''s rank is a great stepping stone to the Senate. You are now a commander of a legion of 3000. Congratulations!"},{"id":6,"title":"Centurion","description":"You are in an important role in the Roman Army and will have a 100 men in your command."},{"id":7,"title":"Immunes","description":"Finally, a respectable position! The higher officials think you have special skills. You will be immune from combat and have a specialised role in the army."},{"id":8,"title":"Beneficiarii","description":"Your confidential reference note reads, \"The bearer of this letter is an orderly assigned to run errands and perform various services for higher army officials and their families. Not for combat.\""},{"id":9,"title":"Conicen","description":"As a Musician er.. Horn-blower, you have a critical role in the century. It''s a rare position where everyone''s waiting to hear from you."},{"id":10,"title":"Munifex","description":"Being a Private in the Roman Army, you are entitled to a basic pay and fatigue duties. Don''t feel shy to ask for your entitlements!"}]}')
    END
GO

---- End of Script 24

IF OBJECT_ID('Contest_User_Points_History', 'U') IS NULL
    BEGIN
        CREATE TABLE [dbo].[Contest_User_Points_History]
        (
            [Contest_Points_History_Id] [int] IDENTITY (1,1) NOT NULL,
            [Contest_Id]                [int]                NOT NULL,
            [User_Id]                   [int]                NOT NULL,
            [Points_Earned]             [decimal](18, 2)     NOT NULL,
            [Contest_User_Rank]         [int]                NOT NULL,
            [Created_On]                [datetime]           NOT NULL,
            [Updated_On]                [datetime]           NOT NULL,
            CONSTRAINT [PK_Contest_User_Points_History] PRIMARY KEY CLUSTERED
                (
                 [Contest_Points_History_Id] ASC
                    ) WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON) ON [PRIMARY]
        ) ON [PRIMARY]

        ALTER TABLE [dbo].[Contest_User_Points_History]
            ADD CONSTRAINT [DF_Contest_User_Points_History_Created_On] DEFAULT (getutcdate()) FOR [Created_On]
    END
GO
