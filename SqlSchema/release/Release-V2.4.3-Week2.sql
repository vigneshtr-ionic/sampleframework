

IF NOT EXISTS(Select TOP 1 * FROM Constants_Email_Types Where Email_Type_Id = 82)
BEGIN
	INSERT INTO Constants_Email_Types VALUES(82,'When a Pass criteria update affecting the Quiz result',
	'https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/NewUserWelcomeEmail.html',
	'completedOn,moduleName,skillName,userFullName,skillTerminology,moduleTerminology,oldResult,newResult,isReattemptAllowed,trainerTerminology,moduleUrl',
	'Your Pass Status for an assessment has changed',
	'Dear {{userFullName}},<br/><br/>The passing criteria for the below assessment was modified by the {{trainerTerminology}} and has thereby changed your result:<br/><br/> <b>{{moduleTerminology}} Name:</b> {{moduleName}} <br/> <b>{{skillTerminology}} Name:</b> {{skillName}} <br/><b> Completed On:</b> {{completedOn}} <br/><br/><br/><br/><b> Old Result:</b> {{oldResult}} <br/><b> New Result:</b> {{newResult}} <br/><br/> To view the updated results <a href="{{moduleUrl}}">click here</a> to go to the module.<br/><br/>{{#if isFailed}} {{#if isReattemptAllowed}} You are advised to re-attempt the test. You may contact your manager for more information regarding this change.{{#else}}You may contact your manager for more information regarding this change.{{/if}}{{#else}}Congratulations for passing this assessment. You may contact your manager for more information regarding this change.{{/if}}',
	'<br/><br/><b>Regards,</b><br/> Administrator<br/><br/>',
	'https://disprzblobindia.blob.core.windows.net/skilltronassetspublic/logo/disprzlogo.png',
	'{}',
	NULL)
END
GO


IF NOT EXISTS(SELECT * FROM Constants_Notification_Types where Notification_Type_Id = 58)
BEGIN
INSERT INTO Constants_Notification_Types
(Notification_Type_Name,Notification_Text,MetaData,Locale_Settings)
VALUES
('QUIZ_RESULT_CHANGED','Your Pass Status for an assessment in {0} has changed. Click here to view the updated result.',null,'{"Notification_Text":{"bh-ind":"BH - Your Pass Status for an assessment in {0} has changed. Click here to view the updated result.","th":"Your Pass Status for an assessment in {0} has changed. Click here to view the updated result."}}');
END
GO
---- End of Script 1


IF NOT EXISTS(Select TOP 1 * FROM Constants_Email_Types Where Email_Type_Id = 82)
BEGIN
	INSERT INTO Constants_Email_Types VALUES(82,'When a Pass criteria update affecting the Quiz result',
	'https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/NewUserWelcomeEmail.html',
	'completedOn,moduleName,skillName,userFullName,skillTerminology,moduleTerminology,oldResult,newResult,isReattemptAllowed,trainerTerminology,moduleUrl',
	'Your Pass Status for an assessment has changed',
	'Dear {{userFullName}},<br/><br/>The passing criteria for the below assessment was modified by the {{trainerTerminology}} and has thereby changed your result:<br/><br/> <b>{{moduleTerminology}} Name:</b> {{moduleName}} <br/> <b>{{skillTerminology}} Name:</b> {{skillName}} <br/><b> Completed On:</b> {{completedOn}} <br/><br/><br/><br/><b> Old Result:</b> {{oldResult}} <br/><b> New Result:</b> {{newResult}} <br/><br/> To view the updated results <a href="{{moduleUrl}}">click here</a> to go to the module.<br/><br/>{{#if isFailed}} {{#if isReattemptAllowed}} You are advised to re-attempt the test. You may contact your manager for more information regarding this change.{{#else}}You may contact your manager for more information regarding this change.{{/if}}{{#else}}Congratulations for passing this assessment. You may contact your manager for more information regarding this change.{{/if}}',
	'<br/><br/><b>Regards,</b><br/> Administrator<br/><br/>',
	'https://disprzblobindia.blob.core.windows.net/skilltronassetspublic/logo/disprzlogo.png',
	'{}',
	NULL)
END
GO


IF NOT EXISTS(SELECT * FROM Constants_Notification_Types where Notification_Type_Id = 58)
BEGIN
INSERT INTO Constants_Notification_Types
(Notification_Type_Name,Notification_Text,MetaData,Locale_Settings)
VALUES
('QUIZ_RESULT_CHANGED','Your Pass Status for an assessment in {0} has changed. Click here to view the updated result.',null,'{"Notification_Text":{"bh-ind":"BH - Your Pass Status for an assessment in {0} has changed. Click here to view the updated result.","th":"Your Pass Status for an assessment in {0} has changed. Click here to view the updated result."}}');
END
GO
---- End of Script 2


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
	Login_Time DATETIME,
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
User_Sessions.Login_Time,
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
User_Sessions_DELETED.Login_Time,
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
	select userId from #tblTempSessionsTable
	ORDER BY Login_Time '  + ISNULL(@orderByType,'Asc')  + '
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
---- End of Script 3


IF NOT EXISTS(Select TOP 1 * FROM Constants_Email_Types Where Email_Type_Id = 82)
BEGIN
	INSERT INTO Constants_Email_Types VALUES(82,'When a Pass criteria update affecting the Quiz result',
	'https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/NewUserWelcomeEmail.html',
	'completedOn,moduleName,skillName,userFullName,skillTerminology,moduleTerminology,oldResult,newResult,isReattemptAllowed,trainerTerminology,moduleUrl',
	'Your Pass Status for an assessment has changed',
	'Dear {{userFullName}},<br/><br/>The passing criteria for the below assessment was modified by the {{trainerTerminology}} and has thereby changed your result:<br/><br/> <b>{{moduleTerminology}} Name:</b> {{moduleName}} <br/> <b>{{skillTerminology}} Name:</b> {{skillName}} <br/><b> Completed On:</b> {{completedOn}} <br/><br/><br/><br/><b> Old Result:</b> {{oldResult}} <br/><b> New Result:</b> {{newResult}} <br/><br/> To view the updated results <a href="{{moduleUrl}}">click here</a> to go to the module.<br/><br/>{{#if isFailed}} {{#if isReattemptAllowed}} You are advised to re-attempt the test. You may contact your manager for more information regarding this change.{{#else}}You may contact your manager for more information regarding this change.{{/if}}{{#else}}Congratulations for passing this assessment. You may contact your manager for more information regarding this change.{{/if}}',
	'<br/><br/><b>Regards,</b><br/> Administrator<br/><br/>',
	'https://disprzblobindia.blob.core.windows.net/skilltronassetspublic/logo/disprzlogo.png',
	'{}',
	NULL)
END
GO


IF NOT EXISTS(SELECT * FROM Constants_Notification_Types where Notification_Type_Id = 58)
BEGIN
INSERT INTO Constants_Notification_Types
(Notification_Type_Name,Notification_Text,MetaData,Locale_Settings)
VALUES
('QUIZ_RESULT_CHANGED','Your Pass Status for an assessment in {0} has changed. Click here to view the updated result.',null,'{"Notification_Text":{"bh-ind":"BH - Your Pass Status for an assessment in {0} has changed. Click here to view the updated result.","th":"Your Pass Status for an assessment in {0} has changed. Click here to view the updated result."}}');
END
GO
---- End of Script 4


SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO

CREATE OR ALTER PROCEDURE MarkActivityAsComplete
	@activityId INT,
	@moduleId INT,
	@userId INT
AS
BEGIN


DECLARE @activityCompletionRowsAffectedCount INT = 0;
DECLARE @moduleSummaryRowsAffectedCount INT = 0;
DECLARE @skillAnalyticsRowsAffectedCount INT = 0;

-- Activity Completion Update or Insert --
UPDATE Learner_Activity_Completion set Is_Complete = 1, Updated_On = GETUTCDATE(),Completed_On = GETUTCDATE()
		where Activity_Id = @activityId AND User_Id = @userId 

SELECT @activityCompletionRowsAffectedCount = @@ROWCOUNT

IF @activityCompletionRowsAffectedCount = 0
	BEGIN
		
		   INSERT INTO Learner_Activity_Completion (Activity_Id,User_Id,Is_Complete,Completion_Metadata,
		   Completed_On,Cumulative_Time_Spent,Updated_On)
		   VALUES (@activityId,@userId,1,'',GETUTCDATE(),0,GETUTCDATE());
		-- #End Activity Completion Insert --
	END

-- Learner module summary Update or Insert -- 
 UPDATE Learner_Module_Summary SET Updated_On = GETUTCDATE(), 
	   Completed_Activities = (Completed_Activities + 1) WHERE Module_Id = @moduleId AND User_Id = @userId

SELECT @moduleSummaryRowsAffectedCount = @@ROWCOUNT

IF @moduleSummaryRowsAffectedCount = 0
	BEGIN
		INSERT INTO Learner_Module_Summary (Module_Id,User_Id,Completed_Activities,Updated_On) VALUES 
	   (@moduleId,@userId,1,GETUTCDATE()) 
	END
-- #End Learner module summary check and Insert --



-- Learner_Skill_Analytics check and Insert --
CREATE TABLE #moduleRecord
(
	 moduleId INT,
	 skillId INT,
	 moduleType INT,
	 activityCount INT
)
INSERT INTO #moduleRecord
	Select Module_ID,Skill_ID,Module_Type,(Select count(distinct JSON_VALUE(Mapping_Meta_Data,'$.groupId')) from Module_Activities_Mapping where Module_Id = @moduleId) from Modules where Module_ID = @moduleId

DECLARE @moduleType INT = (Select top 1 moduleType from #moduleRecord);
DECLARE @skillId INT = (Select top 1 skillId from #moduleRecord);
DECLARE @activityCount INT = (Select top 1 activityCount from #moduleRecord);

IF(@moduleType = 1)
	BEGIN
	-- // Commenting this as part of DIS-7130
	---- # Learner_Skill_Analytics Update OR Insert --
	--	UPDATE Learner_Skill_Analytics SET Completed_Activities_Count = Completed_Activities_Count + 1,
	--	Completed_Activities_Percentage = (CAST(Completed_Activities_Count + 1  AS DECIMAL(18,2))/ @activityCount)*100,
	--	Updated_On = GETUTCDATE() 
	--	WHERE Skill_Id = @skillId AND User_Id = @userId

	--	SELECT @skillAnalyticsRowsAffectedCount = @@ROWCOUNT;
	--	IF @skillAnalyticsRowsAffectedCount = 0
	--		BEGIN
	--			INSERT INTO Learner_Skill_Analytics 
	--			(Skill_Id,User_Id,Completed_Activities_Count,Cumulative_Time_Spent,Completed_Activities_Percentage,Updated_On) values
	--			(@skillId,@userId,1,0,(CAST(1  AS DECIMAL(18,2))/@activityCount) * 100,GETUTCDATE())
	--		END
	---- #End Learner_Skill_Analytics check and Insert --

		-- Learner Module Completion --

		CREATE TABLE #completedActivities
		(
			activityId INT,
			groupId NVARCHAR(MAX)
		)

		CREATE TABLE #availableActivities
		(
			activityId INT,
			groupId NVARCHAR(MAX)
		)

		CREATE TABLE #completedMandatoryActivites
		(
			activityId INT,
			groupId NVARCHAR(MAX)
		)

		CREATE TABLE #mandatoryActivities
		(
		  activityId INT,
		  groupID NVARCHAR(MAX)
		)

		INSERT INTO #completedActivities
			Select maa.Activity_ID,JSON_VALUE(Mapping_Meta_Data,'$.groupId') from Module_Activities_Mapping maa
			JOIN Learner_Activity_Completion lac on maa.Activity_Id = lac.Activity_Id
			AND lac.User_Id = @userId
			JOIN Activities a on maa.Activity_Id = a.Activity_Id
			WHERE maa.Module_ID = @moduleId 

		INSERT INTO #completedMandatoryActivites
			Select maa.Activity_ID,JSON_VALUE(Mapping_Meta_Data,'$.groupId') from Module_Activities_Mapping maa
			JOIN Learner_Activity_Completion lac on maa.Activity_Id = lac.Activity_Id
			AND lac.User_Id = @userId
			JOIN Activities a on maa.Activity_Id = a.Activity_Id
			WHERE maa.Module_ID = @moduleId and a.Is_Mandatory = 1

		INSERT INTO #mandatoryActivities
			Select maa.Activity_ID,JSON_VALUE(Mapping_Meta_Data,'$.groupId') from Module_Activities_Mapping maa
			JOIN Activities a on maa.Activity_Id = a.Activity_Id
			WHERE maa.Module_ID = @moduleId and a.Is_Mandatory = 1

		INSERT INTO #availableActivities
			Select maa.Activity_ID,JSON_VALUE(Mapping_Meta_Data,'$.groupId') from Module_Activities_Mapping maa
			JOIN Activities a on maa.Activity_Id = a.Activity_Id
			WHERE maa.Module_ID = @moduleId

		DECLARE @completedActivitiesCount INT = (select count(distinct groupId) from #completedActivities);
		DECLARE @availableActivitiesCount INT  = (Select count(distinct groupId) from #availableActivities);


		-- Some mandatory activities are incomplete --
		IF EXISTS (Select activityId from #mandatoryActivities WHERE NOT EXISTS(Select 1 from #completedMandatoryActivites 
		WHERE #completedMandatoryActivites.groupId = #mandatoryActivities.groupID))
			BEGIN
				UPDATE Module_Audiences SET Completion_Percentage = CAST((CAST(@completedActivitiesCount  AS DECIMAL(18,2))
				/ @availableActivitiesCount) * 100 AS decimal(18,2)),Updated_On = GETUTCDATE() WHERE Module_ID = @moduleId AND User_Id = @userId
			END
		ELSE
			BEGIN

				-- Updating Time spent --
				UPDATE Module_Audiences SET Cumulative_Time_Spent = (SELECT SUM(DATEDIFF(MINUTE,la.Start_Time,la.End_Time)) from Module_Activities_Mapping maa
					JOIN Learner_Activity_Analytics la on maa.Activity_ID = la.Activity_Id
					AND la.User_Id = @userId where maa.Module_ID = @moduleId) ,Updated_On = GETUTCDATE()
						WHERE Module_ID = @moduleId AND User_Id = @userId


					-- All mandatory activities are completed and module not marked as completed --
				IF EXISTS(Select 1 from Module_Audiences WHERE Module_ID = @moduleId AND User_Id = @userId AND Is_Complete = 0)
					BEGIN
						UPDATE Module_Audiences SET Completion_Percentage = 
						CAST((CAST(@completedActivitiesCount AS DECIMAL(18,2))
						/ @availableActivitiesCount * 100) AS decimal(18,2)),
						Is_Complete = 1, Completed_On = GETUTCDATE(),Updated_On = GETUTCDATE()
						WHERE Module_ID = @moduleId AND User_Id = @userId

						-- Updating completed module count in skill analytics --
						UPDATE Learner_Skill_Analytics SET Completed_Modules_Count = Completed_Modules_Count + 1,
						Completed_Modules_Percentage = (CAST(Completed_Modules_Count + 1   AS DECIMAL(18,2)) / (Select count(*) from Module_Audiences ma
						JOIN Modules m on ma.Module_ID = m.Module_ID
						JOIN Learner_Skill_Analytics lsa on m.Skill_ID = lsa.Skill_Id AND lsa.User_Id = @userId
						WHERE m.Skill_ID = @skillId
						AND ma.User_Id = @userId) *100),
						Updated_On = GETUTCDATE()
						WHERE Skill_Id = @skillId AND User_Id = @userId
					END
			END
	END
END
GO
---- End of Script 5


CREATE OR ALTER   PROCEDURE [dbo].[FilterEnrollableClassRoomModules]
	@moduleIds NVARCHAR(MAX)
AS
BEGIN

CREATE TABLE #tblModuleIds
(
	moduleId INT
);


CREATE TABLE #tblFilteredModulesIds
(
	moduleId INT
);

CREATE TABLE #tblModuleBatches
(
	moduleId INT,
	batchId INT,
	batchMeta NVARCHAR(MAX),
	registrationClosingDate DATETIME,
	allowedEnrollmentType INT,
	allowWaitList BIT,
	capacity INT,
	waitlistCapacity INT,
	isNominationBatch BIT,
	batchEndDate DATETIME
);

CREATE TABLE #tblClassroomModuleUsers
(
	Module_Id INT,
	Batch_Id INT,
	Batch_user_status INT
);

INSERT INTO #tblModuleIds 
   SELECT Item FROM UTIL_SplitString(@moduleIds,',');


INSERT INTO #tblModuleBatches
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
	Batch_End_Date as batchEndDate
	from Module_Batches where Module_Id IN (Select * from #tblModuleIds)
	AND Batch_Status != 3
	AND Batch_MetaData IS NOT NULL 
	AND LEN(Batch_MetaData) > 0 
	AND ISJSON(Batch_MetaData) > 0

insert into #tblClassroomModuleUsers
select ma.Module_Id,#tblModuleBatches.BatchId,
CASE When ISJSON (ma.Audience_metadata) > 0 
THEN CAST(JSON_VALUE(ISNULL(NULLIF(ma.Audience_metadata,''),'{}'),'$.participantMode') as int) ELSE 0 END as Batch_user_status
from Module_Audiences ma
cross apply
(
	select JSON_VALUE(Audience_Metadata,'$.batchId') as batchId
	union 
	select 
		batchId
		from OPENJSON(Audience_Metadata,'$.additionalBatches')
		with 
		(
			batchId int '$.batchId'
		)
) audienceBatch
inner join #tblModuleBatches on ma.Module_Id = #tblModuleBatches.ModuleId and audienceBatch.batchId = #tblModuleBatches.batchId

INSERT INTO #tblFilteredModulesIds 
  Select moduleId from #tblModuleBatches
  where 
  (
		-- Nomination Batches--
	  (
		 isNominationBatch = 1
		 AND 
		 (
			  (
				  registrationClosingDate IS NULL 
				  OR registrationClosingDate = ''
			  )
			  OR
			  (
				  registrationClosingDate IS NOT NULL 
				  AND registrationClosingDate != '' AND
				  registrationClosingDate > GETUTCDATE()
			  )
		  )
		  AND
		  (
				(waitlistCapacity IS NULL OR waitlistCapacity = 0 )
				OR 
				waitlistCapacity > 
				(
					Select count(1) from #tblClassroomModuleUsers 
					where batch_id = batchId AND Batch_user_status = 2
				)
		  )
	  )
	  OR
	  -- Normal Batches --
	  (
		  (
			  (
				  registrationClosingDate IS NULL 
				  OR registrationClosingDate = ''
			  )
			  OR
			  (
				  registrationClosingDate IS NOT NULL 
				  AND registrationClosingDate != '' AND
				  registrationClosingDate > GETUTCDATE()
			  )
		  )
		  AND 
		  (
				(
					batchEndDate IS NULL
				)
				OR
				(
				  batchEndDate IS NOT NULL AND batchEndDate > GETUTCDATE()
				)
		  )
		  AND 
		  (
			 (
				  allowedEnrollmentType = 0
				  AND
				  (
					allowWaitList = 1
					AND 
					(
						(
							capacity = 0 
							OR 
							capacity > 
								(
									Select count(1) from #tblClassroomModuleUsers 
									where batch_id = batchId AND Batch_user_status = 1
								)
						)
						OR
						(
							waitlistCapacity = 0 
							OR 
							waitlistCapacity > 
								(
									Select count(1) from #tblClassroomModuleUsers 
									where batch_id = batchId AND Batch_user_status = 2
								)
						)
					)
				  )	
				  OR
				  (
					allowWaitList = 0
					AND 
					(
						capacity = 0 
						OR 
						capacity > 
							(
								Select count(1) from #tblClassroomModuleUsers 
								where batch_id = batchId AND Batch_user_status = 1
							)
					)
				  )
			)
			OR
			(
					allowedEnrollmentType = 1
					AND
					(
						waitlistCapacity = 0 
						OR 
						waitlistCapacity > 
						(
							Select count(1) from #tblClassroomModuleUsers 
							where batch_id = batchId AND Batch_user_status = 2
						)
					)
			)
	  )
	)
)

Select Distinct moduleId from #tblFilteredModulesIds;

END

GO
---- End of Script 6


DECLARE @tableName NVARCHAR(100) = 'Module_User_Defined_Field_Associations'
DECLARE @columnNames NVARCHAR(MAX) 
DECLARE @Indexedcolumns NVARCHAR(MAX) 
DECLARE @objectId BIGINT
DECLARE @indexPresent BIT

SELECT @objectId =  Object_Id from sys.Tables where name=@tableName

SET @columnNames ='Module_Id,Field_Id,List_Item_Id'
SET @Indexedcolumns = ''

Select @Indexedcolumns = @Indexedcolumns +CONCAT((Select column_id from sys.columns where name=Item and object_id=@objectId),':',row_number() OVER (ORDER BY @columnNames),':','0')+'' from UTIL_SplitString(@columnNames,',')

;WITH CTE_Index (IndexId, IndexData)
AS
(
	Select index_id as IndexId, STRING_AGG(CONCAT(column_id,':',key_ordinal,':',is_descending_key),'') as IndexData from Sys.index_columns
		where object_id = @objectId and is_included_column = 0
	group by index_id
)

SELECT @indexPresent = 1 WHERE EXISTS (Select 1 from CTE_Index WHERE IndexData = @Indexedcolumns)

IF ISNULL(@indexPresent,0) = 0
BEGIN
	IF NOT EXISTS (SELECT 1 FROM sys.indexes  WHERE name='NclIndx_Module_User_Defined_Field_Associations_Module_Id_Field_Id_List_Item_Id' 
    AND object_id = OBJECT_ID('[dbo].[Module_User_Defined_Field_Associations]'))
	BEGIN
		CREATE NONCLUSTERED INDEX [NclIndx_Module_User_Defined_Field_Associations_Module_Id_Field_Id_List_Item_Id] ON [dbo].[Module_User_Defined_Field_Associations]
		(
			[Module_Id] ASC,
			[Field_Id] ASC,
			[List_Item_Id] ASC
		)
	END
END
---- End of Script 7

CREATE OR ALTER PROCEDURE [dbo].[GetLearnerModuleAnalytics]
	@udfFilterJson NVARCHAR(MAX),
	@managerId INT,
	@managerTypeId INT,
	@fetchNestedReportees BIT,
	@userId INT,
	@moduleFromDate DATETIME,
	@moduleToDate DATETIME,
	@programId INT,
	@skillId INT,
	@moduleId INT,
	@moduleIds VARCHAR(MAX),
	@offset INT,
	@fetchCount INT,
	@fetchUdfDetails BIT,
	@fetchManagerDetails BIT,
	@fetchAssesmentDetail BIT,
	@fetchActivityAnalytics BIT,
	@fetchModuleSpecificDetails BIT,
	@adminUserId INT,
	@orderBy NVARCHAR(300),
	@orderByType NVARCHAR(300),
	@fetchTotalCount BIT,
	@isReport BIT,
	@moduleType INT,
	@partnerId INT,
	@isComplete INT,
	@inProgress INT,
	@notStarted INT,
	@timezoneOffsetInMins INT,
	@firstName NVARCHAR(100),
	@lastName NVARCHAR(100),
	@userName NVARCHAR(150),
	@email NVARCHAR(150),
	@userContexts NVARCHAR(50),
	@userStatus INT,
	@fetchAssesmentResult BIT,
	@fetchIltDetails BIT,
	@fromTimePeriod DATETIME = null,
	@toTimePeriod DATETIME = null,
	@fetchCompletionDetails BIT = 1,
	@fetchLastAccessedOn BIT = 1,
	@journeyId INT = null,
	@journeyIds VARCHAR(MAX),
	@includeInActiveUsers BIT,
	@searchText NVARCHAR(150),
	@fetchJourneySpecificDetails BIT = 0,
	@fetchCountByStatus BIT = 0
AS

BEGIN

--DROP TABLE IF EXISTS #tblUserManagerDetails
--DROP TABLE IF EXISTS #tblFilteredUserIds
--DROP TABLE IF EXISTS #tblFilteredModuleIds
--DROP TABLE IF EXISTS #tblActivityScoresView
--DROP TABLE IF EXISTS #tblModuleDetails
--DROP TABLE IF EXISTS #tblFilteredModuleAndUserIds
--DROP TABLE IF EXISTS #tblFilteredModuleAndUserIdsWithDuplicates
--DROP TABLE IF EXISTS #tblModuleAttributes
--DROP TABLE IF EXISTS #tblStatusCounts


DECLARE @Query AS NVARCHAR(MAX)
DECLARE @iltDetailsQuery NVARCHAR(MAX) = ''
DECLARE @iltActivityDetailsQuery NVARCHAR(MAX) = ''
DECLARE @batchDetailsQuery NVARCHAR(MAX) = ''
DECLARE @OrderByQuery AS NVARCHAR(MAX) = ''
DECLARE @moduleAudienceFilter NVARCHAR(MAX) = ''
DECLARE @timeZone VARCHAR(50) = (select Setting_Value from Application_Settings where Setting_Id = 13)
DECLARE @fullDayHours DECIMAL = 8;

SET @fullDayHours = (select cast(JSON_Value(Setting_Value,'$.classroomModuleConfig.fullDayHours') as DECIMAL) from Application_Settings where Setting_Id = 44 and Setting_Value is not null and Setting_Value <> '' and ISJSON(Setting_Value) > 0)

DECLARE @UdfSummaryColumnName AS NVARCHAR(MAX)
DECLARE @ModuleAttributes AS NVARCHAR(MAX)

DECLARE @ManagerColumnName AS NVARCHAR(MAX)
DECLARE @ManagerColumnUserName AS NVARCHAR(MAX)
DECLARE @ManagerTableColumns AS NVARCHAR(MAX)
DECLARE @SelectColumns NVARCHAR(MAX) 

DECLARE @enableSessionsForBatches BIT
DECLARE @externalTrainingEnabled BIT
DECLARE @displayProgramCategory BIT = 0

DECLARE @moduleTerminology VARCHAR(300) = (select SingularForm from Terminology_View where ItemIdentifier = 'term_module' and Language = 'en')
DECLARE @skillTerminology VARCHAR(300) = (select SingularForm from Terminology_View where ItemIdentifier = 'term_skill_short' and Language = 'en')
DECLARE @programTerminology VARCHAR(300) = (select SingularForm from Terminology_View where ItemIdentifier = 'term_program' and Language = 'en')
DECLARE @journeyTerminology VARCHAR(300) = (select SingularForm from Terminology_View where ItemIdentifier = 'term_journey' and Language = 'en')

declare @aliasTotalCount varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'TotalCount','[Total Count]') 
declare @aliasUserName varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'UserName','[User Id]') 
declare @aliasUserDisplayName varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'UserDisplayName','[User Name]') 
declare @aliasUserStatus varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'UserStatus','[User Status]')
declare @aliasModuleName varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'ModuleName','[' + @moduleTerminology + ' Name]') 
declare @aliasModuleType varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'ModuleType','[' + @moduleTerminology + ' Type]') 
declare @aliasModuleTypeId varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'ModuleTypeId','[' + @moduleTerminology + ' Type Id]') 
declare @aliasEstimatedDuration varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'EstimatedDuration','[Estimated Duration]') 
declare @aliasPrimaryTag varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'PrimaryTag','[Primary Tag]') 

declare @aliasSecondaryTag varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'SecondaryTag','[Secondary Tag]') 
declare @aliasEnrollmentTypeDescription varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'EnrollmentTypeDescription','[Enrollment Type]')
declare @aliasModuleStatus varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'ModuleStatus','[' + @moduleTerminology + ' Status]')
declare @aliasCompletionPercentage varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'CompletionPercentage','[Completion Percentage]')
declare @aliasPublishedOn varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'PublishedOn','[Enrolled On]')
declare @aliasStartedOn varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'StartedOn','[Started On]')
declare @aliasTimeSpent varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'TimeSpent','[Time Spent]')
declare @aliasCompletedOn varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'CompletedOn','[Completed On]')
declare @aliasLatestActivityOn varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'LastAccessedOn','[Last Accessed On]')
declare @aliasIsComplete varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'IsComplete','[Is Complete]')
declare @aliasProgramName varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'ProgramName','[' + @programTerminology + ' Name]')
declare @aliasProgramCategoryName varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'ProgramCategoryName','[' + @programTerminology + ' Category Name]')
declare @aliasSkillName varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'SkillName','[' + @skillTerminology + ' Name]')
declare @aliasAssesmentCount varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'AssesmentCount','[Assessment Count]')
declare @aliasPassCount varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'PassCount','[Pass Count]')
declare @aliasAverageScore varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'AverageScore','[Average Score Percentage]')
declare @aliasAssesmentResult varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'AssesmentResult','[Assesment Result]')
declare @aliasPreRead varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'PreRead','[Pre Read]')
declare @aliasInclassMaterial varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'InclassMaterial','[Inclass Material]')
declare @aliasPostRead varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'PostRead','[Post Read]')
declare @aliasBatchName varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'BatchName','[Batch Name]')
declare @aliasBatchStartDate varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'BatchStartDate','[Batch Start Date]')
declare @aliasBatchEndDate varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'BatchEndDate','[Batch End Date]')
declare @aliasILTModuleType varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'ILTModuleType','[Training Type]')
declare @aliasTotalSessions varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'TotalSessions','[Total Sessions]')
declare @aliasSessionsAttended varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'SessionsAttended','[Sessions Attended]')
declare @aliasInstructorUserIds varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'InstructorIds','[Instructor User Ids]')
declare @aliasModuleDueDate varchar(50) = IIF(ISNULL(@isReport,0) = 0, 'moduleDueDate','[Due Date]')
declare @aliasJourneyName varchar(50) = IIF(ISNULL(@isReport,0) = 0, 'JourneyName','[' + @journeyTerminology + ' Name]')
declare @aliasCostPerLearner varchar(50) = IIF(ISNULL(@isReport,0) = 0, 'CostPerLearner','[Batch Cost]')
SET @timezoneOffsetInMins = @timezoneOffsetInMins * -1

IF @fetchUdfDetails = 1
BEGIN
	SELECT @UdfSummaryColumnName = ISNULL(@UdfSummaryColumnName + ', ','') 
		   + columnName
	FROM (SELECT Field_Id, case when Field_Type = 'String' then 'Field_Value_' + cast(Field_ID as varchar(10)) else 'List_Item_Value_' + cast(Field_ID as varchar(10)) end + ' as [' +  IIF(ISNULL(@isReport,0) = 0, REPLACE(Field_Name,' ','_'),Field_Name) + ']' as columnName FROM Organisation_Meta_Data_Definitions) AS columnNames
END

CREATE TABLE #tblModuleAttributes
(
  Module_Id INT
)

CREATE TABLE #tblStatusCounts
(
	moduleId INT,
	completedCount INT,
	inprogressCount INT,
	notStartedCount INT	
)

IF @isReport = 1
BEGIN 

DECLARE @ModuleAttributeColumns as VARCHAR(MAX)
    SELECT @ModuleAttributeColumns = COALESCE(@ModuleAttributeColumns + ', ','') + QUOTENAME(Attribute_Name)
    FROM
        (SELECT DISTINCT Attribute_Name
         FROM Module_Attribute_Definitions
        ) AS B

DECLARE @TableColumns NVARCHAR(MAX);

SELECT @TableColumns= ISNULL(@TableColumns + ',','') 
       + columnName
FROM (SELECT DISTINCT QUOTENAME(Attribute_Name) + ' VARCHAR(1000)' as columnName,Attribute_Name FROM Module_Attribute_Definitions) AS columnNames
ORDER BY Attribute_Name

SET @Query = 'ALTER TABLE #tblModuleAttributes ADD ' + @TableColumns
EXEC(@query)



IF @ModuleAttributeColumns <> ''
	BEGIN
		SET @Query = 'INSERT INTO #tblModuleAttributes 
					SELECT  *
				 FROM 
				 (SELECT Module_Attribute_Values.Module_Id,
				 Module_Attribute_Definitions.Attribute_Name,
				 Module_Attribute_Values.Attribute_Value
				  FROM Module_Attribute_Definitions
				  join Module_Attribute_Values on Module_Attribute_Values.Attribute_Id = Module_Attribute_Definitions.Attribute_Id
				 ) as PivotData
				 PIVOT
				 (
					MIN(Attribute_Value)
					FOR Attribute_Name IN (' + @ModuleAttributeColumns + ')
				 ) AS PivotResult'
		EXEC(@Query)
	END
END

IF @fetchManagerDetails = 1
BEGIN
	SELECT @ManagerColumnName= ISNULL(@ManagerColumnName + ', ','') 
		   + QUOTENAME(Manager_Type_Name)
	FROM (SELECT 
	DISTINCT Manager_Type_Name as Manager_Type_Name,Manager_Type_Id FROM Manager_Type_Definitions) AS columnNames;

	SELECT @ManagerColumnUserName= ISNULL(@ManagerColumnUserName + ', ','') 
		   + QUOTENAME(Manager_Type_Name)
	FROM (SELECT 
	DISTINCT CONCAT(Manager_Type_Name,' ','User Id') as Manager_Type_Name,Manager_Type_Id FROM Manager_Type_Definitions) AS columnUserIds;

	SELECT @ManagerTableColumns= ISNULL(@ManagerTableColumns + ', ','') 
		   + columnName 
	FROM (SELECT DISTINCT QUOTENAME(Manager_Type_Name) + ' VARCHAR(1000)' as columnName,
	Manager_Type_Id FROM Manager_Type_Definitions)
	AS columnNames

	SELECT @ManagerTableColumns= ISNULL(@ManagerTableColumns + ', ','') 
		   + columnUserId 
	FROM (SELECT QUOTENAME(Manager_Type_Name + ' User Id') + ' VARCHAR(1000)' as columnUserId
	FROM Manager_Type_Definitions)
	AS columnUserIds
END

IF @fetchIltDetails = 1
BEGIN
	select 
	@enableSessionsForBatches = JSON_VALUE(Setting_Value,'$.classroomModuleConfig.enableSessionsForBatches'), 
	@externalTrainingEnabled = JSON_VALUE(Setting_Value,'$.classroomModuleConfig.externalTrainingEnabled') 
	from Application_Settings where Setting_Id = 44
END

CREATE TABLE #tblActivityScoresView
(
ActivityId INT,
UserId INT,
UserScorePercentage DECIMAL(5,2),
Result NVARCHAR(10)
)

CREATE CLUSTERED INDEX clIndx_#tblActivityScoresView ON #tblActivityScoresView (ActivityId,UserId);

CREATE TABLE #tblModuleDetails
(
Module_Id INT,
Module_Type NVARCHAR(500),
Module_Type_Id INT,
Partner_Id INT,
Primary_Tag NVARCHAR(1000),
Secondary_Tag NVARCHAR(1000)
)

CREATE TABLE #tblUserManagerDetails
(
User_Id INT
)


CREATE TABLE #tblFilteredUserIds
(
User_Id INT
)
CREATE CLUSTERED INDEX clIndx_tblFilteredUserIds ON #tblFilteredUserIds (User_Id);


CREATE TABLE #tblFilteredModuleIds
(
Module_Id INT
)

CREATE TABLE #tblFilteredModuleAndUserIdsWithDuplicates
(
User_Id INT,
Module_Id INT,
TotalCount INT
)

CREATE TABLE #tblFilteredModuleAndUserIds
(
User_Id INT,
Module_Id INT,
TotalCount INT
)

IF @journeyId = 0 AND @fetchJourneySpecificDetails = CAST(1 AS bit)
BEGIN
select @journeyIds = coalesce(@journeyIds + ', ', '') + cast(Journey_Id as nvarchar(5))
from Learner_Journeys WHERE Journey_Type != 2
SET @journeyId = null
END

insert into #tblFilteredUserIds
exec FilterUserIds @udfFilterJson,@managerId,@managerTypeId,@fetchNestedReportees,@userId,@adminUserId,@firstName,@lastName,@userName,@email,@userContexts,@userStatus,@journeyId,@includeInActiveUsers,@searchText,@journeyIds

insert into #tblFilteredModuleIds
exec FilterModuleIds @programId,@skillId,@moduleId,@moduleType,@partnerId,@moduleIds,@journeyId,@journeyIds

CREATE TABLE #tblModuleJourneyNames
(
Module_Id INT,
Journey_Name NVARCHAR(MAX),
User_Id INT 
)

IF @journeyIds IS NOT NULL
BEGIN
insert into #tblModuleJourneyNames
SELECT 
Journey_Mandatory_Learning.Learning_Item_Id,
Journey_Name,
JOURNEY_USERS.User_Id
from Learner_Journeys
INNER JOIN Journey_Mandatory_Learning ON Journey_Mandatory_Learning.Journey_Id =  Learner_Journeys.Journey_Id
INNER JOIN JOURNEY_USERS ON  Learner_Journeys.Journey_Id = JOURNEY_USERS.Journey_Id
INNER JOIN #tblFilteredModuleIds ON #tblFilteredModuleIds.Module_Id = Journey_Mandatory_Learning.Learning_Item_Id
INNER JOIN #tblFilteredUserIds ON #tblFilteredUserIds.User_Id = JOURNEY_USERS.User_Id
where Learner_Journeys.Journey_Id in (SELECT value FROM STRING_SPLIT( @journeyIds,',')) and Journey_Mandatory_Learning.Learning_Item_Type = 1
END 
ELSE IF @journeyId IS NOT NULL
BEGIN
	insert into #tblModuleJourneyNames
	SELECT 
	Journey_Mandatory_Learning.Learning_Item_Id,
	Journey_Name,
	JOURNEY_USERS.User_Id
	from Learner_Journeys
	INNER JOIN Journey_Mandatory_Learning ON Journey_Mandatory_Learning.Journey_Id =  Learner_Journeys.Journey_Id
	INNER JOIN JOURNEY_USERS ON  Learner_Journeys.Journey_Id = JOURNEY_USERS.Journey_Id
	INNER JOIN #tblFilteredModuleIds ON #tblFilteredModuleIds.Module_Id = Journey_Mandatory_Learning.Learning_Item_Id
	INNER JOIN #tblFilteredUserIds ON #tblFilteredUserIds.User_Id = JOURNEY_USERS.User_Id
	where Learner_Journeys.Journey_Id = @journeyId and Journey_Mandatory_Learning.Learning_Item_Type = 1
END


IF @ManagerColumnName IS NOT NULL
BEGIN

	SET @Query = 'ALTER TABLE #tblUserManagerDetails ADD ' + @ManagerTableColumns
	EXEC(@Query)

	SET @Query =
	N'
		insert into #tblUserManagerDetails
		Select p1.User_Id, ' + @ManagerColumnName + ',' + @ManagerColumnUserName + ' from
		(select * from
		(
			select 
			Users.User_Id,
			Manager_Type_Name as Manager_Type_Name,		
			(
				select top 1 (First_Name + '' '' + Last_Name) from Users
				where User_Id = User_Managers.Manager_Id
			) as Manager_Name
			from #tblFilteredUserIds
			inner join Users on #tblFilteredUserIds.User_Id = Users.User_Id 
			left join User_Managers on Users.User_Id = User_Managers.User_Id
			left join Manager_Type_Definitions on User_Managers.Manager_Type_Id = Manager_Type_Definitions.Manager_Type_Id
		) as sourcetable
		PIVOT 
		(
			MAX(Manager_Name) FOR Manager_Type_Name in (' + @ManagerColumnName + ')
		) as PivotTable) as p1
		JOIN
		(select * from
		(
			select 
			Users.User_Id,
			case when Manager_Type_Name is not null then CONCAT(Manager_Type_Name,'' '',''User Id'')  else null end as Manager_Type_User_Id,
			(
				select top 1 User_Name from Users
				where User_Id = User_Managers.Manager_Id
			) as Manager_User_Id
			from #tblFilteredUserIds
			inner join Users on #tblFilteredUserIds.User_Id = Users.User_Id 
			left join User_Managers on Users.User_Id = User_Managers.User_Id
			left join Manager_Type_Definitions on User_Managers.Manager_Type_Id = Manager_Type_Definitions.Manager_Type_Id
		) as sourcetable
		PIVOT 
		(
			MAX(Manager_User_Id) FOR Manager_Type_User_Id in (' + @ManagerColumnUserName + ')
		) as PivotTable) as p2
		ON p1.User_Id = p2.User_Id
	'
	EXEC(@Query)
END

IF @fetchAssesmentDetail = 1 and @orderBy in ('AssesmentCount','PassCount','AverageScore','AssesmentResult')
BEGIN
	insert into #tblActivityScoresView
	select 
	ActivityId,
	UserId,
	(
		case when UserScorePercentage < - 100 then -100
		when UserScorePercentage > 100 then 100
		else UserScorePercentage
		end
	) as UserScorePercentage,
	Result 
	from ActivityScores_View
	inner join Module_Activities_Mapping on ActivityScores_View.ActivityId = Module_Activities_Mapping.Activity_Id
	inner join #tblFilteredModuleIds on Module_Activities_Mapping.Module_Id = #tblFilteredModuleIds.Module_Id
	inner join #tblFilteredUserIds on ActivityScores_View.UserId = #tblFilteredUserIds.User_Id
END


IF @fetchModuleSpecificDetails = 1
BEGIN
	insert into #tblModuleDetails
	select 
	Module_Id,
	(
		case when Partner_Name is not null then Partner_Name	 
		when Module_Type != 3 then Type_Name 
		else 
		(
			SELECT  Partner_Name FROM MOOC_PARTNERS WHERE Partner_Id in 
			(
				SELECT Partner_Id from MOOC_Course_Catalog where MOOC_Course_ID = Module_LessonId
			)
		)
		end
	)
	as [Module_Type],
	Module_Type as [Module_Type_Id],
	(
		case when Partner_Id is not null then Partner_Id
		when Module_Type != 3 then null 
		else
		(
			SELECT  Partner_Id FROM MOOC_PARTNERS WHERE Partner_Id in 
			(
				SELECT Partner_Id from MOOC_Course_Catalog where MOOC_Course_ID = Module_LessonId
			)
		)
		end
	)
	as [Partner_Id],
	(
		select TOP 1 Tag_Name from Module_Tag_Mapping
		inner join Module_Tags on 
		Module_Tag_Mapping.Tag_Id = Module_Tags.Tag_Id
		where Module_Id = Modules.Module_ID
		and Is_Primary = 1
	) as [Primary_Tag],
	(
		select TOP 1 Tag_Name from Module_Tag_Mapping
		inner join Module_Tags on 
		Module_Tag_Mapping.Tag_Id = Module_Tags.Tag_Id
		where Module_Id = Modules.Module_ID
		and Is_Primary = 0
	) as [Secondary_Tag]
	from Modules
	inner join Constants_Module_Types on Modules.Module_Type = Constants_Module_Types.Type_Id
	left join MOOC_PARTNERS on Module_Type = 1 and IIF(Module_Metadata = '',0,cast(JSON_VALUE(Module_Metadata,'$.moduleCourseType') as int)) = Partner_Id
	where
	(Module_State in (2,4)  or (Module_Type = 4 and Module_State in (2,3)) or (Module_Type =  2 and Module_State = 1))
END

DECLARE @ModuleAudiencesTable NVARCHAR(30) = 'Module_Audiences'

IF(@moduleId is null and @moduleIds is null)
BEGIN
	SET @ModuleAudiencesTable = 'Module_Audiences_Copy'
END

IF EXISTS (Select top 1 * from Program_Categories)
BEGIN
	SET @displayProgramCategory = 1
END

SET @SelectColumns = N'
' + IIF(@fetchTotalCount = 1 and ISNULL(@isReport,0) = 0, 'TotalCount as ' + @aliasTotalCount + ', ','') + '
' + IIF(ISNULL(@isReport,0) = 0,' Users.User_Id as UserId, ','') + ' User_Name as ' + @aliasUserName + ', ' + IIF(@fetchCountByStatus = 1 and ISNULL(@isReport,0) = 0,' completedCount, notStartedCount, inProgressCount, ','') + ' 
(First_Name + '' '' + Last_Name) as ' + @aliasUserDisplayName + ', Email, case when User_Status = 1 then ''Active'' when User_Status = 2 then ''Inactive'' when User_Status = 3 then ''Locked'' else ''Active'' end as ' + @aliasUserStatus + ', '
+ IIF(@fetchModuleSpecificDetails = 1 AND @fetchJourneySpecificDetails = 1,' Journey_Name as ' + @aliasJourneyName+', ','') +
+IIF(ISNULL(@isReport,0) = 0, ' Modules.Module_Id as ModuleId, ','') + ' 
Module_Name as ' + @aliasModuleName + ', ' + IIF(@fetchModuleSpecificDetails = 1, '#tblModuleDetails.Module_Type as ' + @aliasModuleType + ', ' + IIF(ISNULL(@isReport,0) = 0, '#tblModuleDetails.Module_Type_Id as ' + @aliasModuleTypeId + ', ' + ' Partner_Id as PartnerId, ','')  + IIF(@journeyId IS NULL,' Primary_Tag as ' + @aliasPrimaryTag + ', Secondary_Tag as ' + @aliasSecondaryTag + ', ',''),'') + '
' + IIF(@fetchModuleSpecificDetails = 1 AND @journeyId IS NULL, 
'Started_on as '+ @aliasStartedOn + ', Completion_Due_Date as '+ @aliasModuleDueDate +
', case when Modules.Module_Type = 1 or Modules.Module_Type = 3 then NULLIF(Module_Est_Time,0) 
when Modules.Module_Type = 4 and Audience_Metadata is not null and Audience_Metadata <> '''' and ISJSON(Audience_Metadata) > 0 then NULLIF(dbo.GetEstimatedDurationForClassroom(Modules.Module_Id,cast(ISNULL(JSON_VALUE(Audience_Metadata,''$.batchId''),0) as int),''' + @timeZone + ''',' + cast(@fullDayHours as varchar(10)) + '),0)
when Modules.Module_Type = 2 and Module_Metadata is not null and Module_Metadata <> '''' and ISJSON(Module_Metadata) > 0 then NULLIF(cast(COALESCE(JSON_VALUE(Module_Metadata,''$.actualSessionDuration''),JSON_VALUE(Module_Metadata,''$.sessionDuration'')) as decimal(18,2)),0)
else null end as ' + @aliasEstimatedDuration + ', ','') 
 + IIF(@fetchModuleSpecificDetails = 1 AND @journeyId IS NULL, 
 ' case 
 when Modules.Module_Type = 1 AND Cumulative_Time_Spent > 0 AND Module_Est_Time > 0 AND Cumulative_Time_Spent > (2 * Module_Est_Time) THEN (2 * Module_Est_Time)    
 when Modules.Module_Type = 1 or Modules.Module_Type = 2 then NULLIF(Cumulative_Time_Spent,0)
 when Modules.Module_Type = 4 and Audience_Metadata is not null and Audience_Metadata <> '''' and ISJSON(Audience_Metadata) > 0 and Is_Complete = 1 then NULLIF(dbo.GetCumulativeTimeSpentForClassroom(Modules.Module_Id,cast(ISNULL(JSON_VALUE(Audience_Metadata,''$.batchId''),0) as int),Users.User_Id,''' + @timeZone + ''',' + cast(@fullDayHours as varchar(10)) + ',null,null),0)
 when Modules.Module_Type = 3 and Cumulative_Time_Spent > 0 then Cumulative_Time_Spent 
 when Modules.Module_Type = 3 and Module_Est_Time > 0 and Completion_Percentage > 0 then cast((Module_Est_Time * Completion_Percentage) / 100 as int)
 else null end as ' + @aliasTimeSpent + ', ','') 
 + IIF(ISNULL(@isReport,0) = 0, ' Enrollment_Type as EnrollmentType, ','')
+IIF(@journeyId IS NULL,'(
	case
		when Enrollment_Type = 1 then ''Push Enrollment''
		when Enrollment_Type = 2 then ''Self Enrollment''
		when Enrollment_Type = 3 then ''Manager Enrolled''
	end
) as ' + @aliasEnrollmentTypeDescription + ',','')
+ IIF(@fetchLastAccessedOn = 1 AND @journeyId IS NULL, ' case when Modules.Module_Type = 1 and Is_Complete = 1 then ISNULL(Last_Accessed_On,Completed_On) else Last_Accessed_On end as ' + @aliasLatestActivityOn + ', ','')
+IIF(@journeyId IS NULL,IIF(@fetchIltDetails = 1,'(
	CASE WHEN Modules.Module_Type = 4
		THEN
			CASE WHEN 
				iltDetails.attendance = ''present'' AND iltDetails.batchStatus = 3
			THEN ''Completed''
			ELSE ''Not Started''
		END
	ELSE
		case when (Is_Complete = 1 and Completion_Percentage > 0)
			then ''Completed''
			when (Is_Complete = 0 and Completion_Percentage > 0 and  Completion_Percentage < 100)
			then ''In Progress''
			else
			''Not Started''
		END
	end
) 
as ','(case when (Is_Complete = 1 and Completion_Percentage > 0)
			then ''Completed''
			when (Is_Complete = 0 and Completion_Percentage > 0 and  Completion_Percentage < 100)
			then ''In Progress''
			else
			''Not Started''
		END
) 
as ') + @aliasModuleStatus + ',','')
 + IIF(@fetchCompletionDetails = 1,IIF(@fetchIltDetails = 1, '(
	CASE WHEN Modules.Module_Type = 4
		THEN
			CASE WHEN 
				iltDetails.attendance = ''present'' AND iltDetails.batchStatus = 3
			THEN 100
			ELSE 0
		END
	ELSE Completion_Percentage END) as ','Completion_Percentage as ')  + @aliasCompletionPercentage + ',','') + '
' + IIF(ISNULL(@isReport,0) = 0, 'Module_LessonId as ModuleLessonId,','') + '
Published_On as ' + @aliasPublishedOn + ',
' + IIF(@fetchActivityAnalytics = 1, 'case when Modules.Module_Type = 1 and (Is_Complete = 1 or Completion_Percentage > 0) then ISNULL(Started_On,Published_On) when Modules.Module_Type = 1 and Is_Complete = 0 and Completion_Percentage = 0 then null else Started_On end as ' + @aliasStartedOn + ',','') + '
' + IIF(@fetchCompletionDetails = 1, 'Completed_On as ' + @aliasCompletedOn + ',','') + '
' + IIF(@fetchCompletionDetails = 1 AND @journeyId IS NULL, IIF(ISNULL(@isReport,0) = 0, 'Is_Complete as ' + @aliasIsComplete + ',','case when Is_Complete = 1 then ''Yes'' else ''No'' end as ' + @aliasIsComplete + ','),'') + '
' + IIF(ISNULL(@isReport,0) = 0, 'case when Program_Categories.Category_Id is null then ''-'' else Program_Categories.Category_Id end as ProgramCategoryId,','') + '
' + IIF(@journeyId IS NULL and @displayProgramCategory = 1,'case when Category_Name is null then ''-'' else Category_Name end as ' + @aliasProgramCategoryName+',','') + '
' + IIF(ISNULL(@isReport,0) = 0, 'Programs.Program_Id as ProgramId,','') + '
' + IIF(@journeyId IS NULL,'Program_Name as ' + @aliasProgramName+',','') + '
' + IIF(ISNULL(@isReport,0) = 0, 'Skills.Skill_Id as SkillId,','') + '
Skill_Name as ' + @aliasSkillName + '
' + IIF(@fetchAssesmentDetail = 1, ',AssesmentCount as ' + @aliasAssesmentCount + ',PassCount as ' + @aliasPassCount + ',AverageScore as ' + @aliasAverageScore  + IIF(@fetchAssesmentResult = 1, ',AssesmentResult as ' + @aliasAssesmentResult,''),'') + '
' + IIF(@fetchIltDetails = 1, ',Attendance,Comments,PreRead as ' + @aliasPreRead + ',InclassMaterial as ' + @aliasInclassMaterial + ',PostRead as ' + @aliasPostRead + ',Survey,Batch_Name as ' + @aliasBatchName + ',Batch_Start_Date as ' + @aliasBatchStartDate + ',Batch_End_Date as ' + @aliasBatchEndDate + ',CostPerLearner as '+ @aliasCostPerLearner +',Instructors,InstructorIds as '+@aliasInstructorUserIds,'') + '
' + IIF(@fetchIltDetails = 1 and @externalTrainingEnabled = 1, ',ILTModuleType as ' + @aliasILTModuleType,'') + '
' + IIF(@fetchIltDetails = 1 and @enableSessionsForBatches = 1, ',TotalSessions as ' + @aliasTotalSessions + ',SessionsAttended as ' + @aliasSessionsAttended,'') + '
' + IIF(@fetchUdfDetails = 1, ',' + @UdfSummaryColumnName,'') + '
' + IIF(@isReport = 1 AND @ModuleAttributeColumns <> '', ',' + @ModuleAttributeColumns,'') + '
' + IIF(@ManagerColumnName is not null, ',' + @ManagerColumnName,'') + '
' + IIF(@ManagerColumnUserName is not null, ',' + @ManagerColumnUserName,'') + '
'

SET @moduleAudienceFilter = 
case when @isComplete is not null or @inProgress is not null or @notStarted is not null or @moduleFromDate is not null or @moduleToDate is not null or @fromTimePeriod is not null or @toTimePeriod is not null then
TRIM
('and ' FROM
	' where '
	+ IIF(@isComplete is not null, '(Is_Complete = 1 and Completion_Percentage > 0) and','') 
	+ IIF(@inProgress is not null, '(Is_Complete = 0 and Completion_Percentage > 0 and  Completion_Percentage < 100) and','') 
	+ IIF(@notStarted is not null, '(Is_Complete = 0 and Completion_Percentage = 0) and','')
	+ IIF(@moduleFromDate is not null, 'Published_On >= ''' + cast(@moduleFromDate as varchar(100)) + ''' and ','')
	+ IIF(@moduleToDate is not null, 'Published_On <= ''' + cast(@moduleToDate as varchar(100)) + ''' and ','')
	+ IIF(@fromTimePeriod is not null and @toTimePeriod is not null, '
	(
		(Published_On >= ''' + cast(@fromTimePeriod as varchar(100)) + ''' and Published_On <= ''' + cast(@toTimePeriod as varchar(100)) + ''')
		or 
		(Completed_On >= ''' + cast(@fromTimePeriod as varchar(100)) + ''' and Completed_On <= ''' + cast(@toTimePeriod as varchar(100)) + ''')
		or 
		(Last_Accessed_On >= ''' + cast(@fromTimePeriod as varchar(100)) + ''' and Last_Accessed_On <= ''' + cast(@toTimePeriod as varchar(100)) + ''')
	) 
	and ','')
	+ IIF(@fromTimePeriod is not null and @toTimePeriod is null, '
	(
		Published_On >= ''' + cast(@fromTimePeriod as varchar(100)) + '''
		or 
		Completed_On >= ''' + cast(@fromTimePeriod as varchar(100)) + ''' 
		or 
		Last_Accessed_On >= ''' + cast(@fromTimePeriod as varchar(100)) + '''
	) 
	and ','')
	+ IIF(@toTimePeriod is not null and @fromTimePeriod is null, '
	(
		Published_On <= ''' + cast(@toTimePeriod as varchar(100)) + '''
		or 
		Completed_On <= ''' + cast(@toTimePeriod as varchar(100)) + '''
		or 
		Last_Accessed_On <= ''' + cast(@toTimePeriod as varchar(100)) + '''
	) and ','')
)
else
''
end

IF @fetchIltDetails = 1 
BEGIN
SET @iltDetailsQuery = N'OUTER APPLY
(
	select
	Batch_Id,
	TotalSessions,
	Attendance_status as attendance,
	comments,
	batchStatus,
	SessionsAttended,
	case when  isSurveyAvailable = 1
	then
		case when isSurveyAttended = 1 then ''Submitted'' else ''Not Submitted'' end
	else 
		''NA'' 
	end as survey,
	case when Modules.Module_Type = 4
	then
		case when Module_Metadata is not null and Module_Metadata <> ''''
		then 
			case when ISNULL(JSON_VALUE(Module_Metadata,''$.trainingType''),'''') <> '''' 
			then
				case when JSON_VALUE(Module_Metadata,''$.trainingType'') = 1 then ''Internal''
				when JSON_VALUE(Module_Metadata,''$.trainingType'') = 2 then ''External''
				end
			else
				null
			end
		else 
			null
		end 
	end as ILTModuleType
	from
	Classroom_Module_Users where Module_Id = Module_Audiences.Module_Id and User_Id = Module_Audiences.User_Id
) iltDetails '
SET @iltActivityDetailsQuery = 'OUTER APPLY
(
	select
	case 
	when 
	exists
	(
		select 1 from Module_Activities_Mapping
		inner join Learner_Activity_Completion on Module_Activities_Mapping.Activity_Id = Learner_Activity_Completion.Activity_Id
		where Module_Id = Module_Audiences.Module_Id and User_Id = Module_Audiences.User_Id and Mapping_Type = 1
	) then ''Completed''
	when 
	exists
	(
		select 1 from Module_Activities_Mapping
		inner join Learner_Activity_Analytics on Module_Activities_Mapping.Activity_Id = Learner_Activity_Analytics.Activity_Id
		where Module_Id = Module_Audiences.Module_Id and User_Id = Module_Audiences.User_Id and Mapping_Type = 1
	) then ''In Progress''
	when
	exists
	(
		select 1 from Module_Activities_Mapping
		where Module_Id = Module_Audiences.Module_Id and Mapping_Type = 1
	) then ''Not Started''
	else ''NA''
	end as PreRead,
	case 
	when 
	exists
	(
		select 1 from Module_Activities_Mapping
		inner join Learner_Activity_Completion on Module_Activities_Mapping.Activity_Id = Learner_Activity_Completion.Activity_Id
		where Module_Id = Module_Audiences.Module_Id and User_Id = Module_Audiences.User_Id and Mapping_Type = 2
	) then ''Completed''
	when 
	exists
	(
		select 1 from Module_Activities_Mapping
		inner join Learner_Activity_Analytics on Module_Activities_Mapping.Activity_Id = Learner_Activity_Analytics.Activity_Id
		where Module_Id = Module_Audiences.Module_Id and User_Id = Module_Audiences.User_Id and Mapping_Type = 2
	) then ''In Progress''
	when
	exists
	(
		select 1 from Module_Activities_Mapping
		where Module_Id = Module_Audiences.Module_Id and Mapping_Type = 2
	) then ''Not Started''
	else ''NA''
	end as InclassMaterial,
	case 
	when 
	exists
	(
		select 1 from Module_Activities_Mapping
		inner join Learner_Activity_Completion on Module_Activities_Mapping.Activity_Id = Learner_Activity_Completion.Activity_Id
		where Module_Id = Module_Audiences.Module_Id and User_Id = Module_Audiences.User_Id and Mapping_Type = 3
	) then ''Completed''
	when 
	exists
	(
		select 1 from Module_Activities_Mapping
		inner join Learner_Activity_Analytics on Module_Activities_Mapping.Activity_Id = Learner_Activity_Analytics.Activity_Id
		where Module_Id = Module_Audiences.Module_Id and User_Id = Module_Audiences.User_Id and Mapping_Type = 3
	) then ''In Progress''
	when
	exists
	(
		select 1 from Module_Activities_Mapping
		where Module_Id = Module_Audiences.Module_Id and Mapping_Type = 3
	) then ''Not Started''
	else ''NA''
	end as PostRead
	where  Modules.Module_Type = 4

) iltActivityDetails '
SET @batchDetailsQuery = N'OUTER APPLY
(
	select 
	Module_Batches.Batch_Id,
	Batch_Name,
	Batch_Start_Date,
	JSON_VALUE(Batch_MetaData,''$.costperlearner'') as CostPerLearner,
	Batch_End_Date,
	STRING_AGG(CONVERT(NVARCHAR(max),First_Name) + '' '' + CONVERT(NVARCHAR(max),Last_Name),'','') as Instructors,
	STRING_AGG(CONVERT(NVARCHAR(max),User_Name),'','') as InstructorIds
	from Module_Batches
	inner join Classroom_Module_Users on Module_Batches.Module_Id = Classroom_Module_Users.Module_Id and Module_Batches.Batch_Id = Classroom_Module_Users.Batch_Id and Classroom_Module_Users.User_Id = Module_Audiences.User_Id
	left join Module_Batch_Instructors on Module_Batches.Batch_Id  = Module_Batch_Instructors.Batch_Id
	left join Users on Module_Batch_Instructors.Instructor_User_Id = Users.User_Id
	where 
	Classroom_Module_Users.Module_Id = Module_Audiences.Module_Id and Classroom_Module_Users.User_Id = Module_Audiences.User_Id and Classroom_Module_Users.Batch_Id = iltDetails.Batch_Id
	group by Module_Batches.Batch_Id,Batch_Name,Batch_Start_Date,Batch_End_Date,Batch_MetaData
) batchDetails '

END

DECLARE @moduleDetailQuery NVARCHAR(MAX) = N'SELECT  
	Users.User_Id,
	Modules.Module_Id,
	case 
				when (Is_Complete = 1 and Completed_On is not null) then 
					''Completed''
				when (Is_Complete = 0 and (Completion_percentage > 0 or (Modules.Module_Type = 1 and Started_On is not null))) then 
					''In Progress''
				else
					''Not Started''
			end as [status],
	' + IIF(@fetchTotalCount = 1 and ISNULL(@isReport,0) = 0, 'COUNT(1) OVER() as TotalCount','null as TotalCount') + '
	FROM #tblFilteredUserIds
	INNER JOIN Users on #tblFilteredUserIds.User_Id = Users.User_Id
	'+CASE WHEN @journeyId IS NOT NULL OR (@journeyIds IS NOT NULL AND @fetchJourneySpecificDetails = 1) THEN '
	INNER JOIN #tblModuleJourneyNames ON #tblModuleJourneyNames.User_Id = #tblFilteredUserIds.User_Id
	LEFT OUTER join Module_Audiences on Module_Audiences.User_Id = #tblModuleJourneyNames.User_Id AND #tblModuleJourneyNames.Module_Id = Module_Audiences.Module_Id
	INNER JOIN #tblFilteredModuleIds on #tblModuleJourneyNames.Module_ID = #tblFilteredModuleIds.Module_ID 
	INNER JOIN Modules on #tblModuleJourneyNames.Module_ID = Modules.Module_ID '
	 + IIF(@fetchModuleSpecificDetails = 1, 'INNER JOIN #tblModuleDetails on Modules.Module_ID = #tblModuleDetails.Module_ID','') 
	ELSE 
	'
	INNER JOIN Module_Audiences on Module_Audiences.User_Id = #tblFilteredUserIds.User_Id
	INNER JOIN #tblFilteredModuleIds on Module_Audiences.Module_ID = #tblFilteredModuleIds.Module_ID 
	INNER JOIN Modules on Module_Audiences.Module_ID = Modules.Module_ID 	
	' + IIF(@fetchModuleSpecificDetails = 1, 'INNER JOIN #tblModuleDetails on Modules.Module_ID = #tblModuleDetails.Module_ID','') + '
	' + IIF(@fetchModuleSpecificDetails = 1 AND  @fetchJourneySpecificDetails = 1,'INNER JOIN #tblModuleJourneyNames on #tblModuleDetails.Module_ID = #tblModuleJourneyNames.Module_Id AND #tblModuleJourneyNames.User_Id = #tblFilteredUserIds.User_Id','') + '
	' 
	END+'
	INNER JOIN Skills on Modules.Skill_Id = Skills.Skill_Id
	INNER JOIN Programs on Skills.Program_Id = Programs.Program_Id
	INNER JOIN Constants_Module_Types on Modules.Module_Type = Constants_Module_Types.Type_Id';
DECLARE @statusCountQuery NVARCHAR(MAX) = @moduleDetailQuery + '
	 group by Modules.Module_id,Users.User_id,Module_Audiences.Is_Complete,Module_Audiences.Completed_On,Module_Audiences.Is_Complete,Modules.Module_Type,Started_On,Module_Audiences.Completion_Percentage'
DECLARE @countQuery NVARCHAR(MAX) = N'
		select 
			Module_id as moduleId,
			sum(
				case 
				when status = ''Completed'' then
					1
				else 0
				end
			) CompletedCount,
			sum(
				case 
				when status = ''In Progress'' then
					1
				else 0
				end
			) InProgressCount,
			sum(
				case 
				when status = ''Not Started'' then
					1
				else 0
				end
			) NotStartedCount
		from (' + @statusCountQuery + ') as allAudience group by Module_id
	'
if(@fetchCountByStatus = 1)
BEGIN
	INSERT INTO #tblStatusCounts EXEC(@countQuery)
END


IF EXISTS(Select 1 from Organization_Information WHERE Organization_Identifier in ('IOCL1','Amazon','IOCLQA'))
BEGIN
	SET @Query = N'
	insert into #tblFilteredModuleAndUserIdsWithDuplicates
	select User_Id,Module_Id,TotalCount
	from
	(
		SELECT  
		'+@ModuleAudiencesTable+'.User_Id,
		'+@ModuleAudiencesTable+'.Module_Id,
		' + IIF(@fetchTotalCount = 1 and ISNULL(@isReport,0) = 0, 'COUNT(1) OVER() as TotalCount','null as TotalCount') + '
		from '+@ModuleAudiencesTable+'
		inner join #tblFilteredUserIds on '+@ModuleAudiencesTable+'.User_Id = #tblFilteredUserIds.User_Id
		INNER JOIN #tblFilteredModuleIds on '+@ModuleAudiencesTable+'.Module_ID = #tblFilteredModuleIds.Module_ID 
		' + @moduleAudienceFilter + '
		 order by Updated_On
		OFFSET ' + ISNULL(cast(@offset as varchar(20)),'0') + ' ROWS 
		FETCH NEXT ' +ISNULL(cast(@fetchCount as varchar(20)),'2000000000')  + ' ROWS ONLY
	)a
	'
END
ELSE
BEGIN
	SET @Query = N'
	insert into #tblFilteredModuleAndUserIdsWithDuplicates
	select User_Id,Module_Id,TotalCount
	from
	(
		SELECT  
		Users.User_Id,
		Modules.Module_Id,
		' + IIF(@fetchTotalCount = 1 and ISNULL(@isReport,0) = 0, 'COUNT(1) OVER() as TotalCount,','null as TotalCount,') + '
		' + (select TOP 1 REPLACE(Item,'Module_Audiences.',@ModuleAudiencesTable+'.') from UTIL_SplitString(@SelectColumns,', ') where Item like '%' + ISNULL(@orderBy,'User_Name') + '%') + '
		FROM #tblFilteredUserIds
		INNER JOIN Users on #tblFilteredUserIds.User_Id = Users.User_Id
		'+CASE WHEN @journeyId IS NOT NULL OR (@journeyIds IS NOT NULL AND @fetchJourneySpecificDetails = 1) THEN '
		INNER JOIN #tblModuleJourneyNames ON #tblModuleJourneyNames.User_Id = #tblFilteredUserIds.User_Id
		LEFT OUTER join '+@ModuleAudiencesTable+' on '+@ModuleAudiencesTable+'.User_Id = #tblModuleJourneyNames.User_Id AND #tblModuleJourneyNames.Module_Id = '+@ModuleAudiencesTable+'.Module_Id
		INNER JOIN #tblFilteredModuleIds on #tblModuleJourneyNames.Module_ID = #tblFilteredModuleIds.Module_ID 
		INNER JOIN Modules on #tblModuleJourneyNames.Module_ID = Modules.Module_ID '
		 + IIF(@fetchModuleSpecificDetails = 1, 'INNER JOIN #tblModuleDetails on Modules.Module_ID = #tblModuleDetails.Module_ID','') 
		ELSE 
		'
		INNER JOIN '+@ModuleAudiencesTable+' on '+@ModuleAudiencesTable+'.User_Id = #tblFilteredUserIds.User_Id
		INNER JOIN #tblFilteredModuleIds on '+@ModuleAudiencesTable+'.Module_ID = #tblFilteredModuleIds.Module_ID 
		INNER JOIN Modules on '+@ModuleAudiencesTable+'.Module_ID = Modules.Module_ID 	
		' + IIF(@fetchModuleSpecificDetails = 1, 'INNER JOIN #tblModuleDetails on Modules.Module_ID = #tblModuleDetails.Module_ID','') + '
		' + IIF(@fetchModuleSpecificDetails = 1 AND  @fetchJourneySpecificDetails = 1,'INNER JOIN #tblModuleJourneyNames on #tblModuleDetails.Module_ID = #tblModuleJourneyNames.Module_Id AND #tblModuleJourneyNames.User_Id = #tblFilteredUserIds.User_Id','') + '
		' 
		END+'
		INNER JOIN Skills on Modules.Skill_Id = Skills.Skill_Id
		INNER JOIN Programs on Skills.Program_Id = Programs.Program_Id'
		IF(@orderBy in('ProgramCategoryName','ProgramCategoryId','ProgramName','PublishedOn','StartedOn','CompletedOn','LastAccessedOn','IsComplete','SkillId'))
		BEGIN
			SET @Query = @Query + ' LEFT JOIN Program_Categories on Programs.Program_Category_Id = Program_Categories.Category_Id
				INNER JOIN Constants_Module_Types on Modules.Module_Type = Constants_Module_Types.Type_Id'
		END
		IF((@orderBy IS NOT NULL AND  @orderBy<>'') and CHARINDEX('['+@orderBy+']',@UdfSummaryColumnName)>0)
		begin
			SET @Query = @Query + 		
			 + IIF(@fetchUdfDetails = 1, ' LEFT JOIN UDF_Summary on #tblFilteredUserIds.User_Id = UDF_Summary.User_Id','') + '
				' + IIF(@ManagerColumnName is not null or @ManagerColumnUserName is not null, 'LEFT JOIN #tblUserManagerDetails on #tblFilteredUserIds.User_Id = #tblUserManagerDetails.User_Id','') + ' '
		end
		IF((@orderBy IS NOT NULL AND  @orderBy<>'') and @orderBy in ('AssesmentCount','PassCount','AverageScore','AssesmentResult'))
		begin
			SET @Query = @Query 
			+ case when @fetchAssesmentDetail = 1 then
		' 
		OUTER APPLY
		(
			select
			COUNT
			(
				DISTINCT
				(
					case when ((Activity_Type_Id = 2 AND dbo.IsGradingAllowedOnAssignmentActivity(Module_Activities_Mapping.Activity_Id) = 1) or Activity_Type_Id IN (3) or (Activity_Type_Id = 6 and Activity_Meta_Information like ''%thetrainingarcade.com%'')) then Module_Activities_Mapping.Activity_Id else null end
				)
			) as AssesmentCount,
			COUNT
			(
				DISTINCT
				(
					case when #tblActivityScoresView.Result = ''Pass'' then Module_Activities_Mapping.Activity_Id else null end
				)
			) as PassCount,
			AVG(UserScorePercentage) as AverageScore
			' 
			+
				case when @fetchAssesmentResult = 1 then
				',case when COUNT(case when ((Activity_Type_Id = 2 AND dbo.IsGradingAllowedOnAssignmentActivity(Module_Activities_Mapping.Activity_Id) = 1) or Activity_Type_Id IN (3) or (Activity_Type_Id = 6 and Activity_Meta_Information like ''%thetrainingarcade.com%'')) then Module_Activities_Mapping.Activity_Id else null end)  < 2 then
					MAX(Result)
				else
					cast(COUNT(case when Result = ''Pass'' then 1 else null end) as varchar(5)) + '' Pass and '' + cast(COUNT(case when Result = ''Fail'' then 1 else null end) as varchar(5)) + '' Fail''
				end'
				else
				',null'
				end
			 + ' as AssesmentResult
			from
			Module_Activities_Mapping 
			INNER JOIN Activities on Module_Activities_Mapping.Activity_Id = Activities.Activity_ID
			LEFT JOIN #tblActivityScoresView  ON Module_Activities_Mapping.Activity_ID = #tblActivityScoresView.activityId AND '+@ModuleAudiencesTable+'.User_ID = #tblActivityScoresView.UserId
			where Module_Id = Modules.Module_Id
			group by Module_Id
		) activityDetail '
		else
		' '
		end
		end
	
		SET @Query = @Query + ' '+
		REPLACE(@iltDetailsQuery,'Module_Audiences.',@ModuleAudiencesTable+'.') + REPLACE(@iltActivityDetailsQuery,'Module_Audiences.',@ModuleAudiencesTable+'.') + REPLACE(@batchDetailsQuery,'Module_Audiences.',@ModuleAudiencesTable+'.')
		+
		REPLACE(@moduleAudienceFilter,'Module_Audiences.',@ModuleAudiencesTable+'.')
		+
		' order by [' + ISNULL(@orderBy,'User_Name') + '] '  + ISNULL(@orderByType,'Asc') + IIF(@orderBy <> 'UserDisplayName', ',(First_Name + '' '' + Last_Name) ','') + '
		OFFSET ' + ISNULL(cast(@offset as varchar(20)),'0') + ' ROWS 
		FETCH NEXT ' +ISNULL(cast(@fetchCount as varchar(20)),'2000000000')  + ' ROWS ONLY
	)a
	'
END

EXEC(@Query)
insert into #tblFilteredModuleAndUserIds
select distinct * from #tblFilteredModuleAndUserIdsWithDuplicates

IF(@fetchCount IS NULL AND ISNULL(@isReport,0) = 0)
BEGIN
	SELECT User_Id from #tblFilteredModuleAndUserIdsWithDuplicates
	RETURN
END

IF @fetchAssesmentDetail = 1 and (@orderBy is null or @orderBy not in ('AssesmentCount','PassCount','AverageScore','AssesmentResult'))
BEGIN
	insert into #tblActivityScoresView
	select 
	ActivityId,
	UserId,
	(
		case when UserScorePercentage < - 100 then -100
		when UserScorePercentage > 100 then 100
		else UserScorePercentage
		end
	) as UserScorePercentage,
	Result 
	from ActivityScores_View
	inner join Module_Activities_Mapping on ActivityScores_View.ActivityId = Module_Activities_Mapping.Activity_Id
	inner join #tblFilteredModuleAndUserIds on Module_Activities_Mapping.Module_Id = #tblFilteredModuleAndUserIds.Module_Id and ActivityScores_View.UserId = #tblFilteredModuleAndUserIds.User_Id
END

SET @SelectColumns = REPLACE(@SelectColumns,'Published_On','CAST(SWITCHOFFSET(Published_On,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS DATETIME)')
SET @SelectColumns = REPLACE(@SelectColumns,'Started_On','CAST(SWITCHOFFSET(Started_On,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS DATETIME)')
SET @SelectColumns = REPLACE(@SelectColumns,'Completed_On','CAST(SWITCHOFFSET(Completed_On,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS DATETIME)')
SET @SelectColumns = REPLACE(@SelectColumns,'Batch_Start_Date','CAST(SWITCHOFFSET(Batch_Start_Date,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS DATETIME)')
SET @SelectColumns = REPLACE(@SelectColumns,'Batch_End_Date','CAST(SWITCHOFFSET(Batch_End_Date,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS DATETIME)')
SET @SelectColumns = REPLACE(@SelectColumns,'Last_Accessed_On','CAST(SWITCHOFFSET(Last_Accessed_On,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS DATETIME)')
SET @SelectColumns = REPLACE(@SelectColumns,'Started_on','CAST(SWITCHOFFSET(Started_on,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS DATETIME)')
SET @SelectColumns = REPLACE(@SelectColumns,'Completion_Due_Date','CAST(SWITCHOFFSET(Completion_Due_Date,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS DATETIME)')


SET @Query = N'
SELECT  
' + @SelectColumns + '
FROM #tblFilteredModuleAndUserIds
INNER JOIN Users on #tblFilteredModuleAndUserIds.User_Id = Users.User_Id
LEFT JOIN #tblStatusCounts on #tblFilteredModuleAndUserIds.Module_ID = #tblStatusCounts.moduleId
'+CASE WHEN @journeyId IS NOT NULL  OR (@journeyIds IS NOT NULL AND @fetchJourneySpecificDetails = 1) THEN 
'LEFT OUTER join Module_Audiences on #tblFilteredModuleAndUserIds.User_Id = Module_Audiences.User_Id  and #tblFilteredModuleAndUserIds.Module_ID = Module_Audiences.Module_Id'
ELSE 
'INNER join Module_Audiences on #tblFilteredModuleAndUserIds.User_Id = Module_Audiences.User_Id  and #tblFilteredModuleAndUserIds.Module_ID = Module_Audiences.Module_Id'
END +'
INNER JOIN Modules on #tblFilteredModuleAndUserIds.Module_ID = Modules.Module_ID
' + IIF(@fetchModuleSpecificDetails = 1, 'INNER JOIN #tblModuleDetails on #tblFilteredModuleAndUserIds.Module_ID = #tblModuleDetails.Module_ID','') + '
' + IIF(@fetchModuleSpecificDetails = 1 AND  @fetchJourneySpecificDetails = 1,'INNER JOIN #tblModuleJourneyNames on #tblModuleDetails.Module_ID = #tblModuleJourneyNames.Module_Id AND #tblModuleJourneyNames.User_Id = #tblFilteredModuleAndUserIds.User_Id','') + '
INNER JOIN Skills on Modules.Skill_Id = Skills.Skill_Id
INNER JOIN Programs on Skills.Program_Id = Programs.Program_Id
LEFT JOIN Program_Categories on Programs.Program_Category_Id = Program_Categories.Category_Id
INNER JOIN Constants_Module_Types on Modules.Module_Type = Constants_Module_Types.Type_Id
' + IIF(@fetchUdfDetails = 1, 'LEFT JOIN UDF_Summary on #tblFilteredModuleAndUserIds.User_Id = UDF_Summary.User_Id','') + '
' + IIF(@isReport = 1, 'LEFT JOIN #tblModuleAttributes on Module_Audiences.Module_Id = #tblModuleAttributes.Module_Id','') + '
' + IIF(@ManagerColumnName is not null or @ManagerColumnUserName is not null, 'LEFT JOIN #tblUserManagerDetails on #tblFilteredModuleAndUserIds.User_Id = #tblUserManagerDetails.User_Id','') + ' ' + case when @fetchAssesmentDetail = 1 then
'
OUTER APPLY
(
	select
	COUNT
	(
		DISTINCT
		(
			case when ((Activity_Type_Id = 2 AND dbo.IsGradingAllowedOnAssignmentActivity(Module_Activities_Mapping.Activity_Id) = 1) or Activity_Type_Id IN (3) or (Activity_Type_Id = 6 and Activity_Meta_Information like ''%thetrainingarcade.com%'')) then Module_Activities_Mapping.Activity_Id else null end
		)
	) as AssesmentCount,
	COUNT
	(
		DISTINCT
		(
			case when #tblActivityScoresView.Result = ''Pass'' then Module_Activities_Mapping.Activity_Id else null end
		)
	) as PassCount,
	AVG(UserScorePercentage) as AverageScore
	' 
	+ 
	case when @fetchAssesmentResult = 1 then
	',case when COUNT(case when ((Activity_Type_Id = 2 AND dbo.IsGradingAllowedOnAssignmentActivity(Module_Activities_Mapping.Activity_Id) = 1) or Activity_Type_Id IN (3) or (Activity_Type_Id = 6 and Activity_Meta_Information like ''%thetrainingarcade.com%'')) then Module_Activities_Mapping.Activity_Id else null end)  < 2 then
		MAX(Result)
	else
		cast(COUNT(case when Result = ''Pass'' then 1 else null end) as varchar(5)) + '' Pass and '' + cast(COUNT(case when Result = ''Fail'' then 1 else null end) as varchar(5)) + '' Fail''
	end'
	else
	',null'
	end
	+
	' as AssesmentResult
	from
	Module_Activities_Mapping 
	INNER JOIN Activities on Module_Activities_Mapping.Activity_Id = Activities.Activity_ID
	LEFT JOIN #tblActivityScoresView  ON Module_Activities_Mapping.Activity_ID = #tblActivityScoresView.activityId AND Module_Audiences.User_ID = #tblActivityScoresView.UserId
	where Module_Id = Modules.Module_Id 
	group by Module_Id
) activityDetail '
else
' '
end






set @OrderByQuery = ' order by [' + ISNULL(@orderBy,'User_Name') + '] ' + ISNULL(@orderByType,'Asc') + IIF(@orderBy <> 'UserDisplayName', ',(First_Name + '' '' + Last_Name) ','') 

EXEC(@Query + @iltDetailsQuery + @iltActivityDetailsQuery + @batchDetailsQuery + @moduleAudienceFilter + @OrderByQuery)



END

GO

---- End of Script 8


---- End of Script 9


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
  M.Target_Competency_Level,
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
  CASE WHEN (M.Module_Type = 1 AND M.Module_State NOT in (2,4)) -- To filter out the re-opened / draft modules for the enrolled users setting this as NULL
  THEN NULL
  ELSE 
  ma.Enrolled_User_Ids END as Enrolled_User_Ids,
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
---- End of Script 10



---- End of Script 11


---- End of Script 12


IF COL_LENGTH('Constants_SMS_Notifications', 'SMS_Template_Id') IS NULL
BEGIN
	ALTER TABLE Constants_SMS_Notifications
	ADD SMS_Template_Id NVARCHAR(500) NULL
END
GO

IF COL_LENGTH('Constants_SMS_Notifications', 'Client_SMS_Template_Id') IS NULL
BEGIN
	ALTER TABLE Constants_SMS_Notifications
	ADD Client_SMS_Template_Id NVARCHAR(500) NULL
END
GO
---- End of Script 13


CREATE OR ALTER VIEW [dbo].[Classroom_Module_Users]
AS

select ma.Module_Id, 
ma.User_Id, 
mb.Batch_Id, 
CASE When ISJSON (ma.Audience_metadata) > 0  
THEN CAST(JSON_VALUE(ISNULL(NULLIF(ma.Audience_metadata,''),'{}'),'$.participantMode') as int) ELSE 0 END as Batch_user_status,  
CASE  
WHEN ISJSON (ma.participation_log) > 0 AND (JSON_VALUE(ma.Participation_log,'$.sessionParticipationLog') IS NULL OR JSON_VALUE(ISNULL(NULLIF(ma.Participation_log,''),'{}'),'$.sessionParticipationLog') = '[]') AND JSON_VALUE(ISNULL(NULLIF(ma.Participation_log,''),'{}'),'$.attendance') = 0 then 'present' 
WHEN ISJSON (ma.participation_log) > 0 AND (select cast(JSON_VALUE(Setting_Value,'$.classroomModuleConfig.considerAllSessionAttendanceForBatchCompletion') as bit) from Application_Settings where Setting_Id = 44) = 0 
AND JSON_VALUE(ma.Participation_log,'$.sessionParticipationLog') IS NOT NULL AND JSON_VALUE(ISNULL(NULLIF(ma.Participation_log,''),'{}'),'$.sessionParticipationLog') <> '[]' AND 
EXISTS 
( 
	select  
	attendance 
	from OPENJSON(JSON_VALUE(ISNULL(NULLIF(ma.Participation_log,''),'{}'),'$.sessionParticipationLog')) 
	with  
	( 
		attendance int '$.attendance' 
	) 
	where attendance = 0 
) 

THEN 'present' 
WHEN ISJSON (ma.participation_log) > 0 AND (select cast(JSON_VALUE(Setting_Value,'$.classroomModuleConfig.considerAllSessionAttendanceForBatchCompletion') as bit) from Application_Settings where Setting_Id = 44) = 1  
AND JSON_VALUE(ma.Participation_log,'$.sessionParticipationLog') IS NOT NULL AND JSON_VALUE(ISNULL(NULLIF(ma.Participation_log,''),'{}'),'$.sessionParticipationLog') <> '[]' AND 
( 
	0 
	= 
	ALL 
	( 
		select  
		attendance 
		from OPENJSON(JSON_VALUE(ISNULL(NULLIF(ma.Participation_log,''),'{}'),'$.sessionParticipationLog')) 
		with  
		( 
			attendance int '$.attendance' 
		) 
	) 
) 
THEN 'present' ELSE 'absent' end as Attendance_status, 
CASE  
WHEN ISJSON (ma.participation_log) > 0 AND (JSON_VALUE(ma.Participation_log,'$.sessionParticipationLog') IS NULL OR JSON_VALUE(ISNULL(NULLIF(ma.Participation_log,''),'{}'),'$.sessionParticipationLog') = '[]') THEN JSON_VALUE(ISNULL(NULLIF(ma.Participation_log,''),'{}'),'$.comments') 
WHEN ISJSON (ma.participation_log) > 0 AND ISJSON(JSON_VALUE(ISNULL(NULLIF(ma.Participation_log,''),'{}'),'$.sessionParticipationLog')) > 0 
THEN  
( 
	select  
	STRING_AGG(NULLIF(comments,''),',') 
	from OPENJSON(JSON_VALUE(ISNULL(NULLIF(ma.Participation_log,''),'{}'),'$.sessionParticipationLog')) 
	with  
	( 
		comments NVARCHAR(MAX) '$.comments' 
	) 
) 
ELSE null END as Comments, 
( 
	select 
	COUNT(1) as TotalSessions 
	from Batch_Sessions 
	where  
	Module_Id = ma.Module_Id and Batch_Id = mb.batch_id 
	group by Module_Id,Batch_Id 
	union 
	select null as TotalSessions 
	where not exists 
	( 
		select 
		COUNT(1) as TotalSessions 
		from Batch_Sessions 
		where  
		Module_Id = ma.Module_Id and Batch_Id = mb.batch_id 
		group by Module_Id,Batch_Id 
	) 
) as TotalSessions, 
CASE  
WHEN ISJSON (ma.participation_log) > 0 AND (JSON_VALUE(ma.Participation_log,'$.sessionParticipationLog') IS NOT NULL  
AND JSON_VALUE(ISNULL(NULLIF(ma.Participation_log,''),'{}'),'$.sessionParticipationLog') <> '[]') 
THEN 
( 
	select  
	COUNT(1) 
	from OPENJSON(JSON_VALUE(ISNULL(NULLIF(ma.Participation_log,''),'{}'),'$.sessionParticipationLog')) 
	with  
	( 
	attendance int '$.attendance' 
	) 
	where attendance = 0 
) 
ELSE 
null 
END as SessionsAttended, 
CASE WHEN (ISJSON (ma.participation_log) > 0 ) THEN JSON_VALUE(ISNULL(NULLIF(ma.Participation_log,''),'{}'),'$.sessionParticipationLog') ELSE null END as SessionParticipationLog, 
ma.Published_On as EnrolledOn, 
CASE WHEN  
ISJSON (MODULE.Module_Metadata) > 0 AND JSON_VALUE(ISNULL(NULLIF(MODULE.Module_Metadata,''),'{}'),'$.surveyId') IS NOT NULL AND JSON_VALUE(ISNULL(NULLIF(MODULE.Module_Metadata,''),'{}'),'$.surveyId') != '' 
THEN 
1 ELSE 0 END AS isSurveyAvailable, 

CASE WHEN exists 
( 
	select 1 from openjson(ma.Audience_metadata) where [key] = 'webhookResponse' and value is not null and value <> '' 
) 
THEN 
1 ELSE 0 END AS isSurveyAttended, 

mb.Batch_Status as batchStatus 

from   
( 

	select  
	Module_ID, 
	User_Id, 
	Completion_Due_Date, 
	Published_On, 
	Is_complete, 
	Completed_On, 
	Updated_On, 
	Is_Replay_Accessible, 
	Participant_Duration, 
	( 
		select attendance,comments,sessionParticipationLog,participation.batchId  for json path,WITHOUT_ARRAY_WRAPPER 
	) as Participation_Log, 
	( 
		select enrollmentType,participantMode,audMeta.batchId,webhookResponse  for json path,WITHOUT_ARRAY_WRAPPER 
	) as Audience_Metadata, 
	Completion_Percentage, 
	Cumulative_Time_Spent, 
	Enrollment_Type 
	from module_audiences 
	cross apply 
	( 
		select JSON_VALUE(Participation_Log,'$.attendance') as attendance,JSON_VALUE(Participation_Log,'$.comments') as 		comments,JSON_Query(Participation_Log,'$.sessionParticipationLog') as sessionParticipationLog,JSON_VALUE(Participation_Log,'$.batchId') as batchId 
		union  
		select  
		attendance,comments,sessionParticipationLog,batchId 
		from OPENJSON(Participation_Log,'$.additionalParticipationLogs') 
		with 
		( 
			attendance int '$.attendance', 
			comments NVARCHAR(MAX) '$.comments', 
			sessionParticipationLog NVARCHAR(MAX)  '$.sessionParticipationLog'  AS JSON,  
			batchId int '$.batchId' 
		) 
	)as participation 
	cross apply
	(
		select JSON_MODIFY(Audience_Metadata,'$.webhookResponse',SUBSTRING(JSON_VALUE(Audience_Metadata,'$.webhookResponse'),1,3))  as audienceMetaData
	) audienceMeta
	cross apply 
	( 
		select 
		JSON_VALUE(audienceMetaData,'$.enrollmentType') as enrollmentType,
		JSON_VALUE(audienceMetaData,'$.participantMode') as participantMode,
		JSON_VALUE(audienceMetaData,'$.batchId') as batchId,
		(
			select value from openjson(audienceMetaData) where [key] = 'webhookResponse'
		)  as webhookResponse 
		union  
		select  
		enrollmentType,participantMode,batchId,SUBSTRING(webhookResponse,1,3)
		from OPENJSON(audienceMetaData,'$.additionalBatches') 
		with 
		( 
			enrollmentType int '$.enrollmentType', 
			participantMode int '$.participantMode', 
			batchId int '$.batchId', 
			webhookResponse NVARCHAR(MAX) '$.webhookResponse' 
		) 
	)as audMeta 
	where module_id in (select Module_ID from modules where Module_Type = 4) and audMeta.batchId = participation.batchId 
) as ma  

left join Module_Batches mb on CAST(JSON_VALUE(ISNULL(NULLIF(ma.Audience_metadata,''),'{}'),'$.batchId') as int) = mb.batch_id  

inner join Modules MODULE ON MODULE.Module_ID = ma.Module_ID 

GO


---- End of Script 14


---- End of Script 15


---- End of Script 16


CREATE OR ALTER PROCEDURE [dbo].[GetOrganisationReportByUser]
	@managerId INT,
	@managerTypeId INT
AS
BEGIN

DECLARE @Query AS NVARCHAR(MAX)
DECLARE @DynamicPivotQuery1 AS NVARCHAR(MAX)
DECLARE @DynamicPivotQuery2 AS NVARCHAR(MAX)
DECLARE @DynamicPivotQuery3 AS NVARCHAR(MAX)
DECLARE @ColumnName AS NVARCHAR(MAX)
DECLARE @TableColumns AS NVARCHAR(MAX)

SELECT @ColumnName= ISNULL(@ColumnName + ',','') 
       + QUOTENAME(Field_Id)
FROM (SELECT DISTINCT Field_Id FROM Organisation_Meta_Data_Definitions) AS columnNames


SELECT @TableColumns= ISNULL(@TableColumns + ',','') 
       + columnName
FROM (SELECT DISTINCT QUOTENAME(Field_Id) + ' VARCHAR(1000)' as columnName,Field_Id FROM Organisation_Meta_Data_Definitions) AS columnNames
ORDER BY Field_Id


--IF OBJECT_ID('tempdb..#tblUserIds') IS NOT NULL
--    DROP TABLE #tblUserIds

--IF OBJECT_ID('tempdb..#tblUdfDetails') IS NOT NULL
--    DROP TABLE #tblUdfDetails

--IF OBJECT_ID('tempdb..#tblActivityScoresView') IS NOT NULL
--    DROP TABLE #tblActivityScoresView


CREATE TABLE #tblUserIds
(
User_Id INT
)

CREATE TABLE #tblActivityScoresView
(
Activity_Id INT,
User_Id INT,
Activity_Score DECIMAL,
Activity_Result NVARCHAR(10)
)

CREATE TABLE #tblUdfDetails
(
User_Id INT
)


SET @Query = 'ALTER TABLE #tblUdfDetails ADD ' + @TableColumns

EXEC(@Query)

insert into #tblUserIds
select User_Managers.User_Id from User_Managers
INNER JOIN Users on User_Managers.User_Id = Users.User_Id 
where manager_id = @managerId and Manager_Type_Id = @managerTypeId and User_Status in (1,3)

SET @Query =
N'
	insert into #tblUdfDetails
	select * from
	(
		select Users.User_Id,
		Organisation_Meta_Data_Definitions.Field_Id as fieldId,
		case when lower(Field_Type) = ''string'' then User_Meta_Data.Field_Value else List_Item_Value end as fieldValue
		from Users
		left join User_Meta_Data on Users.User_Id = User_Meta_Data.User_Id
		left join Organisation_Meta_Data_Definitions on User_Meta_Data.Field_Id = Organisation_Meta_Data_Definitions.Field_Id
		left join User_Defined_Fields_List_Master on User_Meta_Data.Field_Id = User_Defined_Fields_List_Master.Field_Id and User_Meta_Data.Field_Value = cast(User_Defined_Fields_List_Master.List_Item_Id as nvarchar(300))
		where  User_Status in (1,3) and Users.User_Id in
		(
			select User_Id from #tblUserIds
		)
	) as sourcetable
	PIVOT 
	(
		MAX(fieldValue) FOR fieldId in (' + @ColumnName + ')
	) as PivotTable

'
EXEC(@Query)

insert into #tblActivityScoresView
select Activity_Id,User_id,Activity_Score,Activity_Result from Learner_Activity_Completion
where User_Id in
(
	select User_Id from #tblUserIds
) and Activity_Result IS NOT NULL AND Activity_Score > 0



select Users.User_Id as UserId,
Users.User_Name as UserName,
(First_Name + ' ' + Last_Name) as UserFullName,
(
	select count(distinct Skill_Id) from Skill_Users_Mapping 
	where 
	User_Id = Users.User_Id AND User_Context_Id = 2
) as SkillCount,
(
	select count(distinct Module_Audiences.Module_ID) from Module_Audiences INNER JOIN Modules on Module_Audiences.Module_ID = Modules.Module_ID
	where User_Id = Users.User_Id AND (Modules.Module_State in (2,4)  or (Modules.Module_Type = 4 and Modules.Module_State in (2,3)) or (Modules.Module_Type =  2 and Modules.Module_State in (1,2))) 
) as ModuleCount,
(
	select count(distinct Journey_Users.Journey_Id) from Journey_Users 
	INNER JOIN Learner_Journeys on Journey_Users.Journey_Id = Learner_Journeys.Journey_Id
	where Learner_Journeys.Journey_Type = 1 AND User_Id = Users.User_Id 
) as JourneyCount,
(
	select COUNT(Module_ID) from
	(
		SELECT distinct Module_Audiences.Module_ID FROM Module_Audiences
		INNER JOIN Modules On Module_Audiences.Module_ID = Modules.Module_ID
		INNER JOIN Module_Activities_Mapping ON Module_Audiences.Module_ID = Module_Activities_Mapping.Module_ID
		INNER JOIN Learner_Activity_Analytics  ON Module_Activities_Mapping.Activity_ID = Learner_Activity_Analytics.Activity_ID AND Module_Audiences.User_ID = Learner_Activity_Analytics.User_ID
		WHERE (Modules.Module_State in (2,4)  or (Modules.Module_Type = 4 and Modules.Module_State in (2,3)) or (Modules.Module_Type =  2 and Modules.Module_State = 1))
		AND Modules.Module_Type = 1 and Module_Audiences.User_Id = Users.User_Id 
			
		UNION

		SELECT distinct Module_Audiences.Module_ID FROM Module_Audiences
		INNER JOIN Modules on Module_Audiences.Module_ID = Modules.Module_ID
		WHERE (Modules.Module_State in (2,4)  or (Modules.Module_Type = 4 and Modules.Module_State in (2,3)) or (Modules.Module_Type =  2 and Modules.Module_State = 1))
		AND Modules.Module_Type IN (2,3)
		AND Module_Audiences.Completion_Percentage > 0
		AND User_Id = Users.User_Id 

		UNION

		SELECT distinct Module_Audiences.Module_ID FROM Module_Audiences
		INNER JOIN Modules on Module_Audiences.Module_ID = Modules.Module_ID
		WHERE (Modules.Module_State in (2,4)  or (Modules.Module_Type = 4 and Modules.Module_State in (2,3)) or (Modules.Module_Type =  2 and Modules.Module_State = 1))
		AND Modules.Module_Type = 4
		AND Module_Audiences.Is_Complete = 1
		AND User_Id = Users.User_Id 
	)a
) as ParticipationCount,
(
	SELECT COUNT(distinct Module_Audiences.Module_ID) FROM Module_Audiences
	INNER JOIN Modules on Module_Audiences.Module_ID = Modules.Module_ID and Is_Complete = 1
	WHERE (Modules.Module_State in (2,4)  or (Modules.Module_Type = 4 and Modules.Module_State in (2,3)) or (Modules.Module_Type =  2 and Modules.Module_State = 1)) AND User_Id = Users.User_Id 
) as CompletionCount,
(
	SELECT COUNT(DISTINCT Activities.Activity_ID) FROM Activities 
	INNER JOIN Module_Activities_Mapping on Activities.Activity_Id = Module_Activities_Mapping.Activity_Id
	INNER JOIN Module_Audiences on Module_Activities_Mapping.Module_ID = Module_Audiences.Module_ID
	INNER JOIN Modules on Module_Audiences.Module_ID = Modules.Module_ID
	where User_Id = Users.User_Id 
	and ((Activity_Type_Id = 2 AND dbo.IsGradingAllowedOnAssignmentActivity(Module_Activities_Mapping.Activity_Id) = 1) or Activity_Type_Id IN (3) or (Activity_Type_Id = 6 and Activity_Meta_Information like '%thetrainingarcade.com%'))
) as AssesmentCount,
1 as AssesmentUserCount,
ISNULL
(
(
	SELECT COUNT(distinct Module_Activities_Mapping.Activity_Id) FROM Module_Audiences
	INNER JOIN Modules On Module_Audiences.Module_ID = Modules.Module_ID
	INNER JOIN Module_Activities_Mapping ON Module_Audiences.Module_ID = Module_Activities_Mapping.Module_ID
	INNER JOIN #tblActivityScoresView  ON Module_Activities_Mapping.Activity_ID = #tblActivityScoresView.Activity_Id AND Module_Audiences.User_ID = #tblActivityScoresView.User_Id
	WHERE (Modules.Module_State in (2,4)  or (Modules.Module_Type = 4 and Modules.Module_State in (2,3)) or (Modules.Module_Type =  2 and Modules.Module_State = 1)) and #tblActivityScoresView.Activity_Result = 'Pass'
	AND Module_Audiences.User_Id = Users.User_Id 
),0) as PassCount,
ISNULL
(
(
	SELECT AVG(Activity_Score) FROM Module_Audiences
	INNER JOIN Modules On Module_Audiences.Module_ID = Modules.Module_ID
	INNER JOIN Module_Activities_Mapping ON Module_Audiences.Module_ID = Module_Activities_Mapping.Module_ID
	INNER JOIN #tblActivityScoresView  ON Module_Activities_Mapping.Activity_ID = #tblActivityScoresView.Activity_Id AND Module_Audiences.User_ID = #tblActivityScoresView.User_Id
	WHERE (Modules.Module_State in (2,4)  or (Modules.Module_Type = 4 and Modules.Module_State in (2,3)) or (Modules.Module_Type =  2 and Modules.Module_State = 1)) 
	AND Module_Audiences.User_Id = Users.User_Id 
),0) as AverageScore,
#tblUdfDetails.*,
(
	select First_Name + ' ' + Last_Name from Users where User_Id = User_Managers.Manager_Id
) as ReporteeOf,
Manager_Type_Name as ReporteeType,
User_Managers.Manager_Type_Id as ManagerTypeId,
cast
(
	(
		case when exists(select user_Id from User_Managers where manager_id=Users.User_Id  and Manager_Type_Id = @managerTypeId)
		then 1
		else 0
		end
	)
as bit) as HasReportees,
( 
	select 
	distinct User_Managers.Manager_Type_Id as ManagerTypeId,
	Manager_Type_Name as ManagerTypeName
	from User_Managers
	inner join Manager_Type_Definitions
	on User_Managers.Manager_Type_Id = Manager_Type_Definitions.Manager_Type_Id
	where Manager_Id = Users.User_Id 
	FOR JSON PATH
) as ManagerTypesEligible
from Users
left join #tblUdfDetails on Users.User_Id = #tblUdfDetails.User_Id
left join User_Managers on Users.User_Id = User_Managers.User_Id
left join Manager_Type_Definitions on User_Managers.Manager_Type_Id = Manager_Type_Definitions.Manager_Type_Id
where Users.User_Id in
(
	select User_Id from #tblUserIds
)
and Manager_Id = @managerId and User_Managers.Manager_Type_Id = @managerTypeId
order by (First_Name + ' ' + Last_Name) 

END


GO
---- End of Script 17


/****** Object:  StoredProcedure [dbo].[GetReporteesPartcipationDetails]    Script Date: 3/10/2022 2:30:36 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE OR ALTER PROCEDURE [dbo].[GetReporteesPartcipationDetails]  
 @managerId INT,  
 @managerTypeId INT,  
 @udfFilterJson NVARCHAR(MAX)  
AS  
BEGIN  
  
DECLARE @registeredUserCount INT  
DECLARE @activeInLast30DaysUserCount INT  
DECLARE @inActiveForMoreThan30DaysUserCount INT  
DECLARE @neverLoggedInUserCount INT  
DECLARE @averageParticipationPercentage DECIMAL(18,2)  
  
--DROP TABLE IF EXISTS #tblReporteeUserIds  
  
CREATE TABLE #tblReporteeUserIds  
(  
 User_Id INT  
);  
  
insert into #tblReporteeUserIds  
exec FilterUserIds @udfFilterJson,@managerId,@managerTypeId,1,null,null,null,null,null,null,null,null,null,null,null  
  
SET @registeredUserCount = (select COUNT(1) from #tblReporteeUserIds)  
  
SET @activeInLast30DaysUserCount =   
(  
 select COUNT(DISTINCT User_Sessions.User_Id) from User_Sessions   
 inner join #tblReporteeUserIds on User_Sessions.User_Id = #tblReporteeUserIds.User_Id  
 where   
 Login_Time > cast(DATEADD(DAY, -29,GETUTCDATE()) as DATE)  
)  
  
SET @inActiveForMoreThan30DaysUserCount =   
(  
 select COUNT(DISTINCT User_Sessions.User_Id) from User_Sessions   
 inner join #tblReporteeUserIds on User_Sessions.User_Id = #tblReporteeUserIds.User_Id  
 where   
 User_Sessions.User_Id NOT IN  
 (  
  select User_Sessions.User_Id from User_Sessions   
  inner join #tblReporteeUserIds on User_Sessions.User_Id = #tblReporteeUserIds.User_Id  
  where   
  Login_Time > cast(DATEADD(DAY, -29,GETUTCDATE()) as DATE)  
 )  
)  
  
SET @neverLoggedInUserCount =   
(  
 select COUNT(DISTINCT #tblReporteeUserIds.User_Id) from #tblReporteeUserIds  
 left join User_Sessions on #tblReporteeUserIds.User_Id = User_Sessions.User_Id  
 where   
 User_Sessions.User_Id is null  
)  

IF(@registeredUserCount > 0)
BEGIN
	SET @averageParticipationPercentage = CAST(cast(@activeInLast30DaysUserCount as DECIMAL(18,2))/@registeredUserCount * 100 as DECIMAL(18,2))  
END
  
select   
@registeredUserCount as registeredUserCount,  
@activeInLast30DaysUserCount as activeInLast30DaysUserCount,  
@inActiveForMoreThan30DaysUserCount as inActiveForMoreThan30DaysUserCount,  
@neverLoggedInUserCount as neverLoggedInUserCount,  
@averageParticipationPercentage as averageParticipationPercentage  
  
END

GO
---- End of Script 18


SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER OFF
GO




CREATE OR ALTER       PROCEDURE [dbo].[GetAssignmentAnalyticsByUser]
	@assignmentId INT,
	@adminUserId INT,
	@isUserSpecificDetails BIT = 0,
	@learnerUserId INT = 0,
	@isQuestionView BIT = 0
AS
BEGIN


	DECLARE @moduleId INT = (SELECT TOP 1 Module_Id FROM Module_Activities_Mapping
							WHERE Activity_ID = @assignmentId);
	DECLARE @moduleAuthor INT = (SELECT TOP 1 Module_Author FROM Modules
								WHERE Module_ID = @moduleId);
	DECLARE @allowGrading BIT = (SELECT CAST(JSON_VALUE(Grading_Settings,'$.allowGrading') as BIT) 
								FROM Assignments WHERE Assignment_Id  = @assignmentId 
								AND Grading_Settings IS NOT NULL AND LEN(Grading_Settings) > 0);
	DECLARE @totalGrading  decimal(18,2);
	DECLARE @totalActivityUserScore decimal(18,2);
	DECLARE @UdfColumnName AS NVARCHAR(MAX);
	DECLARE @Query AS NVARCHAR(MAX)


	CREATE TABLE #tblUserIds ( UserId INT )  
	INSERT INTO #tblUserIds  
	SELECT User_Id FROM Module_Audiences WHERE Module_ID = @moduleId
	and User_Id in (SELECT User_Id FROM dbo.GetAllowedUserIdsForAdminAccess(@adminUserId))  
  
	IF NOT EXISTS (SELECT 1 FROM #tblUserIds)  
	BEGIN  
		INSERT INTO #tblUserIds  
		SELECT User_Id FROM Module_Audiences  
		WHERE Module_Id = @moduleId;
	END
  
    DECLARE @EvaluatorId INT = @moduleAuthor;
	DECLARE @EvaluatorsJson NVARCHAR(MAX) = (
		SELECT JSON_QUERY(Activity_Meta_Information, '$.evaluators') FROM Activities
		WHERE Activity_Meta_Information IS NOT NULL AND LEN(Activity_Meta_Information) > 1 
		AND Activity_ID = @assignmentId
	);
	IF (@EvaluatorsJson IS NOT NULL AND
		EXISTS (SELECT value from OPENJSON(@EvaluatorsJson) WHERE value = @adminUserId))
	BEGIN
		SET @EvaluatorId = @adminUserId;
	END

	
	DECLARE @ColumnName AS NVARCHAR(MAX)
	DECLARE @TableColumns AS NVARCHAR(MAX)


	SELECT @ColumnName= ISNULL(@ColumnName + ',','') 
			+ QUOTENAME(Field_Name)
	FROM (SELECT DISTINCT Field_Name,Field_Id FROM Organisation_Meta_Data_Definitions) AS columnNames;


	SELECT @TableColumns= ISNULL(@TableColumns + ',','') 
			+ columnName
	FROM (SELECT DISTINCT QUOTENAME(Field_Name) + ' VARCHAR(1000)' as columnName,Field_Id FROM Organisation_Meta_Data_Definitions) AS columnNames

	CREATE TABLE #tblUserDetails
	(
	User_Id INT,
	First_Name NVARCHAR(200),
	Last_Name NVARCHAR(200),
	User_Name NVARCHAR(300),
	Email NVARCHAR(300),
	User_Status INT
	)
	SET @Query = 'ALTER TABLE #tblUserDetails ADD ' + @TableColumns
	EXEC(@Query)
	
	SET @Query =
	N'
	insert into #tblUserDetails
	select * from
	(
	select 
	Users.User_Id,
	First_Name,
	Last_Name,
	User_Name,
	Email,
	User_Status,
	Organisation_Meta_Data_Definitions.Field_Name as fieldName,
	case when lower(Field_Type) = ''string'' then User_Meta_Data.Field_Value else List_Item_Value end as fieldValue
	from Users
	left join User_Meta_Data on Users.User_Id = User_Meta_Data.User_Id
	left join Organisation_Meta_Data_Definitions on User_Meta_Data.Field_Id = Organisation_Meta_Data_Definitions.Field_Id
	left join User_Defined_Fields_List_Master on User_Meta_Data.Field_Id = User_Defined_Fields_List_Master.Field_Id and User_Meta_Data.Field_Value = cast(User_Defined_Fields_List_Master.List_Item_Id as nvarchar(300))
	INNER JOIN #tblUserIds USER_IDS ON USER_IDS.UserId = Users.User_Id
	) as sourcetable
	PIVOT 
	(
	MAX(fieldValue) FOR fieldName in (' + @ColumnName + ')
	) as PivotTable
	'
	EXEC(@Query)


	SET @totalGrading = 
	(
		select SUM(cast(ROUND(maxPoint,2) as decimal(18,2))) from Assignments 
		CROSS APPLY
		OPENJSON(Grading_Settings,'$.grades')
		WITH
		(
			maxPoint VARCHAR(10) '$.maxPoint'
		)
		where 
		Grading_Settings is not null and
		Grading_Settings <> '' and
		ISJSON(Grading_Settings) > 0 and
		ISNULL(maxPoint,'') <> '' and Assignment_Id = @assignmentId
	)

	CREATE TABLE #tblActivityUserScore
	(
		user_id int,
		user_Score decimal(18,2)
	)

	INSERT INTO #tblActivityUserScore
	select Question_User_Responses.User_Id,SUM(cast(ROUND(averageGrade,2) as decimal(18,2)))
	from Question_User_Responses
		CROSS APPLY
		OPENJSON(User_Response_Metadata,'$')
		WITH
		(
			averageGrade VARCHAR(10) '$.averageGrade'
		)
		where 
		User_Response_Metadata is not null and
		User_Response_Metadata <> '' and
		ISJSON(User_Response_Metadata) > 0 and
		ISNULL(averageGrade,'') <> '' and Question_Id in (select Question_Id from Question_Collection where Question_Context_Id = @assignmentId)
		Group by Question_User_Responses.User_Id


	CREATE  TABLE #tblQuestionIds
	(
		ID INT IDENTITY(1, 1) primary key ,
		Question_Id int,
		Question_Definition NVARCHAR(MAX),
		Attachment_Count int
	)
	INSERT INTO #tblQuestionIds
	select Question_Id,
	(	select 
			cast(STRING_AGG(cast(ISNULL(REPLACE(JSON_VALUE(value,'$.text'),']',']]'),'') as NVARCHAR(MAX)), ' ') as nvarchar(MAX))
			from OPENJSON(Question_Definition, '$.blocks') as Questions
	) as Question_Definition,
	(select count(1) from File_Attachments where Attachment_Context_Id = Question_Id and Attachment_Context_Type = 3) as Attachment_Count
	from Question_Collection where Question_Context_Id = @assignmentId
	CREATE  TABLE #tblQuestionMaxScores
	(
		ID INT IDENTITY(1, 1) primary key ,
		score decimal(18,2)
	)
	INSERT INTO #tblQuestionMaxScores
	select maxPoint from Assignments 
		CROSS APPLY
		OPENJSON(Grading_Settings,'$.grades')
		WITH
		(
			maxPoint VARCHAR(10) '$.maxPoint'
		)
		where 
		Grading_Settings is not null and
		Grading_Settings <> '' and
		ISJSON(Grading_Settings) > 0 and
		ISNULL(maxPoint,'') <> '' and Assignment_Id = @assignmentId


		CREATE TABLE #tblQuestionDetails
		(
			Question_Id int,
			Question_Definition NVARCHAR(MAX),
			score decimal(18,2),
			Attachment_Count int
		)
		INSERT INTO #tblQuestionDetails
		SELECT a.Question_Id,a.Question_Definition,b.score,a.Attachment_Count
		from #tblQuestionIds  a
		INNER JOIN #tblQuestionMaxScores b ON a.ID = b.ID


	CREATE TABLE #tblAssignmentGradingStatus  
	(  
		Assignment_Id INT,  
		Participant_User_Id INT,
		Participant_Status INT,
		GradedByUserId INT,
		User_Score decimal(18,2) NULL,
		Comment NVARCHAR(MAX),
		Question_Id INT,
		User_Response NVARCHAR(MAX)
	)

	INSERT INTO #tblAssignmentGradingStatus
	SELECT 
		asp.Assignment_Id,
		asp.Participant_User_Id,
		asp.Participant_Status,
		GradedByUserId as Evaluator_Id,
		SUM(UserScore) as User_Score,
		Comment as Comment,
		qsr.Question_Id as Question_Id,
		(
			select 
			cast(STRING_AGG(cast(ISNULL(REPLACE(JSON_VALUE(value,'$.text'),']',']]'),'') as NVARCHAR(MAX)), ' ') as nvarchar(MAX))
			from OPENJSON(ISNULL(NULLIF(qsr.User_Response,''),'{"blocks":null}'), '$.blocks') as userResponse
		) AS User_Response
	FROM Assignment_Participants as asp
	left outer join Question_Collection as qc on qc.Question_Context_Id=asp.Assignment_Id
	inner join Question_User_Responses as qsr on qc.Question_Id = qsr.Question_Id and qsr.User_Id = asp.Participant_User_Id

	CROSS APPLY OPENJSON(ISNULL(NULLIF(qsr.User_Response_MetaData,''),'{"grade":null,"comment":null,"gradedByUserId":0}'), '$') 
	WITH (
		UserScore decimal(18,2) '$.grade',
		Comment nvarchar(max) '$.comment',
		GradedByUserId int '$.gradedByUserId'
	)
	WHERE asp.Assignment_Id = @assignmentId 
	group by asp.Assignment_Id, asp.Participant_User_Id, asp.Participant_Status, GradedByUserId,Comment,qsr.Question_Id,qc.Question_Definition,qsr.User_Response
	-- Inserting all graded info for additional evaluators
	INSERT INTO #tblAssignmentGradingStatus
	SELECT 
		asp.Assignment_Id,
		asp.Participant_User_Id,
		asp.Participant_Status,
		GradedByUserId as Evaluator_Id,
		SUM(UserScore) as User_Score,
		Comment as Comment,
		qsr.Question_Id as Question_Id,
		(
			select 
			cast(STRING_AGG(cast(ISNULL(REPLACE(JSON_VALUE(value,'$.text'),']',']]'),'') as NVARCHAR(MAX)), ' ') as nvarchar(MAX))
			from OPENJSON(ISNULL(NULLIF(qsr.User_Response,''),'{"blocks":null}'), '$.blocks') as userResponse
		) AS User_Response
	FROM Assignment_Participants as asp
	left outer join Question_Collection as qc on qc.Question_Context_Id=asp.Assignment_Id
	inner join Question_User_Responses as qsr on qc.Question_Id = qsr.Question_Id and qsr.User_Id = asp.Participant_User_Id
	CROSS APPLY OPENJSON(ISNULL(NULLIF(qsr.User_Response_MetaData,''),'[{"grade":null,"comment":null,"gradedByUserId":0}]'), '$.additionalEvaluations') 
	WITH (
		UserScore decimal(18,2) '$.grade',
		Comment nvarchar(max) '$.comment',
		GradedByUserId int '$.gradedByUserId'
	)
	WHERE asp.Assignment_Id = @assignmentId 
	group by asp.Assignment_Id, asp.Participant_User_Id, asp.Participant_Status, GradedByUserId,Comment,qsr.Question_Id,qc.Question_Definition,qsr.User_Response



	CREATE TABLE #tblAssignmentRubricGrades  
	(  
		Participant_User_Id INT,
		Question_Id INT,
		Rubric_Id INT,
		Rubric_Definition nvarchar(max),
		Rubric_User_Score decimal(18,2) NULL,
		Graded_By_Id INT,
		Rubric_Target_Score decimal(18,2),
		Rubric_Weightage int 

	)

	INSERT INTO #tblAssignmentRubricGrades	
	select 
	x.User_Id,
	Assignment_Rubrics.Question_Id,
	Assignment_Rubrics.Rubric_Id,
	Assignment_Rubrics.Rubric_Definition,
	x.Score,
	x.GradedByUserId,
	Assignment_Rubrics.Target_Score,
	Assignment_Rubrics.Weightage
	 from 
	(
	select User_Id,Question_Id,RubricId,Score,JSON_VALUE(qsr.User_Response_MetaData, '$.gradedByUserId') AS GradedByUserId from Question_User_Responses qsr
		CROSS APPLY OPENJSON(ISNULL(NULLIF(qsr.User_Response_MetaData,''),'[{"rubricId":0,"score":0,"gradedByUserId":0}]'), '$."usersRubricGrades"') 
		WITH (
			RubricId int '$.rubricId',
			Score decimal(18,2) '$.score',
			Weightage int '$.weightage'
		) 
		where Question_Id in (select Question_Id from Question_Collection where Question_Context_Id = @assignmentId)
		UNION
		select User_Id,Question_Id,RubricId,Score,GradedByUserId from Question_User_Responses qsr
		CROSS APPLY OPENJSON(ISNULL(NULLIF(qsr.User_Response_MetaData,''),'[{"gradedByUserId":0,"usersRubricGrades":[]}]'), '$.additionalEvaluations') 
		WITH (
			GradedByUserId int '$.gradedByUserId',
			usersRubricGrades nvarchar(max) '$.usersRubricGrades' as json
		) 
		CROSS APPLY OPENJSON(ISNULL(NULLIF(usersRubricGrades,''),'[{"rubricId":0,"score":0,"gradedByUserId":0}]'), '$') 
		WITH (
			RubricId int '$.rubricId',
			Score decimal(18,2) '$.score',
			Weightage int '$.weightage'
		) 
		where Question_Id in (select Question_Id from Question_Collection where Question_Context_Id = @assignmentId) ) as x
		INNER JOIN Assignment_Rubrics on x.RubricId = Assignment_Rubrics.Rubric_Id	

	IF @isUserSpecificDetails = 1
	BEGIN
	
	CREATE TABLE #tblLearnerAttachmentCount
	  (
		Question_Id INT,
		Attachment_Count INT
	  )
	  INSERT INTO #tblLearnerAttachmentCount
		SELECT 
		Question_Id as  Question_Id,
		(select count(1) from File_Attachments where Attachment_Context_Id = Question_Id and Attachment_Context_Type = 4 and Uploaded_By = @learnerUserId) as Attachment_Count
		FROM #tblQuestionDetails


SET @Query = 
N'	
	Select 
	participantUser.First_Name + '' '' + participantUser.Last_Name as [user_fullName],
	participantUser.User_Name as [user_name],
	participantUser.User_Id as user_id,
	participantUser.Email,
	gradeUser.First_Name +'' '' + gradeUser.Last_Name as graded_by,
	gradeUser.User_Id as graded_by_id,
	tgs.Comment,
	'+ (cast(@totalGrading as varchar(10))) +' as [activity_total_score],
	cast(taus.user_Score as varchar(10)) as [activity_user_score],
	tqd.question_id,
	tqd.Question_Definition as Question,
	tqd.Attachment_Count as attachment_count,
	tgs.User_Response as Answer,
	tac.Attachment_Count as learner_response_attachment,
	cast(tqd.score as varchar(10)) as [question_total_score],
	cast(tgs.User_Score as varchar(10)) as [question_user_score],
	targ.rubric_id,
	targ.Rubric_Definition as [rubric_element],
	cast(targ.Rubric_Target_Score as varchar(10)) as [rubric_target_score],
	cast(targ.Rubric_Weightage as varchar(10)) as [rubric_weightage],
	cast(targ.Rubric_User_Score as varchar(10)) as [rubric_user_score],
	'+ @ColumnName + '
	from #tblAssignmentGradingStatus as tgs
	LEFT JOIN #tblAssignmentRubricGrades as targ on tgs.Participant_User_Id = targ.Participant_User_Id and tgs.Question_Id = targ.Question_Id and tgs.GradedByUserId = targ.Graded_By_Id
	INNER JOIN Users as gradeUser on gradeUser.User_Id = tgs.GradedByUserId
	INNER JOIN #tblQuestionDetails as tqd on tqd.Question_Id = tgs.Question_Id
	INNER JOIN #tblUserDetails as participantUser ON participantUser.User_Id = tgs.Participant_User_Id
	INNER JOIN #tblActivityUserScore as taus on taus.user_id = tgs.Participant_User_Id
	LEFT  JOIN #tblLearnerAttachmentCount as tac on tac.Question_Id = tqd.Question_Id
	WHERE tgs.Participant_User_Id = '+(cast(@learnerUserId as varchar(10)))
	
	EXEC(@Query)
	
	END

	ELSE IF @isQuestionView = 1
	BEGIN
	Select 
	participantUser.User_Id as user_id,
	gradeUser.User_Id as graded_by_id,
	@totalGrading as [activity_total_score],
	taus.user_Score as [activity_user_score],
	tqd.question_id,
	tqd.Question_Definition as Question,
	tgs.User_Response as Answer,
	tqd.score as [question_total_score],
	tgs.User_Score  as [question_user_score],
	targ.rubric_id,
	targ.Rubric_Definition as [rubric_element],
	targ.Rubric_Target_Score as [rubric_target_score],
	targ.Rubric_Weightage as [rubric_weightage],
	targ.Rubric_User_Score  as [rubric_user_score]
	from #tblAssignmentGradingStatus as tgs
	LEFT JOIN #tblAssignmentRubricGrades as targ on tgs.Participant_User_Id = targ.Participant_User_Id and tgs.Question_Id = targ.Question_Id and tgs.GradedByUserId = targ.Graded_By_Id
	INNER JOIN Users as gradeUser on gradeUser.User_Id = tgs.GradedByUserId
	INNER JOIN #tblQuestionDetails as tqd on tqd.Question_Id = tgs.Question_Id
	INNER JOIN #tblUserDetails as participantUser ON participantUser.User_Id = tgs.Participant_User_Id
	INNER JOIN #tblActivityUserScore as taus on taus.user_id = tgs.Participant_User_Id
	END
	ELSE 
	BEGIN

		CREATE TABLE #tblAssignmentParticipantSNotStarted
		(
			User_Id int
		)
		INSERT INTO #tblAssignmentParticipantSNotStarted(User_Id)
		EXEC GetAssignmentParticipantIdsForStatus @assignmentId,@adminUserId,0,0,100000

		CREATE TABLE #tblAssignmentParticipantSInProgress
		(
			User_Id int
		)
		INSERT INTO #tblAssignmentParticipantSInProgress(User_Id)
		EXEC GetAssignmentParticipantIdsForStatus @assignmentId,@adminUserId,1,0,100000

		CREATE TABLE #tblAssignmentParticipantsSubmittedNotGraded
		(
			User_Id int
		)
		INSERT INTO #tblAssignmentParticipantsSubmittedNotGraded(User_Id)
		EXEC GetAssignmentParticipantIdsForStatus @assignmentId,@adminUserId,3,0,100000

SET @Query = 
N'	
	Select 
	participantUser.First_Name + '' '' + participantUser.Last_Name as [User Name],
	participantUser.User_Name as [User Id],
	participantUser.Email as [User Email],
	''Submitted'' as [Status],
	gradeUser.First_Name +'' '' + gradeUser.Last_Name as [Graded By],
	'+ (cast(@totalGrading as varchar(10))) +' as [Activity Total Score],
	cast(taus.user_Score as varchar(10)) as [Activity User Score],
	tqd.Question_Definition as Question,
	tgs.User_Response as Answer,
	cast(tqd.score as varchar(10)) as [Question Total Score],
	cast(tgs.User_Score as varchar(10)) as [Question User Score],
	targ.Rubric_Definition as [Rubric element],
	cast(targ.Rubric_Target_Score as varchar(10)) as [Rubric Target Score],
	cast(targ.Rubric_Weightage as varchar(10)) as [Rubric Weightage],
	cast(targ.Rubric_User_Score as varchar(10)) as [Rubric User Score],
	'+ @ColumnName + '
	from #tblAssignmentGradingStatus as tgs
	LEFT JOIN #tblAssignmentRubricGrades as targ on tgs.Participant_User_Id = targ.Participant_User_Id and tgs.Question_Id = targ.Question_Id and tgs.GradedByUserId = targ.Graded_By_Id
	INNER JOIN Users as gradeUser on gradeUser.User_Id = tgs.GradedByUserId
	INNER JOIN #tblQuestionDetails as tqd on tqd.Question_Id = tgs.Question_Id
	INNER JOIN #tblUserDetails as participantUser ON participantUser.User_Id = tgs.Participant_User_Id
	INNER JOIN #tblActivityUserScore as taus on taus.user_id = tgs.Participant_User_Id
	UNION
	Select 
	participantUser.First_Name + '' '' + participantUser.Last_Name as [User Name],
	participantUser.User_Name as [User Id],
	participantUser.Email as [User Email],
	''Not Started'' as [Status],
	''NA'' as [Graded By],
	'+ (cast(@totalGrading as varchar(10))) +' as [Activity Total Score],
	''NA'' as [Activity User Score],
	''NA'' as Question,
	''NA'' as Answer,
	''NA'' as [Question Total Score],
	''NA'' as [Question User Score],
	''NA'' as [Rubric element],
	''NA'' as [Rubric Target Score],
	''NA'' as [Rubric Weightage],
	''NA'' as [Rubric User Score],
	'+ @ColumnName + '
	from #tblAssignmentParticipantSNotStarted as tapns
	INNER JOIN #tblUserDetails as participantUser ON participantUser.User_Id = tapns.User_Id
	UNION
	Select 
	participantUser.First_Name + '' '' + participantUser.Last_Name as [User Name],
	participantUser.User_Name as [User Id],
	participantUser.Email as [User Email],
	''In Progress'' as [Status],
	''NA'' as [Graded By],
	'+ (cast(@totalGrading as varchar(10))) +' as [Activity Total Score],
	''NA'' as [Activity User Score],
	''NA'' as Question,
	''NA'' as Answer,
	''NA'' as [Question Total Score],
	''NA'' as [Question User Score],
	''NA'' as [Rubric element],
	''NA'' as [Rubric Target Score],
	''NA'' as [Rubric Weightage],
	''NA'' as [Rubric User Score],
	'+ @ColumnName + '
	from #tblAssignmentParticipantSInProgress as tapip
	INNER JOIN #tblUserDetails as participantUser ON participantUser.User_Id = tapip.User_Id
	UNION
	Select 
	participantUser.First_Name + '' '' + participantUser.Last_Name as [User Name],
	participantUser.User_Name as [User Id],
	participantUser.Email as [User Email],
	''Submitted & Not Gradaed'' as [Status],
	''NA'' as [Graded By],
	'+ (cast(@totalGrading as varchar(10))) +' as [Activity Total Score],
	''NA'' as [Activity User Score],
	tqd.Question_Definition as Question,
	tgs.User_Response as Answer,
	''NA'' as [Question Total Score],
	''NA'' as [Question User Score],
	''NA'' as [Rubric element],
	''NA'' as [Rubric Target Score],
	''NA'' as [Rubric Weightage],
	''NA'' as [Rubric User Score],
	'+ @ColumnName + '
	from #tblAssignmentParticipantsSubmittedNotGraded as tapsng
	INNER JOIN #tblUserDetails as participantUser ON participantUser.User_Id = tapsng.User_Id
	INNER JOIN #tblAssignmentGradingStatus as tgs ON tapsng.User_Id = tgs.Participant_User_Id
	INNER JOIN #tblQuestionDetails as tqd on tqd.Question_Id = tgs.Question_Id
	'
	EXEC(@Query)
	END

END


GO


---- End of Script 19


/****** Object:  StoredProcedure [dbo].[GetModuleAssesmentDetailsForUser]    Script Date: 1/30/2020 2:42:45 PM ******/
DROP PROCEDURE [dbo].[GetModuleAssesmentDetailsForUser]
GO
/****** Object:  StoredProcedure [dbo].[GetModuleAssesmentDetailsForUser]    Script Date: 1/30/2020 2:42:45 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER OFF
GO


CREATE   PROCEDURE [dbo].[GetModuleAssesmentDetailsForUser]
	@userId INT
AS
BEGIN

select 
Module_Id as ModuleId,
(
	SELECT 
	Activities.Activity_Id as ActivityId,
	Activity_Name as ActivityName,
	UserScorePercentage,
	CASE WHEN Activity_Type_Id = 2 AND Result = 'Fail'
	THEN 'Pending evaluation'
	ELSE Result 
	END AS Result
	FROM Module_Audiences
	INNER JOIN Module_Activities_Mapping ON Module_Audiences.Module_ID = Module_Activities_Mapping.Module_ID
	INNER JOIN Activities ON Module_Activities_Mapping.Activity_Id = Activities.Activity_Id
	LEFT JOIN ActivityScores_View  ON Module_Activities_Mapping.Activity_ID = ActivityScores_View.activityId AND Module_Audiences.User_ID = ActivityScores_View.UserId
	WHERE Module_Audiences.Module_Id = Modules.Module_Id
	and Module_Audiences.User_Id = @userId
	and ((Activity_Type_Id = 2 AND dbo.IsGradingAllowedOnAssignmentActivity(Module_Activities_Mapping.Activity_Id) = 1) or Activity_Type_Id IN (3) or (Activity_Type_Id = 6 and Activity_Meta_Information like '%thetrainingarcade.com%'))
	FOR JSON PATH, INCLUDE_NULL_VALUES 
) as AssesmentDetailsJson
from 
Modules where Module_Id in
(
	select DISTINCT Module_Id from Module_Audiences where User_Id = @userId
)

END


GO
---- End of Script 20


/****** Object:  View [dbo].[Skill_Master_Modules_Accessibility_View]    Script Date: 1/30/2020 2:44:02 PM ******/
DROP VIEW [dbo].[Skill_Master_Modules_Accessibility_View]
GO
/****** Object:  View [dbo].[Skill_Master_Modules_Accessibility_View]    Script Date: 1/30/2020 2:44:02 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO


CREATE   VIEW [dbo].[Skill_Master_Modules_Accessibility_View] AS
--SELF PACED
select	U.User_Id, 
		S.Skill_Id, 
		M.Module_Id
from	Modules M
inner join Skills S
on M.Skill_Id = S.Skill_Id
cross join Users U
Where not exists (select 1 from Module_Audiences MA 
JOIN Modules on MA.Module_ID = Modules.Module_ID
Where M.Module_ID = MA.Module_ID 
and MA.User_Id = U.User_Id
AND Modules.Module_Author <> U.User_Id)

-- view/add/publish self paced
and M.Module_Type = 1
and (
	(
		exists (select 1 from user_roles UR
			inner join Skill_users_mapping SU on UR.user_role_name = SU.skill_user_role_name
			where SU.User_Id = U.User_id and SU.Skill_ID = S.Skill_ID 
				and (UR.User_Role_Permission_Id = 27 OR UR.User_Role_Permission_Id = 31) 
		)
	) or (
		not exists (select 1 from user_roles UR
			inner join Skill_users_mapping SU on UR.user_role_name = SU.skill_user_role_name
			where SU.User_Id = U.User_id and SU.Skill_ID = S.Skill_ID 
				and (UR.User_Role_Permission_Id = 27 OR UR.User_Role_Permission_Id = 31) 
		)
		and exists (select 1 from user_roles UR
			inner join Skill_users_mapping SU on UR.user_role_name = SU.skill_user_role_name
			where SU.User_Id = U.User_id and SU.Skill_ID = S.Skill_ID and UR.User_Role_Permission_Id = 2
		)
		and ( M.Module_Author = U.User_Id or not exists 
			(select 1 from Module_Trainers_View Where Trainer_Type = 'privateauthor' and M.Module_ID = Module_Id))
	)
)

union

-- MOOC
select	U.User_Id, 
		S.Skill_Id, 
		M.Module_Id
from	Modules M
inner join Skills S
on M.Skill_Id = S.Skill_Id
cross join Users U
Where not exists (select 1 from Module_Audiences MA Where M.Module_ID = MA.Module_ID and MA.User_Id = U.User_Id)

-- view/add mooc
and M.Module_Type = 3
and (
	(
		exists (select 1 from user_roles UR
			inner join Skill_users_mapping SU on UR.user_role_name = SU.skill_user_role_name
			where SU.User_Id = U.User_id and SU.Skill_ID = S.Skill_ID and UR.User_Role_Permission_Id = 28
		)
	) or (
		not exists (select 1 from user_roles UR
			inner join Skill_users_mapping SU on UR.user_role_name = SU.skill_user_role_name
			where SU.User_Id = U.User_id and SU.Skill_ID = S.Skill_ID and UR.User_Role_Permission_Id = 28
		)
		and exists (select 1 from user_roles UR
			inner join Skill_users_mapping SU on UR.user_role_name = SU.skill_user_role_name
			where SU.User_Id = U.User_id and SU.Skill_ID = S.Skill_ID and UR.User_Role_Permission_Id = 16
		)
		and ( M.Module_Author = U.User_Id or not exists 
			(select 1 from Module_Trainers_View Where Trainer_Type = 'privateauthor' and M.Module_ID = Module_Id))
	)
)

union

-- LIVE
select	U.User_Id, 
		S.Skill_Id, 
		M.Module_Id
from	Modules M
inner join Skills S
on M.Skill_Id = S.Skill_Id
cross join Users U
Where not exists (select 1 from Module_Audiences MA Where M.Module_ID = MA.Module_ID and MA.User_Id = U.User_Id)
-- view/add live
and M.Module_Type = 2
and (
	(
		exists (select 1 from user_roles UR
			inner join Skill_users_mapping SU on UR.user_role_name = SU.skill_user_role_name
			where SU.User_Id = U.User_id and SU.Skill_ID = S.Skill_ID and UR.User_Role_Permission_Id = 29
		)
	) or (
		not exists (select 1 from user_roles UR
			inner join Skill_users_mapping SU on UR.user_role_name = SU.skill_user_role_name
			where SU.User_Id = U.User_id and SU.Skill_ID = S.Skill_ID and UR.User_Role_Permission_Id = 29
		)
		and 
		( 
			(
				exists (select 1 from user_roles UR
					inner join Skill_users_mapping SU on UR.user_role_name = SU.skill_user_role_name
					where SU.User_Id = U.User_id and SU.Skill_ID = S.Skill_ID and UR.User_Role_Permission_Id = 13
				)
				and ( M.Module_Author = U.User_Id or not exists 
					(select 1 from Module_Trainers_View Where Trainer_Type = 'privateauthor' and M.Module_ID = Module_Id))
			)
			or 
			(
				exists (select 1 from user_roles UR
					inner join Skill_users_mapping SU on UR.user_role_name = SU.skill_user_role_name
					where SU.User_Id = U.User_id and SU.Skill_ID = S.Skill_ID and UR.User_Role_Permission_Id = 14
				)
				and (
					exists (select 1 from Module_Trainers_View 
						Where Trainer_Type = 'presenter' and Trainer_Id = U.User_Id and M.Module_ID = Module_Id)
				)
			)
			or 
			(
				exists (select 1 from user_roles UR
					inner join Skill_users_mapping SU on UR.user_role_name = SU.skill_user_role_name
					where SU.User_Id = U.User_id and SU.Skill_ID = S.Skill_ID and UR.User_Role_Permission_Id = 15
				)
				and (
					exists (select 1 from Module_Trainers_View 
						Where Trainer_Type = 'moderator' and Trainer_Id = U.User_Id and M.Module_ID = Module_Id)
				)
			)
		)
	)
)

union

-- CLASSROOM
select	U.User_Id, 
		S.Skill_Id, 
		M.Module_Id
from	Modules M
inner join Skills S
on M.Skill_Id = S.Skill_Id
cross join Users U
Where not exists (select 1 from Module_Audiences MA Where M.Module_ID = MA.Module_ID and MA.User_Id = U.User_Id)

-- view/add classroom
and M.Module_Type = 4
and (
	(
		exists (select 1 from user_roles UR
			inner join Skill_users_mapping SU on UR.user_role_name = SU.skill_user_role_name
			where SU.User_Id = U.User_id and SU.Skill_ID = S.Skill_ID and (UR.User_Role_Permission_Id = 30 OR UR.User_Role_Permission_Id = 32)
		)
	) or (
		not exists (select 1 from user_roles UR
			inner join Skill_users_mapping SU on UR.user_role_name = SU.skill_user_role_name
			where SU.User_Id = U.User_id and SU.Skill_ID = S.Skill_ID and UR.User_Role_Permission_Id = 30
		)
		and 
		( 
			(
				exists (select 1 from user_roles UR
					inner join Skill_users_mapping SU on UR.user_role_name = SU.skill_user_role_name
					where SU.User_Id = U.User_id and SU.Skill_ID = S.Skill_ID and UR.User_Role_Permission_Id = 25
				)
				and ( M.Module_Author = U.User_Id or not exists 
					(select 1 from Module_Trainers_View Where Trainer_Type = 'privateauthor' and M.Module_ID = Module_Id))
			)
			or 
			(
				exists (select 1 from user_roles UR
					inner join Skill_users_mapping SU on UR.user_role_name = SU.skill_user_role_name
					where SU.User_Id = U.User_id and SU.Skill_ID = S.Skill_ID and UR.User_Role_Permission_Id = 26
				)
				and (
					exists (select 1 from Module_Batch_Instructors 
						Where Instructor_User_Id = U.User_Id and Module_Id = M.Module_ID)
				)
			)
		)
	)
)
GO
---- End of Script 21


CREATE OR ALTER   PROCEDURE [dbo].[FilterModuleIds]
	@programId INT,
	@skillId INT,
	@moduleId INT,
	@moduleType INT,
	@partnerId INT,
	@moduleIds VARCHAR(MAX),
	@journeyId INT,
	@journeyIds VARCHAR(MAX) = null
AS

BEGIN

--DROP TABLE IF EXISTS #tblFilteredModuleIds

CREATE TABLE #tblFilteredModuleIds
(
Module_Id INT
)

DECLARE @Query AS NVARCHAR(MAX)

SET @Query = N'
insert into #tblFilteredModuleIds
select DISTINCT Modules.Module_Id from 
Modules 
' + IIF(ISNULL(@programId,0) > 0, 'inner join Skills on Modules.Skill_Id = Skills.Skill_Id inner join Programs on Skills.Program_Id = Programs.Program_Id','') + '
where 
(Module_State in (2,4)  or (Module_Type = 4 and Module_State in (2,3)) or (Module_Type =  2 and Module_State = 1))'
+ IIF(@moduleId is not null, ' and Modules.Module_Id = ' + cast(@moduleId as varchar(10)) ,'') 
+ IIF(@skillId is not null, ' and Modules.Skill_Id = ' + cast(@skillId as varchar(10)) ,'') 
+ IIF(@programId is not null, ' and Programs.Program_Id = ' + cast(@programId as varchar(10)) ,'') 
+ IIF(@moduleType is not null, ' and Module_Type = ' + cast(@moduleType as varchar(10)) ,'') 
+ IIF(@moduleIds is not null, ' and Modules.Module_Id in (SELECT value FROM STRING_SPLIT(''' +  @moduleIds + ''','',''))' ,'')
+ case when @partnerId is not null
then
'
and
(
	(
		Module_Type = 1
		and
		IIF(Module_Metadata = '''',0,cast(JSON_VALUE(Module_Metadata,''$.moduleCourseType'') as int)) = ' + cast(@partnerId as varchar(10)) + '
	)
	or
	(
		Module_Type = 3
		and
		exists
		(
			select MOOC_Course_Catalog.Partner_Id from MOOC_Course_Catalog 
			inner join MOOC_PARTNERS on MOOC_Course_Catalog.Partner_Id = MOOC_PARTNERS.Partner_Id
			where Module_LessonId = MOOC_Course_ID and MOOC_Course_Catalog.Partner_Id = ' + cast(@partnerId as varchar(10)) + '
		)
	)
)
'
else
''
end

EXEC(@Query)

IF @journeyId IS NOT NULL
BEGIN
	DELETE #tblFilteredModuleIds FROM #tblFilteredModuleIds 
	left join Journey_Mandatory_Learning on #tblFilteredModuleIds.Module_Id = Journey_Mandatory_Learning.Learning_Item_Id and journey_id = @journeyId and Order_No IS NOT NULL
	WHERE  Journey_Mandatory_Learning.Learning_Item_Id is null OR Journey_Mandatory_Learning.Learning_Item_Type != 1
END

IF @journeyIds IS NOT NULL
BEGIN
	DELETE #tblFilteredModuleIds FROM #tblFilteredModuleIds 
	left join Journey_Mandatory_Learning on #tblFilteredModuleIds.Module_Id = Journey_Mandatory_Learning.Learning_Item_Id and journey_id in (SELECT value FROM STRING_SPLIT( @journeyIds,',')) and Order_No IS NOT NULL
	WHERE  Journey_Mandatory_Learning.Learning_Item_Id is null OR Journey_Mandatory_Learning.Learning_Item_Type != 1 
END

select * from #tblFilteredModuleIds

END

GO
---- End of Script 22

IF OBJECT_ID('User_FacialImage', 'U') IS NULL
    BEGIN
        CREATE TABLE [dbo].[User_FacialImage]
        (
            [Global_Row_Id]       TIMESTAMP,
            [User_FacialImage_Id] INT IDENTITY (1,1) PRIMARY KEY,
            [User_Id]             INT NOT NULL FOREIGN KEY REFERENCES Users (User_Id),
            [Image_Url]           NVARCHAR(MAX),
            [Verification_Status] INT NOT NULL,
            [Reason]              NVARCHAR(MAX),
            [Approved_On]         DATETIME,
            [Approved_By]         INT,
            [Updated_On]          DATETIME
        )
    END
GO
---- End of Script 23

IF NOT EXISTS(SELECT *
              FROM Constants_Notification_Types
              WHERE Notification_Type_Id = 59)
    BEGIN
        SET IDENTITY_INSERT Constants_Notification_Types ON
        INSERT INTO Constants_Notification_Types
            (Notification_Type_Id, Notification_Type_Name, Notification_Text)
        VALUES (59, 'PROCTORED_IDENTITY_VERIFICATION_STATUS_PENDING_CAPTURE',
                'Proctored assessments require a facial identity reference photograph. Click here now to take your photograph and submit for approval.');
        SET IDENTITY_INSERT Constants_Notification_Types OFF
    END
GO
IF NOT EXISTS(SELECT *
              FROM Constants_Notification_Types
              WHERE Notification_Type_Id = 60)
    BEGIN
        SET IDENTITY_INSERT Constants_Notification_Types ON
        INSERT INTO Constants_Notification_Types
            (Notification_Type_Id, Notification_Type_Name, Notification_Text)
        VALUES (60, 'PROCTORED_IDENTITY_VERIFICATION_STATUS_REJECTED',
                'Your administrator requires you to re-take a facial image identification process on your profile page. Reason for rejection: {0}');
        SET IDENTITY_INSERT Constants_Notification_Types OFF
    END
GO
IF NOT EXISTS(SELECT *
              FROM Constants_Notification_Types
              WHERE Notification_Type_Id = 61)
    BEGIN
        SET IDENTITY_INSERT Constants_Notification_Types ON
        INSERT INTO Constants_Notification_Types
            (Notification_Type_Id, Notification_Type_Name, Notification_Text)
        VALUES (61, 'PROCTORED_IDENTITY_VERIFICATION_STATUS_UPDATE_REQUESTED',
                'Your administrator requires you to re-take the facial image identification process on your profile page to update the records.');
        SET IDENTITY_INSERT Constants_Notification_Types OFF
    END
GO
IF NOT EXISTS(SELECT *
              FROM Constants_Notification_Types
              WHERE Notification_Type_Id = 62)
    BEGIN
        SET IDENTITY_INSERT Constants_Notification_Types ON
        INSERT INTO Constants_Notification_Types
        (Notification_Type_Id, Notification_Type_Name, Notification_Text)
        VALUES (62, 'PROCTORED_IDENTITY_VERIFICATION_STATUS_APPROVED',
                'Your administrator has approved your facial identification image. You are all set to take up proctored assessments now!');
        SET IDENTITY_INSERT Constants_Notification_Types OFF
    END
GO

---- End of Script 24

/****** Object:  StoredProcedure [dbo].[DeleteUsers]    Script Date: 07/04/21 9:14:36 PM ******/
DROP PROCEDURE [dbo].[DeleteUsers]
GO
/****** Object:  StoredProcedure [dbo].[DeleteUsers]    Script Date: 07/04/21 9:14:36 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE    PROCEDURE [dbo].[DeleteUsers]    
 @userIds NVARCHAR(max),    
 @isK12 INT    
AS  
      
BEGIN      
      
BEGIN TRY      
 BEGIN TRANSACTION      
  DECLARE @adminUserId INT      
  DECLARE @tblUserIds TABLE (UserId INT)      
  INSERT INTO @tblUserIds SELECT Item FROM UTIL_SplitString(@userIds, ',')      
  SET @adminUserId = (SELECT TOP 1 User_Id FROM Users WHERE User_Id NOT IN (SELECT UserId FROM @tblUserIds) AND (User_Contexts LIKE '%3%' OR User_Contexts LIKE '%7%'))      
      
  DECLARE @whereConditionForUser_Id NVARCHAR(MAX)      
  SET @whereConditionForUser_Id = 'WHERE User_Id IN (' + @userIds + ')'      
      
  DECLARE @whereConditionForParticipant_Id NVARCHAR(MAX)      
  SET @whereConditionForParticipant_Id = 'WHERE Participant_Id IN (' + @userIds + ')'      
      
  DECLARE @whereConditionForStudent_Parent_Mapping NVARCHAR(MAX)      
  SET @whereConditionForStudent_Parent_Mapping = 'WHERE Student_User_Id IN (' + @userIds + ') OR Parent_User_Id IN (' + @userIds + ')'      
      
  DECLARE @whereConditionForStudent_User_Id NVARCHAR(MAX)      
  SET @whereConditionForStudent_User_Id = 'WHERE Student_User_Id IN (' + @userIds + ')'      
      
  DECLARE @whereConditionForJourney_Id NVARCHAR(MAX)      
  SET @whereConditionForJourney_Id = 'WHERE Journey_Id IN (SELECT Journey_Id FROM  Learner_Journeys WHERE Created_By IN (' + @userIds + '))'      
      
  DECLARE @whereConditionForCreated_By NVARCHAR(MAX)      
  SET @whereConditionForCreated_By = 'WHERE Created_By IN (' + @userIds + ')'      
      
  DECLARE @whereConditionForMember_Id NVARCHAR(MAX)      
  SET @whereConditionForMember_Id = 'WHERE Member_Id IN (' + @userIds + ')'      
      
  DECLARE @whereConditionForAdmin_User_Id NVARCHAR(MAX)      
  SET @whereConditionForAdmin_User_Id = 'WHERE Admin_User_Id IN (' + @userIds + ')'      
      
  DECLARE @whereConditionForUser_IdOrManager_Id NVARCHAR(MAX)      
  SET @whereConditionForUser_IdOrManager_Id = 'WHERE User_Id IN (' + @userIds + ') OR Manager_Id IN (' + @userIds + ')'      
      
  DECLARE @whereConditionForParticipant_User_Id NVARCHAR(MAX)      
  SET @whereConditionForParticipant_User_Id = 'WHERE Participant_User_Id IN (' + @userIds + ')'      
      
  DECLARE @whereConditionForDownloaded_By NVARCHAR(MAX)      
  SET @whereConditionForDownloaded_By = 'WHERE Downloaded_By IN (' + @userIds + ')'      
      
  DECLARE @whereConditionForView_Id NVARCHAR(MAX)      
  SET @whereConditionForView_Id = 'WHERE View_Id IN (SELECT View_Id FROM BuzzPost_Views WHERE User_Id IN (' + @userIds + '))'      
      
  DECLARE @whereConditionForAttachment_Id NVARCHAR(MAX)      
  SET @whereConditionForAttachment_Id = 'WHERE Attachment_Id IN (SELECT Attachment_Id FROM File_Attachments WHERE Uploaded_By IN (' + @userIds + '))'      
      
  DECLARE @whereConditionForUploaded_By NVARCHAR(MAX)      
  SET @whereConditionForUploaded_By = 'WHERE Uploaded_By IN (' + @userIds + ')'      
      
  DECLARE @whereConditionForModuleBatchInstructor NVARCHAR(MAX)    
  SET @whereConditionForModuleBatchInstructor = 'WHERE Instructor_User_Id IN (' + @userIds + ')'    
  
  DECLARE @whereConditionForEvaluatorUserId NVARCHAR(MAX)    
  SET @whereConditionForEvaluatorUserId = 'WHERE Evaluator_User_Id IN (' + @userIds + ')'

  DECLARE @whereConditionForEvaluateeUserId NVARCHAR(MAX)    
  SET @whereConditionForEvaluateeUserId = 'WHERE Evaluatee_User_Id IN (' + @userIds + ')'  
      
  UPDATE Programs SET Program_Created_By = @adminUserId WHERE Program_Created_By IN (SELECT UserId FROM @tblUserIds)      
  UPDATE Modules SET Module_Author = @adminUserId WHERE Module_Author IN (SELECT UserId FROM @tblUserIds)    
  UPDATE Module_Batches SET Created_By = @adminUserId WHERE Created_By IN (SELECT UserId FROM @tblUserIds)  
  UPDATE Skills SET Skill_Created_By = @adminUserId WHERE Skill_Created_By IN (SELECT UserId FROM @tblUserIds)      
  Update Question_User_Responses SET User_Response_MetaData = JSON_MODIFY(User_Response_MetaData,'$.gradedByUserId',@adminUserId)  Where 
	User_Response_MetaData IS NOT NULL 
	AND User_Response_MetaData <> '' 
	AND ISJSON(User_Response_MetaData) = 1
	AND JSON_VALUE(User_Response_MetaData,'$.gradedByUserId') IN (SELECT UserId FROM @tblUserIds)  
      
    IF @isK12 = 1      
    BEGIN      
      -- check if user has created courses and transfer ownership      
      UPDATE Courses SET Course_Created_By = @adminUserId WHERE Course_Created_By IN (SELECT UserId FROM @tblUserIds)      
      
      -- check if user has created batches and transfer ownership      
      UPDATE Batches SET Batch_Created_By = @adminUserId WHERE Batch_Created_By IN (SELECT UserId FROM @tblUserIds)      
      
      UPDATE Lesson_Topics SET Topic_Created_By = @adminUserId WHERE Topic_Created_By IN (SELECT UserId FROM @tblUserIds)      
      
      UPDATE Lessons SET Lesson_Created_By = @adminUserId WHERE Lesson_Created_By IN (SELECT UserId FROM @tblUserIds)      
      
      EXEC InsertToDeletedTable 'Batches_User_Mapping',@whereConditionForUser_Id;      
      DELETE FROM Batches_User_Mapping WHERE User_Id IN (SELECT UserId FROM @tblUserIds);      
      
      EXEC InsertToDeletedTable 'Course_User_Mapping',@whereConditionForUser_Id;      
      DELETE FROM Course_User_Mapping WHERE User_Id IN (SELECT UserId FROM @tblUserIds);      
      
      EXEC InsertToDeletedTable 'Learner_Class_Participation',@whereConditionForParticipant_Id;      
      DELETE FROM Learner_Class_Participation WHERE Participant_Id IN (SELECT UserId FROM @tblUserIds);      
      
      EXEC InsertToDeletedTable 'Student_Parent_Mapping',@whereConditionForStudent_Parent_Mapping;      
      DELETE FROM Student_Parent_Mapping WHERE Student_User_Id IN (SELECT UserId FROM @tblUserIds) OR Parent_User_Id IN (SELECT UserId FROM @tblUserIds);      
      
      EXEC InsertToDeletedTable 'GradeBook_Custom_Component_Student_Scores',@whereConditionForStudent_User_Id;      
      DELETE FROM GradeBook_Custom_Component_Student_Scores  WHERE Student_User_Id IN (SELECT UserId FROM @tblUserIds);      
    END      
    ELSE      
    BEGIN      
      UPDATE Teams SET Created_By = @adminUserId WHERE Created_By IN (SELECT UserId FROM @tblUserIds)   
	      
      Update Document_Activity_Details SET Created_By = @adminUserId WHERE Created_By IN (SELECT UserId FROM @tblUserIds);  
      
      EXEC InsertToDeletedTable 'Learner_Module_Summary',@whereConditionForUser_Id;      
      DELETE FROM Learner_Module_Summary WHERE User_Id IN (SELECT UserId FROM @tblUserIds);       
      
      EXEC InsertToDeletedTable 'Learner_Skill_Analytics',@whereConditionForUser_Id;      
      DELETE FROM Learner_Skill_Analytics WHERE User_Id IN (SELECT UserId FROM @tblUserIds);    

     
   EXEC InsertToDeletedTable 'Module_Nomination_Invitees',@whereConditionForUser_Id;      
      DELETE FROM Module_Nomination_Invitees WHERE User_Id IN (SELECT UserId FROM @tblUserIds);   
      
      EXEC InsertToDeletedTable 'Module_Audiences',@whereConditionForUser_Id;      
      DELETE FROM Module_Audiences WHERE User_Id IN (SELECT UserId FROM @tblUserIds);      
    
      EXEC InsertToDeletedTable 'User_Certificates',@whereConditionForUser_Id;      
      DELETE FROM User_Certificates WHERE User_Id IN (SELECT UserId FROM @tblUserIds);    
      
      EXEC InsertToDeletedTable 'Module_Batch_Instructors', @whereConditionForModuleBatchInstructor;    
      DELETE FROM Module_Batch_Instructors WHERE Instructor_User_Id IN (SELECT UserId FROM @tblUserIds);    
    
      EXEC InsertToDeletedTable 'Participant_Activity_Engagement_Analytics',@whereConditionForParticipant_Id;      
      DELETE FROM Participant_Activity_Engagement_Analytics WHERE Participant_Id IN (SELECT UserId FROM @tblUserIds);      
      
      EXEC InsertToDeletedTable 'Skill_Users_Mapping',@whereConditionForUser_Id;      
      DELETE FROM Skill_Users_Mapping WHERE User_Id IN (SELECT UserId FROM @tblUserIds);      
      
      EXEC InsertToDeletedTable 'Journey_User_Module_Sequencing',@whereConditionForJourney_Id;      
      DELETE FROM Journey_User_Module_Sequencing WHERE Journey_Id IN (SELECT Journey_Id FROM  Learner_Journeys WHERE Created_By IN (SELECT UserId FROM @tblUserIds));      
      
      EXEC InsertToDeletedTable 'Journey_Modules',@whereConditionForJourney_Id;      
      DELETE FROM Journey_Modules WHERE Journey_Id IN (SELECT Journey_Id FROM  Learner_Journeys WHERE Created_By IN (SELECT UserId FROM @tblUserIds));      
      
      EXEC InsertToDeletedTable 'Journey_Users',@whereConditionForJourney_Id;      
      DELETE FROM Journey_Users WHERE Journey_Id IN (SELECT Journey_Id FROM  Learner_Journeys WHERE Created_By IN (SELECT UserId FROM @tblUserIds));      
      
      EXEC InsertToDeletedTable 'Learner_Journeys',@whereConditionForCreated_By;      
      DELETE FROM Learner_Journeys WHERE Created_By IN (SELECT UserId FROM @tblUserIds);      
      
      EXEC InsertToDeletedTable 'Team_Members',@whereConditionForMember_Id;      
      DELETE FROM Team_Members WHERE Member_Id IN (SELECT UserId FROM @tblUserIds);      
      
      EXEC InsertToDeletedTable 'User_Managers',@whereConditionForUser_IdOrManager_Id;      
      DELETE FROM User_Managers WHERE User_Id IN (SELECT UserId FROM @tblUserIds) OR Manager_Id IN (SELECT UserId FROM @tblUserIds);      
      
      EXEC InsertToDeletedTable 'Admin_User_Data_Access_Restrictions',@whereConditionForAdmin_User_Id;     
      DELETE FROM Admin_User_Data_Access_Restrictions WHERE Admin_User_Id IN (SELECT UserId FROM @tblUserIds);      
    END      
      
    UPDATE Quizzes SET Quiz_Author = @adminUserId WHERE Quiz_Author IN (SELECT UserId FROM @tblUserIds)      
    UPDATE Assignments SET Created_By = @adminUserId WHERE Created_By IN (SELECT UserId FROM @tblUserIds)      
      
    EXEC InsertToDeletedTable 'Feedback_Responses',@whereConditionForUser_Id;      
    DELETE FROM Feedback_Responses WHERE User_Id IN (SELECT UserId FROM @tblUserIds);      
      
    EXEC InsertToDeletedTable 'Leaderboard_Log',@whereConditionForUser_Id;      
    DELETE FROM Leaderboard_Log WHERE User_Id IN (SELECT UserId FROM @tblUserIds);      
      
    EXEC InsertToDeletedTable 'Leaderboard',@whereConditionForUser_Id;      
    DELETE FROM Leaderboard WHERE User_Id IN (SELECT UserId FROM @tblUserIds);          
      
    EXEC InsertToDeletedTable 'Learner_Activity_Analytics',@whereConditionForUser_Id;      
    DELETE FROM Learner_Activity_Analytics WHERE User_Id IN (SELECT UserId FROM @tblUserIds);      
      
    EXEC InsertToDeletedTable 'Learner_Activity_Completion',@whereConditionForUser_Id;      
    DELETE FROM Learner_Activity_Completion WHERE User_Id IN (SELECT UserId FROM @tblUserIds);      
      
    EXEC InsertToDeletedTable 'Activity_View_Log',@whereConditionForUser_Id;      
    DELETE FROM Activity_View_Log WHERE User_Id IN (SELECT UserId FROM @tblUserIds);      
      
    EXEC InsertToDeletedTable 'Quiz_Participant_Answers',@whereConditionForParticipant_User_Id;      
    DELETE FROM Quiz_Participant_Answers WHERE Participant_User_Id IN (SELECT UserId FROM @tblUserIds);      
      
    EXEC InsertToDeletedTable 'Quiz_Participants',@whereConditionForParticipant_User_Id;      
    DELETE FROM Quiz_Participants WHERE Participant_User_Id IN (SELECT UserId FROM @tblUserIds);      
      
    EXEC InsertToDeletedTable 'User_Device_Notification_Register',@whereConditionForUser_Id;      
    DELETE FROM User_Device_Notification_Register WHERE User_Id IN (SELECT UserId FROM @tblUserIds);      
      
    EXEC InsertToDeletedTable 'User_Content_Download_Log',@whereConditionForDownloaded_By;      
    DELETE FROM User_Content_Download_Log WHERE Downloaded_By IN (SELECT UserId FROM @tblUserIds);      
      
    EXEC InsertToDeletedTable 'User_Meta_Data',@whereConditionForUser_Id;      
    DELETE FROM User_Meta_Data WHERE User_Id IN (SELECT UserId FROM @tblUserIds);      
      
    EXEC InsertToDeletedTable 'User_Preference',@whereConditionForUser_Id;      
    DELETE FROM User_Preference WHERE User_Id IN (SELECT UserId FROM @tblUserIds);      
      
 EXEC InsertToDeletedTable 'User_Password_History',@whereConditionForUser_Id;      
    DELETE FROM User_Password_History WHERE User_Id IN (SELECT UserId FROM @tblUserIds);      
  
 EXEC InsertToDeletedTable 'User_Password_Log',@whereConditionForUser_Id;      
    DELETE FROM User_Password_Log WHERE User_Id IN (SELECT UserId FROM @tblUserIds);      
      
    EXEC InsertToDeletedTable 'User_Sessions',@whereConditionForUser_Id;      
    DELETE FROM User_Sessions WHERE User_Id IN (SELECT UserId FROM @tblUserIds);      	
      
    EXEC InsertToDeletedTable 'User_Product_Permissions',@whereConditionForUser_Id;      
    DELETE FROM User_Product_Permissions WHERE User_Id IN (SELECT UserId FROM @tblUserIds);      
      
    EXEC InsertToDeletedTable 'Notifications',@whereConditionForUser_Id;      
    DELETE FROM Notifications WHERE User_Id IN (SELECT UserId FROM @tblUserIds);      
      
    EXEC InsertToDeletedTable 'BuzzPost_Comments',@whereConditionForView_Id;      
    DELETE FROM BuzzPost_Comments WHERE View_Id IN (SELECT View_Id FROM BuzzPost_Views WHERE User_Id IN (SELECT UserId FROM @tblUserIds));      
      
    EXEC InsertToDeletedTable 'BuzzPost_Views',@whereConditionForUser_Id;      
    DELETE FROM BuzzPost_Views WHERE User_Id IN (SELECT UserId FROM @tblUserIds);      
      
    EXEC InsertToDeletedTable 'BuzzPost_Audience',@whereConditionForUser_Id;      
    DELETE FROM BuzzPost_Audience WHERE User_Id IN (SELECT UserId FROM @tblUserIds);      
      
    EXEC InsertToDeletedTable 'Assignment_Participants',@whereConditionForParticipant_User_Id;      
    DELETE FROM Assignment_Participants WHERE Participant_User_Id IN (SELECT UserId FROM @tblUserIds);      
      
    EXEC InsertToDeletedTable 'Question_User_Responses',@whereConditionForUser_Id;      
    DELETE FROM Question_User_Responses WHERE User_Id IN (SELECT UserId FROM @tblUserIds);      
      
    EXEC InsertToDeletedTable 'File_Attachment_Pages',@whereConditionForAttachment_Id;      
    DELETE FROM File_Attachment_Pages WHERE Attachment_Id IN (SELECT Attachment_Id FROM File_Attachments WHERE Uploaded_By IN (SELECT UserId FROM @tblUserIds));      
      
    EXEC InsertToDeletedTable 'File_Attachments',@whereConditionForUploaded_By;      
    DELETE FROM File_Attachments WHERE Uploaded_By IN (SELECT UserId FROM @tblUserIds);       
      
 EXEC InsertToDeletedTable 'Password_Reset_Link_Audit_Log',@whereConditionForUser_Id;   
 DELETE FROM Password_Reset_Link_Audit_Log WHERE User_Id IN (SELECT UserId FROM @tblUserIds);  
  
 EXEC InsertToDeletedTable 'Journey_Users',@whereConditionForUser_Id;      
    DELETE FROM Journey_Users WHERE User_Id IN (SELECT UserId FROM @tblUserIds);  
  
 EXEC InsertToDeletedTable 'Wallet_Transactions',@whereConditionForUser_Id;      
    DELETE FROM Wallet_Transactions WHERE User_Id IN (SELECT UserId FROM @tblUserIds);  
  
 EXEC InsertToDeletedTable 'Wallet_User_Allocations',@whereConditionForUser_Id;      
    DELETE FROM Wallet_User_Allocations WHERE User_Id IN (SELECT UserId FROM @tblUserIds);  
  
 EXEC InsertToDeletedTable 'User_Restricted_Devices',@whereConditionForUser_Id;      
    DELETE FROM User_Restricted_Devices WHERE User_Id IN (SELECT UserId FROM @tblUserIds);  
  
 EXEC InsertToDeletedTable 'Learning_Context_User_Mapping',@whereConditionForUser_Id;      
      DELETE FROM Learning_Context_User_Mapping WHERE User_Id IN (SELECT UserId FROM @tblUserIds);   
     
    DELETE FROM Metrics_Value WHERE User_Id IN (SELECT UserId FROM @tblUserIds);  
  
   -- Will be removed once we migrated to Metrics 2.0
	IF OBJECT_ID ('Metrics_Summary', 'U') IS NOT NULL
	BEGIN
		DELETE FROM Metrics_Summary WHERE User_Id IN (SELECT UserId FROM @tblUserIds);  
	END

	DELETE FROM UDF_Summary WHERE User_Id IN (SELECT UserId FROM @tblUserIds);    
     
  -- Coaching Tables --  
  CREATE TABLE #coachingSessions  
  (  
    coachingId INT  
  );  
  
  INSERT INTO #coachingSessions  
  Select Coaching_Id from Coaching_Sessions WHERE Coach_User_Id IN (Select userId from @tblUserIds) OR Coachee_User_Id IN (Select userId from @tblUserIds)  
  
  Delete Coaching_Skill_Mapping where Coaching_Id IN (Select coachingId from #coachingSessions)  
  
  Delete Coaching_Attachments where Coaching_Id IN (Select coachingId from #coachingSessions)  
  
  Delete Coaching_Module_Mapping where Coaching_Id IN (Select coachingId from #coachingSessions)  
  
  Delete Coaching_Sessions where  Coaching_Id IN (Select coachingId from #coachingSessions)  
  
  
  
  -- Coaching Tables --  
  
 --- Evaluations Delete Start  
  
 --- Deleting for Evalutaion Type 1 (Module evaluation), Type 2 (360 degree) ,Type 3 (Standalone) and Type 4 (Journey). We will delete the response since the user no longer available in the system.  
 --- We will delete the response and audience records.  
 EXEC InsertToDeletedTable 'Evaluation_Responses',@whereConditionForEvaluatorUserId; 
 DELETE Evaluation_Responses from  
 Evaluation_Responses inner join Evaluations on Evaluation_Responses.Evaluation_Id = Evaluations.Evaluation_Id  
 where Evaluation_Type in (1,2,3,4) and Evaluator_User_Id  IN (SELECT UserId FROM @tblUserIds);    
  
 EXEC InsertToDeletedTable 'Evaluation_Responses',@whereConditionForEvaluateeUserId;  
 DELETE Evaluation_Responses from  
 Evaluation_Responses inner join Evaluations on Evaluation_Responses.Evaluation_Id = Evaluations.Evaluation_Id  
 where Evaluation_Type = 2 and Evaluatee_User_Id  IN (SELECT UserId FROM @tblUserIds);
  
 EXEC InsertToDeletedTable 'Evaluation_Audiences',@whereConditionForEvaluatorUserId;
 DELETE Evaluation_Audiences from  
 Evaluation_Audiences inner join Evaluations on Evaluation_Audiences.Evaluation_Id = Evaluations.Evaluation_Id  
 where Evaluation_Type in (1,2,3,4) and Evaluator_User_Id  IN (SELECT UserId FROM @tblUserIds);    

 --Deleting Evaluation Type 2 (360 degree)
 DELETE Evaluation_Audiences_Import from  
 Evaluation_Audiences_Import inner join Evaluations on Evaluation_Audiences_Import.Evaluation_Id = Evaluations.Evaluation_Id  
 where Evaluation_Type = 2 and Evaluator_User_Id  IN (SELECT UserId FROM @tblUserIds) OR Evaluatee_User_Id  IN (SELECT UserId FROM @tblUserIds)  

 EXEC InsertToDeletedTable 'Evaluation_Audiences',@whereConditionForEvaluateeUserId;     
 DELETE Evaluation_Audiences from  
 Evaluation_Audiences inner join Evaluations on Evaluation_Audiences.Evaluation_Id = Evaluations.Evaluation_Id  
 where Evaluation_Type = 2 and Evaluatee_User_Id  IN (SELECT UserId FROM @tblUserIds);  

  
	--- Evaluations Delete End    
  
    DELETE FROM Leaderboard_Redemption_Log WHERE User_Id IN (SELECT UserId FROM @tblUserIds);   

    -- Proctored Tables
    DELETE FROM User_FacialImage WHERE User_Id IN (SELECT UserId FROM @tblUserIds);
  
    EXEC InsertToDeletedTable 'Users',@whereConditionForUser_Id;      
    DELETE FROM Users WHERE User_Id IN (SELECT UserId FROM @tblUserIds);

  
 COMMIT TRANSACTION      
END TRY      
BEGIN CATCH      
 IF(@@TRANCOUNT > 0)      
  ROLLBACK TRANSACTION;      
 THROW      
END CATCH      
      
END

  
GO
