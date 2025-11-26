/****** Object:  UserDefinedFunction [dbo].[GetTimeSpentOnModuleByLearner]    Script Date: 19/12/20 12:03:08 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE OR ALTER FUNCTION [dbo].[GetTimeSpentOnModuleByLearner]      
 ( @UserId INT, @ModuleId INT )      
RETURNS DECIMAL(18,2)      
AS      
BEGIN     

	DECLARE @timeZone VARCHAR(50) = (
		SELECT Setting_Value FROM Application_Settings WHERE Setting_Id = 13);

	DECLARE @fullDayHours DECIMAL = 8;
	SET @fullDayHours = (
		SELECT CAST(JSON_Value(Setting_Value,'$.classroomModuleConfig.fullDayHours') as DECIMAL) 
		FROM Application_Settings WHERE Setting_Id = 44 
		AND Setting_Value IS NOT NULL AND Setting_Value <> '' 
		AND ISJSON(Setting_Value) > 0);

	DECLARE @TimeSpent DECIMAL(18,2) = (
		SELECT 
			CASE
			WHEN M.Module_Type = 1 AND Cumulative_Time_Spent > 0 AND Module_Est_Time > 0 AND Cumulative_Time_Spent > (2 * Module_Est_Time) THEN (2 * Module_Est_Time)    
			WHEN M.Module_Type = 1 OR M.Module_Type = 2 THEN NULLIF(Cumulative_Time_Spent,0)
			WHEN M.Module_Type = 4 AND Audience_Metadata is not null and Audience_Metadata <> '' AND ISJSON(Audience_Metadata) > 0 and Is_Complete = 1 THEN NULLIF(dbo.GetCumulativeTimeSpentForClassroom(M.Module_Id,cast(ISNULL(JSON_VALUE(Audience_Metadata,'$.batchId'),0) as int), @UserId, @timeZone, cast(@fullDayHours as varchar(10)),null,null),0)
			WHEN M.Module_Type = 3 AND Cumulative_Time_Spent > 0 then Cumulative_Time_Spent 
			WHEN M.Module_Type = 3 AND Module_Est_Time > 0 AND Completion_Percentage > 0 then cast((Module_Est_Time * Completion_Percentage) / 100 as int)
			ELSE NULL 
			END
		FROM Modules M 
		INNER JOIN Module_Audiences MA ON MA.Module_ID = M.Module_ID AND MA.User_Id = @UserId
		WHERE M.Module_ID = @ModuleId
	)
	RETURN @TimeSpent;

END

GO


Update Application_Settings set Setting_Value = JSON_MODIFY(Setting_Value,'$.moocModuleConfig.trainerCanMarkCompletion',CAST(0 as BIT)) where Setting_Id = 44
GO


Update Application_Settings set Setting_Value = JSON_MODIFY(Setting_Value,'$.userCertificateConfiguration.allowAddCertificateForLearner',CAST(1 AS BIT)) Where Setting_Id = 42
GO


CREATE OR ALTER  PROCEDURE [dbo].[GetLearnerModuleAnalytics]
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
	@fetchJourneySpecificDetails BIT = 0
AS

BEGIN

--DROP TABLE IF EXISTS #tblUserManagerDetails
--DROP TABLE IF EXISTS #tblFilteredUserIds
--DROP TABLE IF EXISTS #tblFilteredModuleIds
--DROP TABLE IF EXISTS #tblActivityScoresView
--DROP TABLE IF EXISTS #tblModuleDetails
--DROP TABLE IF EXISTS #tblFilteredModuleAndUserIds
--DROP TABLE IF EXISTS #tblFilteredModuleAndUserIdsWithDuplicates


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

DECLARE @ManagerColumnName AS NVARCHAR(MAX)
DECLARE @ManagerTableColumns AS NVARCHAR(MAX)
DECLARE @SelectColumns NVARCHAR(MAX) 

DECLARE @enableSessionsForBatches BIT
DECLARE @externalTrainingEnabled BIT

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
declare @aliasSkillName varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'SkillName','[' + @skillTerminology + ' Name]')
declare @aliasAssesmentCount varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'AssesmentCount','[Assessment Count]')
declare @aliasPassCount varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'PassCount','[Pass Count]')
declare @aliasAverageScore varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'AverageScore','[Average Score]')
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
declare @aliasJourneyName varchar(50) = IIF(ISNULL(@isReport,0) = 0, 'JourneyName','[' + @journeyTerminology + ' Name]')
declare @aliasCostPerLearner varchar(50) = IIF(ISNULL(@isReport,0) = 0, 'CostPerLearner','[Batch Cost]')
SET @timezoneOffsetInMins = @timezoneOffsetInMins * -1

IF @fetchUdfDetails = 1
BEGIN
	SELECT @UdfSummaryColumnName = ISNULL(@UdfSummaryColumnName + ',','') 
		   + columnName
	FROM (SELECT Field_Id, case when Field_Type = 'String' then 'Field_Value_' + cast(Field_ID as varchar(10)) else 'List_Item_Value_' + cast(Field_ID as varchar(10)) end + ' as [' +  IIF(ISNULL(@isReport,0) = 0, REPLACE(Field_Name,' ','_'),Field_Name) + ']' as columnName FROM Organisation_Meta_Data_Definitions) AS columnNames
END

IF @fetchManagerDetails = 1
BEGIN
	SELECT @ManagerColumnName= ISNULL(@ManagerColumnName + ',','') 
		   + QUOTENAME(Manager_Type_Name)
	FROM (SELECT DISTINCT case when ISNULL(@isReport,0) = 0 then REPLACE(Manager_Type_Name,' ','_') else Manager_Type_Name end as Manager_Type_Name,Manager_Type_Id FROM Manager_Type_Definitions) AS columnNames;


	SELECT @ManagerTableColumns= ISNULL(@ManagerTableColumns + ',','') 
		   + columnName
	FROM (SELECT DISTINCT QUOTENAME(case when ISNULL(@isReport,0) = 0 then REPLACE(Manager_Type_Name,' ','_') else Manager_Type_Name end) + ' VARCHAR(1000)' as columnName,Manager_Type_Id FROM Manager_Type_Definitions) AS columnNames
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
Journey_Modules.Module_Id,
Journey_Name,
JOURNEY_USERS.User_Id
from Learner_Journeys
INNER JOIN Journey_Modules ON Journey_Modules.Journey_Id =  Learner_Journeys.Journey_Id
INNER JOIN JOURNEY_USERS ON  Learner_Journeys.Journey_Id = JOURNEY_USERS.Journey_Id
INNER JOIN #tblFilteredModuleIds ON #tblFilteredModuleIds.Module_Id = Journey_Modules.Module_Id
INNER JOIN #tblFilteredUserIds ON #tblFilteredUserIds.User_Id = JOURNEY_USERS.User_Id
where Learner_Journeys.Journey_Id in (SELECT value FROM STRING_SPLIT( @journeyIds,','))
--SELECT
--#tblFilteredModuleIds.Module_Id,
--Journey_Name = STUFF(SELECT ',',Journey_Name FROM Learner_Journeys WHERE Journey_Id IN (SELECT JOURNEY_ID from JOURNEY_MODULES WHERE JOURNEY_MODULES.Module_Id = #tblFilteredModuleIds.Module_Id), 1, 2, '')
--FROM #tblFilteredModuleIds
--GROUP BY #tblFilteredModuleIds.Module_Id
END


IF @ManagerColumnName IS NOT NULL
BEGIN

	SET @Query = 'ALTER TABLE #tblUserManagerDetails ADD ' + @ManagerTableColumns

	EXEC(@Query)

	SET @Query =
	N'
		insert into #tblUserManagerDetails
		select * from
		(
			select 
			Users.User_Id,
			case when ' + cast(ISNULL(@isReport,0) as varchar(1)) + ' = 0 then REPLACE(Manager_Type_Name,'' '',''_'') else Manager_Type_Name end as Manager_Type_Name,		
			(
				select (First_Name + '' '' + Last_Name) from Users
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
		) as PivotTable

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



SET @SelectColumns = N'
' + IIF(@fetchTotalCount = 1 and ISNULL(@isReport,0) = 0, 'TotalCount as ' + @aliasTotalCount + ',','') + '
' + IIF(ISNULL(@isReport,0) = 0,'Users.User_Id as UserId,','') + '
User_Name as ' + @aliasUserName + ',
(First_Name + '' '' + Last_Name) as ' + @aliasUserDisplayName + ',
Email,
case when User_Status = 1 then ''Active'' when User_Status = 2 then ''Inactive'' when User_Status = 3 then ''Locked'' else ''Active'' end as ' + @aliasUserStatus + ','
+ IIF(@fetchModuleSpecificDetails = 1 AND @fetchJourneySpecificDetails = 1,'Journey_Name as ' + @aliasJourneyName+',','') +
+IIF(ISNULL(@isReport,0) = 0, 'Modules.Module_Id as ModuleId,','') + '
Module_Name as ' + @aliasModuleName + ',
' + IIF(@fetchModuleSpecificDetails = 1, '#tblModuleDetails.Module_Type as ' + @aliasModuleType + ',' + IIF(ISNULL(@isReport,0) = 0, '#tblModuleDetails.Module_Type_Id as ' + @aliasModuleTypeId + ',' + 'Partner_Id as PartnerId,','')  + IIF(@journeyId IS NULL,'Primary_Tag as ' + @aliasPrimaryTag + ',Secondary_Tag as ' + @aliasSecondaryTag + ',',''),'') + '
' + IIF(@fetchModuleSpecificDetails = 1 AND @journeyId IS NULL, 
'case when Modules.Module_Type = 1 or Modules.Module_Type = 3 then NULLIF(Module_Est_Time,0) 
when Modules.Module_Type = 4 and Audience_Metadata is not null and Audience_Metadata <> '''' and ISJSON(Audience_Metadata) > 0 then NULLIF(dbo.GetEstimatedDurationForClassroom(Modules.Module_Id,cast(ISNULL(JSON_VALUE(Audience_Metadata,''$.batchId''),0) as int),''' + @timeZone + ''',' + cast(@fullDayHours as varchar(10)) + '),0)
when Modules.Module_Type = 2 and Module_Metadata is not null and Module_Metadata <> '''' and ISJSON(Module_Metadata) > 0 then NULLIF(cast(COALESCE(JSON_VALUE(Module_Metadata,''$.actualSessionDuration''),JSON_VALUE(Module_Metadata,''$.sessionDuration'')) as decimal(18,2)),0)
else null end as ' + @aliasEstimatedDuration + ',','') 
 + IIF(@fetchModuleSpecificDetails = 1 AND @journeyId IS NULL, 
 'case 
 when Modules.Module_Type = 1 AND Cumulative_Time_Spent > 0 AND Module_Est_Time > 0 AND Cumulative_Time_Spent > (2 * Module_Est_Time) THEN (2 * Module_Est_Time)    
 when Modules.Module_Type = 1 or Modules.Module_Type = 2 then NULLIF(Cumulative_Time_Spent,0)
 when Modules.Module_Type = 4 and Audience_Metadata is not null and Audience_Metadata <> '''' and ISJSON(Audience_Metadata) > 0 and Is_Complete = 1 then NULLIF(dbo.GetCumulativeTimeSpentForClassroom(Modules.Module_Id,cast(ISNULL(JSON_VALUE(Audience_Metadata,''$.batchId''),0) as int),Users.User_Id,''' + @timeZone + ''',' + cast(@fullDayHours as varchar(10)) + ',null,null),0)
 when Modules.Module_Type = 3 and Cumulative_Time_Spent > 0 then Cumulative_Time_Spent 
 when Modules.Module_Type = 3 and Module_Est_Time > 0 and Completion_Percentage > 0 then cast((Module_Est_Time * Completion_Percentage) / 100 as int)
 else null end as ' + @aliasTimeSpent + ',','') 
 + IIF(ISNULL(@isReport,0) = 0, 'Enrollment_Type as EnrollmentType,','')
+IIF(@journeyId IS NULL,'(
	case
		when Enrollment_Type = 1 then ''Push Enrollment''
		when Enrollment_Type = 2 then ''Self Enrollment''
		when Enrollment_Type = 3 then ''Manager Enrolled''
	end
) as ' + @aliasEnrollmentTypeDescription + ',','')
+IIF(@journeyId IS NULL,'(
	case when (Is_Complete = 1 and Completion_Percentage > 0)
	then ''Completed''
	when (Is_Complete = 0 and Completion_Percentage > 0 and  Completion_Percentage < 100)
	then ''In Progress''
	else
	''Not Started''
	end
) 
as ' + @aliasModuleStatus + ',','')
 + IIF(@fetchCompletionDetails = 1, 'Completion_Percentage as ' + @aliasCompletionPercentage + ',','') + '
' + IIF(ISNULL(@isReport,0) = 0, 'Module_LessonId as ModuleLessonId,','') + '
Published_On as ' + @aliasPublishedOn + ',
' + IIF(@fetchActivityAnalytics = 1, 'case when Modules.Module_Type = 1 and (Is_Complete = 1 or Completion_Percentage > 0) then ISNULL(Started_On,Published_On) when Modules.Module_Type = 1 and Is_Complete = 0 and Completion_Percentage = 0 then null else Started_On end as ' + @aliasStartedOn + ',','') + '
' + IIF(@fetchCompletionDetails = 1, 'Completed_On as ' + @aliasCompletedOn + ',','') + '
' + IIF(@fetchLastAccessedOn = 1 AND @journeyId IS NULL, 'case when Modules.Module_Type = 1 and Is_Complete = 1 then ISNULL(Latest_Activity_On,Completed_On) else Latest_Activity_On end as ' + @aliasLatestActivityOn + ',','') + '
' + IIF(@fetchCompletionDetails = 1 AND @journeyId IS NULL, IIF(ISNULL(@isReport,0) = 0, 'Is_Complete as ' + @aliasIsComplete + ',','case when Is_Complete = 1 then ''Yes'' else ''No'' end as ' + @aliasIsComplete + ','),'') + '
' + IIF(ISNULL(@isReport,0) = 0, 'Programs.Program_Id as ProgramId,','') + '
' + IIF(@journeyId IS NULL,'Program_Name as ' + @aliasProgramName+',','') + '
' + IIF(ISNULL(@isReport,0) = 0, 'Skills.Skill_Id as SkillId,','') + '
Skill_Name as ' + @aliasSkillName + '
' + IIF(@fetchAssesmentDetail = 1, ',AssesmentCount as ' + @aliasAssesmentCount + ',PassCount as ' + @aliasPassCount + ',AverageScore as ' + @aliasAverageScore  + IIF(@fetchAssesmentResult = 1, ',AssesmentResult as ' + @aliasAssesmentResult,''),'') + '
' + IIF(@fetchIltDetails = 1, ',Attendance,Comments,PreRead as ' + @aliasPreRead + ',InclassMaterial as ' + @aliasInclassMaterial + ',PostRead as ' + @aliasPostRead + ',Survey,Batch_Name as ' + @aliasBatchName + ',Batch_Start_Date as ' + @aliasBatchStartDate + ',Batch_End_Date as ' + @aliasBatchEndDate + ',CostPerLearner as '+ @aliasCostPerLearner +',Instructors,InstructorIds as '+@aliasInstructorUserIds,'') + '
' + IIF(@fetchIltDetails = 1 and @externalTrainingEnabled = 1, ',ILTModuleType as ' + @aliasILTModuleType,'') + '
' + IIF(@fetchIltDetails = 1 and @enableSessionsForBatches = 1, ',TotalSessions as ' + @aliasTotalSessions + ',SessionsAttended as ' + @aliasSessionsAttended,'') + '
' + IIF(@fetchUdfDetails = 1, ',' + @UdfSummaryColumnName,'') + '
' + IIF(@ManagerColumnName is not null, ',' + @ManagerColumnName,'') + '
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
		(Latest_Activity_On >= ''' + cast(@fromTimePeriod as varchar(100)) + ''' and Latest_Activity_On <= ''' + cast(@toTimePeriod as varchar(100)) + ''')
	) 
	and ','')
	+ IIF(@fromTimePeriod is not null and @toTimePeriod is null, '
	(
		Published_On >= ''' + cast(@fromTimePeriod as varchar(100)) + '''
		or 
		Completed_On >= ''' + cast(@fromTimePeriod as varchar(100)) + ''' 
		or 
		Latest_Activity_On >= ''' + cast(@fromTimePeriod as varchar(100)) + '''
	) 
	and ','')
	+ IIF(@toTimePeriod is not null and @fromTimePeriod is null, '
	(
		Published_On <= ''' + cast(@toTimePeriod as varchar(100)) + '''
		or 
		Completed_On <= ''' + cast(@toTimePeriod as varchar(100)) + '''
		or 
		Latest_Activity_On <= ''' + cast(@toTimePeriod as varchar(100)) + '''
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
	STRING_AGG(First_Name + '' '' + Last_Name,'','') as Instructors,
	STRING_AGG(User_Name,'','') as InstructorIds
	from Module_Batches
	inner join Classroom_Module_Users on Module_Batches.Module_Id = Classroom_Module_Users.Module_Id and Module_Batches.Batch_Id = Classroom_Module_Users.Batch_Id and Classroom_Module_Users.User_Id = Module_Audiences.User_Id
	left join Module_Batch_Instructors on Module_Batches.Batch_Id  = Module_Batch_Instructors.Batch_Id
	left join Users on Module_Batch_Instructors.Instructor_User_Id = Users.User_Id
	where 
	Classroom_Module_Users.Module_Id = Module_Audiences.Module_Id and Classroom_Module_Users.User_Id = Module_Audiences.User_Id and Classroom_Module_Users.Batch_Id = iltDetails.Batch_Id
	group by Module_Batches.Batch_Id,Batch_Name,Batch_Start_Date,Batch_End_Date,Batch_MetaData
) batchDetails '

END


SET @Query = N'
insert into #tblFilteredModuleAndUserIdsWithDuplicates
select User_Id,Module_Id,TotalCount
from
(
	SELECT  
	Users.User_Id,
	Modules.Module_Id,
	' + IIF(@fetchTotalCount = 1 and ISNULL(@isReport,0) = 0, 'COUNT(1) OVER() as TotalCount,','null as TotalCount,') + '
	' + (select TOP 1 Item from UTIL_SplitString(@SelectColumns,',') where Item like '%' + ISNULL(@orderBy,'User_Name') + '%') + '
	FROM #tblFilteredUserIds
	INNER JOIN Users on #tblFilteredUserIds.User_Id = Users.User_Id
	inner join Module_Audiences on Module_Audiences.User_Id = #tblFilteredUserIds.User_Id 
	INNER JOIN #tblFilteredModuleIds on Module_Audiences.Module_ID = #tblFilteredModuleIds.Module_ID 
	INNER JOIN Modules on Module_Audiences.Module_ID = Modules.Module_ID
	' + IIF(@fetchModuleSpecificDetails = 1, 'INNER JOIN #tblModuleDetails on Modules.Module_ID = #tblModuleDetails.Module_ID','') + '
	' + IIF(@fetchModuleSpecificDetails = 1 AND  @fetchJourneySpecificDetails = 1,'INNER JOIN #tblModuleJourneyNames on #tblModuleDetails.Module_ID = #tblModuleJourneyNames.Module_Id AND #tblModuleJourneyNames.User_Id = #tblFilteredUserIds.User_Id','') + '
	INNER JOIN Skills on Modules.Skill_Id = Skills.Skill_Id
	INNER JOIN Programs on Skills.Program_Id = Programs.Program_Id
	INNER JOIN Constants_Module_Types on Modules.Module_Type = Constants_Module_Types.Type_Id
	' + IIF(@fetchUdfDetails = 1, 'LEFT JOIN UDF_Summary on #tblFilteredUserIds.User_Id = UDF_Summary.User_Id','') + '
	' + IIF(@ManagerColumnName is not null, 'LEFT JOIN #tblUserManagerDetails on #tblFilteredUserIds.User_Id = #tblUserManagerDetails.User_Id','') + '
	left join Module_AccessDetails_View on Module_Audiences.Module_Id = Module_AccessDetails_View.Module_Id and Module_Audiences.User_Id = Module_AccessDetails_View.User_Id
	' + case when @fetchAssesmentDetail = 1 then
	'OUTER APPLY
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
		LEFT JOIN #tblActivityScoresView  ON Module_Activities_Mapping.Activity_ID = #tblActivityScoresView.activityId AND Module_Audiences.User_ID = #tblActivityScoresView.UserId
		where Module_Id = Modules.Module_Id
		group by Module_Id
	) activityDetail '
	else
	' '
	end
	
	+
	@iltDetailsQuery + @iltActivityDetailsQuery + @batchDetailsQuery
	+
	@moduleAudienceFilter
	+
	' order by [' + ISNULL(@orderBy,'User_Name') + '] '  + ISNULL(@orderByType,'Asc') + IIF(@orderBy <> 'UserDisplayName', ',(First_Name + '' '' + Last_Name) ','') + '
	OFFSET ' + ISNULL(cast(@offset as varchar(20)),'0') + ' ROWS 
	FETCH NEXT ' +ISNULL(cast(@fetchCount as varchar(20)),'2000000000')  + ' ROWS ONLY
)a
'

EXEC(@Query)

insert into #tblFilteredModuleAndUserIds
select distinct * from #tblFilteredModuleAndUserIdsWithDuplicates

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
SET @SelectColumns = REPLACE(@SelectColumns,'Latest_Activity_On','CAST(SWITCHOFFSET(Latest_Activity_On,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS DATETIME)')


SET @Query = N'
SELECT  
' + @SelectColumns + '
FROM #tblFilteredModuleAndUserIds
INNER JOIN Users on #tblFilteredModuleAndUserIds.User_Id = Users.User_Id
inner join Module_Audiences on #tblFilteredModuleAndUserIds.User_Id = Module_Audiences.User_Id  and #tblFilteredModuleAndUserIds.Module_ID = Module_Audiences.Module_Id
INNER JOIN Modules on #tblFilteredModuleAndUserIds.Module_ID = Modules.Module_ID
' + IIF(@fetchModuleSpecificDetails = 1, 'INNER JOIN #tblModuleDetails on #tblFilteredModuleAndUserIds.Module_ID = #tblModuleDetails.Module_ID','') + '
' + IIF(@fetchModuleSpecificDetails = 1 AND  @fetchJourneySpecificDetails = 1,'INNER JOIN #tblModuleJourneyNames on #tblModuleDetails.Module_ID = #tblModuleJourneyNames.Module_Id AND #tblModuleJourneyNames.User_Id = #tblFilteredModuleAndUserIds.User_Id','') + '
INNER JOIN Skills on Modules.Skill_Id = Skills.Skill_Id
INNER JOIN Programs on Skills.Program_Id = Programs.Program_Id
INNER JOIN Constants_Module_Types on Modules.Module_Type = Constants_Module_Types.Type_Id
' + IIF(@fetchUdfDetails = 1, 'LEFT JOIN UDF_Summary on #tblFilteredModuleAndUserIds.User_Id = UDF_Summary.User_Id','') + '
' + IIF(@ManagerColumnName is not null, 'LEFT JOIN #tblUserManagerDetails on #tblFilteredModuleAndUserIds.User_Id = #tblUserManagerDetails.User_Id','') + '
left join Module_AccessDetails_View on Module_Audiences.Module_Id = Module_AccessDetails_View.Module_Id and Module_Audiences.User_Id = Module_AccessDetails_View.User_Id
' + case when @fetchAssesmentDetail = 1 then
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



Update Application_Settings
SET Setting_Value = JSON_MODIFY(Setting_Value, '$.disallowUserDefinedFieldsUpdate', CAST(0 as BIT)) 
where Setting_Id = 41
GO

Update Application_Settings
SET Setting_Value = JSON_MODIFY(Setting_Value, '$.disallowUserFirstClassFieldsUpdate', CAST(0 as BIT)) 
where Setting_Id = 41
GO


IF COL_LENGTH('Feedback_Collection', 'Evaluation_Id') IS NULL
BEGIN
Alter Table Feedback_Collection
Add Evaluation_Id INT;
END
GO

IF COL_LENGTH('Feedback_Collection_DELETED', 'Evaluation_Id') IS NULL
BEGIN
Alter Table Feedback_Collection_DELETED
Add Evaluation_Id INT;
END
GO


CREATE OR ALTER PROCEDURE Evaluations_GetAvgAndCountAggregatesForEntity
	@entityId INT,
	@runEntityId INT,
	@evaluationType INT
AS
BEGIN

DECLARE @syncedEntityId INT = 0;
IF(@evaluationType = 4)
	BEGIN
		SET @syncedEntityId =  (select top 1 Journey_Id from Learner_Journeys where Journey_Id = @entityId and Journey_MetaData is not null and Journey_MetaData <> '' and ISJSON(Journey_MetaData) > 0 and CAST(JSON_VALUE(Journey_MetaData,'$.syncedToEvaluations') AS BIT) = 1)
	END
ELSE
	BEGIN
	IF @runEntityId IS NULL
		BEGIN 
			SET @syncedEntityId = (select top 1 Module_ID from Modules where Module_ID = @entityId and Module_Metadata is not null and Module_Metadata <> '' and ISJSON(Module_Metadata) > 0 and ((CAST(JSON_VALUE(Module_Metadata,'$.syncedToEvaluations') AS BIT) = 1) OR (JSON_VALUE(Module_Metadata,'$.surveyId') IS NULL OR JSON_VALUE(Module_Metadata,'$.surveyId') = '')))
		END
	ELSE
		BEGIN 
			SET @syncedEntityId = (select top 1 Batch_Id from Module_Batches where Module_Id = @entityId and Batch_Id =  @runEntityId and Batch_MetaData is not null and Batch_MetaData <> '' and ISJSON(Batch_MetaData) > 0 and CAST(JSON_VALUE(Batch_MetaData,'$.syncedToEvaluations') AS BIT) = 1)
		END
	END

IF @runEntityId is null
BEGIN
	IF(@syncedEntityId > 0)		
	BEGIN
		select 
		Question.Evaluation_Question_Id as QuestionId,
		Question.External_Question_Id as ExternalQuestionId,
		Evaluation_Question as Question,
		Evaluation_Question_Type as QuestionType,
		AvgAggregate.Aggregation_Value as AvgValue,
		AvgAggregate.Choices as AvgValueOfChoices,
		CountAggregate.Aggregation_Value as CountValue,
		CountAggregate.Choices as CountValueOfChoices,
		case when Evaluation_Question_Type = 4 then
		(
			select STRING_AGG(Response_Text,'~~~')
			from Evaluation_Responses
			where Evaluation_Id = Question.Evaluation_Id
			and Evaluation_Question_Id = Question.Evaluation_Question_Id
		)
		end as AllResponseTexts,
		Group_Name as GroupName
		from Evaluations 
		inner join Evaluation_Questions Question on Evaluations.Evaluation_Id = Question.Evaluation_Id
		inner join Evaluation_Aggregations AvgAggregate on Evaluations.Evaluation_Id = AvgAggregate.Evaluation_Id and (Question.Evaluation_Question_Id = AvgAggregate.Evaluation_Question_Id or Question.External_Question_Id = AvgAggregate.External_Question_Id)
		inner join Evaluation_Aggregations CountAggregate on Evaluations.Evaluation_Id = CountAggregate.Evaluation_Id and (Question.Evaluation_Question_Id = CountAggregate.Evaluation_Question_Id or Question.External_Question_Id = CountAggregate.External_Question_Id) 
		where 
		Evaluation_Entity_Id = @entityId and
		CountAggregate.Aggregation_Type = 1 and 
		AvgAggregate.Aggregation_Type = 3 and
		CountAggregate.Evaluation_Run_Id is null and
		AvgAggregate.Evaluation_Run_Id is null
	END
	
END
ELSE
BEGIN

	IF(@syncedEntityId > 0)
	BEGIN
		select 
		Question.Evaluation_Question_Id as QuestionId,
		Question.External_Question_Id as ExternalQuestionId,
		Evaluation_Question as Question,
		Evaluation_Question_Type as QuestionType,
		AvgAggregate.Aggregation_Value as AvgValue,
		AvgAggregate.Choices as AvgValueOfChoices,
		CountAggregate.Aggregation_Value as CountValue,
		CountAggregate.Choices as CountValueOfChoices,
		case when Evaluation_Question_Type = 4 then
		(
			select STRING_AGG(Response_Text,'~~~')
			from Evaluation_Responses
			where Evaluation_Id = Question.Evaluation_Id
			and Evaluation_Run_Id = AvgAggregate.Evaluation_Run_Id
			and Evaluation_Question_Id = Question.Evaluation_Question_Id
		)
		end as AllResponseTexts,
		Group_Name as GroupName
		from Evaluations 
		inner join Evaluation_Runs Runs on Evaluations.Evaluation_Id = Runs.Evaluation_Id
		inner join Evaluation_Questions Question on Evaluations.Evaluation_Id = Question.Evaluation_Id
		inner join Evaluation_Aggregations AvgAggregate on Evaluations.Evaluation_Id = AvgAggregate.Evaluation_Id and Runs.Evaluation_Run_Id = AvgAggregate.Evaluation_Run_Id and (Question.Evaluation_Question_Id = AvgAggregate.Evaluation_Question_Id or Question.External_Question_Id = AvgAggregate.External_Question_Id)
		inner join Evaluation_Aggregations CountAggregate on Evaluations.Evaluation_Id = CountAggregate.Evaluation_Id and Runs.Evaluation_Run_Id = CountAggregate.Evaluation_Run_Id and (Question.Evaluation_Question_Id = CountAggregate.Evaluation_Question_Id or Question.External_Question_Id = CountAggregate.External_Question_Id) 
		where 
		Evaluation_Entity_Id = @entityId and
		CountAggregate.Aggregation_Type = 1 and 
		AvgAggregate.Aggregation_Type = 3 and
		Runs.Evaluation_Run_Entity_Id = @runEntityId
	END
	
END

END

GO


CREATE OR ALTER       PROCEDURE [dbo].[GetLearnerAnalytics]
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
	@adminUserId INT,
	@fetchTotalUserCount BIT,
	@moduleType INT,
	@partnerId INT,
	@timezoneOffsetInMins INT,
	@firstName NVARCHAR(100),
	@lastName NVARCHAR(100),
	@userName NVARCHAR(150),
	@email NVARCHAR(150),
	@userContexts NVARCHAR(50),
	@userStatus INT,
	@isComplete INT,
	@inProgress INT,
	@notStarted INT,
	@fetchCompletionDetails BIT,
	@fetchSkillCount BIT,
	@orderBy NVARCHAR(50),
	@orderByType NVARCHAR(50),
	@fetchAssesmentResult BIT,
	@fetchParticipationDetails BIT,
	@isReport BIT,
	@fromTimePeriod DATETIME,
	@toTimePeriod DATETIME,
	@journeyId INT = null,
	@includeInActiveUsers BIT,
	@searchText NVARCHAR(150),
	@journeyIds VARCHAR(MAX) = null
AS

BEGIN

--DROP TABLE IF EXISTS #tblUserSkillDetails
--DROP TABLE IF EXISTS #tblUserManagerDetails
--DROP TABLE IF EXISTS #tblEligibleUserIds
--DROP TABLE IF EXISTS #tblFilteredUserIds
--DROP TABLE IF EXISTS #tblFilteredModuleIds
--DROP TABLE IF EXISTS #tblActivityScoresView
--DROP TABLE IF EXISTS #tblModuleAudienceDetailsByUserId
--DROP TABLE IF EXISTS #tblModuleParticipationCount
--DROP TABLE IF EXISTS #tblModuleAssesmentCount
--DROP TABLE IF EXISTS #tblModuleAssesmentDetail
--DROP TABLE IF EXISTS #tblModuleAssesmentResult
--DROP TABLE IF EXISTS #tblUserAssesmentCount
--DROP TABLE IF EXISTS #tblPaginatedUserIds

DECLARE @Query AS NVARCHAR(MAX)
DECLARE @ModuleAudienceDetailsByUserIdQuery NVARCHAR(MAX)
DECLARE @UserSkillDetailsQuery NVARCHAR(MAX)
DECLARE @ModuleParticipationCountQuery NVARCHAR(MAX)
DECLARE @ModuleUserAssesmentCountQuery NVARCHAR(MAX)
DECLARE @ModuleAssesmentDetailQuery NVARCHAR(MAX)
DECLARE @ModuleAssesmentResultQuery NVARCHAR(MAX)
DECLARE @offSetQuery NVARCHAR(MAX)

DECLARE @UdfSummaryColumnName AS NVARCHAR(MAX)

DECLARE @ManagerColumnName AS NVARCHAR(MAX)
DECLARE @ManagerTableColumns AS NVARCHAR(MAX)

declare @moduleAudienceFilter NVARCHAR(MAX)


IF @fetchUdfDetails = 1
BEGIN
	SELECT @UdfSummaryColumnName = ISNULL(@UdfSummaryColumnName + ',','') 
		   + columnName
	FROM (SELECT Field_Id, case when Field_Type = 'String' then 'Field_Value_' + cast(Field_ID as varchar(10)) else 'List_Item_Value_' + cast(Field_ID as varchar(10)) end + ' as [' + IIF(ISNULL(@isReport,0) = 0, REPLACE(Field_Name,' ','_'),Field_Name) + ']' as columnName FROM Organisation_Meta_Data_Definitions) AS columnNames

END

IF @fetchManagerDetails = 1
BEGIN
	SELECT @ManagerColumnName= ISNULL(@ManagerColumnName + ',','') 
		   + QUOTENAME(Manager_Type_Name)
	FROM (SELECT DISTINCT case when ISNULL(@isReport,0) = 0 then REPLACE(Manager_Type_Name,' ','_') else Manager_Type_Name end as Manager_Type_Name,Manager_Type_Id FROM Manager_Type_Definitions) AS columnNames;


	SELECT @ManagerTableColumns= ISNULL(@ManagerTableColumns + ',','') 
		   + columnName
	FROM (SELECT DISTINCT QUOTENAME(case when ISNULL(@isReport,0) = 0 then REPLACE(Manager_Type_Name,' ','_') else Manager_Type_Name end) + ' VARCHAR(1000)' as columnName,Manager_Type_Id FROM Manager_Type_Definitions) AS columnNames
END

CREATE TABLE #tblUserSkillDetails
(
User_Id INT,
TotalCount INT,
SkillCount INT
)


CREATE TABLE #tblUserManagerDetails
(
User_Id INT
)

CREATE TABLE #tblEligibleUserIds
(
User_Id INT
)
CREATE CLUSTERED INDEX clIndx_tblEligibleUserIds ON #tblEligibleUserIds (User_Id);

CREATE TABLE #tblFilteredUserIds
(
User_Id INT
)
CREATE CLUSTERED INDEX clIndx_tblFilteredUserIds ON #tblFilteredUserIds (User_Id);


CREATE TABLE #tblFilteredModuleIds
(
Module_Id INT
)

CREATE TABLE #tblActivityScoresView
(
ActivityId INT,
UserId INT,
UserScorePercentage DECIMAL(5,2),
Result NVARCHAR(10)
)

CREATE CLUSTERED INDEX clIndx_#tblActivityScoresView ON #tblActivityScoresView (ActivityId,UserId)

CREATE TABLE #tblModuleAudienceDetailsByUserId
(
User_Id INT,
TotalCount INT,
ModuleCount INT,
CompletionCount INT,
AvgCompletionPercentage DECIMAL(18,2),
CompletionRatio  DECIMAL(18,2),
)

CREATE TABLE #tblModuleAssesmentCount
(
Module_Id INT,
AssesmentCount INT
)

CREATE TABLE #tblUserAssesmentCount
(
User_Id INT,
TotalCount INT,
AssesmentCount INT
)

CREATE TABLE #tblModuleParticipationCount
(
User_Id INT,
TotalCount INT,
ParticipationCount INT
)

CREATE TABLE #tblModuleAssesmentDetail
(
User_Id INT,
TotalCount INT,
PassCount INT,
AverageScore DECIMAL(18,2)
)

CREATE TABLE #tblModuleAssesmentResult
(
User_Id INT,
TotalCount INT,
AssesmentResult NVARCHAR(MAX)
)

CREATE TABLE #tblPaginatedUserIds
(
	User_Id INT,
	TotalCount INT
)


insert into #tblFilteredUserIds
exec FilterUserIds @udfFilterJson,@managerId,@managerTypeId,@fetchNestedReportees,@userId,@adminUserId,@firstName,@lastName,@userName,@email,@userContexts,@userStatus,@journeyId,@includeInActiveUsers,@searchText,@journeyIds

insert into #tblFilteredModuleIds
exec FilterModuleIds @programId,@skillId,@moduleId,@moduleType,@partnerId,@moduleIds,@journeyId,@journeyIds


IF @ManagerColumnName IS NOT NULL
BEGIN

	SET @Query = 'ALTER TABLE #tblUserManagerDetails ADD ' + @ManagerTableColumns

	EXEC(@Query)

	SET @Query =
	N'
		insert into #tblUserManagerDetails
		select * from
		(
			select 
			Users.User_Id,
			REPLACE(Manager_Type_Name,'' '',''_'') as Manager_Type_Name,
		
			(
				select (First_Name + '' '' + Last_Name) from Users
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
		) as PivotTable

	'
	EXEC(@Query)
END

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
		(Latest_Activity_On >= ''' + cast(@fromTimePeriod as varchar(100)) + ''' and Latest_Activity_On <= ''' + cast(@toTimePeriod as varchar(100)) + ''')
	) 
	and ','')
	+ IIF(@fromTimePeriod is not null and @toTimePeriod is null, '
	(
		Published_On >= ''' + cast(@fromTimePeriod as varchar(100)) + '''
		or 
		Completed_On >= ''' + cast(@fromTimePeriod as varchar(100)) + ''' 
		or 
		Latest_Activity_On >= ''' + cast(@fromTimePeriod as varchar(100)) + '''
	) 
	and ','')
	+ IIF(@toTimePeriod is not null and @fromTimePeriod is null, '
	(
		Published_On <= ''' + cast(@toTimePeriod as varchar(100)) + '''
		or 
		Completed_On <= ''' + cast(@toTimePeriod as varchar(100)) + '''
		or 
		Latest_Activity_On <= ''' + cast(@toTimePeriod as varchar(100)) + '''
	) and ','')
)
else
''
end

SET @ModuleAudienceDetailsByUserIdQuery = N'
select
Module_Audiences.User_Id,'
+ IIF(@fetchTotalUserCount = 1 , 'COUNT(1) OVER() as TotalCount,','null as TotalCount,') + '
COUNT(DISTINCT Module_Audiences.Module_Id) as ModuleCount'
+
case when @fetchCompletionDetails = 1 then
',
COUNT
(
	DISTINCT
	(
		case when Is_Complete = 1 then Module_Audiences.Module_Id else null end
	)
) as CompletionCount,
AVG(Completion_Percentage) as AvgCompletionPercentage,
AVG(case when Is_Complete = 1 then Completion_Percentage else 0 end) as CompletionRatio
'
else
',null,null,null'
end
+
' from
Module_Audiences
inner join #tblPaginatedUserIds on Module_Audiences.User_Id = #tblPaginatedUserIds.User_Id
inner join #tblFilteredModuleIds on  Module_Audiences.Module_Id = #tblFilteredModuleIds.Module_Id 
' 
+ 
case when @fromTimePeriod is not null or @toTimePeriod is not null then
'OUTER APPLY
(
	select
	MAX(Start_Time) as Latest_Activity_On
	from Module_Activities_Mapping
	INNER JOIN Learner_Activity_Analytics on Module_Activities_Mapping.Activity_Id = Learner_Activity_Analytics.Activity_Id and Module_Audiences.User_Id = Learner_Activity_Analytics.User_ID
	where Module_Id = Module_Audiences.Module_Id
) learnerActivityAnalytics 
'
else
''
end

+ @moduleAudienceFilter 
+ ' 
group by Module_Audiences.User_Id
'

SET @UserSkillDetailsQuery = N'
select 
Module_Audiences.User_Id,'
+ IIF(@fetchTotalUserCount = 1 , 'COUNT(1) OVER() as TotalCount,','null as TotalCount,') + '
COUNT(DISTINCT Skill_Users_Mapping.Skill_Id) as SkillCount 
from 
Module_Audiences
inner join #tblPaginatedUserIds on Module_Audiences.User_Id = #tblPaginatedUserIds.User_Id
inner join #tblFilteredModuleIds on  Module_Audiences.Module_Id = #tblFilteredModuleIds.Module_Id 
inner join Modules on Module_Audiences.Module_Id = Modules.Module_Id
left join Skill_Users_Mapping  on Modules.Skill_Id = Skill_Users_Mapping.Skill_Id and Module_Audiences.User_Id = Skill_Users_Mapping .User_Id 
' 
+ 
case when @fromTimePeriod is not null or @toTimePeriod is not null then
'OUTER APPLY
(
	select
	MAX(Start_Time) as Latest_Activity_On
	from Module_Activities_Mapping
	INNER JOIN Learner_Activity_Analytics on Module_Activities_Mapping.Activity_Id = Learner_Activity_Analytics.Activity_Id and Module_Audiences.User_Id = Learner_Activity_Analytics.User_ID
	where Module_Id = Module_Audiences.Module_Id
) learnerActivityAnalytics 
'
else
''
end

+ @moduleAudienceFilter 
+ '
group by Module_Audiences.User_Id
'

SET @ModuleParticipationCountQuery  = N'
select 
Module_Audiences.User_Id,'
+ IIF(@fetchTotalUserCount = 1 , 'COUNT(1) OVER() as TotalCount,','null as TotalCount,') + '
COUNT
(
	DISTINCT
	(
		case 
			when Module_Type = 1 and isParticipated = 1 then Module_Audiences.Module_Id
			when  Modules.Module_Type IN (2,3) and Module_Audiences.Completion_Percentage > 0 then Module_Audiences.Module_Id
			when Modules.Module_Type = 4 and Module_Audiences.Is_Complete = 1 then Module_Audiences.Module_Id
			else null
		end
	)
) as ParticipationCount
from Module_Audiences
INNER JOIN #tblPaginatedUserIds on Module_Audiences.User_Id = #tblPaginatedUserIds.User_Id
INNER JOIN #tblFilteredModuleIds on  Module_Audiences.Module_Id = #tblFilteredModuleIds.Module_Id
INNER JOIN Modules on Module_Audiences.Module_Id = Modules.Module_Id
LEFT JOIN Module_Activities_Mapping on Module_Audiences.Module_Id = Module_Activities_Mapping.Module_Id
OUTER APPLY ( select TOP 1 cast(1 as bit) as isParticipated from Learner_Activity_Analytics where Activity_ID = Module_Activities_Mapping.Activity_ID and User_Id = Module_Audiences.User_ID) la 
' 
+ 
case when @fromTimePeriod is not null or @toTimePeriod is not null then
'OUTER APPLY
(
	select
	MAX(Start_Time) as Latest_Activity_On
	from Module_Activities_Mapping
	INNER JOIN Learner_Activity_Analytics on Module_Activities_Mapping.Activity_Id = Learner_Activity_Analytics.Activity_Id and Module_Audiences.User_Id = Learner_Activity_Analytics.User_ID
	where Module_Id = Module_Audiences.Module_Id
) learnerActivityAnalytics 
'
else
''
end

+ @moduleAudienceFilter 
+ '
group by Module_Audiences.User_Id
'

SET @ModuleUserAssesmentCountQuery  = N'
select 
Module_Audiences.User_Id,'
+ IIF(@fetchTotalUserCount = 1 , 'COUNT(1) OVER() as TotalCount,','null as TotalCount,') + '
SUM(AssesmentCount) as AssesmentCount
from Module_Audiences
INNER JOIN #tblPaginatedUserIds on Module_Audiences.User_Id = #tblPaginatedUserIds.User_Id
INNER JOIN #tblFilteredModuleIds on  Module_Audiences.Module_Id = #tblFilteredModuleIds.Module_Id
INNER JOIN Modules on Module_Audiences.Module_Id = Modules.Module_Id
LEFT JOIN #tblModuleAssesmentCount on  Module_Audiences.Module_Id = #tblModuleAssesmentCount.Module_Id
' 
+ 
case when @fromTimePeriod is not null or @toTimePeriod is not null then
'OUTER APPLY
(
	select
	MAX(Start_Time) as Latest_Activity_On
	from Module_Activities_Mapping
	INNER JOIN Learner_Activity_Analytics on Module_Activities_Mapping.Activity_Id = Learner_Activity_Analytics.Activity_Id and Module_Audiences.User_Id = Learner_Activity_Analytics.User_ID
	where Module_Id = Module_Audiences.Module_Id
) learnerActivityAnalytics 
'
else
''
end

+ @moduleAudienceFilter 
+ '
group by Module_Audiences.User_Id
'


SET @ModuleAssesmentDetailQuery  = N'
select 
Module_Audiences.User_Id,'
+ IIF(@fetchTotalUserCount = 1 , 'COUNT(1) OVER() as TotalCount,','null as TotalCount,') + '
COUNT
(
	DISTINCT
	(
		case when #tblActivityScoresView.Result = ''Pass'' then Module_Activities_Mapping.Activity_Id else null end
	)
) as PassCount,
AVG(UserScorePercentage) as AverageScore
from  Module_Audiences
INNER JOIN #tblPaginatedUserIds on Module_Audiences.User_Id = #tblPaginatedUserIds.User_Id
INNER JOIN #tblFilteredModuleIds on  Module_Audiences.Module_Id = #tblFilteredModuleIds.Module_Id
LEFT JOIN Module_Activities_Mapping on Module_Audiences.Module_Id = Module_Activities_Mapping.Module_Id 
left join Activities on Module_Activities_Mapping.Activity_Id = Activities.Activity_Id
left join #tblActivityScoresView on Module_Activities_Mapping.Activity_Id = #tblActivityScoresView.ActivityId and Module_Audiences.User_Id = #tblActivityScoresView.UserId
' 
+ 
case when @fromTimePeriod is not null or @toTimePeriod is not null then
'OUTER APPLY
(
	select
	MAX(Start_Time) as Latest_Activity_On
	from Module_Activities_Mapping
	INNER JOIN Learner_Activity_Analytics on Module_Activities_Mapping.Activity_Id = Learner_Activity_Analytics.Activity_Id and Module_Audiences.User_Id = Learner_Activity_Analytics.User_ID
	where Module_Id = Module_Audiences.Module_Id
) learnerActivityAnalytics 
'
else
''
end

+ @moduleAudienceFilter 
+ '
group by Module_Audiences.User_Id
'

SET @ModuleAssesmentResultQuery  = N'
select 
Module_Audiences.User_Id,'
+ IIF(@fetchTotalUserCount = 1 , 'COUNT(1) OVER() as TotalCount,','null as TotalCount,') + '
case when COUNT(case when ((Activity_Type_Id = 2 AND dbo.IsGradingAllowedOnAssignmentActivity(Module_Activities_Mapping.Activity_Id) = 1) or  Activity_Type_Id IN (3) or (Activity_Type_Id = 6 and Activity_Meta_Information like ''%thetrainingarcade.com%'')) then Module_Activities_Mapping.Activity_Id else null end)  < 2 then
	MAX(Result)
else
	cast(COUNT(case when Result = ''Pass'' then 1 else null end) as varchar(5)) + '' Pass and '' + cast(COUNT(case when Result = ''Fail'' then 1 else null end) as varchar(5)) + '' Fail''
end as AssesmentResult
from Module_Audiences
INNER JOIN #tblPaginatedUserIds on Module_Audiences.User_Id = #tblPaginatedUserIds.User_Id
INNER JOIN #tblFilteredModuleIds on  Module_Audiences.Module_Id = #tblFilteredModuleIds.Module_Id
INNER JOIN Modules on Module_Audiences.Module_Id = Modules.Module_Id
LEFT JOIN Module_Activities_Mapping on Module_Audiences.Module_Id = Module_Activities_Mapping.Module_Id
left join Activities on Module_Activities_Mapping.Activity_Id = Activities.Activity_Id
left join #tblActivityScoresView on Module_Activities_Mapping.Activity_Id = #tblActivityScoresView.ActivityId and Module_Audiences.User_Id = #tblActivityScoresView.UserId 
' 
+ 
case when @fromTimePeriod is not null or @toTimePeriod is not null then
'OUTER APPLY
(
	select
	MAX(Start_Time) as Latest_Activity_On
	from Module_Activities_Mapping
	INNER JOIN Learner_Activity_Analytics on Module_Activities_Mapping.Activity_Id = Learner_Activity_Analytics.Activity_Id and Module_Audiences.User_Id = Learner_Activity_Analytics.User_ID
	where Module_Id = Module_Audiences.Module_Id
) learnerActivityAnalytics 
'
else
''
end

+ @moduleAudienceFilter 
+ '
group by Module_Audiences.User_Id
'

IF @fetchAssesmentDetail = 1 
BEGIN
	insert into #tblModuleAssesmentCount
	select 
	Modules.Module_Id,
	COUNT
	(
		DISTINCT
		(
			case when ((Activity_Type_Id = 2 AND dbo.IsGradingAllowedOnAssignmentActivity(Module_Activities_Mapping.Activity_Id) = 1) or Activity_Type_Id IN (3) or (Activity_Type_Id = 6 and Activity_Meta_Information like '%thetrainingarcade.com%')) then Module_Activities_Mapping.Activity_Id else null end
		)
	) as AssesmentCount
	FROM Modules 
	INNER JOIN Module_Activities_Mapping ON Modules.Module_ID = Module_Activities_Mapping.Module_ID 
	INNER JOIN #tblFilteredModuleIds on  Modules.Module_Id = #tblFilteredModuleIds.Module_Id
	INNER JOIN Activities on Module_Activities_Mapping.Activity_Id = Activities.Activity_Id
	group by Modules.Module_Id
END

IF (@fetchAssesmentDetail = 1 or @fetchAssesmentResult = 1) and (@orderBy in ('AssesmentCount','PassCount','AverageScore','AssesmentResult'))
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



SET  @orderBy = ISNULL(@orderBy,'UserName') 

IF @orderBy = 'UserName' or @orderBy = 'UserId' or @orderBy = 'Email' or @UdfSummaryColumnName like '%' + @orderBy + '%' or @ManagerColumnName like '%' + @orderBy + '%'
BEGIN

		IF @orderBy = 'UserName'
		BEGIN
			SET @orderBy = '(First_Name + '' '' + Last_Name)'
		END
		ELSE IF @orderBy = 'UserId'
		BEGIN
			SET @orderBy = 'User_Name'
		END
		ELSE IF @UdfSummaryColumnName like '%' + @orderBy + '%'
		BEGIN
			SET @orderBy = 
			(
				SELECT case when Field_Type = 'String' then 'Field_Value_' + cast(Field_ID as varchar(10)) else 'List_Item_Value_' + cast(Field_ID as varchar(10)) end FROM Organisation_Meta_Data_Definitions
				where  REPLACE(Field_Name,' ','_') = @orderBy
			)
		END


		SET @Query = N'
			INSERT INTO #tblPaginatedUserIds
			select 
			Users.User_Id '
			+ IIF(@fetchTotalUserCount = 1 , ',COUNT(1) OVER() as TotalCount',',null') + '
			from
			Users 
			' + IIF(@UdfSummaryColumnName like '%' + QUOTENAME(@orderBy) + '%', 'LEFT JOIN UDF_Summary on Users.User_Id = UDF_Summary.User_Id','') + '
			' + IIF(@ManagerColumnName like '%' + QUOTENAME(@orderBy) + '%', 'LEFT JOIN #tblUserManagerDetails on Users.User_Id = #tblUserManagerDetails.User_Id','') + '
			where Users.User_Id in
			(
				select
				Module_Audiences.User_Id
				from Module_Audiences
				inner join #tblFilteredUserIds on Module_Audiences.User_Id = #tblFilteredUserIds.User_Id
				inner join #tblFilteredModuleIds on  Module_Audiences.Module_Id = #tblFilteredModuleIds.Module_Id
				'
				+ 
				case when @fromTimePeriod is not null or @toTimePeriod is not null then
				'OUTER APPLY
				(
					select
					MAX(Start_Time) as Latest_Activity_On
					from Module_Activities_Mapping
					INNER JOIN Learner_Activity_Analytics on Module_Activities_Mapping.Activity_Id = Learner_Activity_Analytics.Activity_Id and Module_Audiences.User_Id = Learner_Activity_Analytics.User_ID
					where Module_Id = Module_Audiences.Module_Id
				) learnerActivityAnalytics 
				'
				else
				''
				end

				+ @moduleAudienceFilter 
				+ '
			)
			order by ' + @orderBy + ' ' + ISNULL(@orderByType,'asc ') + '
			OFFSET ' + ISNULL(cast(@offset as varchar(20)),'0') + ' ROWS 
			FETCH NEXT ' +ISNULL(cast(@fetchCount as varchar(20)),'2000000000')  + ' ROWS ONLY
			'

			EXEC(@Query)
END

SET @offSetQuery = N'
order by ' + @orderBy + ' ' + ISNULL(@orderByType,'asc ') + '
OFFSET ' + ISNULL(cast(@offset as varchar(20)),'0') + ' ROWS 
FETCH NEXT ' +ISNULL(cast(@fetchCount as varchar(20)),'2000000000')  + ' ROWS ONLY
'

IF 'ModuleCount,CompletionCount,AvgCompletionPercentage,CompletionRatio,SkillCount,ParticipationCount,AssesmentCount,PassCount,AverageScore,AssesmentResult' like '%' + @orderBy + '%'
BEGIN
	DECLARE @offsetFilterQuery NVARCHAR(MAX)
	IF @orderBy = 'ModuleCount' or @orderBy = 'CompletionCount' or @orderBy = 'AvgCompletionPercentage' or @orderBy = 'CompletionRatio'
	BEGIN
		SET @offsetFilterQuery = REPLACE(@ModuleAudienceDetailsByUserIdQuery,'#tblPaginatedUserIds','#tblFilteredUserIds')
	END
	ELSE IF @orderBy = 'SkillCount'
	BEGIN
		SET @offsetFilterQuery = REPLACE(@UserSkillDetailsQuery,'#tblPaginatedUserIds','#tblFilteredUserIds')
	END
	ELSE IF @orderBy = 'ParticipationCount'
	BEGIN
		SET @offsetFilterQuery = REPLACE(@ModuleParticipationCountQuery,'#tblPaginatedUserIds','#tblFilteredUserIds')
	END
	ELSE IF @orderBy = 'AssesmentCount'
	BEGIN
		SET @offsetFilterQuery = REPLACE(@ModuleUserAssesmentCountQuery,'#tblPaginatedUserIds','#tblFilteredUserIds')
	END
	ELSE IF @orderBy = 'PassCount' or @orderBy = 'AverageScore'
	BEGIN
		SET @offsetFilterQuery = REPLACE(@ModuleAssesmentDetailQuery,'#tblPaginatedUserIds','#tblFilteredUserIds')
	END
	ELSE IF @orderBy = 'AssesmentResult'
	BEGIN
		SET @offsetFilterQuery = REPLACE(@ModuleAssesmentResultQuery,'#tblPaginatedUserIds','#tblFilteredUserIds')
	END


	SET @Query = N'
	INSERT INTO #tblPaginatedUserIds 
	select User_Id,
	TotalCount
	from 
	(
		' + @offsetFilterQuery + @offSetQuery
	+')a'

	EXEC(@Query)
END

IF (@fetchAssesmentDetail = 1 or @fetchAssesmentResult = 1) and (@orderBy not in ('AssesmentCount','PassCount','AverageScore','AssesmentResult'))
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
	inner join #tblPaginatedUserIds  on ActivityScores_View.UserId = #tblPaginatedUserIds.User_Id
END	


SET @Query = N'
insert into #tblModuleAudienceDetailsByUserId'
+ @ModuleAudienceDetailsByUserIdQuery
EXEC(@Query)

IF @fetchSkillCount = 1
BEGIN
	SET @Query = N'
	insert into #tblUserSkillDetails'
	+ @UserSkillDetailsQuery
	EXEC(@Query)
END

IF @fetchParticipationDetails = 1
BEGIN
	SET @Query = N'
	insert into #tblModuleParticipationCount'
	+ @ModuleParticipationCountQuery
	EXEC(@Query)
END



IF @fetchAssesmentDetail = 1 
BEGIN

	SET @Query = N'
	insert into #tblUserAssesmentCount'
	+ @ModuleUserAssesmentCountQuery

	EXEC(@Query)

	SET @Query = N'
	insert into #tblModuleAssesmentDetail'
	+ @ModuleAssesmentDetailQuery

	EXEC(@Query)

END

IF @fetchAssesmentResult = 1
BEGIN
	SET @Query = N'
	insert into #tblModuleAssesmentResult'
	+ @ModuleAssesmentResultQuery

	EXEC(@Query)

END

DECLARE @moduleTerminology VARCHAR(300) = (select SingularForm from Terminology_View where ItemIdentifier = 'term_module' and Language = 'en')
DECLARE @skillTerminology VARCHAR(300) = (select SingularForm from Terminology_View where ItemIdentifier = 'term_skill_short' and Language = 'en')
DECLARE @programTerminology VARCHAR(300) = (select SingularForm from Terminology_View where ItemIdentifier = 'term_program' and Language = 'en')
DECLARE @journeyTerminology VARCHAR(300) = (select SingularForm from Terminology_View where ItemIdentifier = 'term_journey' and Language = 'en')

DECLARE @aliasTotalCount varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'TotalCount','[Total Count]')
DECLARE @aliasUserId varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'UserId','[User Id]')
DECLARE @aliasUserName varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'UserName','[User Name]')
DECLARE @aliasModuleCount varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'ModuleCount','['+@moduleTerminology+' Count]')
DECLARE @aliasSkillCount varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'SkillCount','['+@skillTerminology+' Count]')
DECLARE @aliasParticipationCount varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'ParticipationCount','[Participation Count]')
DECLARE @aliasCompletionCount varchar(50) = IIF(ISNULL(@isReport,0) = 0, 'CompletionCount','[Completed '+@moduleTerminology+' Count]')
DECLARE @aliasAvgCompletionPercentage varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'AvgCompletionPercentage','[Avg Completion Percentage]')
DECLARE @aliasCompletionRatio varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'CompletionRatio','[Completion Ratio]')
DECLARE @aliasAssesmentCount varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'AssesmentCount','[Assesment Count]')
DECLARE @aliasPassCount varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'PassCount','[Pass Count]')
DECLARE @aliasPassCountPercent varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'PassPercent','[Pass %]')
DECLARE @aliasAverageScore varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'AverageScore','[Average Score]')
DECLARE @aliasAssesmentResult varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'AssesmentResult','[Assesment Result]')
DECLARE @aliasJourneyModulesCount varchar(100) = IIF(ISNULL(@isReport,0) = 0, 'JourneyModulesCount','['+@journeyTerminology+' '+@moduleTerminology+' Count]')
DECLARE @aliasParticipationAvg varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'ParticipationPercent','[Participation %]')

SET @Query = N'
SELECT  
' + IIF(ISNULL(@isReport,0) = 0, 'Users.User_Id as DbId,','') + '
User_Name as ' + @aliasUserId + ',(First_Name + '' '' + Last_Name) as ' + @aliasUserName + ',Email,ModuleCount as ' + @aliasModuleCount 
+ IIF(@fetchTotalUserCount = 1 , ',#tblPaginatedUserIds.TotalCount as ' + @aliasTotalCount ,'') 
+ IIF(@journeyId is not null , ',(select count(1) from #tblFilteredModuleIds) as ' + @aliasJourneyModulesCount ,'') 
+ IIF(@fetchSkillCount = 1, ',SkillCount as ' + @aliasSkillCount,'') 
+ IIF(@fetchParticipationDetails = 1 , (IIF(@journeyId IS NOT NULL,',IIF(ModuleCount > 0,(CAST(((CAST(ParticipationCount AS FLOAT)/ CAST(ModuleCount AS FLOAT)) * 100) AS DECIMAL(18,2))),0) as '+@aliasParticipationAvg,''))+IIF(@journeyId IS  NULL,',ParticipationCount as ' + @aliasParticipationCount,'') ,'') 
+

case when @fetchCompletionDetails = 1 then
','+IIF(@journeyId is not null ,('(CAST(CompletionCount AS decimal(18,2))/(select count(1) from #tblFilteredModuleIds)*100) as '),'AvgCompletionPercentage as ') + @aliasAvgCompletionPercentage + ',
CompletionCount as ' + @aliasCompletionCount +
CASE WHEN @journeyId IS NOT NULL THEN
''
ELSE 
',CompletionRatio as ' + @aliasCompletionRatio 
END
else
''
end
+
case when @fetchAssesmentDetail = 1 then
',' +
'AssesmentCount as ' + @aliasAssesmentCount +
IIF(@journeyId IS NULL,',PassCount as ' + @aliasPassCount,'') +','+
IIF(@journeyId IS NOT NULL,'CASE WHEN AssesmentCount > 0 THEN CAST((CAST(PassCount AS FLOAT) / CAST(AssesmentCount AS FLOAT)) * 100 AS DECIMAL(18,2)) ELSE 0 END as '+@aliasPassCountPercent+',','')
+'AverageScore as ' + @aliasAverageScore
+ IIF(@fetchAssesmentResult = 1, ',AssesmentResult as ' + @aliasAssesmentResult,'')
else
''
end
+ IIF(@ManagerColumnName is not null, ',' + @ManagerColumnName,'') 
+ IIF(@fetchUdfDetails = 1, ',' + @UdfSummaryColumnName,'') 
+ ' FROM  #tblPaginatedUserIds
inner join Users on  #tblPaginatedUserIds.User_Id = Users.User_Id
inner join #tblModuleAudienceDetailsByUserId on Users.User_Id = #tblModuleAudienceDetailsByUserId.User_Id
' + IIF(@fetchSkillCount = 1, 'LEFT JOIN #tblUserSkillDetails on Users.User_Id = #tblUserSkillDetails.User_Id','') + '
' + IIF(@ManagerColumnName is not null, 'LEFT JOIN #tblUserManagerDetails on Users.User_Id = #tblUserManagerDetails.User_Id','') + '
' + IIF(@fetchUdfDetails = 1 , 'LEFT JOIN UDF_Summary on Users.User_Id = UDF_Summary.User_Id','') + '
' + IIF(@fetchAssesmentDetail = 1 , 'LEFT JOIN #tblUserAssesmentCount ON Users.User_Id = #tblUserAssesmentCount.User_Id','') + '
' + IIF(@fetchAssesmentDetail = 1 , 'LEFT JOIN #tblModuleAssesmentDetail ON Users.User_Id = #tblModuleAssesmentDetail.User_Id','') + '
' + IIF(@fetchAssesmentResult = 1 , 'LEFT JOIN #tblModuleAssesmentResult ON Users.User_Id = #tblModuleAssesmentResult.User_Id','') + '
' + IIF(@fetchParticipationDetails = 1 , 'LEFT JOIN #tblModuleParticipationCount ON Users.User_Id = #tblModuleParticipationCount.User_Id','') + '
'
+
'
order by ' + ISNULL(@orderBy,'UserName') + ' '  + ISNULL(@orderByType,'asc ') + '

'


EXEC(@Query)




END
GO



CREATE OR ALTER  PROCEDURE [dbo].[GetLearnerModuleAnalytics]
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
	@fetchJourneySpecificDetails BIT = 0
AS

BEGIN

--DROP TABLE IF EXISTS #tblUserManagerDetails
--DROP TABLE IF EXISTS #tblFilteredUserIds
--DROP TABLE IF EXISTS #tblFilteredModuleIds
--DROP TABLE IF EXISTS #tblActivityScoresView
--DROP TABLE IF EXISTS #tblModuleDetails
--DROP TABLE IF EXISTS #tblFilteredModuleAndUserIds
--DROP TABLE IF EXISTS #tblFilteredModuleAndUserIdsWithDuplicates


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

DECLARE @ManagerColumnName AS NVARCHAR(MAX)
DECLARE @ManagerTableColumns AS NVARCHAR(MAX)
DECLARE @SelectColumns NVARCHAR(MAX) 

DECLARE @enableSessionsForBatches BIT
DECLARE @externalTrainingEnabled BIT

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
declare @aliasSkillName varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'SkillName','[' + @skillTerminology + ' Name]')
declare @aliasAssesmentCount varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'AssesmentCount','[Assessment Count]')
declare @aliasPassCount varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'PassCount','[Pass Count]')
declare @aliasAverageScore varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'AverageScore','[Average Score]')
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
declare @aliasJourneyName varchar(50) = IIF(ISNULL(@isReport,0) = 0, 'JourneyName','[' + @journeyTerminology + ' Name]')
declare @aliasCostPerLearner varchar(50) = IIF(ISNULL(@isReport,0) = 0, 'CostPerLearner','[Batch Cost]')
SET @timezoneOffsetInMins = @timezoneOffsetInMins * -1

IF @fetchUdfDetails = 1
BEGIN
	SELECT @UdfSummaryColumnName = ISNULL(@UdfSummaryColumnName + ',','') 
		   + columnName
	FROM (SELECT Field_Id, case when Field_Type = 'String' then 'Field_Value_' + cast(Field_ID as varchar(10)) else 'List_Item_Value_' + cast(Field_ID as varchar(10)) end + ' as [' +  IIF(ISNULL(@isReport,0) = 0, REPLACE(Field_Name,' ','_'),Field_Name) + ']' as columnName FROM Organisation_Meta_Data_Definitions) AS columnNames
END

IF @fetchManagerDetails = 1
BEGIN
	SELECT @ManagerColumnName= ISNULL(@ManagerColumnName + ',','') 
		   + QUOTENAME(Manager_Type_Name)
	FROM (SELECT DISTINCT case when ISNULL(@isReport,0) = 0 then REPLACE(Manager_Type_Name,' ','_') else Manager_Type_Name end as Manager_Type_Name,Manager_Type_Id FROM Manager_Type_Definitions) AS columnNames;


	SELECT @ManagerTableColumns= ISNULL(@ManagerTableColumns + ',','') 
		   + columnName
	FROM (SELECT DISTINCT QUOTENAME(case when ISNULL(@isReport,0) = 0 then REPLACE(Manager_Type_Name,' ','_') else Manager_Type_Name end) + ' VARCHAR(1000)' as columnName,Manager_Type_Id FROM Manager_Type_Definitions) AS columnNames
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
Journey_Modules.Module_Id,
Journey_Name,
JOURNEY_USERS.User_Id
from Learner_Journeys
INNER JOIN Journey_Modules ON Journey_Modules.Journey_Id =  Learner_Journeys.Journey_Id
INNER JOIN JOURNEY_USERS ON  Learner_Journeys.Journey_Id = JOURNEY_USERS.Journey_Id
INNER JOIN #tblFilteredModuleIds ON #tblFilteredModuleIds.Module_Id = Journey_Modules.Module_Id
INNER JOIN #tblFilteredUserIds ON #tblFilteredUserIds.User_Id = JOURNEY_USERS.User_Id
where Learner_Journeys.Journey_Id in (SELECT value FROM STRING_SPLIT( @journeyIds,','))
--SELECT
--#tblFilteredModuleIds.Module_Id,
--Journey_Name = STUFF(SELECT ',',Journey_Name FROM Learner_Journeys WHERE Journey_Id IN (SELECT JOURNEY_ID from JOURNEY_MODULES WHERE JOURNEY_MODULES.Module_Id = #tblFilteredModuleIds.Module_Id), 1, 2, '')
--FROM #tblFilteredModuleIds
--GROUP BY #tblFilteredModuleIds.Module_Id
END


IF @ManagerColumnName IS NOT NULL
BEGIN

	SET @Query = 'ALTER TABLE #tblUserManagerDetails ADD ' + @ManagerTableColumns

	EXEC(@Query)

	SET @Query =
	N'
		insert into #tblUserManagerDetails
		select * from
		(
			select 
			Users.User_Id,
			case when ' + cast(ISNULL(@isReport,0) as varchar(1)) + ' = 0 then REPLACE(Manager_Type_Name,'' '',''_'') else Manager_Type_Name end as Manager_Type_Name,		
			(
				select (First_Name + '' '' + Last_Name) from Users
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
		) as PivotTable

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



SET @SelectColumns = N'
' + IIF(@fetchTotalCount = 1 and ISNULL(@isReport,0) = 0, 'TotalCount as ' + @aliasTotalCount + ',','') + '
' + IIF(ISNULL(@isReport,0) = 0,'Users.User_Id as UserId,','') + '
User_Name as ' + @aliasUserName + ',
(First_Name + '' '' + Last_Name) as ' + @aliasUserDisplayName + ',
Email,
case when User_Status = 1 then ''Active'' when User_Status = 2 then ''Inactive'' when User_Status = 3 then ''Locked'' else ''Active'' end as ' + @aliasUserStatus + ','
+ IIF(@fetchModuleSpecificDetails = 1 AND @fetchJourneySpecificDetails = 1,'Journey_Name as ' + @aliasJourneyName+',','') +
+IIF(ISNULL(@isReport,0) = 0, 'Modules.Module_Id as ModuleId,','') + '
Module_Name as ' + @aliasModuleName + ',
' + IIF(@fetchModuleSpecificDetails = 1, '#tblModuleDetails.Module_Type as ' + @aliasModuleType + ',' + IIF(ISNULL(@isReport,0) = 0, '#tblModuleDetails.Module_Type_Id as ' + @aliasModuleTypeId + ',' + 'Partner_Id as PartnerId,','')  + IIF(@journeyId IS NULL,'Primary_Tag as ' + @aliasPrimaryTag + ',Secondary_Tag as ' + @aliasSecondaryTag + ',',''),'') + '
' + IIF(@fetchModuleSpecificDetails = 1 AND @journeyId IS NULL, 
'case when Modules.Module_Type = 1 or Modules.Module_Type = 3 then NULLIF(Module_Est_Time,0) 
when Modules.Module_Type = 4 and Audience_Metadata is not null and Audience_Metadata <> '''' and ISJSON(Audience_Metadata) > 0 then NULLIF(dbo.GetEstimatedDurationForClassroom(Modules.Module_Id,cast(ISNULL(JSON_VALUE(Audience_Metadata,''$.batchId''),0) as int),''' + @timeZone + ''',' + cast(@fullDayHours as varchar(10)) + '),0)
when Modules.Module_Type = 2 and Module_Metadata is not null and Module_Metadata <> '''' and ISJSON(Module_Metadata) > 0 then NULLIF(cast(COALESCE(JSON_VALUE(Module_Metadata,''$.actualSessionDuration''),JSON_VALUE(Module_Metadata,''$.sessionDuration'')) as decimal(18,2)),0)
else null end as ' + @aliasEstimatedDuration + ',','') 
 + IIF(@fetchModuleSpecificDetails = 1 AND @journeyId IS NULL, 
 'case 
 when Modules.Module_Type = 1 AND Cumulative_Time_Spent > 0 AND Module_Est_Time > 0 AND Cumulative_Time_Spent > (2 * Module_Est_Time) THEN (2 * Module_Est_Time)    
 when Modules.Module_Type = 1 or Modules.Module_Type = 2 then NULLIF(Cumulative_Time_Spent,0)
 when Modules.Module_Type = 4 and Audience_Metadata is not null and Audience_Metadata <> '''' and ISJSON(Audience_Metadata) > 0 and Is_Complete = 1 then NULLIF(dbo.GetCumulativeTimeSpentForClassroom(Modules.Module_Id,cast(ISNULL(JSON_VALUE(Audience_Metadata,''$.batchId''),0) as int),Users.User_Id,''' + @timeZone + ''',' + cast(@fullDayHours as varchar(10)) + ',null,null),0)
 when Modules.Module_Type = 3 and Cumulative_Time_Spent > 0 then Cumulative_Time_Spent 
 when Modules.Module_Type = 3 and Module_Est_Time > 0 and Completion_Percentage > 0 then cast((Module_Est_Time * Completion_Percentage) / 100 as int)
 else null end as ' + @aliasTimeSpent + ',','') 
 + IIF(ISNULL(@isReport,0) = 0, 'Enrollment_Type as EnrollmentType,','')
+IIF(@journeyId IS NULL,'(
	case
		when Enrollment_Type = 1 then ''Push Enrollment''
		when Enrollment_Type = 2 then ''Self Enrollment''
		when Enrollment_Type = 3 then ''Manager Enrolled''
	end
) as ' + @aliasEnrollmentTypeDescription + ',','')
+IIF(@journeyId IS NULL,'(
	case when (Is_Complete = 1 and Completion_Percentage > 0)
	then ''Completed''
	when (Is_Complete = 0 and Completion_Percentage > 0 and  Completion_Percentage < 100)
	then ''In Progress''
	else
	''Not Started''
	end
) 
as ' + @aliasModuleStatus + ',','')
 + IIF(@fetchCompletionDetails = 1, 'Completion_Percentage as ' + @aliasCompletionPercentage + ',','') + '
' + IIF(ISNULL(@isReport,0) = 0, 'Module_LessonId as ModuleLessonId,','') + '
Published_On as ' + @aliasPublishedOn + ',
' + IIF(@fetchActivityAnalytics = 1, 'case when Modules.Module_Type = 1 and (Is_Complete = 1 or Completion_Percentage > 0) then ISNULL(Started_On,Published_On) when Modules.Module_Type = 1 and Is_Complete = 0 and Completion_Percentage = 0 then null else Started_On end as ' + @aliasStartedOn + ',','') + '
' + IIF(@fetchCompletionDetails = 1, 'Completed_On as ' + @aliasCompletedOn + ',','') + '
' + IIF(@fetchLastAccessedOn = 1 AND @journeyId IS NULL, 'case when Modules.Module_Type = 1 and Is_Complete = 1 then ISNULL(Latest_Activity_On,Completed_On) else Latest_Activity_On end as ' + @aliasLatestActivityOn + ',','') + '
' + IIF(@fetchCompletionDetails = 1 AND @journeyId IS NULL, IIF(ISNULL(@isReport,0) = 0, 'Is_Complete as ' + @aliasIsComplete + ',','case when Is_Complete = 1 then ''Yes'' else ''No'' end as ' + @aliasIsComplete + ','),'') + '
' + IIF(ISNULL(@isReport,0) = 0, 'Programs.Program_Id as ProgramId,','') + '
' + IIF(@journeyId IS NULL,'Program_Name as ' + @aliasProgramName+',','') + '
' + IIF(ISNULL(@isReport,0) = 0, 'Skills.Skill_Id as SkillId,','') + '
Skill_Name as ' + @aliasSkillName + '
' + IIF(@fetchAssesmentDetail = 1, ',AssesmentCount as ' + @aliasAssesmentCount + ',PassCount as ' + @aliasPassCount + ',AverageScore as ' + @aliasAverageScore  + IIF(@fetchAssesmentResult = 1, ',AssesmentResult as ' + @aliasAssesmentResult,''),'') + '
' + IIF(@fetchIltDetails = 1, ',Attendance,Comments,PreRead as ' + @aliasPreRead + ',InclassMaterial as ' + @aliasInclassMaterial + ',PostRead as ' + @aliasPostRead + ',Survey,Batch_Name as ' + @aliasBatchName + ',Batch_Start_Date as ' + @aliasBatchStartDate + ',Batch_End_Date as ' + @aliasBatchEndDate + ',CostPerLearner as '+ @aliasCostPerLearner +',Instructors,InstructorIds as '+@aliasInstructorUserIds,'') + '
' + IIF(@fetchIltDetails = 1 and @externalTrainingEnabled = 1, ',ILTModuleType as ' + @aliasILTModuleType,'') + '
' + IIF(@fetchIltDetails = 1 and @enableSessionsForBatches = 1, ',TotalSessions as ' + @aliasTotalSessions + ',SessionsAttended as ' + @aliasSessionsAttended,'') + '
' + IIF(@fetchUdfDetails = 1, ',' + @UdfSummaryColumnName,'') + '
' + IIF(@ManagerColumnName is not null, ',' + @ManagerColumnName,'') + '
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
		(Latest_Activity_On >= ''' + cast(@fromTimePeriod as varchar(100)) + ''' and Latest_Activity_On <= ''' + cast(@toTimePeriod as varchar(100)) + ''')
	) 
	and ','')
	+ IIF(@fromTimePeriod is not null and @toTimePeriod is null, '
	(
		Published_On >= ''' + cast(@fromTimePeriod as varchar(100)) + '''
		or 
		Completed_On >= ''' + cast(@fromTimePeriod as varchar(100)) + ''' 
		or 
		Latest_Activity_On >= ''' + cast(@fromTimePeriod as varchar(100)) + '''
	) 
	and ','')
	+ IIF(@toTimePeriod is not null and @fromTimePeriod is null, '
	(
		Published_On <= ''' + cast(@toTimePeriod as varchar(100)) + '''
		or 
		Completed_On <= ''' + cast(@toTimePeriod as varchar(100)) + '''
		or 
		Latest_Activity_On <= ''' + cast(@toTimePeriod as varchar(100)) + '''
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
	STRING_AGG(First_Name + '' '' + Last_Name,'','') as Instructors,
	STRING_AGG(User_Name,'','') as InstructorIds
	from Module_Batches
	inner join Classroom_Module_Users on Module_Batches.Module_Id = Classroom_Module_Users.Module_Id and Module_Batches.Batch_Id = Classroom_Module_Users.Batch_Id and Classroom_Module_Users.User_Id = Module_Audiences.User_Id
	left join Module_Batch_Instructors on Module_Batches.Batch_Id  = Module_Batch_Instructors.Batch_Id
	left join Users on Module_Batch_Instructors.Instructor_User_Id = Users.User_Id
	where 
	Classroom_Module_Users.Module_Id = Module_Audiences.Module_Id and Classroom_Module_Users.User_Id = Module_Audiences.User_Id and Classroom_Module_Users.Batch_Id = iltDetails.Batch_Id
	group by Module_Batches.Batch_Id,Batch_Name,Batch_Start_Date,Batch_End_Date,Batch_MetaData
) batchDetails '

END


SET @Query = N'
insert into #tblFilteredModuleAndUserIdsWithDuplicates
select User_Id,Module_Id,TotalCount
from
(
	SELECT  
	Users.User_Id,
	Modules.Module_Id,
	' + IIF(@fetchTotalCount = 1 and ISNULL(@isReport,0) = 0, 'COUNT(1) OVER() as TotalCount,','null as TotalCount,') + '
	' + (select TOP 1 Item from UTIL_SplitString(@SelectColumns,',') where Item like '%' + ISNULL(@orderBy,'User_Name') + '%') + '
	FROM #tblFilteredUserIds
	INNER JOIN Users on #tblFilteredUserIds.User_Id = Users.User_Id
	inner join Module_Audiences on Module_Audiences.User_Id = #tblFilteredUserIds.User_Id 
	INNER JOIN #tblFilteredModuleIds on Module_Audiences.Module_ID = #tblFilteredModuleIds.Module_ID 
	INNER JOIN Modules on Module_Audiences.Module_ID = Modules.Module_ID
	' + IIF(@fetchModuleSpecificDetails = 1, 'INNER JOIN #tblModuleDetails on Modules.Module_ID = #tblModuleDetails.Module_ID','') + '
	' + IIF(@fetchModuleSpecificDetails = 1 AND  @fetchJourneySpecificDetails = 1,'INNER JOIN #tblModuleJourneyNames on #tblModuleDetails.Module_ID = #tblModuleJourneyNames.Module_Id AND #tblModuleJourneyNames.User_Id = #tblFilteredUserIds.User_Id','') + '
	INNER JOIN Skills on Modules.Skill_Id = Skills.Skill_Id
	INNER JOIN Programs on Skills.Program_Id = Programs.Program_Id
	INNER JOIN Constants_Module_Types on Modules.Module_Type = Constants_Module_Types.Type_Id
	' + IIF(@fetchUdfDetails = 1, 'LEFT JOIN UDF_Summary on #tblFilteredUserIds.User_Id = UDF_Summary.User_Id','') + '
	' + IIF(@ManagerColumnName is not null, 'LEFT JOIN #tblUserManagerDetails on #tblFilteredUserIds.User_Id = #tblUserManagerDetails.User_Id','') + '
	left join Module_AccessDetails_View on Module_Audiences.Module_Id = Module_AccessDetails_View.Module_Id and Module_Audiences.User_Id = Module_AccessDetails_View.User_Id
	' + case when @fetchAssesmentDetail = 1 then
	'OUTER APPLY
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
		LEFT JOIN #tblActivityScoresView  ON Module_Activities_Mapping.Activity_ID = #tblActivityScoresView.activityId AND Module_Audiences.User_ID = #tblActivityScoresView.UserId
		where Module_Id = Modules.Module_Id
		group by Module_Id
	) activityDetail '
	else
	' '
	end
	
	+
	@iltDetailsQuery + @iltActivityDetailsQuery + @batchDetailsQuery
	+
	@moduleAudienceFilter
	+
	' order by [' + ISNULL(@orderBy,'User_Name') + '] '  + ISNULL(@orderByType,'Asc') + IIF(@orderBy <> 'UserDisplayName', ',(First_Name + '' '' + Last_Name) ','') + '
	OFFSET ' + ISNULL(cast(@offset as varchar(20)),'0') + ' ROWS 
	FETCH NEXT ' +ISNULL(cast(@fetchCount as varchar(20)),'2000000000')  + ' ROWS ONLY
)a
'

EXEC(@Query)

insert into #tblFilteredModuleAndUserIds
select distinct * from #tblFilteredModuleAndUserIdsWithDuplicates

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
SET @SelectColumns = REPLACE(@SelectColumns,'Latest_Activity_On','CAST(SWITCHOFFSET(Latest_Activity_On,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS DATETIME)')


SET @Query = N'
SELECT  
' + @SelectColumns + '
FROM #tblFilteredModuleAndUserIds
INNER JOIN Users on #tblFilteredModuleAndUserIds.User_Id = Users.User_Id
inner join Module_Audiences on #tblFilteredModuleAndUserIds.User_Id = Module_Audiences.User_Id  and #tblFilteredModuleAndUserIds.Module_ID = Module_Audiences.Module_Id
INNER JOIN Modules on #tblFilteredModuleAndUserIds.Module_ID = Modules.Module_ID
' + IIF(@fetchModuleSpecificDetails = 1, 'INNER JOIN #tblModuleDetails on #tblFilteredModuleAndUserIds.Module_ID = #tblModuleDetails.Module_ID','') + '
' + IIF(@fetchModuleSpecificDetails = 1 AND  @fetchJourneySpecificDetails = 1,'INNER JOIN #tblModuleJourneyNames on #tblModuleDetails.Module_ID = #tblModuleJourneyNames.Module_Id AND #tblModuleJourneyNames.User_Id = #tblFilteredModuleAndUserIds.User_Id','') + '
INNER JOIN Skills on Modules.Skill_Id = Skills.Skill_Id
INNER JOIN Programs on Skills.Program_Id = Programs.Program_Id
INNER JOIN Constants_Module_Types on Modules.Module_Type = Constants_Module_Types.Type_Id
' + IIF(@fetchUdfDetails = 1, 'LEFT JOIN UDF_Summary on #tblFilteredModuleAndUserIds.User_Id = UDF_Summary.User_Id','') + '
' + IIF(@ManagerColumnName is not null, 'LEFT JOIN #tblUserManagerDetails on #tblFilteredModuleAndUserIds.User_Id = #tblUserManagerDetails.User_Id','') + '
left join Module_AccessDetails_View on Module_Audiences.Module_Id = Module_AccessDetails_View.Module_Id and Module_Audiences.User_Id = Module_AccessDetails_View.User_Id
' + case when @fetchAssesmentDetail = 1 then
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


CREATE OR ALTER PROCEDURE Evaluations_GetEvaluationResponsesByUserForEntity
	@entityId INT,
	@runEntityId INT,
	@timezoneOffsetInMins INT
AS
BEGIN

--DROP TABLE IF EXISTS #tblResponses

DECLARE @Questions NVARCHAR(MAX)
DECLARE @QuestionsAlias NVARCHAR(MAX)
DECLARE @QuestionsColumn NVARCHAR(MAX)
DECLARE @UdfSummaryColumnName AS NVARCHAR(MAX)
DECLARE @Query NVARCHAR(MAX)
DECLARE @evaluationId INT
DECLARE @evaluationRunId INT
DECLARE @moduleHasBatch BIT

CREATE TABLE #tblResponses
(
	User_Id INT,
	Evaluation_Run_Id INT
)

SET @evaluationId = (select Evaluation_Id from Evaluations where Evaluation_Entity_Id = @entityId)
SET @evaluationRunId = (select Evaluation_Run_Id from Evaluation_Runs where Evaluation_Id = @evaluationId and Evaluation_Run_Entity_Id = @runEntityId)
SET @moduleHasBatch = 
(
	select TOP 1 cast(1 as BIT) from Evaluations
	inner join Module_Batches on Evaluations.Evaluation_Entity_Id = Module_Batches.Module_Id
	where Evaluation_Entity_Id = @entityId and Evaluation_Type = 1
)
SET @timezoneOffsetInMins = @timezoneOffsetInMins * -1

SELECT @UdfSummaryColumnName = ISNULL(@UdfSummaryColumnName + ',','') 
+ columnName
FROM (SELECT Field_Id, case when Field_Type = 'String' then 'Field_Value_' + cast(Field_ID as varchar(10)) else 'List_Item_Value_' + cast(Field_ID as varchar(10)) end + ' as [' +  Field_Name + ']' as columnName FROM Organisation_Meta_Data_Definitions) AS columnNames


SELECT @Questions= ISNULL(@Questions + ',','') 
+ QUOTENAME(Evaluation_Question_Id)
FROM (SELECT DISTINCT Evaluation_Question_Id FROM Evaluation_Questions where Evaluation_Id = @evaluationId) AS columnNames ORDER BY Evaluation_Question_Id;

SELECT @QuestionsAlias= ISNULL(@QuestionsAlias + ',','') 
+ EvaluationQuestion			
FROM (SELECT DISTINCT CONCAT(QUOTENAME(Evaluation_Question_Id),' as ',QUOTENAME(CONCAT(ROW_NUMBER() OVER (ORDER BY Evaluation_Question_Id),'. ',cast(Evaluation_Question as nvarchar(100))))) as EvaluationQuestion,Evaluation_Question_Id FROM Evaluation_Questions where Evaluation_Id = @evaluationId) AS columnNames ORDER BY Evaluation_Question_Id;

SELECT @QuestionsColumn= ISNULL(@QuestionsColumn + ',','') 
+ columnName
FROM (SELECT DISTINCT QUOTENAME(Evaluation_Question_Id) + ' NVARCHAR(MAX)' as columnName,Evaluation_Question_Id FROM Evaluation_Questions where Evaluation_Id = @evaluationId) AS columnNames ORDER BY Evaluation_Question_Id

SET @Query = 'ALTER TABLE #tblResponses ADD ' + @QuestionsColumn

EXEC(@Query)

SET @Query = 
N'
insert into #tblResponses
select
*
from
(
select 
Evaluator_User_Id,
Evaluation_Run_Id,
Question.Evaluation_Question_Id as Question,
case
when Question.Evaluation_Question_Type = 1 then convert(nvarchar,convert(DOUBLE PRECISION,Evaluation_Responses.Points))
when Question.Evaluation_Question_Type = 2 then case when Yes_Or_No = 1 then ''Yes'' else ''No'' end
when Question.Evaluation_Question_Type = 3 then 
case when ISJSON(Choice) > 0 THEN
CASE WHEN ''Others'' IN ( SELECT value FROM OPENJSON(Choice,''$''))  
	THEN
	(select STRING_AGG([value],'','') from OPENJSON(Choice)) +'' - '' + [Response_Text]
	ELSE
	(select STRING_AGG([value],'','') from OPENJSON(Choice))
	END
ELSE
	Choice
END
when Question.Evaluation_Question_Type = 4 then Response_Text
end
as UserResponse
from Evaluations 
inner join Evaluation_Questions Question on Evaluations.Evaluation_Id = Question.Evaluation_Id
left join Evaluation_Responses on Evaluations.Evaluation_Id = Evaluation_Responses.Evaluation_Id and Question.Evaluation_Question_Id = Evaluation_Responses.Evaluation_Question_Id

where 
Evaluation_Entity_Id = ' + cast(@entityId as VARCHAR(50)) + ' 
' + IIF(@runEntityId is not null, ' and Evaluation_Run_Id = ' + cast(@evaluationRunId as VARCHAR(50)) ,'') + '

)sourceTable
PIVOT
(
	MAX(UserResponse) FOR Question in (' + @Questions + ')
)pivotTable
'

EXEC(@Query)


SET @Query = 
N'
select 
User_Name as [User Id],
CONCAT(First_Name,'' '',Last_Name) as [User Name],
' + IIF(ISNULL(@moduleHasBatch,0) = 1, ' Batch_Name as [Batch Name],CAST(SWITCHOFFSET(Batch_Start_Date,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS DATETIME) as [Batch Start Date],CAST(SWITCHOFFSET(Batch_End_Date,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS DATETIME) as [Batch End Date],Instructors,' ,'') + '
' + REPLACE(REPLACE(@QuestionsAlias, CHAR(10),''),CHAR(13),'') + ',
' + @UdfSummaryColumnName + '
from
#tblResponses
inner join Users on #tblResponses.User_Id = Users.User_Id
' + 

case when ISNULL(@moduleHasBatch,0) = 1
then
'inner join Evaluation_Runs on  #tblResponses.Evaluation_Run_Id = Evaluation_Runs.Evaluation_Run_Id
inner join Module_Batches on Evaluation_Runs.Evaluation_Run_Entity_Id = Module_Batches.Batch_Id and Module_Batches.Module_Id = ' + cast(@entityId as VARCHAR(50)) + '
cross apply
(
	select
	STRING_AGG(First_Name + '' '' + Last_Name,'','') Instructors
	from Module_Batch_Instructors
	inner join Users on Module_Batch_Instructors.Instructor_User_Id = Users.User_Id
	where Module_Id = Module_Batches.Module_Id and
	Batch_Id = Module_Batches.Batch_Id
)  as Instructors
'
else
''
end
 + '
left join UDF_Summary on Users.User_Id = UDF_Summary.User_Id
ORDER BY CONCAT(First_Name,'' '',Last_Name)
'

EXEC(@Query)


END

GO


SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO

-- =============================================
-- Author:      Arun Jayaraman
-- Create Date: 22nd March 2021
-- Description: Gets max between two values
-- =============================================
CREATE OR ALTER FUNCTION [dbo].[MaxOfTwo]
(
    -- Add the parameters for the function here
    @value1 bigint,
	@value2 bigint
)
RETURNS int
AS
BEGIN
	IF @value1 > @value2 
		RETURN @value1
	RETURN ISNULL(@value2, @value1)
END
GO




SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO

-- =============================================
-- Author:      Arun Jayaraman
-- Create Date: 22nd March 2021
-- Description: Gets min between two values
-- =============================================
CREATE OR ALTER FUNCTION [dbo].[MinOfTwo]
(
    -- Add the parameters for the function here
    @value1 bigint,
	@value2 bigint
)
RETURNS bigint
AS
BEGIN
	IF @value2 < @value1 
		RETURN @value2
	RETURN ISNULL(@value1, @value2)
END
GO




IF COL_LENGTH('Artifacts', 'Artifact_Name') IS NULL
BEGIN
    Alter table Artifacts add Artifact_Name nvarchar(500) null;
END
GO

IF COL_LENGTH('Artifacts_DELETED', 'Artifact_Name') IS NULL
BEGIN
    Alter table Artifacts_DELETED add Artifact_Name nvarchar(500) null;
END
GO


-- Add new setting to enable/disable Go1
declare @isGo1Available bit = iif(exists (select top 1 1 from MOOC_Partners where ISJSON(Meta_Data) = 1 and JSON_VALUE(Meta_Data, '$.isGoOneModule') = 'true'), 1, 0);
Update Application_Settings set Setting_Value = JSON_MODIFY(Setting_Value,'$.webEntitlements.isGo1Enabled ',@isGO1Available) where Setting_Id = 33
GO


SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO


-- ========================================================
-- Author:      Arun Jayaraman
-- Create Date: 22nd March 2021
-- Description: Gets learner time spent detailed analytics 
-- ========================================================
CREATE OR ALTER PROCEDURE [dbo].[GetLearnerTimeSpentDetailedAnalytics]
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
	@moduleType INT,
	@activityType INT,
	@orderBy NVARCHAR(50),
	@orderByType NVARCHAR(50),
	@fromTimePeriod DATETIME,
	@toTimePeriod DATETIME,
	@searchText NVARCHAR(150),
	@isReport BIT,
	@includeTotalCount BIT
)
AS
BEGIN
	set @fromTimePeriod = ISNULL(@fromTimePeriod, DATEADD(DAY, -30, GETUTCDATE()));
	set @toTimePeriod = ISNULL(@toTimePeriod, GETUTCDATE());

	declare @udfSummaryColumnName nvarchar(max);
	declare @subAdminFilter nvarchar(max);
	declare @artifactQuery nvarchar(max);
	declare @iltQuery nvarchar(max);
	declare @iltPrePostQuery nvarchar(max);
	declare @spQuery nvarchar(max);
	declare @moocQuery nvarchar(max);
	declare @whereQuery nvarchar(max) = '';
    declare @query nvarchar(max) = '';
	declare @userDetailsColumns nvarchar(max) = '';
	declare @dummySelectQuery nvarchar(max) = '';

	declare @isArtifactAvailable bit = iif(exists (select 1 from Application_Settings where Setting_Id = 44 and JSON_VALUE(Setting_Value, '$.artifactModuleConfig.enabled') = 'true'), 1, 0);

	declare @moduleTerminology VARCHAR(300) = (select SingularForm from Terminology_View where ItemIdentifier = 'term_module' and Language = 'en')
	declare @artifactTerminology VARCHAR(300) = (select SingularForm from Terminology_View where ItemIdentifier = 'term_artefact' and Language = 'en')
	declare @spTerminology VARCHAR(300) = (select SingularForm from Terminology_View where ItemIdentifier = 'term_selfpaced_module' and Language = 'en')
	declare @iltTerminology VARCHAR(300) = (select SingularForm from Terminology_View where ItemIdentifier = 'term_classroom_module' and Language = 'en')  
	declare @moocTerminology VARCHAR(300) = (select SingularForm from Terminology_View where ItemIdentifier = 'term_mooc_module' and Language = 'en')  
	declare @batchTerminology VARCHAR(300) = 'Batch'  

	declare @activityTypeHeaderAlias VARCHAR(300) = iif(@isReport = 1, '[Activity Type]', 'activityType')
	declare @activityNameHeaderAlias VARCHAR(300) = iif(@isReport = 1, '[Activity Name]', 'activityName')
	declare @moduleTypeHeaderAlias VARCHAR(300) = iif(@isReport = 1, '[' + @moduleTerminology + ' Type]', 'moduleType')
	declare @moduleNameHeaderAlias VARCHAR(300) = iif(@isReport = 1, '[' + @moduleTerminology + ' Name]', 'moduleName')
	declare @languageHeaderAlias VARCHAR(300) = iif(@isReport = 1, '[Language]', 'language')

	SELECT @udfSummaryColumnName = ISNULL(@udfSummaryColumnName + ',','') 
		   + columnName
	FROM (SELECT Field_Id, case when Field_Type = 'String' then 'Field_Value_' + cast(Field_ID as varchar(10)) else 'List_Item_Value_' + cast(Field_ID as varchar(10)) end + ' as [' + IIF(ISNULL(@isReport,0) = 0, REPLACE(Field_Name,' ','_'),Field_Name) + ']' as columnName FROM Organisation_Meta_Data_Definitions) AS columnNames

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

	if ISNULL(@searchText, '') <> ''
		set @whereQuery += iif(@whereQuery <> '', ' and ', '') + N' 
		(
			Users.First_Name like ''%' + @searchText + '%''
			or Users.Last_Name like ''%' + @searchText + '%''
			or Users.User_Name like ''%' + @searchText + '%''
			or Users.Email like ''%' + @searchText + '%''
		)
		'

	set @userDetailsColumns = N'
		Users.User_Name ' + iif(@isReport = 1, '[User ID]', 'userId') + ',
		Users.First_Name + '' '' + Users.Last_Name ' + iif(@isReport = 1, '[User Name]', 'userName') + ',
		Users.Email ' + iif(@isReport = 1, '[Email]', 'email') + ',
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
		end as ' + iif(@isReport = 1, '[User Status]', 'userStatus') + '
	'

	set @dummySelectQuery = N' 
		select top 0 
			' + @userDetailsColumns + ',
			null ' + @languageHeaderAlias + ',
			null ' + @activityTypeHeaderAlias + ',
			null ' + @activityNameHeaderAlias + ',
			null ' + @moduleTypeHeaderAlias + ',
			null ' + @moduleNameHeaderAlias + ',
			null timeSpent
			' + iif(isnull(@udfSummaryColumnName, '') <> '', ' , ' + @udfSummaryColumnName, '') + '
		from Users
		INNER JOIN UDF_Summary on Users.User_Id = UDF_Summary.User_Id
	'
	
	if @activityType is null and isnull(@moduleType, 5) = 5 and @isArtifactAvailable = 1
	begin
		set @artifactQuery = N'
			select 
				' + @userDetailsColumns + ',
				''English'' ' + @languageHeaderAlias + ',
				tmp.activityType ' + @activityTypeHeaderAlias + ',
				tmp.activityName ' + @activityNameHeaderAlias + ',
				tmp.moduleType ' + @moduleTypeHeaderAlias + ',
				tmp.moduleName ' + @moduleNameHeaderAlias + ',
				' + iif(@isReport = 1, 'iif(tmp.timeSpent < 1, ''< 1 Minute'', cast(tmp.timeSpent as nvarchar(150))) [Time Spent (mins)]', 'tmp.timeSpent') + '
				' + iif(isnull(@udfSummaryColumnName, '') <> '', ' , ' + @udfSummaryColumnName, '') + '
			from 
			(
				select 
					null activityType,
					null activityName,
					''' + @artifactTerminology + ''' moduleType,
					Artifacts.Artifact_Name moduleName,
					cast(
						dbo.MinOfTwo(
							sum(Learner_Artifact_Analytics.Time_Spent), 
							1.5 * max(Artifacts.Estimated_Duration_Seconds)
						) / 60.0 
					as decimal(18,2)) as timeSpent,
					Learner_Artifact_Analytics.User_Id
				from Learner_Artifact_Analytics
				INNER JOIN Artifacts on Learner_Artifact_Analytics.Artifact_Id = Artifacts.Artifact_Id
				where Learner_Artifact_Analytics.Viewed_On >= ''' + cast(@fromTimePeriod as varchar(100)) + '''
				and Learner_Artifact_Analytics.Viewed_On <= ''' + cast(@toTimePeriod as varchar(100)) + '''
				group by Artifacts.Artifact_Id, Artifacts.Artifact_Name, Learner_Artifact_Analytics.User_Id
			) as tmp
			INNER JOIN Users on tmp.User_Id = Users.User_Id
			INNER JOIN UDF_Summary on Users.User_Id = UDF_Summary.User_Id
			' + iif(@whereQuery <> '', ' where ', '') + @whereQuery + '
		'
	end
	else set @artifactQuery = @dummySelectQuery

	if isnull(@moduleType, 4) = 4 and isnull(@activityType, 0) <> 100
	begin
		set @iltPrePostQuery = N'
			select 
				' + @userDetailsColumns + ',
				tmp.language ' + @languageHeaderAlias + ',
				tmp.activityType ' + @activityTypeHeaderAlias + ',
				tmp.activityName ' + @activityNameHeaderAlias + ',
				tmp.moduleType ' + @moduleTypeHeaderAlias + ',
				tmp.moduleName ' + @moduleNameHeaderAlias + ',
				' + iif(@isReport = 1, 'iif(tmp.timeSpent < 1, ''< 1 Minute'', cast(tmp.timeSpent as nvarchar(150))) [Time Spent (mins)]', 'tmp.timeSpent') + '
				' + iif(isnull(@udfSummaryColumnName, '') <> '', ' , ' + @udfSummaryColumnName, '') + '
			from 
			(
				select  
					isnull(Constants_Language.Language_Name, ''English'') language,
					Constants_Activity_Types.Type_Name activityType,
					Activities.Activity_Name activityName,
					''' + @iltTerminology + ''' moduleType,
					Modules.Module_Name moduleName,
					cast(dbo.MinOfTwo(
						sum(DATEDIFF(second, Learner_Activity_Analytics.start_time, Learner_Activity_Analytics.end_time)), 
						(2 * MAX(Activities.Estimated_Duration))
					) / 60.0 as decimal(18,2)) timeSpent,
					Learner_Activity_Analytics.User_Id
				from Learner_Activity_Analytics
				inner join Module_Activities_Mapping on Module_Activities_Mapping.Activity_ID = Learner_Activity_Analytics.Activity_Id
				inner join Modules on Modules.Module_ID = Module_Activities_Mapping.Module_Id
				inner join Activities on Activities.Activity_ID = Learner_Activity_Analytics.Activity_Id
				inner join Constants_Activity_Types on Constants_Activity_Types.Type_Id = Activities.Activity_Type_Id
				left join Constants_Language on Constants_Language.Disprz_Language_Code = iif(isjson(Module_Activities_Mapping.Mapping_Meta_Data) = 1, json_value(Module_Activities_Mapping.Mapping_Meta_Data, ''$.contentLanguage''), null)
				where Learner_Activity_Analytics.start_time >= ''' + cast(@fromTimePeriod as varchar(100)) + '''
				and Learner_Activity_Analytics.start_time <= ''' + cast(@toTimePeriod as varchar(100)) + '''
				and Modules.Module_Type = 4 -- ILT
				' + iif(@activityType is not null, ' and Activities.Activity_Type_Id = ' + cast(@activityType as varchar(10)), '') + '
				group by Activities.Activity_Id, 
						 Constants_Activity_Types.Type_Name, 
						 Activities.Activity_Name, 
						 Modules.Module_Name, 
						 Learner_Activity_Analytics.User_Id,
						 Constants_Language.Language_Name
			) as tmp
			INNER JOIN Users on tmp.User_Id = Users.User_Id
			INNER JOIN UDF_Summary on Users.User_Id = UDF_Summary.User_Id
			' + iif(@whereQuery <> '', ' where ', '') + @whereQuery + '
		'
	end
	else set @iltPrePostQuery = @dummySelectQuery

	if isnull(@moduleType, 4) = 4 and isnull(@activityType, 101) = 101
	begin
		set @iltQuery = N'
			select 
				' + @userDetailsColumns + ',
				''English'' ' + @languageHeaderAlias + ',
				tmp.activityType ' + @activityTypeHeaderAlias + ',
				tmp.activityName ' + @activityNameHeaderAlias + ',
				tmp.moduleType ' + @moduleTypeHeaderAlias + ',
				tmp.moduleName ' + @moduleNameHeaderAlias + ',
				' + iif(@isReport = 1, 'iif(tmp.timeSpent < 1, ''< 1 Minute'', cast(tmp.timeSpent as nvarchar(150))) [Time Spent (mins)]', 'tmp.timeSpent') + '
				' + iif(isnull(@udfSummaryColumnName, '') <> '', ' , ' + @udfSummaryColumnName, '') + '
			from 
			(
				select 
					''' + @batchTerminology + ''' activityType,
					Module_Batches.Batch_Name activityName,
					''' + @iltTerminology + ''' moduleType,
					Modules.Module_Name moduleName,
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
				group by Modules.Module_Id, Modules.Module_Name, Module_Audiences.User_Id, Module_Batches.Batch_Name
			) as tmp
			INNER JOIN Users on tmp.User_Id = Users.User_Id
			INNER JOIN UDF_Summary on Users.User_Id = UDF_Summary.User_Id
			' + iif(@whereQuery <> '', ' where ', '') + @whereQuery + '
		'
	end
	else set @iltQuery = @dummySelectQuery

	if isnull(@moduleType, 1) = 1
	begin
		set @spQuery = N'
			select 
				' + @userDetailsColumns + ',
				tmp.language ' + @languageHeaderAlias + ',
				tmp.activityType ' + @activityTypeHeaderAlias + ',
				tmp.activityName ' + @activityNameHeaderAlias + ',
				tmp.moduleType ' + @moduleTypeHeaderAlias + ',
				tmp.moduleName ' + @moduleNameHeaderAlias + ',
				' + iif(@isReport = 1, 'iif(tmp.timeSpent < 1, ''< 1 Minute'', cast(tmp.timeSpent as nvarchar(150))) [Time Spent (mins)]', 'tmp.timeSpent') + '
				' + iif(isnull(@udfSummaryColumnName, '') <> '', ' , ' + @udfSummaryColumnName, '') + '
			from 
			(
				select
					isnull(Constants_Language.Language_Name, ''English'') language,
					case 
						when Document_Activity_Details.Activity_Id is not null then
							''Go1 Activity''
						else Constants_Activity_Types.Type_Name 
						end as activityType,
					Activities.Activity_Name activityName,
					''' + @spTerminology + ''' moduleType,
					Modules.Module_Name moduleName,
					cast(dbo.MinOfTwo(
						sum(DATEDIFF(second, Learner_Activity_Analytics.start_time, Learner_Activity_Analytics.end_time)), 
						2 * MAX(Activities.Estimated_Duration)
					) / 60.0 as decimal(18,2)) timeSpent,
					Learner_Activity_Analytics.User_Id
				from Learner_Activity_Analytics
				inner join Module_Activities_Mapping on  Module_Activities_Mapping.Activity_ID = Learner_Activity_Analytics.Activity_Id
				inner join Activities on Activities.Activity_Id = Learner_Activity_Analytics.Activity_Id
				inner join Constants_Activity_Types on Constants_Activity_Types.Type_Id = Activities.Activity_Type_Id
				inner join Modules on Modules.Module_ID = Module_Activities_Mapping.Module_Id
				left join Constants_Language 
					on Constants_Language.Disprz_Language_Code in (
						iif(isjson(Module_Activities_Mapping.Mapping_Meta_Data) = 1, json_value(Module_Activities_Mapping.Mapping_Meta_Data, ''$.contentLanguage''), null),
						iif(isjson(Modules.Module_Metadata) = 1, json_value(Modules.Module_Metadata, ''$.language''), null)
					)
				left join Document_Activity_Details on Document_Activity_Details.Activity_Id = Learner_Activity_Analytics.Activity_Id
					and Document_Activity_Details.file_extn=''zip''
					and isnumeric(substring(reverse(Original_File_Url), 4, charindex(''/'', reverse(Original_File_Url)) - 4)) = 1
				where Learner_Activity_Analytics.start_time >= ''' + cast(@fromTimePeriod as varchar(100)) + '''
				and Learner_Activity_Analytics.start_time <= ''' + cast(@toTimePeriod as varchar(100)) + '''
				and Modules.Module_Type=1 -- SP
				' + iif(
						@activityType is not null, 
						iif(
							@activityType = 100, 
							' and Document_Activity_Details.Activity_Id is not null '
							, ' and Document_Activity_Details.Activity_Id is null and Activities.Activity_Type_Id = ' + cast(@activityType as varchar(10))) 
					, '') + '
				group by Activities.Activity_ID, 
					Activities.Activity_Name, 
					Modules.Module_Name, 
					Learner_Activity_Analytics.User_Id, 
					Document_Activity_Details.Activity_Id,
					Constants_Activity_Types.Type_Name,
					Constants_Language.Language_Name
			) as tmp
			INNER JOIN Users on tmp.User_Id = Users.User_Id
			INNER JOIN UDF_Summary on Users.User_Id = UDF_Summary.User_Id
			' + iif(@whereQuery <> '', ' where ', '') + @whereQuery + '
		'
	end 
	else set @spQuery = @dummySelectQuery
	
	if isnull(@moduleType, 3) = 3 and @activityType is null
	begin
		set @moocQuery = N'
			select 
				' + @userDetailsColumns + ',
				tmp.language ' + @languageHeaderAlias + ',
				tmp.activityType ' + @activityTypeHeaderAlias + ',
				tmp.activityName ' + @activityNameHeaderAlias + ',
				tmp.moduleType ' + @moduleTypeHeaderAlias + ',
				tmp.moduleName ' + @moduleNameHeaderAlias + ',
				' + iif(@isReport = 1, 'iif(tmp.timeSpent < 1, ''< 1 Minute'', cast(tmp.timeSpent as nvarchar(150))) [Time Spent (mins)]', 'tmp.timeSpent') + '
				' + iif(isnull(@udfSummaryColumnName, '') <> '', ' , ' + @udfSummaryColumnName, '') + '
			from 
			(
				select
					isnull(Constants_Language.Language_Name, ''English'') language,
					null activityType,
					null activityName,
					''' + @moocTerminology + ''' moduleType,
					Modules.Module_Name moduleName,
					cast(case when Module_Audiences.Cumulative_Time_Spent > 0 then
							dbo.MinOfTwo(Module_Audiences.Cumulative_Time_Spent, 2 * Modules.Module_Est_Time)
						else 
							(Modules.Module_Est_Time * Module_Audiences.Completion_Percentage) / 100.0
						end as decimal(18,2)) as timeSpent,
					Module_Audiences.User_Id
				from Module_Audiences
				inner join Modules on Modules.Module_ID = Module_Audiences.Module_Id
				left join Constants_Language
					on Constants_Language.Disprz_Language_Code = iif(isjson(Modules.Module_Metadata) = 1, json_value(Modules.Module_Metadata, ''$.language''), null)
				where Modules.Module_Type=3 -- MOOC
				and Module_Audiences.Published_On >= ''' + cast(@fromTimePeriod as varchar(100)) + '''
				and Module_Audiences.Published_On <= ''' + cast(@toTimePeriod as varchar(100)) + '''
			) as tmp
			INNER JOIN Users on tmp.User_Id = Users.User_Id
			INNER JOIN UDF_Summary on Users.User_Id = UDF_Summary.User_Id
			' + iif(@whereQuery <> '', ' where ', '') + @whereQuery + '
		'
	end
	else set @moocQuery = @dummySelectQuery

	set @query = N'
		select 
			' + iif(@includeTotalCount = 1 and isnull(@isReport, 0) <> 1, 'COUNT(1) OVER() as TotalCount,', '') + '
			*
		from (
			( ' + @artifactQuery + ' ) union all
			( ' + @iltPrePostQuery + ' ) union all
			( ' + @iltQuery + ' ) union all
			( ' + @spQuery + ' ) union all
			( ' + @moocQuery + ' )
		) as result ' +
		iif(@isReport = 1,
			' order by [User Name] ', 
			'order by [' + @orderBy + '] ' + ISNULL(@orderByType,'asc ') + '
			OFFSET ' + ISNULL(cast(@offset as varchar(20)),'0') + ' ROWS 
			FETCH NEXT ' +ISNULL(cast(@fetchCount as varchar(20)),'2000000000')  + ' ROWS ONLY'
		) + '
	';

	exec(@query)
END
GO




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
	@includeTotalCount BIT
)
AS
BEGIN
	set @fromTimePeriod = ISNULL(@fromTimePeriod, DATEADD(DAY, -30, GETUTCDATE()));
	set @toTimePeriod = ISNULL(@toTimePeriod, GETUTCDATE());

	declare @totalCount bigint = 0;
	declare @udfSummaryColumn nvarchar(max);
	declare @udfSummaryColumnWithAlias nvarchar(max);
	declare @subAdminFilter nvarchar(max);
	declare @artifactQuery nvarchar(max);
	declare @iltQuery nvarchar(max);
	declare @iltPrePostQuery nvarchar(max);
	declare @spQuery nvarchar(max);
	declare @go1Query nvarchar(max);
	declare @moocQuery nvarchar(max);
	declare @whereQuery nvarchar(max) = '';
    declare @query nvarchar(max);
	declare @isGo1Available bit = (select cast(isnull(JSON_VALUE(Setting_Value,'$.webEntitlements.isGo1Enabled'), 0) as bit) from Application_Settings where  Setting_Id = 33);
	declare @isArtifactAvailable bit = iif(exists (select 1 from Application_Settings where Setting_Id = 44 and JSON_VALUE(Setting_Value, '$.artifactModuleConfig.enabled') = 'true'), 1, 0);

	declare @moduleTerminology VARCHAR(300) = (select PluralForm from Terminology_View where ItemIdentifier = 'term_module' and Language = 'en')
	declare @artifactTerminology VARCHAR(300) = (select PluralForm from Terminology_View where ItemIdentifier = 'term_artefact' and Language = 'en')
	declare @spTerminology VARCHAR(300) = (select PluralForm from Terminology_View where ItemIdentifier = 'term_selfpaced_module' and Language = 'en')
	declare @iltTerminology VARCHAR(300) = (select PluralForm from Terminology_View where ItemIdentifier = 'term_classroom_module' and Language = 'en')  
	declare @moocTerminology VARCHAR(300) = (select PluralForm from Terminology_View where ItemIdentifier = 'term_mooc_module' and Language = 'en')  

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

	set @artifactQuery = N'
		(
			select sum(timeSpent) 
			from 
			(
				select 
					cast(
						dbo.MinOfTwo(
							sum(Learner_Artifact_Analytics.Time_Spent), 
							1.5 * max(Artifacts.Estimated_Duration_Seconds)
						) / 60.0 
					as decimal(18,2)) as timeSpent
				from Learner_Artifact_Analytics
				inner join Artifacts on Learner_Artifact_Analytics.Artifact_Id = Artifacts.Artifact_Id
				where Learner_Artifact_Analytics.User_Id = Users.User_Id
				and Learner_Artifact_Analytics.Viewed_On >= ''' + cast(@fromTimePeriod as varchar(100)) + '''
				and Learner_Artifact_Analytics.Viewed_On <= ''' + cast(@toTimePeriod as varchar(100)) + '''
				group by Artifacts.Artifact_Id
			) as tmp
		) as  ' + @artifactTimeSpentAlias 
	
	set @iltPrePostQuery = N'
		(
			select sum(timeSpent) 
			from 
			(
				select 
					cast(
						dbo.MinOfTwo(
							sum(DATEDIFF(second, Learner_Activity_Analytics.start_time, Learner_Activity_Analytics.end_time)), 
							(2 * MAX(Activities.Estimated_Duration))
						) / 60.0
					as decimal(18,2)) timeSpent
				from Learner_Activity_Analytics
				inner join Module_Activities_Mapping on Module_Activities_Mapping.Activity_ID = Learner_Activity_Analytics.Activity_Id
				inner join Modules on Modules.Module_ID = Module_Activities_Mapping.Module_Id
				inner join Activities on Activities.Activity_ID = Learner_Activity_Analytics.Activity_Id
				where Learner_Activity_Analytics.start_time >= ''' + cast(@fromTimePeriod as varchar(100)) + '''
				and Learner_Activity_Analytics.start_time <= ''' + cast(@toTimePeriod as varchar(100)) + '''
				and Modules.Module_Type = 4 -- ILT
				and Learner_Activity_Analytics.User_Id = Users.User_Id
				group by Activities.Activity_Id
			) as tmp
		) as  ' + @iltPrePostTimeSpentAlias

	set @iltQuery = N'
		(
			select sum(timeSpent) 
			from 
			(
				select 
					cast(SUM(dbo.GetTimeSpentOnModuleByLearner(Module_Audiences.User_Id, Module_Audiences.Module_ID)) as decimal(18,2)) timeSpent
				FROM Module_Audiences
				INNER JOIN Modules ON Modules.Module_ID = Module_Audiences.Module_ID
				INNER JOIN Module_Batches on Module_Batches.Module_Id = Module_Audiences.Module_ID 
					AND Module_Batches.Batch_Id = JSON_VALUE(Audience_Metadata, ''$.batchId'')
				WHERE Modules.Module_Type = 4
				AND Audience_Metadata IS NOT NULL and Audience_Metadata <> ''''
				and Module_Audiences.Is_Complete = 1
				and Module_Batches.Batch_Start_Date >= ''' + cast(@fromTimePeriod as varchar(100)) + '''
				and Module_Batches.Batch_Start_Date <= ''' + cast(@toTimePeriod as varchar(100)) + '''
				and Module_Audiences.User_Id = Users.User_Id
				group by Modules.Module_Id
			) as tmp
		) as   ' + @iltTimeSpentAlias

	set @spQuery = N'
		(
			select sum(timeSpent)
				from
				(
					select
						cast(dbo.MinOfTwo(
							sum(DATEDIFF(second, Learner_Activity_Analytics.start_time, Learner_Activity_Analytics.end_time)), 
							2 * MAX(Activities.Estimated_Duration)
						) / 60.0 as decimal(18,2)) timeSpent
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
					and Learner_Activity_Analytics.User_Id = Users.User_Id
					and Document_Activity_Details.Activity_Id is null -- ignore go1 courses
					group by Activities.Activity_ID
				) as tmp
		) as   ' + @spTimeSpentAlias

	set @go1Query = N'
		(
			select sum(timeSpent)
			from
			(
				select 
					cast(dbo.MinOfTwo(
						sum(DATEDIFF(second, Learner_Activity_Analytics.start_time, Learner_Activity_Analytics.end_time)), 
						2 * MAX(Activities.Estimated_Duration)
					) / 60.0 as decimal(18,2)) timeSpent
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
				and Learner_Activity_Analytics.User_Id = Users.User_Id
				group by Activities.Activity_ID
			) as tmp
		) as   ' + @go1TimeSpentAlias

	set @moocQuery = N'
		(
			select
				cast(sum(
					case when Module_Audiences.Cumulative_Time_Spent > 0 then
						dbo.MinOfTwo(Module_Audiences.Cumulative_Time_Spent, 2 * Modules.Module_Est_Time)
					else 
						(Modules.Module_Est_Time * Module_Audiences.Completion_Percentage) / 100.0
					end
				)
				as decimal(18,2)) timeSpent
			from Module_Audiences
			inner join Modules on Modules.Module_ID = Module_Audiences.Module_Id
			where Modules.Module_Type=3 -- MOOC
			and Module_Audiences.Published_On >= ''' + cast(@fromTimePeriod as varchar(100)) + '''
			and Module_Audiences.Published_On <= ''' + cast(@toTimePeriod as varchar(100)) + '''
			and Module_Audiences.User_Id = Users.User_Id
		) as ' + @moocTimeSpentAlias

	SELECT @udfSummaryColumnWithAlias = ISNULL(@udfSummaryColumnWithAlias + ',','') 
		   + columnName
	FROM (SELECT Field_Id, case when Field_Type = 'String' then 'Field_Value_' + cast(Field_ID as varchar(10)) else 'List_Item_Value_' + cast(Field_ID as varchar(10)) end + ' as [' + IIF(ISNULL(@isReport,0) = 0, REPLACE(Field_Name,' ','_'),Field_Name) + ']' as columnName FROM Organisation_Meta_Data_Definitions) AS columnNames

	SELECT @udfSummaryColumn = ISNULL(@udfSummaryColumn + ',','') 
		   + columnName
	FROM (SELECT Field_Id, case when Field_Type = 'String' then 'Field_Value_' + cast(Field_ID as varchar(10)) else 'List_Item_Value_' + cast(Field_ID as varchar(10)) end as columnName FROM Organisation_Meta_Data_Definitions) AS columnNames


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

	set @query = N'
		select 
			' + iif(isnull(@includeTotalCount, 0) = 1 and isnull(@isReport, 0) <> 1, cast(@totalCount as nvarchar(200)) + ' as TotalCount,', '') + '
			' + @userIdHeaderAlias + ',
			' + @userNameHeaderAlias + ',
			' + @emailHeaderAlias + ', 
			' + @userStatusAlias + ',
			' + iif(@isArtifactAvailable = 1, @artifactTimeSpentAlias + ' ,', '') + '
			' + @iltPrePostTimeSpentAlias + ',
			' + @iltTimeSpentAlias + ',
			' + @spTimeSpentAlias + ',
			' + iif(@isGo1Available = 1, @go1TimeSpentAlias + ' ,', '') + '
			' + @moocTimeSpentAlias + ',
			isnull(' + @iltPrePostTimeSpentAlias + ', 0) 
				+ isnull(' + @iltTimeSpentAlias + ', 0) 
				+ isnull(' + @spTimeSpentAlias + ', 0) 
				+ isnull(' + @moocTimeSpentAlias + ', 0)
				' + iif(@isArtifactAvailable = 1, ' + isnull(' + @artifactTimeSpentAlias + ', 0) ', '') + ' 
				' + iif(@isGo1Available = 1, ' + isnull(' + @go1TimeSpentAlias + ', 0) ', '') + '
			as ' + iif(@isReport = 1, '[Total Time Spent]', 'totalTimeSpent') + '
			' + iif(isnull(@udfSummaryColumnWithAlias, '') <> '', ' , ' + @udfSummaryColumnWithAlias, '') + '
		from (
			select 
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
				' + iif(@isArtifactAvailable = 1, @artifactQuery + ' ,', '') + '
				' + @iltPrePostQuery + ',
				' + @iltQuery + ',
				' + @spQuery + ',
				' + iif(@isGo1Available = 1, @go1Query + ' ,', '') + '
				' + @moocQuery + '
				' + iif(isnull(@udfSummaryColumn, '') <> '', ' , ' + @udfSummaryColumn, '') + '
			from Users
			inner join UDF_Summary on Users.User_Id = UDF_Summary.User_Id
			' + iif(@whereQuery <> '', ' where ', '') + @whereQuery + '
		) as result ' +
		iif(@isReport = 1,
			' order by [User Name] ', 
			'order by [' + @orderBy + '] ' + ISNULL(@orderByType,'asc ') + '
			OFFSET ' + ISNULL(cast(@offset as varchar(20)),'0') + ' ROWS 
			FETCH NEXT ' +ISNULL(cast(@fetchCount as varchar(20)),'2000000000')  + ' ROWS ONLY'
		) + '
	';

	exec(@query)
END
GO




/****** Object:  StoredProcedure [dbo].[GetFlashCardAnalyticsByUserCard]    Script Date: 1/30/2020 2:42:45 PM ******/
DROP PROCEDURE [dbo].[GetFlashCardAnalyticsByUserCard]
GO
/****** Object:  StoredProcedure [dbo].[GetFlashCardAnalyticsByUserCard]    Script Date: 1/30/2020 2:42:45 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER OFF
GO




--Below Procedure is for get Flahcard analytics for users wrt their cards. Along with their UDF's.
--By Amrit
CREATE   procedure [dbo].[GetFlashCardAnalyticsByUserCard]
	@activityIds NVARCHAR(MAX),
	@adminUserId int,
	@searchString NVARCHAR(MAX) = null,
	@limit int,
	@offset int,

	@totalCount INT = 0 OUTPUT

AS
BEGIN

DECLARE @ColumnName AS NVARCHAR(MAX)
DECLARE @ColumnName2 AS NVARCHAR(MAX)
DECLARE @TableColumns AS NVARCHAR(MAX)
DECLARE @Query AS NVARCHAR(MAX) 
DECLARE @searchQuery  AS NVARCHAR(MAX) 
DECLARE @OffSetQuery  AS NVARCHAR(MAX) 

if @searchString != ''
SET @searchQuery = 'WHERE  ( [User Full Name] like ''%' + @searchString + '%'') '
else 
SET @searchQuery = '';


SET @searchString = RTRIM(LTRIM(ISNULL(@searchString, '')))

SELECT @ColumnName= ISNULL(@ColumnName + ',','') 
       + QUOTENAME(Field_Name)
FROM (SELECT DISTINCT Field_Name,Field_Id FROM Organisation_Meta_Data_Definitions) AS columnNames;


SELECT @ColumnName2= ISNULL(@ColumnName2 + ',','') 
       + columnName
FROM (SELECT Field_Id, case when Field_Type = 'String' then 'Field_Value_' + cast(Field_ID as varchar(10)) else 'List_Item_Value_' + cast(Field_ID as varchar(10)) end + ' as [' + Field_Name + ']' as columnName FROM Organisation_Meta_Data_Definitions) AS columnNames


CREATE TABLE #tblActivityIds
(
	Activity_Id INT
);

INSERT INTO #tblActivityIds
   SELECT Value from string_split(@activityIds,',');

CREATE TABLE #tmpFlashcardAnalyticsByUserCard (
	Card_Number int,
	User_Full_Name nvarchar(1000),
	Time_Spent decimal,
	User_Id int,
	Activity_Id int,
	Score nvarchar,
	Attempts int,
	Card_Type nvarchar(50)
)

INSERT INTO #tmpFlashcardAnalyticsByUserCard
SELECT 
	fauc.Card_Number,
	fauc.User_Full_Name,
	fauc.Time_Spent,
	fauc.User_Id,
	fauc.Activity_Id,
	fauc.Score,
	fauc.Attempts,
	fauc.Card_Type
FROM FlashCard_Analytics_By_User_Card_View as fauc
INNER JOIN #tblActivityIds on #tblActivityIds.Activity_Id = fauc.Activity_Id

SELECT @TableColumns= ISNULL(@TableColumns + ',','') 
       + columnName
FROM (SELECT DISTINCT QUOTENAME(Field_Name) + ' VARCHAR(1000)' as columnName,Field_Id FROM Organisation_Meta_Data_Definitions) AS columnNames

CREATE TABLE #tblUserIds
	(
		UserId INT
	)

	INSERT INTO #tblUserIds
	SELECT User_Id FROM Module_Audiences WHERE User_Id in (SELECT User_Id FROM dbo.GetAllowedUserIdsForAdminAccess(@adminUserId))

	IF NOT EXISTS (SELECT 1 FROM #tblUserIds)
	BEGIN
		INSERT INTO #tblUserIds
		Select distinct User_Id
		from #tmpFlashcardAnalyticsByUserCard 
		JOIN #tblActivityIds on #tmpFlashcardAnalyticsByUserCard.Activity_Id = #tblActivityIds.Activity_Id
	END

CREATE TABLE #tblUserDetails
(
[User Full Name] NVARCHAR(200),
[User Name] NVARCHAR(200),
user_Id int,
[User Email] NVARCHAR(1000),
[Mobile Number] NVARCHAR(300),
Status NVARCHAR(200),
[Created On] Datetime
)

SET @Query = 'ALTER TABLE #tblUserDetails ADD ' + @TableColumns

EXEC (@Query)

CREATE TABLE #tmpUserCardAnalytics (
User_Id int,
User_Full_Name NVARCHAR(1000),
analytics NVARCHAR(MAX)
)

Declare @userIds nvarchar(MAX)

insert into #tmpUserCardAnalytics
select  
fabuc.USER_ID,
fabuc.User_Full_Name,
(
	select 
		fabucc.Card_Number as cardNumber,
		fabucc.Time_Spent as timeSpent,
		fabucc.Score as score,
		fabucc.Attempts as attempts,
		fabucc.Card_Type as cardType,
		JSON_VALUE(mam.Mapping_Meta_Data,'$.contentLanguage') as language 
	from #tmpFlashcardAnalyticsByUserCard as fabucc 
	where 
		fabucc.User_Id = fabuc.USER_ID 
		and fabucc.Activity_Id = fabuc.Activity_Id 
	order by fabucc.Card_Number for json PATH
) as analytics
from (
	SELECT DISTINCT USER_ID, Activity_Id, User_Full_Name
	FROM #tmpFlashcardAnalyticsByUserCard 
) as fabuc
INNER JOIN Module_Activities_Mapping mam on fabuc.Activity_Id = mam.Activity_ID
INNER JOIN #tblActivityIds ON fabuc.Activity_Id = #tblActivityIds.Activity_Id
where fabuc.User_Id in (select UserId from #tblUserIds)

select @userIds = coalesce(@userIds + ', ', '') + cast(User_Id as nvarchar(10))
from #tmpUserCardAnalytics


SET @Query = N'
INSERT into #tblUserDetails
select 
(ISNULL(First_Name,'''') + '' '' + ISNULL(Last_Name,'''')) as [User Full Name],
Users.User_Name as [User Name],
Users.User_Id as user_Id,
Email as [User Email],
Mobile_Number as [Mobile Number],
case when User_Status = 1 then ''Active'' when User_Status = 2 then ''Inactive'' when User_Status = 3 then ''Locked'' else ''Active'' end as Status,
Created_On as [Created On],
' + @ColumnName2 + '
from Users
left join UDF_Summary on Users.User_Id = UDF_Summary.User_Id
where Users.User_Id in ('+@userIds+')
order by(ISNULL(First_Name,'''') + '' '' + ISNULL(Last_Name,''''))
'
EXEC(@Query)

SET @Query = N'SET @totalCount  = (select  COUNT(DISTINCT tua.User_Id) from  #tmpUserCardAnalytics as tua join #tblUserDetails as tud  on tua.User_Id = tud.User_Id '+ @searchQuery+')'

EXEC sp_executesql @Query,N'@totalCount int out',@totalCount out;

if @limit != -1
SET @OffSetQuery = ' OFFSET '+cast(@offset as varchar(20))+' ROWS FETCH NEXT '+cast(@limit as varchar(20))+' ROWS ONLY'
else 
SET @OffSetQuery = ''

SEt @Query = 
N'
select 
tud.user_Id as userId,
tud.[User Full Name] as userFullName,
tud.[User Name] as userName,
tud.[User Email] as userEmail,
tud.Status as userStatus,
tua.analytics as analytics,
' + @ColumnName + '
from 
#tmpUserCardAnalytics as tua
join #tblUserDetails as tud  on tua.User_Id = tud.User_Id '+@searchQuery
+' order by tud.[User Full Name]' +@OffSetQuery

EXEC (@Query)

END
GO


SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO

-- ========================================================
-- Author:      Arun Jayaraman
-- Create Date: 22nd March 2021
-- Description: Gets learner time spent detailed analytics 
-- ========================================================
CREATE OR ALTER PROCEDURE [dbo].[GetLearnerTimeSpentDetailedAnalytics]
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
	@moduleType INT,
	@activityType INT,
	@orderBy NVARCHAR(50),
	@orderByType NVARCHAR(50),
	@fromTimePeriod DATETIME,
	@toTimePeriod DATETIME,
	@searchText NVARCHAR(150),
	@isReport BIT,
	@includeTotalCount BIT
)
AS
BEGIN
	set @fromTimePeriod = ISNULL(@fromTimePeriod, DATEADD(DAY, -30, GETUTCDATE()));
	set @toTimePeriod = ISNULL(@toTimePeriod, GETUTCDATE());

	declare @udfSummaryColumnName nvarchar(max);
	declare @subAdminFilter nvarchar(max);
	declare @artifactQuery nvarchar(max);
	declare @iltQuery nvarchar(max);
	declare @iltPrePostQuery nvarchar(max);
	declare @spQuery nvarchar(max);
	declare @moocQuery nvarchar(max);
	declare @whereQuery nvarchar(max) = '';
    declare @query nvarchar(max) = '';
	declare @userDetailsColumns nvarchar(max) = '';
	declare @dummySelectQuery nvarchar(max) = '';

	declare @isArtifactAvailable bit = iif(exists (select 1 from Application_Settings where Setting_Id = 44 and JSON_VALUE(Setting_Value, '$.artifactModuleConfig.enabled') = 'true'), 1, 0);

	declare @moduleTerminology VARCHAR(300) = (select SingularForm from Terminology_View where ItemIdentifier = 'term_module' and Language = 'en')
	declare @artifactTerminology VARCHAR(300) = (select SingularForm from Terminology_View where ItemIdentifier = 'term_artefact' and Language = 'en')
	declare @spTerminology VARCHAR(300) = (select SingularForm from Terminology_View where ItemIdentifier = 'term_selfpaced_module' and Language = 'en')
	declare @iltTerminology VARCHAR(300) = (select SingularForm from Terminology_View where ItemIdentifier = 'term_classroom_module' and Language = 'en')  
	declare @moocTerminology VARCHAR(300) = (select SingularForm from Terminology_View where ItemIdentifier = 'term_mooc_module' and Language = 'en')  
	declare @batchTerminology VARCHAR(300) = 'Batch'  

	declare @activityTypeHeaderAlias VARCHAR(300) = iif(@isReport = 1, '[Activity Type]', 'activityType')
	declare @activityNameHeaderAlias VARCHAR(300) = iif(@isReport = 1, '[Activity Name]', 'activityName')
	declare @moduleTypeHeaderAlias VARCHAR(300) = iif(@isReport = 1, '[' + @moduleTerminology + ' Type]', 'moduleType')
	declare @moduleNameHeaderAlias VARCHAR(300) = iif(@isReport = 1, '[' + @moduleTerminology + ' Name]', 'moduleName')
	declare @languageHeaderAlias VARCHAR(300) = iif(@isReport = 1, '[Language]', 'language')

	SELECT @udfSummaryColumnName = ISNULL(@udfSummaryColumnName + ',','') 
		   + columnName
	FROM (SELECT Field_Id, case when Field_Type = 'String' then 'Field_Value_' + cast(Field_ID as varchar(10)) else 'List_Item_Value_' + cast(Field_ID as varchar(10)) end + ' as [' + IIF(ISNULL(@isReport,0) = 0, REPLACE(Field_Name,' ','_'),Field_Name) + ']' as columnName FROM Organisation_Meta_Data_Definitions) AS columnNames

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

	if ISNULL(@searchText, '') <> ''
		set @whereQuery += iif(@whereQuery <> '', ' and ', '') + N' 
		(
			Users.First_Name like ''%' + @searchText + '%''
			or Users.Last_Name like ''%' + @searchText + '%''
			or Users.User_Name like ''%' + @searchText + '%''
			or Users.Email like ''%' + @searchText + '%''
		)
		'

	set @userDetailsColumns = N'
		Users.User_Name ' + iif(@isReport = 1, '[User ID]', 'userId') + ',
		Users.First_Name + '' '' + Users.Last_Name ' + iif(@isReport = 1, '[User Name]', 'userName') + ',
		Users.Email ' + iif(@isReport = 1, '[Email]', 'email') + ',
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
		end as ' + iif(@isReport = 1, '[User Status]', 'userStatus') + '
	'

	set @dummySelectQuery = N' 
		select top 0 
			' + @userDetailsColumns + ',
			null ' + @languageHeaderAlias + ',
			null ' + @activityTypeHeaderAlias + ',
			null ' + @activityNameHeaderAlias + ',
			null ' + @moduleTypeHeaderAlias + ',
			null ' + @moduleNameHeaderAlias + ',
			null timeSpent
			' + iif(isnull(@udfSummaryColumnName, '') <> '', ' , ' + @udfSummaryColumnName, '') + '
		from Users
		INNER JOIN UDF_Summary on Users.User_Id = UDF_Summary.User_Id
	'
	
	if @activityType is null and isnull(@moduleType, 5) = 5 and @isArtifactAvailable = 1
	begin
		set @artifactQuery = N'
			select 
				' + @userDetailsColumns + ',
				''English'' ' + @languageHeaderAlias + ',
				tmp.activityType ' + @activityTypeHeaderAlias + ',
				tmp.activityName ' + @activityNameHeaderAlias + ',
				tmp.moduleType ' + @moduleTypeHeaderAlias + ',
				tmp.moduleName ' + @moduleNameHeaderAlias + ',
				' + iif(@isReport = 1, 'iif(tmp.timeSpent < 1, ''< 1 Minute'', cast(tmp.timeSpent as nvarchar(150))) [Time Spent (mins)]', 'tmp.timeSpent') + '
				' + iif(isnull(@udfSummaryColumnName, '') <> '', ' , ' + @udfSummaryColumnName, '') + '
			from 
			(
				select 
					null activityType,
					null activityName,
					''' + @artifactTerminology + ''' moduleType,
					Artifacts.Artifact_Name moduleName,
					cast(
						dbo.MinOfTwo(
							sum(Learner_Artifact_Analytics.Time_Spent), 
							1.5 * max(Artifacts.Estimated_Duration_Seconds)
						) / 60.0 
					as decimal(18,2)) as timeSpent,
					Learner_Artifact_Analytics.User_Id
				from Learner_Artifact_Analytics
				INNER JOIN Artifacts on Learner_Artifact_Analytics.Artifact_Id = Artifacts.Artifact_Id
				where Learner_Artifact_Analytics.Viewed_On >= ''' + cast(@fromTimePeriod as varchar(100)) + '''
				and Learner_Artifact_Analytics.Viewed_On <= ''' + cast(@toTimePeriod as varchar(100)) + '''
				group by Artifacts.Artifact_Id, Artifacts.Artifact_Name, Learner_Artifact_Analytics.User_Id
			) as tmp
			INNER JOIN Users on tmp.User_Id = Users.User_Id
			INNER JOIN UDF_Summary on Users.User_Id = UDF_Summary.User_Id
			' + iif(@whereQuery <> '', ' where ', '') + @whereQuery + '
		'
	end
	else set @artifactQuery = @dummySelectQuery

	if isnull(@moduleType, 4) = 4 and isnull(@activityType, 0) <> 100
	begin
		set @iltPrePostQuery = N'
			select 
				' + @userDetailsColumns + ',
				tmp.language ' + @languageHeaderAlias + ',
				tmp.activityType ' + @activityTypeHeaderAlias + ',
				tmp.activityName ' + @activityNameHeaderAlias + ',
				tmp.moduleType ' + @moduleTypeHeaderAlias + ',
				tmp.moduleName ' + @moduleNameHeaderAlias + ',
				' + iif(@isReport = 1, 'iif(tmp.timeSpent < 1, ''< 1 Minute'', cast(tmp.timeSpent as nvarchar(150))) [Time Spent (mins)]', 'tmp.timeSpent') + '
				' + iif(isnull(@udfSummaryColumnName, '') <> '', ' , ' + @udfSummaryColumnName, '') + '
			from 
			(
				select  
					isnull(Constants_Language.Language_Name, ''English'') language,
					Constants_Activity_Types.Type_Name activityType,
					Activities.Activity_Name activityName,
					''' + @iltTerminology + ''' moduleType,
					Modules.Module_Name moduleName,
					cast(dbo.MinOfTwo(
						sum(DATEDIFF(second, Learner_Activity_Analytics.start_time, Learner_Activity_Analytics.end_time)), 
						(2 * MAX(Activities.Estimated_Duration))
					) / 60.0 as decimal(18,2)) timeSpent,
					Learner_Activity_Analytics.User_Id
				from Learner_Activity_Analytics
				inner join Module_Activities_Mapping on Module_Activities_Mapping.Activity_ID = Learner_Activity_Analytics.Activity_Id
				inner join Modules on Modules.Module_ID = Module_Activities_Mapping.Module_Id
				inner join Activities on Activities.Activity_ID = Learner_Activity_Analytics.Activity_Id
				inner join Constants_Activity_Types on Constants_Activity_Types.Type_Id = Activities.Activity_Type_Id
				left join Constants_Language on Constants_Language.Disprz_Language_Code = iif(isjson(Module_Activities_Mapping.Mapping_Meta_Data) = 1, json_value(Module_Activities_Mapping.Mapping_Meta_Data, ''$.contentLanguage''), null)
				where Learner_Activity_Analytics.start_time >= ''' + cast(@fromTimePeriod as varchar(100)) + '''
				and Learner_Activity_Analytics.start_time <= ''' + cast(@toTimePeriod as varchar(100)) + '''
				and Modules.Module_Type = 4 -- ILT
				' + iif(@activityType is not null, ' and Activities.Activity_Type_Id = ' + cast(@activityType as varchar(10)), '') + '
				group by Activities.Activity_Id, 
						 Constants_Activity_Types.Type_Name, 
						 Activities.Activity_Name, 
						 Modules.Module_Name, 
						 Learner_Activity_Analytics.User_Id,
						 Constants_Language.Language_Name
			) as tmp
			INNER JOIN Users on tmp.User_Id = Users.User_Id
			INNER JOIN UDF_Summary on Users.User_Id = UDF_Summary.User_Id
			' + iif(@whereQuery <> '', ' where ', '') + @whereQuery + '
		'
	end
	else set @iltPrePostQuery = @dummySelectQuery

	if isnull(@moduleType, 4) = 4 and isnull(@activityType, 101) = 101
	begin
		set @iltQuery = N'
			select 
				' + @userDetailsColumns + ',
				''English'' ' + @languageHeaderAlias + ',
				tmp.activityType ' + @activityTypeHeaderAlias + ',
				tmp.activityName ' + @activityNameHeaderAlias + ',
				tmp.moduleType ' + @moduleTypeHeaderAlias + ',
				tmp.moduleName ' + @moduleNameHeaderAlias + ',
				' + iif(@isReport = 1, 'iif(tmp.timeSpent < 1, ''< 1 Minute'', cast(tmp.timeSpent as nvarchar(150))) [Time Spent (mins)]', 'tmp.timeSpent') + '
				' + iif(isnull(@udfSummaryColumnName, '') <> '', ' , ' + @udfSummaryColumnName, '') + '
			from 
			(
				select 
					''' + @batchTerminology + ''' activityType,
					Module_Batches.Batch_Name activityName,
					''' + @iltTerminology + ''' moduleType,
					Modules.Module_Name moduleName,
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
				group by Modules.Module_Id, Modules.Module_Name, Module_Audiences.User_Id, Module_Batches.Batch_Name
			) as tmp
			INNER JOIN Users on tmp.User_Id = Users.User_Id
			INNER JOIN UDF_Summary on Users.User_Id = UDF_Summary.User_Id
			' + iif(@whereQuery <> '', ' where ', '') + @whereQuery + '
		'
	end
	else set @iltQuery = @dummySelectQuery

	if isnull(@moduleType, 1) = 1
	begin
		set @spQuery = N'
			select 
				' + @userDetailsColumns + ',
				tmp.language ' + @languageHeaderAlias + ',
				tmp.activityType ' + @activityTypeHeaderAlias + ',
				tmp.activityName ' + @activityNameHeaderAlias + ',
				tmp.moduleType ' + @moduleTypeHeaderAlias + ',
				tmp.moduleName ' + @moduleNameHeaderAlias + ',
				' + iif(@isReport = 1, 'iif(tmp.timeSpent < 1, ''< 1 Minute'', cast(tmp.timeSpent as nvarchar(150))) [Time Spent (mins)]', 'tmp.timeSpent') + '
				' + iif(isnull(@udfSummaryColumnName, '') <> '', ' , ' + @udfSummaryColumnName, '') + '
			from 
			(
				select
					isnull(Constants_Language.Language_Name, ''English'') language,
					case 
						when Document_Activity_Details.Activity_Id is not null then
							''Go1 Activity''
						else Constants_Activity_Types.Type_Name 
						end as activityType,
					Activities.Activity_Name activityName,
					''' + @spTerminology + ''' moduleType,
					Modules.Module_Name moduleName,
					cast(dbo.MinOfTwo(
						sum(DATEDIFF(second, Learner_Activity_Analytics.start_time, Learner_Activity_Analytics.end_time)), 
						2 * MAX(Activities.Estimated_Duration)
					) / 60.0 as decimal(18,2)) timeSpent,
					Learner_Activity_Analytics.User_Id
				from Learner_Activity_Analytics
				inner join Module_Activities_Mapping on  Module_Activities_Mapping.Activity_ID = Learner_Activity_Analytics.Activity_Id
				inner join Activities on Activities.Activity_Id = Learner_Activity_Analytics.Activity_Id
				inner join Constants_Activity_Types on Constants_Activity_Types.Type_Id = Activities.Activity_Type_Id
				inner join Modules on Modules.Module_ID = Module_Activities_Mapping.Module_Id
				left join Constants_Language 
					on Constants_Language.Disprz_Language_Code in (
						iif(isjson(Module_Activities_Mapping.Mapping_Meta_Data) = 1, json_value(Module_Activities_Mapping.Mapping_Meta_Data, ''$.contentLanguage''), null),
						iif(isjson(Modules.Module_Metadata) = 1, json_value(Modules.Module_Metadata, ''$.language''), null)
					)
				left join Document_Activity_Details on Document_Activity_Details.Activity_Id = Learner_Activity_Analytics.Activity_Id
					and Document_Activity_Details.file_extn=''zip''
					and isnumeric(substring(reverse(Original_File_Url), 4, charindex(''/'', reverse(Original_File_Url)) - 4)) = 1
				where Learner_Activity_Analytics.start_time >= ''' + cast(@fromTimePeriod as varchar(100)) + '''
				and Learner_Activity_Analytics.start_time <= ''' + cast(@toTimePeriod as varchar(100)) + '''
				and Modules.Module_Type=1 -- SP
				' + iif(
						@activityType is not null, 
						iif(
							@activityType = 100, 
							' and Document_Activity_Details.Activity_Id is not null '
							, ' and Document_Activity_Details.Activity_Id is null and Activities.Activity_Type_Id = ' + cast(@activityType as varchar(10))) 
					, '') + '
				group by Activities.Activity_ID, 
					Activities.Activity_Name, 
					Modules.Module_Name, 
					Learner_Activity_Analytics.User_Id, 
					Document_Activity_Details.Activity_Id,
					Constants_Activity_Types.Type_Name,
					Constants_Language.Language_Name
			) as tmp
			INNER JOIN Users on tmp.User_Id = Users.User_Id
			INNER JOIN UDF_Summary on Users.User_Id = UDF_Summary.User_Id
			' + iif(@whereQuery <> '', ' where ', '') + @whereQuery + '
		'
	end 
	else set @spQuery = @dummySelectQuery
	
	if isnull(@moduleType, 3) = 3 and @activityType is null
	begin
		set @moocQuery = N'
			select 
				' + @userDetailsColumns + ',
				tmp.language ' + @languageHeaderAlias + ',
				tmp.activityType ' + @activityTypeHeaderAlias + ',
				tmp.activityName ' + @activityNameHeaderAlias + ',
				tmp.moduleType ' + @moduleTypeHeaderAlias + ',
				tmp.moduleName ' + @moduleNameHeaderAlias + ',
				' + iif(@isReport = 1, 'iif(tmp.timeSpent < 1, ''< 1 Minute'', cast(tmp.timeSpent as nvarchar(150))) [Time Spent (mins)]', 'tmp.timeSpent') + '
				' + iif(isnull(@udfSummaryColumnName, '') <> '', ' , ' + @udfSummaryColumnName, '') + '
			from 
			(
				select
					isnull(Constants_Language.Language_Name, ''English'') language,
					null activityType,
					null activityName,
					''' + @moocTerminology + ''' moduleType,
					Modules.Module_Name moduleName,
					cast(case when Module_Audiences.Cumulative_Time_Spent > 0 then
							dbo.MinOfTwo(Module_Audiences.Cumulative_Time_Spent, 2 * Modules.Module_Est_Time)
						else 
							(Modules.Module_Est_Time * Module_Audiences.Completion_Percentage) / 100.0
						end as decimal(18,2)) as timeSpent,
					Module_Audiences.User_Id
				from Module_Audiences
				inner join Modules on Modules.Module_ID = Module_Audiences.Module_Id
				left join Constants_Language
					on Constants_Language.Disprz_Language_Code = iif(isjson(Modules.Module_Metadata) = 1, json_value(Modules.Module_Metadata, ''$.language''), null)
				where Modules.Module_Type=3 -- MOOC
				and Module_Audiences.Published_On >= ''' + cast(@fromTimePeriod as varchar(100)) + '''
				and Module_Audiences.Published_On <= ''' + cast(@toTimePeriod as varchar(100)) + '''
			) as tmp
			INNER JOIN Users on tmp.User_Id = Users.User_Id
			INNER JOIN UDF_Summary on Users.User_Id = UDF_Summary.User_Id
			' + iif(@whereQuery <> '', ' where ', '') + @whereQuery + '
		'
	end
	else set @moocQuery = @dummySelectQuery

	set @query = N'
		select 
			' + iif(@includeTotalCount = 1 and isnull(@isReport, 0) <> 1, 'COUNT(1) OVER() as TotalCount,', '') + '
			*
		from (
			( ' + @artifactQuery + ' ) union all
			( ' + @iltPrePostQuery + ' ) union all
			( ' + @iltQuery + ' ) union all
			( ' + @spQuery + ' ) union all
			( ' + @moocQuery + ' )
		) as result ' +
		iif(@isReport = 1,
			' order by [User Name] ', 
			'order by [' + @orderBy + '] ' + ISNULL(@orderByType,'asc ') + '
			OFFSET ' + ISNULL(cast(@offset as varchar(20)),'0') + ' ROWS 
			FETCH NEXT ' +ISNULL(cast(@fetchCount as varchar(20)),'2000000000')  + ' ROWS ONLY'
		) + '
	';

	exec(@query)
END
GO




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
	@includeTotalCount BIT
)
AS
BEGIN
	set @fromTimePeriod = ISNULL(@fromTimePeriod, DATEADD(DAY, -30, GETUTCDATE()));
	set @toTimePeriod = ISNULL(@toTimePeriod, GETUTCDATE());

	declare @totalCount bigint = 0;
	declare @udfSummaryColumn nvarchar(max);
	declare @udfSummaryColumnWithAlias nvarchar(max);
	declare @subAdminFilter nvarchar(max);
	declare @artifactQuery nvarchar(max);
	declare @iltQuery nvarchar(max);
	declare @iltPrePostQuery nvarchar(max);
	declare @spQuery nvarchar(max);
	declare @go1Query nvarchar(max);
	declare @moocQuery nvarchar(max);
	declare @whereQuery nvarchar(max) = '';
    declare @query nvarchar(max);
	declare @isGo1Available bit = (select cast(isnull(JSON_VALUE(Setting_Value,'$.webEntitlements.isGo1Enabled'), 0) as bit) from Application_Settings where  Setting_Id = 33);
	declare @isArtifactAvailable bit = iif(exists (select 1 from Application_Settings where Setting_Id = 44 and JSON_VALUE(Setting_Value, '$.artifactModuleConfig.enabled') = 'true'), 1, 0);

	declare @moduleTerminology VARCHAR(300) = (select PluralForm from Terminology_View where ItemIdentifier = 'term_module' and Language = 'en')
	declare @artifactTerminology VARCHAR(300) = (select PluralForm from Terminology_View where ItemIdentifier = 'term_artefact' and Language = 'en')
	declare @spTerminology VARCHAR(300) = (select PluralForm from Terminology_View where ItemIdentifier = 'term_selfpaced_module' and Language = 'en')
	declare @iltTerminology VARCHAR(300) = (select PluralForm from Terminology_View where ItemIdentifier = 'term_classroom_module' and Language = 'en')  
	declare @moocTerminology VARCHAR(300) = (select PluralForm from Terminology_View where ItemIdentifier = 'term_mooc_module' and Language = 'en')  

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

	set @artifactQuery = N'
		(
			select sum(timeSpent) 
			from 
			(
				select 
					cast(
						dbo.MinOfTwo(
							sum(Learner_Artifact_Analytics.Time_Spent), 
							1.5 * max(Artifacts.Estimated_Duration_Seconds)
						) / 60.0 
					as decimal(18,2)) as timeSpent
				from Learner_Artifact_Analytics
				inner join Artifacts on Learner_Artifact_Analytics.Artifact_Id = Artifacts.Artifact_Id
				where Learner_Artifact_Analytics.User_Id = Users.User_Id
				and Learner_Artifact_Analytics.Viewed_On >= ''' + cast(@fromTimePeriod as varchar(100)) + '''
				and Learner_Artifact_Analytics.Viewed_On <= ''' + cast(@toTimePeriod as varchar(100)) + '''
				group by Artifacts.Artifact_Id
			) as tmp
		) as  ' + @artifactTimeSpentAlias 
	
	set @iltPrePostQuery = N'
		(
			select sum(timeSpent) 
			from 
			(
				select 
					cast(
						dbo.MinOfTwo(
							sum(DATEDIFF(second, Learner_Activity_Analytics.start_time, Learner_Activity_Analytics.end_time)), 
							(2 * MAX(Activities.Estimated_Duration))
						) / 60.0
					as decimal(18,2)) timeSpent
				from Learner_Activity_Analytics
				inner join Module_Activities_Mapping on Module_Activities_Mapping.Activity_ID = Learner_Activity_Analytics.Activity_Id
				inner join Modules on Modules.Module_ID = Module_Activities_Mapping.Module_Id
				inner join Activities on Activities.Activity_ID = Learner_Activity_Analytics.Activity_Id
				where Learner_Activity_Analytics.start_time >= ''' + cast(@fromTimePeriod as varchar(100)) + '''
				and Learner_Activity_Analytics.start_time <= ''' + cast(@toTimePeriod as varchar(100)) + '''
				and Modules.Module_Type = 4 -- ILT
				and Learner_Activity_Analytics.User_Id = Users.User_Id
				group by Activities.Activity_Id
			) as tmp
		) as  ' + @iltPrePostTimeSpentAlias

	set @iltQuery = N'
		(
			select sum(timeSpent) 
			from 
			(
				select 
					cast(SUM(dbo.GetTimeSpentOnModuleByLearner(Module_Audiences.User_Id, Module_Audiences.Module_ID)) as decimal(18,2)) timeSpent
				FROM Module_Audiences
				INNER JOIN Modules ON Modules.Module_ID = Module_Audiences.Module_ID
				INNER JOIN Module_Batches on Module_Batches.Module_Id = Module_Audiences.Module_ID 
					AND Module_Batches.Batch_Id = JSON_VALUE(Audience_Metadata, ''$.batchId'')
				WHERE Modules.Module_Type = 4
				AND Audience_Metadata IS NOT NULL and Audience_Metadata <> ''''
				and Module_Audiences.Is_Complete = 1
				and Module_Batches.Batch_Start_Date >= ''' + cast(@fromTimePeriod as varchar(100)) + '''
				and Module_Batches.Batch_Start_Date <= ''' + cast(@toTimePeriod as varchar(100)) + '''
				and Module_Audiences.User_Id = Users.User_Id
				group by Modules.Module_Id
			) as tmp
		) as   ' + @iltTimeSpentAlias

	set @spQuery = N'
		(
			select sum(timeSpent)
				from
				(
					select
						cast(dbo.MinOfTwo(
							sum(DATEDIFF(second, Learner_Activity_Analytics.start_time, Learner_Activity_Analytics.end_time)), 
							2 * MAX(Activities.Estimated_Duration)
						) / 60.0 as decimal(18,2)) timeSpent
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
					and Learner_Activity_Analytics.User_Id = Users.User_Id
					and Document_Activity_Details.Activity_Id is null -- ignore go1 courses
					group by Activities.Activity_ID
				) as tmp
		) as   ' + @spTimeSpentAlias

	set @go1Query = N'
		(
			select sum(timeSpent)
			from
			(
				select 
					cast(dbo.MinOfTwo(
						sum(DATEDIFF(second, Learner_Activity_Analytics.start_time, Learner_Activity_Analytics.end_time)), 
						2 * MAX(Activities.Estimated_Duration)
					) / 60.0 as decimal(18,2)) timeSpent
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
				and Learner_Activity_Analytics.User_Id = Users.User_Id
				group by Activities.Activity_ID
			) as tmp
		) as   ' + @go1TimeSpentAlias

	set @moocQuery = N'
		(
			select
				cast(sum(
					case when Module_Audiences.Cumulative_Time_Spent > 0 then
						dbo.MinOfTwo(Module_Audiences.Cumulative_Time_Spent, 2 * Modules.Module_Est_Time)
					else 
						(Modules.Module_Est_Time * Module_Audiences.Completion_Percentage) / 100.0
					end
				)
				as decimal(18,2)) timeSpent
			from Module_Audiences
			inner join Modules on Modules.Module_ID = Module_Audiences.Module_Id
			where Modules.Module_Type=3 -- MOOC
			and Module_Audiences.Published_On >= ''' + cast(@fromTimePeriod as varchar(100)) + '''
			and Module_Audiences.Published_On <= ''' + cast(@toTimePeriod as varchar(100)) + '''
			and Module_Audiences.User_Id = Users.User_Id
		) as ' + @moocTimeSpentAlias

	SELECT @udfSummaryColumnWithAlias = ISNULL(@udfSummaryColumnWithAlias + ',','') 
		   + columnName
	FROM (SELECT Field_Id, case when Field_Type = 'String' then 'Field_Value_' + cast(Field_ID as varchar(10)) else 'List_Item_Value_' + cast(Field_ID as varchar(10)) end + ' as [' + IIF(ISNULL(@isReport,0) = 0, REPLACE(Field_Name,' ','_'),Field_Name) + ']' as columnName FROM Organisation_Meta_Data_Definitions) AS columnNames

	SELECT @udfSummaryColumn = ISNULL(@udfSummaryColumn + ',','') 
		   + columnName
	FROM (SELECT Field_Id, case when Field_Type = 'String' then 'Field_Value_' + cast(Field_ID as varchar(10)) else 'List_Item_Value_' + cast(Field_ID as varchar(10)) end as columnName FROM Organisation_Meta_Data_Definitions) AS columnNames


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

	set @query = N'
		select 
			' + iif(isnull(@includeTotalCount, 0) = 1 and isnull(@isReport, 0) <> 1, cast(@totalCount as nvarchar(200)) + ' as TotalCount,', '') + '
			' + @userIdHeaderAlias + ',
			' + @userNameHeaderAlias + ',
			' + @emailHeaderAlias + ', 
			' + @userStatusAlias + ',
			' + iif(@isArtifactAvailable = 1, @artifactTimeSpentAlias + ' ,', '') + '
			' + @iltPrePostTimeSpentAlias + ',
			' + @iltTimeSpentAlias + ',
			' + @spTimeSpentAlias + ',
			' + iif(@isGo1Available = 1, @go1TimeSpentAlias + ' ,', '') + '
			' + @moocTimeSpentAlias + ',
			isnull(' + @iltPrePostTimeSpentAlias + ', 0) 
				+ isnull(' + @iltTimeSpentAlias + ', 0) 
				+ isnull(' + @spTimeSpentAlias + ', 0) 
				+ isnull(' + @moocTimeSpentAlias + ', 0)
				' + iif(@isArtifactAvailable = 1, ' + isnull(' + @artifactTimeSpentAlias + ', 0) ', '') + ' 
				' + iif(@isGo1Available = 1, ' + isnull(' + @go1TimeSpentAlias + ', 0) ', '') + '
			as ' + iif(@isReport = 1, '[Total Time Spent]', 'totalTimeSpent') + '
			' + iif(isnull(@udfSummaryColumnWithAlias, '') <> '', ' , ' + @udfSummaryColumnWithAlias, '') + '
		from (
			select 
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
				' + iif(@isArtifactAvailable = 1, @artifactQuery + ' ,', '') + '
				' + @iltPrePostQuery + ',
				' + @iltQuery + ',
				' + @spQuery + ',
				' + iif(@isGo1Available = 1, @go1Query + ' ,', '') + '
				' + @moocQuery + '
				' + iif(isnull(@udfSummaryColumn, '') <> '', ' , ' + @udfSummaryColumn, '') + '
			from Users
			inner join UDF_Summary on Users.User_Id = UDF_Summary.User_Id
			' + iif(@whereQuery <> '', ' where ', '') + @whereQuery + '
		) as result ' +
		iif(@isReport = 1,
			' order by [User Name] ', 
			'order by [' + @orderBy + '] ' + ISNULL(@orderByType,'asc ') + '
			OFFSET ' + ISNULL(cast(@offset as varchar(20)),'0') + ' ROWS 
			FETCH NEXT ' +ISNULL(cast(@fetchCount as varchar(20)),'2000000000')  + ' ROWS ONLY'
		) + '
	';

	exec(@query)
END
GO




-- To update value property in Choices JSON --
UPDATE eq set Choices =
(
	select 
	id,
	ref,
	label,
	value
	from
	OPENJSON(Choices)
	WITH
	(
		id nvarchar(1000) '$.id',
		ref nvarchar(1000) '$.ref',
		label nvarchar(1000) '$.label',
		value nvarchar(1000) '$.label'
	)
	FOR JSON PATH
) 
FROM Evaluation_Questions eq
JOIN Evaluations ev on eq.Evaluation_Id = ev.Evaluation_Id WHERE
eq.Evaluation_Question_Type = 3 AND ev.Evaluation_Type = 1 AND ev.TypeFormId IS NOT NULL AND ev.TypeFormId <> ''
GO

-- To update choices for Yes/No Type Question --
UPDATE eq set Choices = N'[{"label":"No","value":2,"isSelected":false},{"label":"Yes","value":8,"isSelected":false}]'
FROM Evaluation_Questions eq
JOIN Evaluations ev on eq.Evaluation_Id = ev.Evaluation_Id WHERE
eq.Evaluation_Question_Type = 2 AND ev.Evaluation_Type = 1 AND ev.TypeFormId IS NOT NULL AND ev.TypeFormId <> ''
GO

UPDATE eq set Group_Name = N'Section 1'
			FROM Evaluation_Questions eq
			JOIN Evaluations ev on eq.Evaluation_Id = ev.Evaluation_Id WHERE
			ev.Evaluation_Type = 1 AND ev.TypeFormId IS NOT NULL AND ev.TypeFormId <> '' AND eq.Group_Name IS NULL
GO


CREATE OR ALTER PROCEDURE Evaluations_AddTypeFormQuestionsFromResponseJson
	@evaluationId INT,
	@json NVARCHAR(MAX)
AS
BEGIN

		WITH cteGroups 
		AS
		(
			select
			Title as groupName,
			type,
			fields
			FROM OPENJSON (@json,'$.fields')  
			WITH 
			(   
				title NVARCHAR(4000) '$.title',
				type VARCHAR(100) '$.type',
				fields NVARCHAR(MAX) '$.properties.fields' AS JSON
			)
			where type = 'group'
		)
		INSERT INTO Evaluation_Questions
		(
			Evaluation_Id,
			External_Question_Id,
			Evaluation_Category,
			Evaluation_Question,
			Evaluation_Question_Type,
			Points,
			Choices,
			Group_Name,
			Updated_On
		)
		select 
		@evaluationId,
		id,
		1,
		Title,
		case 
			when type = 'rating' then 1
			when type = 'yes_no' then 2
			when type = 'multiple_choice' then 3
			when type = 'long_text' then 4
			when type = 'short_text' then 4
		end,
		steps,
		choices,
		null as groupName,
		GETUTCDATE()
		FROM OPENJSON (@json,'$.fields')  
		WITH 
		(   
			id VARCHAR(200) '$.id',  
			title NVARCHAR(4000) '$.title',  
			type VARCHAR(100) '$.type',
			steps INT '$.properties.steps',
			choices NVARCHAR(MAX) '$.properties.choices' AS JSON
		)
		where type <> 'group'
		UNION ALL
		select 
		@evaluationId,
		id,
		1,
		Title,
		case 
			when groupFields.type = 'rating' then 1
			when groupFields.type = 'yes_no' then 2
			when groupFields.type = 'multiple_choice' then 3
			when groupFields.type = 'long_text' then 4
			when groupFields.type = 'short_text' then 4
		end,	
		steps,
		choices,
		groupName,
		GETUTCDATE()
		FROM 
		cteGroups CROSS APPLY
		OPENJSON (fields,'$')  
		WITH 
		(   
			id VARCHAR(200) '$.id',  
			title NVARCHAR(4000) '$.title',  
			type VARCHAR(100) '$.type',
			steps INT '$.properties.steps',
			choices NVARCHAR(MAX) '$.properties.choices' AS JSON
		)groupFields


		-- To update value property in Choices JSON --
			UPDATE eq set Choices =
			(
				select 
				id,
				ref,
				label,
				value
				from
				OPENJSON(Choices)
				WITH
				(
					id nvarchar(1000) '$.id',
					ref nvarchar(1000) '$.ref',
					label nvarchar(1000) '$.label',
					value nvarchar(1000) '$.label'
				)
				FOR JSON PATH
			) 
			FROM Evaluation_Questions eq
			JOIN Evaluations ev on eq.Evaluation_Id = ev.Evaluation_Id WHERE
			eq.Evaluation_Question_Type = 3 AND ev.Evaluation_Type = 1 AND ev.TypeFormId IS NOT NULL AND ev.TypeFormId <> '' AND ev.Evaluation_Id = @evaluationId

			-- To update choices for Yes/No Type Question --
			UPDATE eq set Choices = N'[{"label":"No","value":2,"isSelected":false},{"label":"Yes","value":8,"isSelected":false}]'
			FROM Evaluation_Questions eq
			JOIN Evaluations ev on eq.Evaluation_Id = ev.Evaluation_Id WHERE
			eq.Evaluation_Question_Type = 2 AND ev.Evaluation_Type = 1 AND ev.TypeFormId IS NOT NULL AND ev.TypeFormId <> '' AND eq.Choices IS NULL AND ev.Evaluation_Id = @evaluationId


			UPDATE eq set Group_Name = N'Section 1'
			FROM Evaluation_Questions eq
			JOIN Evaluations ev on eq.Evaluation_Id = ev.Evaluation_Id WHERE
			ev.Evaluation_Type = 1 AND ev.TypeFormId IS NOT NULL AND ev.TypeFormId <> '' AND eq.Group_Name IS NULL
			 AND ev.Evaluation_Id = @evaluationId

		-- Insert Aggregates For Evaluation level
		DECLARE @loopCounter INT = 1
		WHILE @loopCounter <= 3
		BEGIN
			INSERT INTO Evaluation_Aggregations
			(
				Evaluation_Id,
				Evaluation_Run_Id,
				Evaluation_Question_Id,
				External_Question_Id,
				Aggregation_Type,
				Aggregation_Value,
				Choices,
				Updated_On
			)
			select
			Evaluation_Id,
			null,
			Evaluation_Question_Id,
			External_Question_Id,
			@loopCounter,
			0,
			case 
			when Evaluation_Question_Type = 1 and @loopCounter in (1,3) then 
			(
				(
					select cast(n as varchar(3)) as label,0 as aggregateValue 
					from (values(1),(2),(3),(4),(5),(6),(7),(8),(9),(10))a(n) where n < = Points
					FOR JSON PATH
				)
			) 
			when Evaluation_Question_Type = 2 and @loopCounter in (1,3) then 
			(
				(
					select * from
					(
						select 'yes' as label,0 as aggregateValue
						UNION
						select 'no' as label,0 as aggregateValue
					)a
					FOR JSON PATH
				)
			)
			when Evaluation_Question_Type = 3 and @loopCounter in (1,3) then
			(
				select label, 0 as aggregateValue

				from OPENJSON(Choices)
				WITH
				(
					label NVARCHAR(500) '$.label'
				)

				FOR JSON PATH
			)

			end,
			GETUTCDATE()
			from Evaluation_Questions
			WHERE Evaluation_Id =  @evaluationId

			SET @loopCounter = @loopCounter + 1
		END
END
GO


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
	@includeTotalCount BIT
)
AS
BEGIN
	set @fromTimePeriod = ISNULL(@fromTimePeriod, DATEADD(DAY, -30, GETUTCDATE()));
	set @toTimePeriod = ISNULL(@toTimePeriod, GETUTCDATE());

	declare @totalCount bigint = 0;
	declare @udfSummaryColumn nvarchar(max);
	declare @udfSummaryColumnWithAlias nvarchar(max);
	declare @subAdminFilter nvarchar(max);
	declare @artifactQuery nvarchar(max);
	declare @iltQuery nvarchar(max);
	declare @iltPrePostQuery nvarchar(max);
	declare @spQuery nvarchar(max);
	declare @go1Query nvarchar(max);
	declare @moocQuery nvarchar(max);
	declare @whereQuery nvarchar(max) = '';
    declare @query nvarchar(max);
	declare @isGo1Available bit = (select cast(isnull(JSON_VALUE(Setting_Value,'$.webEntitlements.isGo1Enabled'), 0) as bit) from Application_Settings where  Setting_Id = 33);
	declare @isArtifactAvailable bit = iif(exists (select 1 from Application_Settings where Setting_Id = 44 and JSON_VALUE(Setting_Value, '$.artifactModuleConfig.enabled') = 'true'), 1, 0);

	declare @moduleTerminology VARCHAR(300) = (select PluralForm from Terminology_View where ItemIdentifier = 'term_module' and Language = 'en')
	declare @artifactTerminology VARCHAR(300) = (select PluralForm from Terminology_View where ItemIdentifier = 'term_artefact' and Language = 'en')
	declare @spTerminology VARCHAR(300) = (select PluralForm from Terminology_View where ItemIdentifier = 'term_selfpaced_module' and Language = 'en')
	declare @iltTerminology VARCHAR(300) = (select PluralForm from Terminology_View where ItemIdentifier = 'term_classroom_module' and Language = 'en')  
	declare @moocTerminology VARCHAR(300) = (select PluralForm from Terminology_View where ItemIdentifier = 'term_mooc_module' and Language = 'en')  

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

	set @artifactQuery = N'
		(
			select sum(timeSpent) 
			from 
			(
				select 
					cast(
						dbo.MinOfTwo(
							sum(Learner_Artifact_Analytics.Time_Spent), 
							1.5 * max(Artifacts.Estimated_Duration_Seconds)
						) / 60.0 
					as decimal(18,2)) as timeSpent
				from Learner_Artifact_Analytics
				inner join Artifacts on Learner_Artifact_Analytics.Artifact_Id = Artifacts.Artifact_Id
				where Learner_Artifact_Analytics.User_Id = Users.User_Id
				and Learner_Artifact_Analytics.Viewed_On >= ''' + cast(@fromTimePeriod as varchar(100)) + '''
				and Learner_Artifact_Analytics.Viewed_On <= ''' + cast(@toTimePeriod as varchar(100)) + '''
				group by Artifacts.Artifact_Id
			) as tmp
		) as  ' + @artifactTimeSpentAlias 
	
	set @iltPrePostQuery = N'
		(
			select sum(timeSpent) 
			from 
			(
				select 
					cast(
						dbo.MinOfTwo(
							sum(DATEDIFF(second, Learner_Activity_Analytics.start_time, Learner_Activity_Analytics.end_time)), 
							(2 * MAX(Activities.Estimated_Duration))
						) / 60.0
					as decimal(18,2)) timeSpent
				from Learner_Activity_Analytics
				inner join Module_Activities_Mapping on Module_Activities_Mapping.Activity_ID = Learner_Activity_Analytics.Activity_Id
				inner join Modules on Modules.Module_ID = Module_Activities_Mapping.Module_Id
				inner join Activities on Activities.Activity_ID = Learner_Activity_Analytics.Activity_Id
				where Learner_Activity_Analytics.start_time >= ''' + cast(@fromTimePeriod as varchar(100)) + '''
				and Learner_Activity_Analytics.start_time <= ''' + cast(@toTimePeriod as varchar(100)) + '''
				and Modules.Module_Type = 4 -- ILT
				and Learner_Activity_Analytics.User_Id = Users.User_Id
				group by Activities.Activity_Id
			) as tmp
		) as  ' + @iltPrePostTimeSpentAlias

	set @iltQuery = N'
		(
			select sum(timeSpent) 
			from 
			(
				select 
					cast(SUM(dbo.GetTimeSpentOnModuleByLearner(Module_Audiences.User_Id, Module_Audiences.Module_ID)) as decimal(18,2)) timeSpent
				FROM Module_Audiences
				INNER JOIN Modules ON Modules.Module_ID = Module_Audiences.Module_ID
				INNER JOIN Module_Batches on Module_Batches.Module_Id = Module_Audiences.Module_ID 
					AND Module_Batches.Batch_Id = JSON_VALUE(Audience_Metadata, ''$.batchId'')
				WHERE Modules.Module_Type = 4
				AND Audience_Metadata IS NOT NULL and Audience_Metadata <> ''''
				and Module_Audiences.Is_Complete = 1
				and Module_Batches.Batch_Start_Date >= ''' + cast(@fromTimePeriod as varchar(100)) + '''
				and Module_Batches.Batch_Start_Date <= ''' + cast(@toTimePeriod as varchar(100)) + '''
				and Module_Audiences.User_Id = Users.User_Id
				group by Modules.Module_Id
			) as tmp
		) as   ' + @iltTimeSpentAlias

	set @spQuery = N'
		(
			select sum(timeSpent)
				from
				(
					select
						cast(dbo.MinOfTwo(
							sum(DATEDIFF(second, Learner_Activity_Analytics.start_time, Learner_Activity_Analytics.end_time)), 
							2 * MAX(Activities.Estimated_Duration)
						) / 60.0 as decimal(18,2)) timeSpent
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
					and Learner_Activity_Analytics.User_Id = Users.User_Id
					and Document_Activity_Details.Activity_Id is null -- ignore go1 courses
					group by Activities.Activity_ID
				) as tmp
		) as   ' + @spTimeSpentAlias

	set @go1Query = N'
		(
			select sum(timeSpent)
			from
			(
				select 
					cast(dbo.MinOfTwo(
						sum(DATEDIFF(second, Learner_Activity_Analytics.start_time, Learner_Activity_Analytics.end_time)), 
						2 * MAX(Activities.Estimated_Duration)
					) / 60.0 as decimal(18,2)) timeSpent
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
				and Learner_Activity_Analytics.User_Id = Users.User_Id
				group by Activities.Activity_ID
			) as tmp
		) as   ' + @go1TimeSpentAlias

	set @moocQuery = N'
		(
			select
				cast(sum(
					case when Module_Audiences.Cumulative_Time_Spent > 0 then
						dbo.MinOfTwo(Module_Audiences.Cumulative_Time_Spent, 2 * Modules.Module_Est_Time)
					else 
						(Modules.Module_Est_Time * Module_Audiences.Completion_Percentage) / 100.0
					end
				)
				as decimal(18,2)) timeSpent
			from Module_Audiences
			inner join Modules on Modules.Module_ID = Module_Audiences.Module_Id
			where Modules.Module_Type=3 -- MOOC
			and Module_Audiences.Published_On >= ''' + cast(@fromTimePeriod as varchar(100)) + '''
			and Module_Audiences.Published_On <= ''' + cast(@toTimePeriod as varchar(100)) + '''
			and Module_Audiences.User_Id = Users.User_Id
		) as ' + @moocTimeSpentAlias

	SELECT @udfSummaryColumnWithAlias = ISNULL(@udfSummaryColumnWithAlias + ',','') 
		   + columnName
	FROM (SELECT Field_Id, case when Field_Type = 'String' then 'Field_Value_' + cast(Field_ID as varchar(10)) else 'List_Item_Value_' + cast(Field_ID as varchar(10)) end + ' as [' + IIF(ISNULL(@isReport,0) = 0, REPLACE(Field_Name,' ','_'),Field_Name) + ']' as columnName FROM Organisation_Meta_Data_Definitions) AS columnNames

	SELECT @udfSummaryColumn = ISNULL(@udfSummaryColumn + ',','') 
		   + columnName
	FROM (SELECT Field_Id, case when Field_Type = 'String' then 'Field_Value_' + cast(Field_ID as varchar(10)) else 'List_Item_Value_' + cast(Field_ID as varchar(10)) end as columnName FROM Organisation_Meta_Data_Definitions) AS columnNames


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

	set @query = N'
		select 
			' + iif(isnull(@includeTotalCount, 0) = 1 and isnull(@isReport, 0) <> 1, cast(@totalCount as nvarchar(200)) + ' as TotalCount,', '') + '
			' + @userIdHeaderAlias + ',
			' + @userNameHeaderAlias + ',
			' + @emailHeaderAlias + ', 
			' + @userStatusAlias + ',
			' + iif(@isArtifactAvailable = 1, @artifactTimeSpentAlias + ' ,', '') + '
			' + @iltPrePostTimeSpentAlias + ',
			' + @iltTimeSpentAlias + ',
			' + @spTimeSpentAlias + ',
			' + iif(@isGo1Available = 1, @go1TimeSpentAlias + ' ,', '') + '
			' + @moocTimeSpentAlias + ',
			isnull(' + @iltPrePostTimeSpentAlias + ', 0) 
				+ isnull(' + @iltTimeSpentAlias + ', 0) 
				+ isnull(' + @spTimeSpentAlias + ', 0) 
				+ isnull(' + @moocTimeSpentAlias + ', 0)
				' + iif(@isArtifactAvailable = 1, ' + isnull(' + @artifactTimeSpentAlias + ', 0) ', '') + ' 
				' + iif(@isGo1Available = 1, ' + isnull(' + @go1TimeSpentAlias + ', 0) ', '') + '
			as ' + iif(@isReport = 1, '[Total Time Spent]', 'totalTimeSpent') + '
			' + iif(isnull(@udfSummaryColumnWithAlias, '') <> '', ' , ' + @udfSummaryColumnWithAlias, '') + '
		from (
			select 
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
				' + iif(@isArtifactAvailable = 1, @artifactQuery + ' ,', '') + '
				' + @iltPrePostQuery + ',
				' + @iltQuery + ',
				' + @spQuery + ',
				' + iif(@isGo1Available = 1, @go1Query + ' ,', '') + '
				' + @moocQuery + '
				' + iif(isnull(@udfSummaryColumn, '') <> '', ' , ' + @udfSummaryColumn, '') + '
			from Users
			inner join UDF_Summary on Users.User_Id = UDF_Summary.User_Id
			' + iif(@whereQuery <> '', ' where ', '') + @whereQuery + '
		) as result ' +
		iif(@isReport = 1,
			' order by [User Name] ', 
			'order by [' + @orderBy + '] ' + ISNULL(@orderByType,'asc ') + '
			OFFSET ' + ISNULL(cast(@offset as varchar(20)),'0') + ' ROWS 
			FETCH NEXT ' +ISNULL(cast(@fetchCount as varchar(20)),'2000000000')  + ' ROWS ONLY'
		) + '
	';

	exec(@query)
END
GO

INSERT INTO Evaluation_Audiences
		(
			Evaluation_Id,
			Evaluation_Run_Id,
			Evaluator_User_Id,
			Evaluatee_User_Id,
			Evaluation_Category,
			Evaluation_Status,
			Updated_On
		)
Select 
e.Evaluation_Id,
er.Evaluation_Run_Id,
ma.user_Id,
ma.user_Id,
1,
0,
ma.Published_On
from Module_Audiences ma
JOIN Modules m on ma.Module_ID = m.Module_ID
JOIN Evaluations e on ma.Module_ID = e.Evaluation_Entity_Id
JOIN Evaluation_Runs er on e.Evaluation_Id = er.Evaluation_Id
LEFT JOIN Evaluation_Audiences ea on ma.User_Id = ea.Evaluator_User_Id AND e.Evaluation_Id = ea.Evaluation_Id
WHERE ea.Evaluator_User_Id IS NULL AND m.Module_Type = 1 AND e.Evaluation_Type = 1 -- For now updating audiences for SP only --
GO


CREATE OR ALTER PROCEDURE Evaluations_GetEvaluationResponsesByUserForEntity
	@entityId INT,
	@runEntityId INT,
	@timezoneOffsetInMins INT
AS
BEGIN

--DROP TABLE IF EXISTS #tblResponses

DECLARE @Questions NVARCHAR(MAX)
DECLARE @QuestionsAlias NVARCHAR(MAX)
DECLARE @QuestionsColumn NVARCHAR(MAX)
DECLARE @UdfSummaryColumnName AS NVARCHAR(MAX)
DECLARE @Query NVARCHAR(MAX)
DECLARE @evaluationId INT
DECLARE @evaluationRunId INT
DECLARE @moduleHasBatch BIT

CREATE TABLE #tblResponses
(
	User_Id INT,
	Evaluation_Run_Id INT
)

SET @evaluationId = (select Evaluation_Id from Evaluations where Evaluation_Entity_Id = @entityId)
SET @evaluationRunId = (select Evaluation_Run_Id from Evaluation_Runs where Evaluation_Id = @evaluationId and Evaluation_Run_Entity_Id = @runEntityId)
SET @moduleHasBatch = 
(
	select TOP 1 cast(1 as BIT) from Evaluations
	inner join Module_Batches on Evaluations.Evaluation_Entity_Id = Module_Batches.Module_Id
	where Evaluation_Entity_Id = @entityId and Evaluation_Type = 1
)
SET @timezoneOffsetInMins = @timezoneOffsetInMins * -1

SELECT @UdfSummaryColumnName = ISNULL(@UdfSummaryColumnName + ',','') 
+ columnName
FROM (SELECT Field_Id, case when Field_Type = 'String' then 'Field_Value_' + cast(Field_ID as varchar(10)) else 'List_Item_Value_' + cast(Field_ID as varchar(10)) end + ' as [' +  Field_Name + ']' as columnName FROM Organisation_Meta_Data_Definitions) AS columnNames


SELECT @Questions= ISNULL(@Questions + ',','') 
+ QUOTENAME(Evaluation_Question_Id)
FROM (SELECT DISTINCT Evaluation_Question_Id FROM Evaluation_Questions where Evaluation_Id = @evaluationId) AS columnNames ORDER BY Evaluation_Question_Id;

SELECT @QuestionsAlias= ISNULL(@QuestionsAlias + ',','') 
+ EvaluationQuestion			
FROM (SELECT DISTINCT CONCAT(QUOTENAME(Evaluation_Question_Id),' as ',QUOTENAME(CONCAT(ROW_NUMBER() OVER (ORDER BY Evaluation_Question_Id),'. ',cast(Evaluation_Question as nvarchar(100))))) as EvaluationQuestion,Evaluation_Question_Id FROM Evaluation_Questions where Evaluation_Id = @evaluationId) AS columnNames ORDER BY Evaluation_Question_Id;

SELECT @QuestionsColumn= ISNULL(@QuestionsColumn + ',','') 
+ columnName
FROM (SELECT DISTINCT QUOTENAME(Evaluation_Question_Id) + ' NVARCHAR(MAX)' as columnName,Evaluation_Question_Id FROM Evaluation_Questions where Evaluation_Id = @evaluationId) AS columnNames ORDER BY Evaluation_Question_Id

SET @Query = 'ALTER TABLE #tblResponses ADD ' + @QuestionsColumn

EXEC(@Query)

SET @Query = 
N'
insert into #tblResponses
select
*
from
(
select 
Evaluator_User_Id,
Evaluation_Run_Id,
Question.Evaluation_Question_Id as Question,
case
when Question.Evaluation_Question_Type = 1 then convert(nvarchar,convert(DOUBLE PRECISION,Evaluation_Responses.Points))
when Question.Evaluation_Question_Type = 2 then case when Yes_Or_No = 1 then ''Yes'' else ''No'' end
when Question.Evaluation_Question_Type = 3 then 
case when ISJSON(Choice) > 0 THEN
CASE WHEN ''Others'' IN ( SELECT value FROM OPENJSON(Choice,''$''))  
	THEN
	(select STRING_AGG([value],'','') from OPENJSON(Choice)) +'' - '' + [Response_Text]
	ELSE
	(select STRING_AGG([value],'','') from OPENJSON(Choice))
	END
ELSE
	Choice
END
when Question.Evaluation_Question_Type = 4 then Response_Text
end
as UserResponse
from Evaluations 
inner join Evaluation_Questions Question on Evaluations.Evaluation_Id = Question.Evaluation_Id
left join Evaluation_Responses on Evaluations.Evaluation_Id = Evaluation_Responses.Evaluation_Id and Question.Evaluation_Question_Id = Evaluation_Responses.Evaluation_Question_Id

where 
Evaluation_Entity_Id = ' + cast(@entityId as VARCHAR(50)) + ' 
' + IIF(@runEntityId is not null, ' and Evaluation_Run_Id = ' + cast(@evaluationRunId as VARCHAR(50)) ,'') + '

)sourceTable
PIVOT
(
	MAX(UserResponse) FOR Question in (' + @Questions + ')
)pivotTable
'

EXEC(@Query)


SET @Query = 
N'
select 
User_Name as [User Id],
CONCAT(First_Name,'' '',Last_Name) as [User Name],
' + IIF(ISNULL(@moduleHasBatch,0) = 1, ' Batch_Name as [Batch Name],CAST(SWITCHOFFSET(Batch_Start_Date,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS DATETIME) as [Batch Start Date],CAST(SWITCHOFFSET(Batch_End_Date,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS DATETIME) as [Batch End Date],Instructors,' ,'') + '
' + REPLACE(REPLACE(@QuestionsAlias, CHAR(10),''),CHAR(13),'') + ',
' + @UdfSummaryColumnName + '
from
#tblResponses
inner join Users on #tblResponses.User_Id = Users.User_Id
' + 

case when ISNULL(@moduleHasBatch,0) = 1
then
'inner join Evaluation_Runs on  #tblResponses.Evaluation_Run_Id = Evaluation_Runs.Evaluation_Run_Id
inner join Module_Batches on Evaluation_Runs.Evaluation_Run_Entity_Id = Module_Batches.Batch_Id and Module_Batches.Module_Id = ' + cast(@entityId as VARCHAR(50)) + '
cross apply
(
	select
	STRING_AGG(First_Name + '' '' + Last_Name,'','') Instructors
	from Module_Batch_Instructors
	inner join Users on Module_Batch_Instructors.Instructor_User_Id = Users.User_Id
	where Module_Id = Module_Batches.Module_Id and
	Batch_Id = Module_Batches.Batch_Id
)  as Instructors
'
else
''
end
 + '
left join UDF_Summary on Users.User_Id = UDF_Summary.User_Id
ORDER BY CONCAT(First_Name,'' '',Last_Name)
'

EXEC(@Query)


END

GO


UPDATE Constants_Activity_Types SET Type_Name = 'Documents / Slides' WHERE Type_Id = 1
UPDATE Constants_Activity_Types SET Type_Name = 'Open-ended / Subjective Assessments' WHERE Type_Id = 2
UPDATE Constants_Activity_Types SET Type_Name = 'Objective-Type Quizzes' WHERE Type_Id = 3
UPDATE Constants_Activity_Types SET Type_Name = 'Web Links' WHERE Type_Id = 6
UPDATE Constants_Activity_Types SET Type_Name = 'Videos' WHERE Type_Id = 8
UPDATE Constants_Activity_Types SET Type_Name = 'Interactives / Games / Simulations' WHERE Type_Id = 9
UPDATE Constants_Activity_Types SET Type_Name = 'YouTube Videos' WHERE Type_Id = 11
UPDATE Constants_Activity_Types SET Type_Name = 'Flash Cards' WHERE Type_Id = 12
GO


SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO

-- ========================================================
-- Author:      Arun Jayaraman
-- Create Date: 22nd March 2021
-- Description: Gets learner time spent detailed analytics 
-- ========================================================
CREATE OR ALTER PROCEDURE [dbo].[GetLearnerTimeSpentDetailedAnalytics]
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
	@moduleType INT,
	@activityType INT,
	@orderBy NVARCHAR(50),
	@orderByType NVARCHAR(50),
	@fromTimePeriod DATETIME,
	@toTimePeriod DATETIME,
	@searchText NVARCHAR(150),
	@isReport BIT,
	@includeTotalCount BIT
)
AS
BEGIN
	set @fromTimePeriod = ISNULL(@fromTimePeriod, DATEADD(DAY, -30, GETUTCDATE()));
	set @toTimePeriod = ISNULL(@toTimePeriod, GETUTCDATE());

	declare @udfSummaryColumnName nvarchar(max);
	declare @subAdminFilter nvarchar(max);
	declare @artifactQuery nvarchar(max);
	declare @iltQuery nvarchar(max);
	declare @iltPrePostQuery nvarchar(max);
	declare @spQuery nvarchar(max);
	declare @moocQuery nvarchar(max);
	declare @whereQuery nvarchar(max) = '';
    declare @query nvarchar(max) = '';
	declare @userDetailsColumns nvarchar(max) = '';
	declare @dummySelectQuery nvarchar(max) = '';

	declare @isArtifactAvailable bit = iif(exists (select 1 from Application_Settings where Setting_Id = 44 and JSON_VALUE(Setting_Value, '$.artifactModuleConfig.enabled') = 'true'), 1, 0);

	declare @moduleTerminology VARCHAR(300) = (select SingularForm from Terminology_View where ItemIdentifier = 'term_module' and Language = 'en')
	declare @artifactTerminology VARCHAR(300) = (select SingularForm from Terminology_View where ItemIdentifier = 'term_artefact' and Language = 'en')
	declare @spTerminology VARCHAR(300) = (select SingularForm from Terminology_View where ItemIdentifier = 'term_selfpaced_module' and Language = 'en')
	declare @iltTerminology VARCHAR(300) = (select SingularForm from Terminology_View where ItemIdentifier = 'term_classroom_module' and Language = 'en')  
	declare @moocTerminology VARCHAR(300) = (select SingularForm from Terminology_View where ItemIdentifier = 'term_mooc_module' and Language = 'en')  
	declare @batchTerminology VARCHAR(300) = 'Batch'  

	declare @activityTypeHeaderAlias VARCHAR(300) = iif(@isReport = 1, '[Activity Type]', 'activityType')
	declare @activityNameHeaderAlias VARCHAR(300) = iif(@isReport = 1, '[Activity Name]', 'activityName')
	declare @moduleTypeHeaderAlias VARCHAR(300) = iif(@isReport = 1, '[' + @moduleTerminology + ' Type]', 'moduleType')
	declare @moduleNameHeaderAlias VARCHAR(300) = iif(@isReport = 1, '[' + @moduleTerminology + ' Name]', 'moduleName')
	declare @languageHeaderAlias VARCHAR(300) = iif(@isReport = 1, '[Language]', 'language')

	SELECT @udfSummaryColumnName = ISNULL(@udfSummaryColumnName + ',','') 
		   + columnName
	FROM (SELECT Field_Id, case when Field_Type = 'String' then 'Field_Value_' + cast(Field_ID as varchar(10)) else 'List_Item_Value_' + cast(Field_ID as varchar(10)) end + ' as [' + IIF(ISNULL(@isReport,0) = 0, REPLACE(Field_Name,' ','_'),Field_Name) + ']' as columnName FROM Organisation_Meta_Data_Definitions) AS columnNames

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

	if ISNULL(@searchText, '') <> ''
		set @whereQuery += iif(@whereQuery <> '', ' and ', '') + N' 
		(
			Users.First_Name like ''%' + @searchText + '%''
			or Users.Last_Name like ''%' + @searchText + '%''
			or Users.User_Name like ''%' + @searchText + '%''
			or Users.Email like ''%' + @searchText + '%''
		)
		'

	set @userDetailsColumns = N'
		Users.User_Name ' + iif(@isReport = 1, '[User ID]', 'userId') + ',
		Users.First_Name + '' '' + Users.Last_Name ' + iif(@isReport = 1, '[User Name]', 'userName') + ',
		Users.Email ' + iif(@isReport = 1, '[Email]', 'email') + ',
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
		end as ' + iif(@isReport = 1, '[User Status]', 'userStatus') + '
	'

	set @dummySelectQuery = N' 
		select top 0 
			' + @userDetailsColumns + ',
			null ' + @languageHeaderAlias + ',
			null ' + @activityTypeHeaderAlias + ',
			null ' + @activityNameHeaderAlias + ',
			null ' + @moduleTypeHeaderAlias + ',
			null ' + @moduleNameHeaderAlias + ',
			null timeSpent
			' + iif(isnull(@udfSummaryColumnName, '') <> '', ' , ' + @udfSummaryColumnName, '') + '
		from Users
		INNER JOIN UDF_Summary on Users.User_Id = UDF_Summary.User_Id
	'
	
	if @activityType is null and isnull(@moduleType, 5) = 5 and @isArtifactAvailable = 1
	begin
		set @artifactQuery = N'
			select 
				' + @userDetailsColumns + ',
				''English'' ' + @languageHeaderAlias + ',
				tmp.activityType ' + @activityTypeHeaderAlias + ',
				tmp.activityName ' + @activityNameHeaderAlias + ',
				tmp.moduleType ' + @moduleTypeHeaderAlias + ',
				tmp.moduleName ' + @moduleNameHeaderAlias + ',
				' + iif(@isReport = 1, 'iif(tmp.timeSpent < 1, ''< 1 Minute'', cast(tmp.timeSpent as nvarchar(150))) [Time Spent (mins)]', 'tmp.timeSpent') + '
				' + iif(isnull(@udfSummaryColumnName, '') <> '', ' , ' + @udfSummaryColumnName, '') + '
			from 
			(
				select 
					null activityType,
					null activityName,
					''' + @artifactTerminology + ''' moduleType,
					Artifacts.Artifact_Name moduleName,
					cast(
						dbo.MinOfTwo(
							sum(Learner_Artifact_Analytics.Time_Spent), 
							1.5 * max(Artifacts.Estimated_Duration_Seconds)
						) / 60.0 
					as decimal(18,2)) as timeSpent,
					Learner_Artifact_Analytics.User_Id
				from Learner_Artifact_Analytics
				INNER JOIN Artifacts on Learner_Artifact_Analytics.Artifact_Id = Artifacts.Artifact_Id
				where Learner_Artifact_Analytics.Viewed_On >= ''' + cast(@fromTimePeriod as varchar(100)) + '''
				and Learner_Artifact_Analytics.Viewed_On <= ''' + cast(@toTimePeriod as varchar(100)) + '''
				group by Artifacts.Artifact_Id, Artifacts.Artifact_Name, Learner_Artifact_Analytics.User_Id
			) as tmp
			INNER JOIN Users on tmp.User_Id = Users.User_Id
			INNER JOIN UDF_Summary on Users.User_Id = UDF_Summary.User_Id
			' + iif(@whereQuery <> '', ' where ', '') + @whereQuery + '
		'
	end
	else set @artifactQuery = @dummySelectQuery

	if isnull(@moduleType, 4) = 4 and isnull(@activityType, 0) <> 100
	begin
		set @iltPrePostQuery = N'
			select 
				' + @userDetailsColumns + ',
				tmp.language ' + @languageHeaderAlias + ',
				tmp.activityType ' + @activityTypeHeaderAlias + ',
				tmp.activityName ' + @activityNameHeaderAlias + ',
				tmp.moduleType ' + @moduleTypeHeaderAlias + ',
				tmp.moduleName ' + @moduleNameHeaderAlias + ',
				' + iif(@isReport = 1, 'iif(tmp.timeSpent < 1, ''< 1 Minute'', cast(tmp.timeSpent as nvarchar(150))) [Time Spent (mins)]', 'tmp.timeSpent') + '
				' + iif(isnull(@udfSummaryColumnName, '') <> '', ' , ' + @udfSummaryColumnName, '') + '
			from 
			(
				select  
					isnull(Constants_Language.Language_Name, ''English'') language,
					Constants_Activity_Types.Type_Name activityType,
					Activities.Activity_Name activityName,
					''' + @iltTerminology + ''' moduleType,
					Modules.Module_Name moduleName,
					cast(dbo.MinOfTwo(
						sum(DATEDIFF(second, Learner_Activity_Analytics.start_time, Learner_Activity_Analytics.end_time)), 
						(2 * MAX(Activities.Estimated_Duration))
					) / 60.0 as decimal(18,2)) timeSpent,
					Learner_Activity_Analytics.User_Id
				from Learner_Activity_Analytics
				inner join Module_Activities_Mapping on Module_Activities_Mapping.Activity_ID = Learner_Activity_Analytics.Activity_Id
				inner join Modules on Modules.Module_ID = Module_Activities_Mapping.Module_Id
				inner join Activities on Activities.Activity_ID = Learner_Activity_Analytics.Activity_Id
				inner join Constants_Activity_Types on Constants_Activity_Types.Type_Id = Activities.Activity_Type_Id
				left join Constants_Language on Constants_Language.Disprz_Language_Code = iif(isjson(Module_Activities_Mapping.Mapping_Meta_Data) = 1, json_value(Module_Activities_Mapping.Mapping_Meta_Data, ''$.contentLanguage''), null)
				where Learner_Activity_Analytics.start_time >= ''' + cast(@fromTimePeriod as varchar(100)) + '''
				and Learner_Activity_Analytics.start_time <= ''' + cast(@toTimePeriod as varchar(100)) + '''
				and Modules.Module_Type = 4 -- ILT
				' + iif(@activityType is not null, ' and Activities.Activity_Type_Id = ' + cast(@activityType as varchar(10)), '') + '
				group by Activities.Activity_Id, 
						 Constants_Activity_Types.Type_Name, 
						 Activities.Activity_Name, 
						 Modules.Module_Name, 
						 Learner_Activity_Analytics.User_Id,
						 Constants_Language.Language_Name
			) as tmp
			INNER JOIN Users on tmp.User_Id = Users.User_Id
			INNER JOIN UDF_Summary on Users.User_Id = UDF_Summary.User_Id
			' + iif(@whereQuery <> '', ' where ', '') + @whereQuery + '
		'
	end
	else set @iltPrePostQuery = @dummySelectQuery

	if isnull(@moduleType, 4) = 4 and isnull(@activityType, 101) = 101
	begin
		set @iltQuery = N'
			select 
				' + @userDetailsColumns + ',
				''English'' ' + @languageHeaderAlias + ',
				tmp.activityType ' + @activityTypeHeaderAlias + ',
				tmp.activityName ' + @activityNameHeaderAlias + ',
				tmp.moduleType ' + @moduleTypeHeaderAlias + ',
				tmp.moduleName ' + @moduleNameHeaderAlias + ',
				' + iif(@isReport = 1, 'iif(tmp.timeSpent < 1, ''< 1 Minute'', cast(tmp.timeSpent as nvarchar(150))) [Time Spent (mins)]', 'tmp.timeSpent') + '
				' + iif(isnull(@udfSummaryColumnName, '') <> '', ' , ' + @udfSummaryColumnName, '') + '
			from 
			(
				select 
					''' + @batchTerminology + ''' activityType,
					Module_Batches.Batch_Name activityName,
					''' + @iltTerminology + ''' moduleType,
					Modules.Module_Name moduleName,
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
				group by Modules.Module_Id, Modules.Module_Name, Module_Audiences.User_Id, Module_Batches.Batch_Name
			) as tmp
			INNER JOIN Users on tmp.User_Id = Users.User_Id
			INNER JOIN UDF_Summary on Users.User_Id = UDF_Summary.User_Id
			' + iif(@whereQuery <> '', ' where ', '') + @whereQuery + '
		'
	end
	else set @iltQuery = @dummySelectQuery

	if isnull(@moduleType, 1) = 1
	begin
		set @spQuery = N'
			select 
				' + @userDetailsColumns + ',
				tmp.language ' + @languageHeaderAlias + ',
				tmp.activityType ' + @activityTypeHeaderAlias + ',
				tmp.activityName ' + @activityNameHeaderAlias + ',
				tmp.moduleType ' + @moduleTypeHeaderAlias + ',
				tmp.moduleName ' + @moduleNameHeaderAlias + ',
				' + iif(@isReport = 1, 'iif(tmp.timeSpent < 1, ''< 1 Minute'', cast(tmp.timeSpent as nvarchar(150))) [Time Spent (mins)]', 'tmp.timeSpent') + '
				' + iif(isnull(@udfSummaryColumnName, '') <> '', ' , ' + @udfSummaryColumnName, '') + '
			from 
			(
				select
					isnull(Constants_Language.Language_Name, ''English'') language,
					case 
						when Document_Activity_Details.Activity_Id is not null then
							''Go1 Activity''
						else Constants_Activity_Types.Type_Name 
						end as activityType,
					Activities.Activity_Name activityName,
					''' + @spTerminology + ''' moduleType,
					Modules.Module_Name moduleName,
					cast(dbo.MinOfTwo(
						sum(DATEDIFF(second, Learner_Activity_Analytics.start_time, Learner_Activity_Analytics.end_time)), 
						2 * MAX(Activities.Estimated_Duration)
					) / 60.0 as decimal(18,2)) timeSpent,
					Learner_Activity_Analytics.User_Id
				from Learner_Activity_Analytics
				inner join Module_Activities_Mapping on  Module_Activities_Mapping.Activity_ID = Learner_Activity_Analytics.Activity_Id
				inner join Activities on Activities.Activity_Id = Learner_Activity_Analytics.Activity_Id
				inner join Constants_Activity_Types on Constants_Activity_Types.Type_Id = Activities.Activity_Type_Id
				inner join Modules on Modules.Module_ID = Module_Activities_Mapping.Module_Id
				left join Constants_Language 
					on Constants_Language.Disprz_Language_Code in (
						iif(isjson(Module_Activities_Mapping.Mapping_Meta_Data) = 1, json_value(Module_Activities_Mapping.Mapping_Meta_Data, ''$.contentLanguage''), null),
						iif(isjson(Modules.Module_Metadata) = 1, json_value(Modules.Module_Metadata, ''$.language''), null)
					)
				left join Document_Activity_Details on Document_Activity_Details.Activity_Id = Learner_Activity_Analytics.Activity_Id
					and Document_Activity_Details.file_extn=''zip''
					and isnumeric(substring(reverse(Original_File_Url), 4, charindex(''/'', reverse(Original_File_Url)) - 4)) = 1
				where Learner_Activity_Analytics.start_time >= ''' + cast(@fromTimePeriod as varchar(100)) + '''
				and Learner_Activity_Analytics.start_time <= ''' + cast(@toTimePeriod as varchar(100)) + '''
				and Modules.Module_Type=1 -- SP
				' + iif(
						@activityType is not null, 
						iif(
							@activityType = 100, 
							' and Document_Activity_Details.Activity_Id is not null '
							, ' and Document_Activity_Details.Activity_Id is null and Activities.Activity_Type_Id = ' + cast(@activityType as varchar(10))) 
					, '') + '
				group by Activities.Activity_ID, 
					Activities.Activity_Name, 
					Modules.Module_Name, 
					Learner_Activity_Analytics.User_Id, 
					Document_Activity_Details.Activity_Id,
					Constants_Activity_Types.Type_Name,
					Constants_Language.Language_Name
			) as tmp
			INNER JOIN Users on tmp.User_Id = Users.User_Id
			INNER JOIN UDF_Summary on Users.User_Id = UDF_Summary.User_Id
			' + iif(@whereQuery <> '', ' where ', '') + @whereQuery + '
		'
	end 
	else set @spQuery = @dummySelectQuery
	
	if isnull(@moduleType, 3) = 3 and @activityType is null
	begin
		set @moocQuery = N'
			select 
				' + @userDetailsColumns + ',
				tmp.language ' + @languageHeaderAlias + ',
				tmp.activityType ' + @activityTypeHeaderAlias + ',
				tmp.activityName ' + @activityNameHeaderAlias + ',
				tmp.moduleType ' + @moduleTypeHeaderAlias + ',
				tmp.moduleName ' + @moduleNameHeaderAlias + ',
				' + iif(@isReport = 1, 'iif(tmp.timeSpent < 1, ''< 1 Minute'', cast(tmp.timeSpent as nvarchar(150))) [Time Spent (mins)]', 'tmp.timeSpent') + '
				' + iif(isnull(@udfSummaryColumnName, '') <> '', ' , ' + @udfSummaryColumnName, '') + '
			from 
			(
				select
					isnull(Constants_Language.Language_Name, ''English'') language,
					null activityType,
					null activityName,
					''' + @moocTerminology + ''' moduleType,
					Modules.Module_Name moduleName,
					cast(case when Module_Audiences.Cumulative_Time_Spent > 0 then
							dbo.MinOfTwo(Module_Audiences.Cumulative_Time_Spent, 2 * Modules.Module_Est_Time)
						else 
							(Modules.Module_Est_Time * Module_Audiences.Completion_Percentage) / 100.0
						end as decimal(18,2)) as timeSpent,
					Module_Audiences.User_Id
				from Module_Audiences
				inner join Modules on Modules.Module_ID = Module_Audiences.Module_Id
				left join Constants_Language
					on Constants_Language.Disprz_Language_Code = iif(isjson(Modules.Module_Metadata) = 1, json_value(Modules.Module_Metadata, ''$.language''), null)
				where Modules.Module_Type=3 -- MOOC
				and Module_Audiences.Published_On >= ''' + cast(@fromTimePeriod as varchar(100)) + '''
				and Module_Audiences.Published_On <= ''' + cast(@toTimePeriod as varchar(100)) + '''
			) as tmp
			INNER JOIN Users on tmp.User_Id = Users.User_Id
			INNER JOIN UDF_Summary on Users.User_Id = UDF_Summary.User_Id
			' + iif(@whereQuery <> '', ' where ', '') + @whereQuery + '
		'
	end
	else set @moocQuery = @dummySelectQuery

	set @query = N'
		select 
			' + iif(@includeTotalCount = 1 and isnull(@isReport, 0) <> 1, 'COUNT(1) OVER() as TotalCount,', '') + '
			*
		from (
			( ' + @artifactQuery + ' ) union all
			( ' + @iltPrePostQuery + ' ) union all
			( ' + @iltQuery + ' ) union all
			( ' + @spQuery + ' ) union all
			( ' + @moocQuery + ' )
		) as result ' +
		iif(@isReport = 1,
			' order by [User Name] ', 
			'order by [' + @orderBy + '] ' + ISNULL(@orderByType,'asc ') + '
			OFFSET ' + ISNULL(cast(@offset as varchar(20)),'0') + ' ROWS 
			FETCH NEXT ' +ISNULL(cast(@fetchCount as varchar(20)),'2000000000')  + ' ROWS ONLY'
		) + '
	';

	exec(@query)
END
GO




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
	@includeTotalCount BIT
)
AS
BEGIN
	set @fromTimePeriod = ISNULL(@fromTimePeriod, DATEADD(DAY, -30, GETUTCDATE()));
	set @toTimePeriod = ISNULL(@toTimePeriod, GETUTCDATE());

	declare @totalCount bigint = 0;
	declare @udfSummaryColumn nvarchar(max);
	declare @udfSummaryColumnWithAlias nvarchar(max);
	declare @subAdminFilter nvarchar(max);
	declare @artifactQuery nvarchar(max);
	declare @iltQuery nvarchar(max);
	declare @iltPrePostQuery nvarchar(max);
	declare @spQuery nvarchar(max);
	declare @go1Query nvarchar(max);
	declare @moocQuery nvarchar(max);
	declare @whereQuery nvarchar(max) = '';
    declare @query nvarchar(max);
	declare @isGo1Available bit = (select cast(isnull(JSON_VALUE(Setting_Value,'$.webEntitlements.isGo1Enabled'), 0) as bit) from Application_Settings where  Setting_Id = 33);
	declare @isArtifactAvailable bit = iif(exists (select 1 from Application_Settings where Setting_Id = 44 and JSON_VALUE(Setting_Value, '$.artifactModuleConfig.enabled') = 'true'), 1, 0);

	declare @moduleTerminology VARCHAR(300) = (select PluralForm from Terminology_View where ItemIdentifier = 'term_module' and Language = 'en')
	declare @artifactTerminology VARCHAR(300) = (select PluralForm from Terminology_View where ItemIdentifier = 'term_artefact' and Language = 'en')
	declare @spTerminology VARCHAR(300) = (select PluralForm from Terminology_View where ItemIdentifier = 'term_selfpaced_module' and Language = 'en')
	declare @iltTerminology VARCHAR(300) = (select PluralForm from Terminology_View where ItemIdentifier = 'term_classroom_module' and Language = 'en')  
	declare @moocTerminology VARCHAR(300) = (select PluralForm from Terminology_View where ItemIdentifier = 'term_mooc_module' and Language = 'en')  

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

	set @artifactQuery = N'
		(
			select sum(timeSpent) 
			from 
			(
				select 
					cast(
						dbo.MinOfTwo(
							sum(Learner_Artifact_Analytics.Time_Spent), 
							1.5 * max(Artifacts.Estimated_Duration_Seconds)
						) / 60.0 
					as decimal(18,2)) as timeSpent
				from Learner_Artifact_Analytics
				inner join Artifacts on Learner_Artifact_Analytics.Artifact_Id = Artifacts.Artifact_Id
				where Learner_Artifact_Analytics.User_Id = Users.User_Id
				and Learner_Artifact_Analytics.Viewed_On >= ''' + cast(@fromTimePeriod as varchar(100)) + '''
				and Learner_Artifact_Analytics.Viewed_On <= ''' + cast(@toTimePeriod as varchar(100)) + '''
				group by Artifacts.Artifact_Id
			) as tmp
		) as  ' + @artifactTimeSpentAlias 
	
	set @iltPrePostQuery = N'
		(
			select sum(timeSpent) 
			from 
			(
				select 
					cast(
						dbo.MinOfTwo(
							sum(DATEDIFF(second, Learner_Activity_Analytics.start_time, Learner_Activity_Analytics.end_time)), 
							(2 * MAX(Activities.Estimated_Duration))
						) / 60.0
					as decimal(18,2)) timeSpent
				from Learner_Activity_Analytics
				inner join Module_Activities_Mapping on Module_Activities_Mapping.Activity_ID = Learner_Activity_Analytics.Activity_Id
				inner join Modules on Modules.Module_ID = Module_Activities_Mapping.Module_Id
				inner join Activities on Activities.Activity_ID = Learner_Activity_Analytics.Activity_Id
				where Learner_Activity_Analytics.start_time >= ''' + cast(@fromTimePeriod as varchar(100)) + '''
				and Learner_Activity_Analytics.start_time <= ''' + cast(@toTimePeriod as varchar(100)) + '''
				and Modules.Module_Type = 4 -- ILT
				and Learner_Activity_Analytics.User_Id = Users.User_Id
				group by Activities.Activity_Id
			) as tmp
		) as  ' + @iltPrePostTimeSpentAlias

	set @iltQuery = N'
		(
			select sum(timeSpent) 
			from 
			(
				select 
					cast(SUM(dbo.GetTimeSpentOnModuleByLearner(Module_Audiences.User_Id, Module_Audiences.Module_ID)) as decimal(18,2)) timeSpent
				FROM Module_Audiences
				INNER JOIN Modules ON Modules.Module_ID = Module_Audiences.Module_ID
				INNER JOIN Module_Batches on Module_Batches.Module_Id = Module_Audiences.Module_ID 
					AND Module_Batches.Batch_Id = JSON_VALUE(Audience_Metadata, ''$.batchId'')
				WHERE Modules.Module_Type = 4
				AND Audience_Metadata IS NOT NULL and Audience_Metadata <> ''''
				and Module_Audiences.Is_Complete = 1
				and Module_Batches.Batch_Start_Date >= ''' + cast(@fromTimePeriod as varchar(100)) + '''
				and Module_Batches.Batch_Start_Date <= ''' + cast(@toTimePeriod as varchar(100)) + '''
				and Module_Audiences.User_Id = Users.User_Id
				group by Modules.Module_Id
			) as tmp
		) as   ' + @iltTimeSpentAlias

	set @spQuery = N'
		(
			select sum(timeSpent)
				from
				(
					select
						cast(dbo.MinOfTwo(
							sum(DATEDIFF(second, Learner_Activity_Analytics.start_time, Learner_Activity_Analytics.end_time)), 
							2 * MAX(Activities.Estimated_Duration)
						) / 60.0 as decimal(18,2)) timeSpent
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
					and Learner_Activity_Analytics.User_Id = Users.User_Id
					and Document_Activity_Details.Activity_Id is null -- ignore go1 courses
					group by Activities.Activity_ID
				) as tmp
		) as   ' + @spTimeSpentAlias

	set @go1Query = N'
		(
			select sum(timeSpent)
			from
			(
				select 
					cast(dbo.MinOfTwo(
						sum(DATEDIFF(second, Learner_Activity_Analytics.start_time, Learner_Activity_Analytics.end_time)), 
						2 * MAX(Activities.Estimated_Duration)
					) / 60.0 as decimal(18,2)) timeSpent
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
				and Learner_Activity_Analytics.User_Id = Users.User_Id
				group by Activities.Activity_ID
			) as tmp
		) as   ' + @go1TimeSpentAlias

	set @moocQuery = N'
		(
			select
				cast(sum(
					case when Module_Audiences.Cumulative_Time_Spent > 0 then
						dbo.MinOfTwo(Module_Audiences.Cumulative_Time_Spent, 2 * Modules.Module_Est_Time)
					else 
						(Modules.Module_Est_Time * Module_Audiences.Completion_Percentage) / 100.0
					end
				)
				as decimal(18,2)) timeSpent
			from Module_Audiences
			inner join Modules on Modules.Module_ID = Module_Audiences.Module_Id
			where Modules.Module_Type=3 -- MOOC
			and Module_Audiences.Published_On >= ''' + cast(@fromTimePeriod as varchar(100)) + '''
			and Module_Audiences.Published_On <= ''' + cast(@toTimePeriod as varchar(100)) + '''
			and Module_Audiences.User_Id = Users.User_Id
		) as ' + @moocTimeSpentAlias

	SELECT @udfSummaryColumnWithAlias = ISNULL(@udfSummaryColumnWithAlias + ',','') 
		   + columnName
	FROM (SELECT Field_Id, case when Field_Type = 'String' then 'Field_Value_' + cast(Field_ID as varchar(10)) else 'List_Item_Value_' + cast(Field_ID as varchar(10)) end + ' as [' + IIF(ISNULL(@isReport,0) = 0, REPLACE(Field_Name,' ','_'),Field_Name) + ']' as columnName FROM Organisation_Meta_Data_Definitions) AS columnNames

	SELECT @udfSummaryColumn = ISNULL(@udfSummaryColumn + ',','') 
		   + columnName
	FROM (SELECT Field_Id, case when Field_Type = 'String' then 'Field_Value_' + cast(Field_ID as varchar(10)) else 'List_Item_Value_' + cast(Field_ID as varchar(10)) end as columnName FROM Organisation_Meta_Data_Definitions) AS columnNames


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

	set @query = N'
		select 
			' + iif(isnull(@includeTotalCount, 0) = 1 and isnull(@isReport, 0) <> 1, cast(@totalCount as nvarchar(200)) + ' as TotalCount,', '') + '
			' + @userIdHeaderAlias + ',
			' + @userNameHeaderAlias + ',
			' + @emailHeaderAlias + ', 
			' + @userStatusAlias + ',
			' + iif(@isArtifactAvailable = 1, @artifactTimeSpentAlias + ' ,', '') + '
			' + @iltPrePostTimeSpentAlias + ',
			' + @iltTimeSpentAlias + ',
			' + @spTimeSpentAlias + ',
			' + iif(@isGo1Available = 1, @go1TimeSpentAlias + ' ,', '') + '
			' + @moocTimeSpentAlias + ',
			isnull(' + @iltPrePostTimeSpentAlias + ', 0) 
				+ isnull(' + @iltTimeSpentAlias + ', 0) 
				+ isnull(' + @spTimeSpentAlias + ', 0) 
				+ isnull(' + @moocTimeSpentAlias + ', 0)
				' + iif(@isArtifactAvailable = 1, ' + isnull(' + @artifactTimeSpentAlias + ', 0) ', '') + ' 
				' + iif(@isGo1Available = 1, ' + isnull(' + @go1TimeSpentAlias + ', 0) ', '') + '
			as ' + iif(@isReport = 1, '[Total Time Spent]', 'totalTimeSpent') + '
			' + iif(isnull(@udfSummaryColumnWithAlias, '') <> '', ' , ' + @udfSummaryColumnWithAlias, '') + '
		from (
			select 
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
				' + iif(@isArtifactAvailable = 1, @artifactQuery + ' ,', '') + '
				' + @iltPrePostQuery + ',
				' + @iltQuery + ',
				' + @spQuery + ',
				' + iif(@isGo1Available = 1, @go1Query + ' ,', '') + '
				' + @moocQuery + '
				' + iif(isnull(@udfSummaryColumn, '') <> '', ' , ' + @udfSummaryColumn, '') + '
			from Users
			inner join UDF_Summary on Users.User_Id = UDF_Summary.User_Id
			' + iif(@whereQuery <> '', ' where ', '') + @whereQuery + '
		) as result ' +
		iif(@isReport = 1,
			' order by [User Name] ', 
			'order by [' + @orderBy + '] ' + ISNULL(@orderByType,'asc ') + '
			OFFSET ' + ISNULL(cast(@offset as varchar(20)),'0') + ' ROWS 
			FETCH NEXT ' +ISNULL(cast(@fetchCount as varchar(20)),'2000000000')  + ' ROWS ONLY'
		) + '
	';

	exec(@query)
END
GO




Update Constants_Email_Types set Email_Subject = 'Live session summary for session on {{moduleName}}', Email_Placeholders = 'firstName,lastName,moduleName,skillName' where Email_Type_Id = 50
GO


update Learner_Journeys
set
Journey_MetaData = JSON_MODIFY(Journey_MetaData, '$.assignmentType', 2)
Where Learner_Journeys.Journey_Type = 2 and Journey_MetaData is not null 
GO


Update Application_Settings set Setting_Value = JSON_MODIFY(Setting_Value,'$.peopleEvaluationConfiguration.evaluationsApiUrl','https://disprzevaluations.azurewebsites.net/') where Setting_Id = 42
GO


CREATE OR ALTER PROCEDURE Evaluations_GetEvaluationResponsesByUserForEntity
	@entityId INT,
	@runEntityId INT,
	@timezoneOffsetInMins INT
AS
BEGIN

--DROP TABLE IF EXISTS #tblResponses

DECLARE @Questions NVARCHAR(MAX)
DECLARE @QuestionsAlias NVARCHAR(MAX)
DECLARE @QuestionsColumn NVARCHAR(MAX)
DECLARE @UdfSummaryColumnName AS NVARCHAR(MAX)
DECLARE @Query NVARCHAR(MAX)
DECLARE @evaluationId INT
DECLARE @evaluationRunId INT
DECLARE @moduleHasBatch BIT

CREATE TABLE #tblResponses
(
	User_Id INT,
	Evaluation_Run_Id INT
)

SET @evaluationId = (select Evaluation_Id from Evaluations where Evaluation_Entity_Id = @entityId)
SET @evaluationRunId = (select Evaluation_Run_Id from Evaluation_Runs where Evaluation_Id = @evaluationId and Evaluation_Run_Entity_Id = @runEntityId)
SET @moduleHasBatch = 
(
	select TOP 1 cast(1 as BIT) from Evaluations
	inner join Module_Batches on Evaluations.Evaluation_Entity_Id = Module_Batches.Module_Id
	where Evaluation_Entity_Id = @entityId and Evaluation_Type = 1
)
SET @timezoneOffsetInMins = @timezoneOffsetInMins * -1

SELECT @UdfSummaryColumnName = ISNULL(@UdfSummaryColumnName + ',','') 
+ columnName
FROM (SELECT Field_Id, case when Field_Type = 'String' then 'Field_Value_' + cast(Field_ID as varchar(10)) else 'List_Item_Value_' + cast(Field_ID as varchar(10)) end + ' as [' +  Field_Name + ']' as columnName FROM Organisation_Meta_Data_Definitions) AS columnNames


SELECT @Questions= ISNULL(@Questions + ',','') 
+ QUOTENAME(Evaluation_Question_Id)
FROM (SELECT DISTINCT Evaluation_Question_Id FROM Evaluation_Questions where Evaluation_Id = @evaluationId) AS columnNames ORDER BY Evaluation_Question_Id;

SELECT @QuestionsAlias= ISNULL(@QuestionsAlias + ',','') 
+ EvaluationQuestion			
FROM (SELECT DISTINCT CONCAT(QUOTENAME(Evaluation_Question_Id),' as ',QUOTENAME(CONCAT(ROW_NUMBER() OVER (ORDER BY Evaluation_Question_Id),'. ',cast(Evaluation_Question as nvarchar(100))))) as EvaluationQuestion,Evaluation_Question_Id FROM Evaluation_Questions where Evaluation_Id = @evaluationId) AS columnNames ORDER BY Evaluation_Question_Id;

SELECT @QuestionsColumn= ISNULL(@QuestionsColumn + ',','') 
+ columnName
FROM (SELECT DISTINCT QUOTENAME(Evaluation_Question_Id) + ' NVARCHAR(MAX)' as columnName,Evaluation_Question_Id FROM Evaluation_Questions where Evaluation_Id = @evaluationId) AS columnNames ORDER BY Evaluation_Question_Id

SET @Query = 'ALTER TABLE #tblResponses ADD ' + @QuestionsColumn

EXEC(@Query)

SET @Query = 
N'
insert into #tblResponses
select
*
from
(
select 
Evaluator_User_Id,
Evaluation_Run_Id,
Question.Evaluation_Question_Id as Question,
case
when Question.Evaluation_Question_Type = 1 then convert(nvarchar,convert(DOUBLE PRECISION,Evaluation_Responses.Points))
when Question.Evaluation_Question_Type = 2 then case when Yes_Or_No = 1 then ''Yes'' else ''No'' end
when Question.Evaluation_Question_Type = 3 then 
case when ISJSON(Choice) > 0 THEN
CASE WHEN ''Others'' IN ( SELECT value FROM OPENJSON(Choice,''$''))  
	THEN
	(select STRING_AGG([value],'','') from OPENJSON(Choice)) +'' - '' + [Response_Text]
	ELSE
	(select STRING_AGG([value],'','') from OPENJSON(Choice))
	END
ELSE
	Choice
END
when Question.Evaluation_Question_Type = 4 then Response_Text
end
as UserResponse
from Evaluations 
inner join Evaluation_Questions Question on Evaluations.Evaluation_Id = Question.Evaluation_Id
left join Evaluation_Responses on Evaluations.Evaluation_Id = Evaluation_Responses.Evaluation_Id and Question.Evaluation_Question_Id = Evaluation_Responses.Evaluation_Question_Id

where 
Evaluation_Entity_Id = ' + cast(@entityId as VARCHAR(50)) + ' 
' + IIF(@runEntityId is not null, ' and Evaluation_Run_Id = ' + cast(@evaluationRunId as VARCHAR(50)) ,'') + '

)sourceTable
PIVOT
(
	MAX(UserResponse) FOR Question in (' + @Questions + ')
)pivotTable
'

EXEC(@Query)


SET @Query = 
N'
select 
User_Name as [User Id],
CONCAT(First_Name,'' '',Last_Name) as [User Name],
' + IIF(ISNULL(@moduleHasBatch,0) = 1, ' Batch_Name as [Batch Name],CAST(SWITCHOFFSET(Batch_Start_Date,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS DATETIME) as [Batch Start Date],CAST(SWITCHOFFSET(Batch_End_Date,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS DATETIME) as [Batch End Date],Instructors,' ,'') + '
' + REPLACE(REPLACE(@QuestionsAlias, CHAR(10),''),CHAR(13),'') + ',
' + @UdfSummaryColumnName + '
from
#tblResponses
inner join Users on #tblResponses.User_Id = Users.User_Id
' + 

case when ISNULL(@moduleHasBatch,0) = 1
then
'inner join Evaluation_Runs on  #tblResponses.Evaluation_Run_Id = Evaluation_Runs.Evaluation_Run_Id
inner join Module_Batches on Evaluation_Runs.Evaluation_Run_Entity_Id = Module_Batches.Batch_Id and Module_Batches.Module_Id = ' + cast(@entityId as VARCHAR(50)) + '
cross apply
(
	select
	STRING_AGG(First_Name + '' '' + Last_Name,'','') Instructors
	from Module_Batch_Instructors
	inner join Users on Module_Batch_Instructors.Instructor_User_Id = Users.User_Id
	where Module_Id = Module_Batches.Module_Id and
	Batch_Id = Module_Batches.Batch_Id
)  as Instructors
'
else
''
end
 + '
left join UDF_Summary on Users.User_Id = UDF_Summary.User_Id
ORDER BY CONCAT(First_Name,'' '',Last_Name)
'

EXEC(@Query)


END

GO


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
	@includeTotalCount BIT
)
AS
BEGIN
	set @fromTimePeriod = ISNULL(@fromTimePeriod, DATEADD(DAY, -30, GETUTCDATE()));
	set @toTimePeriod = ISNULL(@toTimePeriod, GETUTCDATE());

	declare @totalCount bigint = 0;
	declare @udfSummaryColumn nvarchar(max);
	declare @udfSummaryColumnWithAlias nvarchar(max);
	declare @subAdminFilter nvarchar(max);
	declare @artifactQuery nvarchar(max);
	declare @iltQuery nvarchar(max);
	declare @iltPrePostQuery nvarchar(max);
	declare @spQuery nvarchar(max);
	declare @go1Query nvarchar(max);
	declare @moocQuery nvarchar(max);
	declare @whereQuery nvarchar(max) = '';
    declare @query nvarchar(max);
	declare @isGo1Available bit = (select cast(isnull(JSON_VALUE(Setting_Value,'$.webEntitlements.isGo1Enabled'), 0) as bit) from Application_Settings where  Setting_Id = 33);
	declare @isArtifactAvailable bit = iif(exists (select 1 from Application_Settings where Setting_Id = 44 and JSON_VALUE(Setting_Value, '$.artifactModuleConfig.enabled') = 'true'), 1, 0);

	declare @moduleTerminology VARCHAR(300) = (select PluralForm from Terminology_View where ItemIdentifier = 'term_module' and Language = 'en')
	declare @artifactTerminology VARCHAR(300) = (select PluralForm from Terminology_View where ItemIdentifier = 'term_artefact' and Language = 'en')
	declare @spTerminology VARCHAR(300) = (select PluralForm from Terminology_View where ItemIdentifier = 'term_selfpaced_module' and Language = 'en')
	declare @iltTerminology VARCHAR(300) = (select PluralForm from Terminology_View where ItemIdentifier = 'term_classroom_module' and Language = 'en')  
	declare @moocTerminology VARCHAR(300) = (select PluralForm from Terminology_View where ItemIdentifier = 'term_mooc_module' and Language = 'en')  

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

	set @artifactQuery = N'
		(
			select sum(timeSpent) 
			from 
			(
				select 
					cast(
						dbo.MinOfTwo(
							sum(Learner_Artifact_Analytics.Time_Spent), 
							1.5 * max(Artifacts.Estimated_Duration_Seconds)
						) / 60.0 
					as decimal(18,2)) as timeSpent
				from Learner_Artifact_Analytics
				inner join Artifacts on Learner_Artifact_Analytics.Artifact_Id = Artifacts.Artifact_Id
				where Learner_Artifact_Analytics.User_Id = Users.User_Id
				and Learner_Artifact_Analytics.Viewed_On >= ''' + cast(@fromTimePeriod as varchar(100)) + '''
				and Learner_Artifact_Analytics.Viewed_On <= ''' + cast(@toTimePeriod as varchar(100)) + '''
				group by Artifacts.Artifact_Id
			) as tmp
		) as  ' + @artifactTimeSpentAlias 
	
	set @iltPrePostQuery = N'
		(
			select sum(timeSpent) 
			from 
			(
				select 
					cast(
						dbo.MinOfTwo(
							sum(DATEDIFF(second, Learner_Activity_Analytics.start_time, Learner_Activity_Analytics.end_time)), 
							(2 * MAX(Activities.Estimated_Duration))
						) / 60.0
					as decimal(18,2)) timeSpent
				from Learner_Activity_Analytics
				inner join Module_Activities_Mapping on Module_Activities_Mapping.Activity_ID = Learner_Activity_Analytics.Activity_Id
				inner join Modules on Modules.Module_ID = Module_Activities_Mapping.Module_Id
				inner join Activities on Activities.Activity_ID = Learner_Activity_Analytics.Activity_Id
				where Learner_Activity_Analytics.start_time >= ''' + cast(@fromTimePeriod as varchar(100)) + '''
				and Learner_Activity_Analytics.start_time <= ''' + cast(@toTimePeriod as varchar(100)) + '''
				and Modules.Module_Type = 4 -- ILT
				and Learner_Activity_Analytics.User_Id = Users.User_Id
				group by Activities.Activity_Id
			) as tmp
		) as  ' + @iltPrePostTimeSpentAlias

	set @iltQuery = N'
		(
			select sum(timeSpent) 
			from 
			(
				select 
					cast(SUM(dbo.GetTimeSpentOnModuleByLearner(Module_Audiences.User_Id, Module_Audiences.Module_ID)) as decimal(18,2)) timeSpent
				FROM Module_Audiences
				INNER JOIN Modules ON Modules.Module_ID = Module_Audiences.Module_ID
				INNER JOIN Module_Batches on Module_Batches.Module_Id = Module_Audiences.Module_ID 
					AND Module_Batches.Batch_Id = JSON_VALUE(Audience_Metadata, ''$.batchId'')
				WHERE Modules.Module_Type = 4
				AND Audience_Metadata IS NOT NULL and Audience_Metadata <> ''''
				and Module_Audiences.Is_Complete = 1
				and Module_Batches.Batch_Start_Date >= ''' + cast(@fromTimePeriod as varchar(100)) + '''
				and Module_Batches.Batch_Start_Date <= ''' + cast(@toTimePeriod as varchar(100)) + '''
				and Module_Audiences.User_Id = Users.User_Id
				group by Modules.Module_Id
			) as tmp
		) as   ' + @iltTimeSpentAlias

	set @spQuery = N'
		(
			select sum(timeSpent)
				from
				(
					select
						cast(dbo.MinOfTwo(
							sum(DATEDIFF(second, Learner_Activity_Analytics.start_time, Learner_Activity_Analytics.end_time)), 
							2 * MAX(Activities.Estimated_Duration)
						) / 60.0 as decimal(18,2)) timeSpent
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
					and Learner_Activity_Analytics.User_Id = Users.User_Id
					and Document_Activity_Details.Activity_Id is null -- ignore go1 courses
					group by Activities.Activity_ID
				) as tmp
		) as   ' + @spTimeSpentAlias

	set @go1Query = N'
		(
			select sum(timeSpent)
			from
			(
				select 
					cast(dbo.MinOfTwo(
						sum(DATEDIFF(second, Learner_Activity_Analytics.start_time, Learner_Activity_Analytics.end_time)), 
						2 * MAX(Activities.Estimated_Duration)
					) / 60.0 as decimal(18,2)) timeSpent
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
				and Learner_Activity_Analytics.User_Id = Users.User_Id
				group by Activities.Activity_ID
			) as tmp
		) as   ' + @go1TimeSpentAlias

	set @moocQuery = N'
		(
			select
				cast(sum(
					case when Module_Audiences.Cumulative_Time_Spent > 0 then
						dbo.MinOfTwo(Module_Audiences.Cumulative_Time_Spent, 2 * Modules.Module_Est_Time)
					else 
						(Modules.Module_Est_Time * Module_Audiences.Completion_Percentage) / 100.0
					end
				)
				as decimal(18,2)) timeSpent
			from Module_Audiences
			inner join Modules on Modules.Module_ID = Module_Audiences.Module_Id
			where Modules.Module_Type=3 -- MOOC
			and Module_Audiences.Published_On >= ''' + cast(@fromTimePeriod as varchar(100)) + '''
			and Module_Audiences.Published_On <= ''' + cast(@toTimePeriod as varchar(100)) + '''
			and Module_Audiences.User_Id = Users.User_Id
		) as ' + @moocTimeSpentAlias

	SELECT @udfSummaryColumnWithAlias = ISNULL(@udfSummaryColumnWithAlias + ',','') 
		   + columnName
	FROM (SELECT Field_Id, case when Field_Type = 'String' then 'Field_Value_' + cast(Field_ID as varchar(10)) else 'List_Item_Value_' + cast(Field_ID as varchar(10)) end + ' as [' + IIF(ISNULL(@isReport,0) = 0, REPLACE(Field_Name,' ','_'),Field_Name) + ']' as columnName FROM Organisation_Meta_Data_Definitions) AS columnNames

	SELECT @udfSummaryColumn = ISNULL(@udfSummaryColumn + ',','') 
		   + columnName
	FROM (SELECT Field_Id, case when Field_Type = 'String' then 'Field_Value_' + cast(Field_ID as varchar(10)) else 'List_Item_Value_' + cast(Field_ID as varchar(10)) end as columnName FROM Organisation_Meta_Data_Definitions) AS columnNames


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

	set @query = N'
		select 
			' + iif(isnull(@includeTotalCount, 0) = 1 and isnull(@isReport, 0) <> 1, cast(@totalCount as nvarchar(200)) + ' as TotalCount,', '') + '
			' + @userIdHeaderAlias + ',
			' + @userNameHeaderAlias + ',
			' + @emailHeaderAlias + ', 
			' + @userStatusAlias + ',
			' + iif(@isArtifactAvailable = 1, @artifactTimeSpentAlias + ' ,', '') + '
			' + @iltPrePostTimeSpentAlias + ',
			' + @iltTimeSpentAlias + ',
			' + @spTimeSpentAlias + ',
			' + iif(@isGo1Available = 1, @go1TimeSpentAlias + ' ,', '') + '
			' + @moocTimeSpentAlias + ',
			isnull(' + @iltPrePostTimeSpentAlias + ', 0) 
				+ isnull(' + @iltTimeSpentAlias + ', 0) 
				+ isnull(' + @spTimeSpentAlias + ', 0) 
				+ isnull(' + @moocTimeSpentAlias + ', 0)
				' + iif(@isArtifactAvailable = 1, ' + isnull(' + @artifactTimeSpentAlias + ', 0) ', '') + ' 
				' + iif(@isGo1Available = 1, ' + isnull(' + @go1TimeSpentAlias + ', 0) ', '') + '
			as ' + iif(@isReport = 1, '[Total Time Spent]', 'totalTimeSpent') + '
			' + iif(isnull(@udfSummaryColumnWithAlias, '') <> '', ' , ' + @udfSummaryColumnWithAlias, '') + '
		from (
			select 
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
				' + iif(@isArtifactAvailable = 1, @artifactQuery + ' ,', '') + '
				' + @iltPrePostQuery + ',
				' + @iltQuery + ',
				' + @spQuery + ',
				' + iif(@isGo1Available = 1, @go1Query + ' ,', '') + '
				' + @moocQuery + '
				' + iif(isnull(@udfSummaryColumn, '') <> '', ' , ' + @udfSummaryColumn, '') + '
			from Users
			inner join UDF_Summary on Users.User_Id = UDF_Summary.User_Id
			' + iif(@whereQuery <> '', ' where ', '') + @whereQuery + '
		) as result ' +
		iif(@isReport = 1,
			' order by [User Name] ', 
			'order by [' + @orderBy + '] ' + ISNULL(@orderByType,'asc ') + '
			OFFSET ' + ISNULL(cast(@offset as varchar(20)),'0') + ' ROWS 
			FETCH NEXT ' +ISNULL(cast(@fetchCount as varchar(20)),'2000000000')  + ' ROWS ONLY'
		) + '
	';

	exec(@query)
END
GO




SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO

-- ========================================================
-- Author:      Arun Jayaraman
-- Create Date: 22nd March 2021
-- Description: Gets learner time spent detailed analytics 
-- ========================================================
CREATE OR ALTER PROCEDURE [dbo].[GetLearnerTimeSpentDetailedAnalytics]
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
	@moduleType INT,
	@activityType INT,
	@orderBy NVARCHAR(50),
	@orderByType NVARCHAR(50),
	@fromTimePeriod DATETIME,
	@toTimePeriod DATETIME,
	@searchText NVARCHAR(150),
	@isReport BIT,
	@includeTotalCount BIT
)
AS
BEGIN
	set @fromTimePeriod = ISNULL(@fromTimePeriod, DATEADD(DAY, -30, GETUTCDATE()));
	set @toTimePeriod = ISNULL(@toTimePeriod, GETUTCDATE());

	declare @udfSummaryColumnName nvarchar(max);
	declare @subAdminFilter nvarchar(max);
	declare @artifactQuery nvarchar(max);
	declare @iltQuery nvarchar(max);
	declare @iltPrePostQuery nvarchar(max);
	declare @spQuery nvarchar(max);
	declare @moocQuery nvarchar(max);
	declare @whereQuery nvarchar(max) = '';
    declare @query nvarchar(max) = '';
	declare @userDetailsColumns nvarchar(max) = '';
	declare @dummySelectQuery nvarchar(max) = '';

	declare @isArtifactAvailable bit = iif(exists (select 1 from Application_Settings where Setting_Id = 44 and JSON_VALUE(Setting_Value, '$.artifactModuleConfig.enabled') = 'true'), 1, 0);

	declare @moduleTerminology VARCHAR(300) = (select SingularForm from Terminology_View where ItemIdentifier = 'term_module' and Language = 'en')
	declare @artifactTerminology VARCHAR(300) = (select SingularForm from Terminology_View where ItemIdentifier = 'term_artefact' and Language = 'en')
	declare @spTerminology VARCHAR(300) = (select SingularForm from Terminology_View where ItemIdentifier = 'term_selfpaced_module' and Language = 'en')
	declare @iltTerminology VARCHAR(300) = (select SingularForm from Terminology_View where ItemIdentifier = 'term_classroom_module' and Language = 'en')  
	declare @moocTerminology VARCHAR(300) = (select SingularForm from Terminology_View where ItemIdentifier = 'term_mooc_module' and Language = 'en')  
	declare @batchTerminology VARCHAR(300) = 'Batch'  

	declare @activityTypeHeaderAlias VARCHAR(300) = iif(@isReport = 1, '[Activity Type]', 'activityType')
	declare @activityNameHeaderAlias VARCHAR(300) = iif(@isReport = 1, '[Activity Name]', 'activityName')
	declare @moduleTypeHeaderAlias VARCHAR(300) = iif(@isReport = 1, '[' + @moduleTerminology + ' Type]', 'moduleType')
	declare @moduleNameHeaderAlias VARCHAR(300) = iif(@isReport = 1, '[' + @moduleTerminology + ' Name]', 'moduleName')
	declare @languageHeaderAlias VARCHAR(300) = iif(@isReport = 1, '[Language]', 'language')

	SELECT @udfSummaryColumnName = ISNULL(@udfSummaryColumnName + ',','') 
		   + columnName
	FROM (SELECT Field_Id, case when Field_Type = 'String' then 'Field_Value_' + cast(Field_ID as varchar(10)) else 'List_Item_Value_' + cast(Field_ID as varchar(10)) end + ' as [' + IIF(ISNULL(@isReport,0) = 0, REPLACE(Field_Name,' ','_'),Field_Name) + ']' as columnName FROM Organisation_Meta_Data_Definitions) AS columnNames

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

	if ISNULL(@searchText, '') <> ''
		set @whereQuery += iif(@whereQuery <> '', ' and ', '') + N' 
		(
			Users.First_Name like ''%' + @searchText + '%''
			or Users.Last_Name like ''%' + @searchText + '%''
			or Users.User_Name like ''%' + @searchText + '%''
			or Users.Email like ''%' + @searchText + '%''
		)
		'

	set @userDetailsColumns = N'
		Users.User_Name ' + iif(@isReport = 1, '[User ID]', 'userId') + ',
		Users.First_Name + '' '' + Users.Last_Name ' + iif(@isReport = 1, '[User Name]', 'userName') + ',
		Users.Email ' + iif(@isReport = 1, '[Email]', 'email') + ',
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
		end as ' + iif(@isReport = 1, '[User Status]', 'userStatus') + '
	'

	set @dummySelectQuery = N' 
		select top 0 
			' + @userDetailsColumns + ',
			null ' + @languageHeaderAlias + ',
			null ' + @activityTypeHeaderAlias + ',
			null ' + @activityNameHeaderAlias + ',
			null ' + @moduleTypeHeaderAlias + ',
			null ' + @moduleNameHeaderAlias + ',
			null timeSpent
			' + iif(isnull(@udfSummaryColumnName, '') <> '', ' , ' + @udfSummaryColumnName, '') + '
		from Users
		INNER JOIN UDF_Summary on Users.User_Id = UDF_Summary.User_Id
	'
	
	if @activityType is null and isnull(@moduleType, 5) = 5 and @isArtifactAvailable = 1
	begin
		set @artifactQuery = N'
			select 
				' + @userDetailsColumns + ',
				''English'' ' + @languageHeaderAlias + ',
				tmp.activityType ' + @activityTypeHeaderAlias + ',
				tmp.activityName ' + @activityNameHeaderAlias + ',
				tmp.moduleType ' + @moduleTypeHeaderAlias + ',
				tmp.moduleName ' + @moduleNameHeaderAlias + ',
				' + iif(@isReport = 1, 'iif(tmp.timeSpent < 1, ''< 1 Minute'', cast(tmp.timeSpent as nvarchar(150))) [Time Spent (mins)]', 'tmp.timeSpent') + '
				' + iif(isnull(@udfSummaryColumnName, '') <> '', ' , ' + @udfSummaryColumnName, '') + '
			from 
			(
				select 
					null activityType,
					null activityName,
					''' + @artifactTerminology + ''' moduleType,
					Artifacts.Artifact_Name moduleName,
					cast(
						dbo.MinOfTwo(
							sum(Learner_Artifact_Analytics.Time_Spent), 
							1.5 * max(Artifacts.Estimated_Duration_Seconds)
						) / 60.0 
					as decimal(18,2)) as timeSpent,
					Learner_Artifact_Analytics.User_Id
				from Learner_Artifact_Analytics
				INNER JOIN Artifacts on Learner_Artifact_Analytics.Artifact_Id = Artifacts.Artifact_Id
				where Learner_Artifact_Analytics.Viewed_On >= ''' + cast(@fromTimePeriod as varchar(100)) + '''
				and Learner_Artifact_Analytics.Viewed_On <= ''' + cast(@toTimePeriod as varchar(100)) + '''
				group by Artifacts.Artifact_Id, Artifacts.Artifact_Name, Learner_Artifact_Analytics.User_Id
			) as tmp
			INNER JOIN Users on tmp.User_Id = Users.User_Id
			INNER JOIN UDF_Summary on Users.User_Id = UDF_Summary.User_Id
			' + iif(@whereQuery <> '', ' where ', '') + @whereQuery + '
		'
	end
	else set @artifactQuery = @dummySelectQuery

	if isnull(@moduleType, 4) = 4 and isnull(@activityType, 0) <> 100
	begin
		set @iltPrePostQuery = N'
			select 
				' + @userDetailsColumns + ',
				tmp.language ' + @languageHeaderAlias + ',
				tmp.activityType ' + @activityTypeHeaderAlias + ',
				tmp.activityName ' + @activityNameHeaderAlias + ',
				tmp.moduleType ' + @moduleTypeHeaderAlias + ',
				tmp.moduleName ' + @moduleNameHeaderAlias + ',
				' + iif(@isReport = 1, 'iif(tmp.timeSpent < 1, ''< 1 Minute'', cast(tmp.timeSpent as nvarchar(150))) [Time Spent (mins)]', 'tmp.timeSpent') + '
				' + iif(isnull(@udfSummaryColumnName, '') <> '', ' , ' + @udfSummaryColumnName, '') + '
			from 
			(
				select  
					isnull(Constants_Language.Language_Name, ''English'') language,
					Constants_Activity_Types.Type_Name activityType,
					Activities.Activity_Name activityName,
					''' + @iltTerminology + ''' moduleType,
					Modules.Module_Name moduleName,
					cast(dbo.MinOfTwo(
						sum(DATEDIFF(second, Learner_Activity_Analytics.start_time, Learner_Activity_Analytics.end_time)), 
						(2 * MAX(Activities.Estimated_Duration))
					) / 60.0 as decimal(18,2)) timeSpent,
					Learner_Activity_Analytics.User_Id
				from Learner_Activity_Analytics
				inner join Module_Activities_Mapping on Module_Activities_Mapping.Activity_ID = Learner_Activity_Analytics.Activity_Id
				inner join Modules on Modules.Module_ID = Module_Activities_Mapping.Module_Id
				inner join Activities on Activities.Activity_ID = Learner_Activity_Analytics.Activity_Id
				inner join Constants_Activity_Types on Constants_Activity_Types.Type_Id = Activities.Activity_Type_Id
				left join Constants_Language on Constants_Language.Disprz_Language_Code = iif(isjson(Module_Activities_Mapping.Mapping_Meta_Data) = 1, json_value(Module_Activities_Mapping.Mapping_Meta_Data, ''$.contentLanguage''), null)
				where Learner_Activity_Analytics.start_time >= ''' + cast(@fromTimePeriod as varchar(100)) + '''
				and Learner_Activity_Analytics.start_time <= ''' + cast(@toTimePeriod as varchar(100)) + '''
				and Modules.Module_Type = 4 -- ILT
				' + iif(@activityType is not null, ' and Activities.Activity_Type_Id = ' + cast(@activityType as varchar(10)), '') + '
				group by Activities.Activity_Id, 
						 Constants_Activity_Types.Type_Name, 
						 Activities.Activity_Name, 
						 Modules.Module_Name, 
						 Learner_Activity_Analytics.User_Id,
						 Constants_Language.Language_Name
			) as tmp
			INNER JOIN Users on tmp.User_Id = Users.User_Id
			INNER JOIN UDF_Summary on Users.User_Id = UDF_Summary.User_Id
			' + iif(@whereQuery <> '', ' where ', '') + @whereQuery + '
		'
	end
	else set @iltPrePostQuery = @dummySelectQuery

	if isnull(@moduleType, 4) = 4 and isnull(@activityType, 101) = 101
	begin
		set @iltQuery = N'
			select 
				' + @userDetailsColumns + ',
				''English'' ' + @languageHeaderAlias + ',
				tmp.activityType ' + @activityTypeHeaderAlias + ',
				tmp.activityName ' + @activityNameHeaderAlias + ',
				tmp.moduleType ' + @moduleTypeHeaderAlias + ',
				tmp.moduleName ' + @moduleNameHeaderAlias + ',
				' + iif(@isReport = 1, 'iif(tmp.timeSpent < 1, ''< 1 Minute'', cast(tmp.timeSpent as nvarchar(150))) [Time Spent (mins)]', 'tmp.timeSpent') + '
				' + iif(isnull(@udfSummaryColumnName, '') <> '', ' , ' + @udfSummaryColumnName, '') + '
			from 
			(
				select 
					''' + @batchTerminology + ''' activityType,
					Module_Batches.Batch_Name activityName,
					''' + @iltTerminology + ''' moduleType,
					Modules.Module_Name moduleName,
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
				group by Modules.Module_Id, Modules.Module_Name, Module_Audiences.User_Id, Module_Batches.Batch_Name
			) as tmp
			INNER JOIN Users on tmp.User_Id = Users.User_Id
			INNER JOIN UDF_Summary on Users.User_Id = UDF_Summary.User_Id
			' + iif(@whereQuery <> '', ' where ', '') + @whereQuery + '
		'
	end
	else set @iltQuery = @dummySelectQuery

	if isnull(@moduleType, 1) = 1
	begin
		set @spQuery = N'
			select 
				' + @userDetailsColumns + ',
				tmp.language ' + @languageHeaderAlias + ',
				tmp.activityType ' + @activityTypeHeaderAlias + ',
				tmp.activityName ' + @activityNameHeaderAlias + ',
				tmp.moduleType ' + @moduleTypeHeaderAlias + ',
				tmp.moduleName ' + @moduleNameHeaderAlias + ',
				' + iif(@isReport = 1, 'iif(tmp.timeSpent < 1, ''< 1 Minute'', cast(tmp.timeSpent as nvarchar(150))) [Time Spent (mins)]', 'tmp.timeSpent') + '
				' + iif(isnull(@udfSummaryColumnName, '') <> '', ' , ' + @udfSummaryColumnName, '') + '
			from 
			(
				select
					isnull(Constants_Language.Language_Name, ''English'') language,
					case 
						when Document_Activity_Details.Activity_Id is not null then
							''Go1 Activity''
						else Constants_Activity_Types.Type_Name 
						end as activityType,
					Activities.Activity_Name activityName,
					''' + @spTerminology + ''' moduleType,
					Modules.Module_Name moduleName,
					cast(dbo.MinOfTwo(
						sum(DATEDIFF(second, Learner_Activity_Analytics.start_time, Learner_Activity_Analytics.end_time)), 
						2 * MAX(Activities.Estimated_Duration)
					) / 60.0 as decimal(18,2)) timeSpent,
					Learner_Activity_Analytics.User_Id
				from Learner_Activity_Analytics
				inner join Module_Activities_Mapping on  Module_Activities_Mapping.Activity_ID = Learner_Activity_Analytics.Activity_Id
				inner join Activities on Activities.Activity_Id = Learner_Activity_Analytics.Activity_Id
				inner join Constants_Activity_Types on Constants_Activity_Types.Type_Id = Activities.Activity_Type_Id
				inner join Modules on Modules.Module_ID = Module_Activities_Mapping.Module_Id
				left join Constants_Language 
					on Constants_Language.Disprz_Language_Code in (
						iif(isjson(Module_Activities_Mapping.Mapping_Meta_Data) = 1, json_value(Module_Activities_Mapping.Mapping_Meta_Data, ''$.contentLanguage''), null),
						iif(isjson(Modules.Module_Metadata) = 1, json_value(Modules.Module_Metadata, ''$.language''), null)
					)
				left join Document_Activity_Details on Document_Activity_Details.Activity_Id = Learner_Activity_Analytics.Activity_Id
					and Document_Activity_Details.file_extn=''zip''
					and isnumeric(substring(reverse(Original_File_Url), 4, charindex(''/'', reverse(Original_File_Url)) - 4)) = 1
				where Learner_Activity_Analytics.start_time >= ''' + cast(@fromTimePeriod as varchar(100)) + '''
				and Learner_Activity_Analytics.start_time <= ''' + cast(@toTimePeriod as varchar(100)) + '''
				and Modules.Module_Type=1 -- SP
				' + iif(
						@activityType is not null, 
						iif(
							@activityType = 100, 
							' and Document_Activity_Details.Activity_Id is not null '
							, ' and Document_Activity_Details.Activity_Id is null and Activities.Activity_Type_Id = ' + cast(@activityType as varchar(10))) 
					, '') + '
				group by Activities.Activity_ID, 
					Activities.Activity_Name, 
					Modules.Module_Name, 
					Learner_Activity_Analytics.User_Id, 
					Document_Activity_Details.Activity_Id,
					Constants_Activity_Types.Type_Name,
					Constants_Language.Language_Name
			) as tmp
			INNER JOIN Users on tmp.User_Id = Users.User_Id
			INNER JOIN UDF_Summary on Users.User_Id = UDF_Summary.User_Id
			' + iif(@whereQuery <> '', ' where ', '') + @whereQuery + '
		'
	end 
	else set @spQuery = @dummySelectQuery
	
	if isnull(@moduleType, 3) = 3 and @activityType is null
	begin
		set @moocQuery = N'
			select 
				' + @userDetailsColumns + ',
				tmp.language ' + @languageHeaderAlias + ',
				tmp.activityType ' + @activityTypeHeaderAlias + ',
				tmp.activityName ' + @activityNameHeaderAlias + ',
				tmp.moduleType ' + @moduleTypeHeaderAlias + ',
				tmp.moduleName ' + @moduleNameHeaderAlias + ',
				' + iif(@isReport = 1, 'iif(tmp.timeSpent < 1, ''< 1 Minute'', cast(tmp.timeSpent as nvarchar(150))) [Time Spent (mins)]', 'tmp.timeSpent') + '
				' + iif(isnull(@udfSummaryColumnName, '') <> '', ' , ' + @udfSummaryColumnName, '') + '
			from 
			(
				select
					isnull(Constants_Language.Language_Name, ''English'') language,
					null activityType,
					null activityName,
					''' + @moocTerminology + ''' moduleType,
					Modules.Module_Name moduleName,
					cast(case when Module_Audiences.Cumulative_Time_Spent > 0 then
							dbo.MinOfTwo(Module_Audiences.Cumulative_Time_Spent, 2 * Modules.Module_Est_Time)
						else 
							(Modules.Module_Est_Time * Module_Audiences.Completion_Percentage) / 100.0
						end as decimal(18,2)) as timeSpent,
					Module_Audiences.User_Id
				from Module_Audiences
				inner join Modules on Modules.Module_ID = Module_Audiences.Module_Id
				left join Constants_Language
					on Constants_Language.Disprz_Language_Code = iif(isjson(Modules.Module_Metadata) = 1, json_value(Modules.Module_Metadata, ''$.language''), null)
				where Modules.Module_Type=3 -- MOOC
				and Module_Audiences.Published_On >= ''' + cast(@fromTimePeriod as varchar(100)) + '''
				and Module_Audiences.Published_On <= ''' + cast(@toTimePeriod as varchar(100)) + '''
			) as tmp
			INNER JOIN Users on tmp.User_Id = Users.User_Id
			INNER JOIN UDF_Summary on Users.User_Id = UDF_Summary.User_Id
			' + iif(@whereQuery <> '', ' where ', '') + @whereQuery + '
		'
	end
	else set @moocQuery = @dummySelectQuery

	set @query = N'
		select 
			' + iif(@includeTotalCount = 1 and isnull(@isReport, 0) <> 1, 'COUNT(1) OVER() as TotalCount,', '') + '
			*
		from (
			( ' + @artifactQuery + ' ) union all
			( ' + @iltPrePostQuery + ' ) union all
			( ' + @iltQuery + ' ) union all
			( ' + @spQuery + ' ) union all
			( ' + @moocQuery + ' )
		) as result ' +
		iif(@isReport = 1,
			' order by [User Name] ', 
			'order by [' + @orderBy + '] ' + ISNULL(@orderByType,'asc ') + '
			OFFSET ' + ISNULL(cast(@offset as varchar(20)),'0') + ' ROWS 
			FETCH NEXT ' +ISNULL(cast(@fetchCount as varchar(20)),'2000000000')  + ' ROWS ONLY'
		) + '
	';

	exec(@query)
END
GO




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
	@includeTotalCount BIT
)
AS
BEGIN
	set @fromTimePeriod = ISNULL(@fromTimePeriod, DATEADD(DAY, -30, GETUTCDATE()));
	set @toTimePeriod = ISNULL(@toTimePeriod, GETUTCDATE());

	declare @totalCount bigint = 0;
	declare @udfSummaryColumn nvarchar(max);
	declare @udfSummaryColumnWithAlias nvarchar(max);
	declare @subAdminFilter nvarchar(max);
	declare @artifactQuery nvarchar(max);
	declare @iltQuery nvarchar(max);
	declare @iltPrePostQuery nvarchar(max);
	declare @spQuery nvarchar(max);
	declare @go1Query nvarchar(max);
	declare @moocQuery nvarchar(max);
	declare @whereQuery nvarchar(max) = '';
    declare @query nvarchar(max);
	declare @isGo1Available bit = (select cast(isnull(JSON_VALUE(Setting_Value,'$.webEntitlements.isGo1Enabled'), 0) as bit) from Application_Settings where  Setting_Id = 33);
	declare @isArtifactAvailable bit = iif(exists (select 1 from Application_Settings where Setting_Id = 44 and JSON_VALUE(Setting_Value, '$.artifactModuleConfig.enabled') = 'true'), 1, 0);

	declare @moduleTerminology VARCHAR(300) = (select PluralForm from Terminology_View where ItemIdentifier = 'term_module' and Language = 'en')
	declare @artifactTerminology VARCHAR(300) = (select PluralForm from Terminology_View where ItemIdentifier = 'term_artefact' and Language = 'en')
	declare @spTerminology VARCHAR(300) = (select PluralForm from Terminology_View where ItemIdentifier = 'term_selfpaced_module' and Language = 'en')
	declare @iltTerminology VARCHAR(300) = (select PluralForm from Terminology_View where ItemIdentifier = 'term_classroom_module' and Language = 'en')  
	declare @moocTerminology VARCHAR(300) = (select PluralForm from Terminology_View where ItemIdentifier = 'term_mooc_module' and Language = 'en')  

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

	set @artifactQuery = N'
		(
			select sum(timeSpent) 
			from 
			(
				select 
					cast(
						dbo.MinOfTwo(
							sum(Learner_Artifact_Analytics.Time_Spent), 
							1.5 * max(Artifacts.Estimated_Duration_Seconds)
						) / 60.0 
					as decimal(18,2)) as timeSpent
				from Learner_Artifact_Analytics
				inner join Artifacts on Learner_Artifact_Analytics.Artifact_Id = Artifacts.Artifact_Id
				where Learner_Artifact_Analytics.User_Id = Users.User_Id
				and Learner_Artifact_Analytics.Viewed_On >= ''' + cast(@fromTimePeriod as varchar(100)) + '''
				and Learner_Artifact_Analytics.Viewed_On <= ''' + cast(@toTimePeriod as varchar(100)) + '''
				group by Artifacts.Artifact_Id
			) as tmp
		) as  ' + @artifactTimeSpentAlias 
	
	set @iltPrePostQuery = N'
		(
			select sum(timeSpent) 
			from 
			(
				select 
					cast(
						dbo.MinOfTwo(
							sum(DATEDIFF(second, Learner_Activity_Analytics.start_time, Learner_Activity_Analytics.end_time)), 
							(2 * MAX(Activities.Estimated_Duration))
						) / 60.0
					as decimal(18,2)) timeSpent
				from Learner_Activity_Analytics
				inner join Module_Activities_Mapping on Module_Activities_Mapping.Activity_ID = Learner_Activity_Analytics.Activity_Id
				inner join Modules on Modules.Module_ID = Module_Activities_Mapping.Module_Id
				inner join Activities on Activities.Activity_ID = Learner_Activity_Analytics.Activity_Id
				where Learner_Activity_Analytics.start_time >= ''' + cast(@fromTimePeriod as varchar(100)) + '''
				and Learner_Activity_Analytics.start_time <= ''' + cast(@toTimePeriod as varchar(100)) + '''
				and Modules.Module_Type = 4 -- ILT
				and Learner_Activity_Analytics.User_Id = Users.User_Id
				group by Activities.Activity_Id
			) as tmp
		) as  ' + @iltPrePostTimeSpentAlias

	set @iltQuery = N'
		(
			select sum(timeSpent) 
			from 
			(
				select 
					cast(SUM(dbo.GetTimeSpentOnModuleByLearner(Module_Audiences.User_Id, Module_Audiences.Module_ID)) as decimal(18,2)) timeSpent
				FROM Module_Audiences
				INNER JOIN Modules ON Modules.Module_ID = Module_Audiences.Module_ID
				INNER JOIN Module_Batches on Module_Batches.Module_Id = Module_Audiences.Module_ID 
					AND Module_Batches.Batch_Id = JSON_VALUE(Audience_Metadata, ''$.batchId'')
				WHERE Modules.Module_Type = 4
				AND Audience_Metadata IS NOT NULL and Audience_Metadata <> ''''
				and Module_Audiences.Is_Complete = 1
				and Module_Batches.Batch_Start_Date >= ''' + cast(@fromTimePeriod as varchar(100)) + '''
				and Module_Batches.Batch_Start_Date <= ''' + cast(@toTimePeriod as varchar(100)) + '''
				and Module_Audiences.User_Id = Users.User_Id
				group by Modules.Module_Id
			) as tmp
		) as   ' + @iltTimeSpentAlias

	set @spQuery = N'
		(
			select sum(timeSpent)
				from
				(
					select
						cast(dbo.MinOfTwo(
							sum(DATEDIFF(second, Learner_Activity_Analytics.start_time, Learner_Activity_Analytics.end_time)), 
							2 * MAX(Activities.Estimated_Duration)
						) / 60.0 as decimal(18,2)) timeSpent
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
					and Learner_Activity_Analytics.User_Id = Users.User_Id
					and Document_Activity_Details.Activity_Id is null -- ignore go1 courses
					group by Activities.Activity_ID
				) as tmp
		) as   ' + @spTimeSpentAlias

	set @go1Query = N'
		(
			select sum(timeSpent)
			from
			(
				select 
					cast(dbo.MinOfTwo(
						sum(DATEDIFF(second, Learner_Activity_Analytics.start_time, Learner_Activity_Analytics.end_time)), 
						2 * MAX(Activities.Estimated_Duration)
					) / 60.0 as decimal(18,2)) timeSpent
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
				and Learner_Activity_Analytics.User_Id = Users.User_Id
				group by Activities.Activity_ID
			) as tmp
		) as   ' + @go1TimeSpentAlias

	set @moocQuery = N'
		(
			select
				cast(sum(
					case when Module_Audiences.Cumulative_Time_Spent > 0 then
						dbo.MinOfTwo(Module_Audiences.Cumulative_Time_Spent, 2 * Modules.Module_Est_Time)
					else 
						(Modules.Module_Est_Time * Module_Audiences.Completion_Percentage) / 100.0
					end
				)
				as decimal(18,2)) timeSpent
			from Module_Audiences
			inner join Modules on Modules.Module_ID = Module_Audiences.Module_Id
			where Modules.Module_Type=3 -- MOOC
			and Module_Audiences.Published_On >= ''' + cast(@fromTimePeriod as varchar(100)) + '''
			and Module_Audiences.Published_On <= ''' + cast(@toTimePeriod as varchar(100)) + '''
			and Module_Audiences.User_Id = Users.User_Id
		) as ' + @moocTimeSpentAlias

	SELECT @udfSummaryColumnWithAlias = ISNULL(@udfSummaryColumnWithAlias + ',','') 
		   + columnName
	FROM (SELECT Field_Id, case when Field_Type = 'String' then 'Field_Value_' + cast(Field_ID as varchar(10)) else 'List_Item_Value_' + cast(Field_ID as varchar(10)) end + ' as [' + IIF(ISNULL(@isReport,0) = 0, REPLACE(Field_Name,' ','_'),Field_Name) + ']' as columnName FROM Organisation_Meta_Data_Definitions) AS columnNames

	SELECT @udfSummaryColumn = ISNULL(@udfSummaryColumn + ',','') 
		   + columnName
	FROM (SELECT Field_Id, case when Field_Type = 'String' then 'Field_Value_' + cast(Field_ID as varchar(10)) else 'List_Item_Value_' + cast(Field_ID as varchar(10)) end as columnName FROM Organisation_Meta_Data_Definitions) AS columnNames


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

	set @query = N'
		select 
			' + iif(isnull(@includeTotalCount, 0) = 1 and isnull(@isReport, 0) <> 1, cast(@totalCount as nvarchar(200)) + ' as TotalCount,', '') + '
			' + @userIdHeaderAlias + ',
			' + @userNameHeaderAlias + ',
			' + @emailHeaderAlias + ', 
			' + @userStatusAlias + ',
			' + iif(@isArtifactAvailable = 1, @artifactTimeSpentAlias + ' ,', '') + '
			' + @iltPrePostTimeSpentAlias + ',
			' + @iltTimeSpentAlias + ',
			' + @spTimeSpentAlias + ',
			' + iif(@isGo1Available = 1, @go1TimeSpentAlias + ' ,', '') + '
			' + @moocTimeSpentAlias + ',
			isnull(' + @iltPrePostTimeSpentAlias + ', 0) 
				+ isnull(' + @iltTimeSpentAlias + ', 0) 
				+ isnull(' + @spTimeSpentAlias + ', 0) 
				+ isnull(' + @moocTimeSpentAlias + ', 0)
				' + iif(@isArtifactAvailable = 1, ' + isnull(' + @artifactTimeSpentAlias + ', 0) ', '') + ' 
				' + iif(@isGo1Available = 1, ' + isnull(' + @go1TimeSpentAlias + ', 0) ', '') + '
			as ' + iif(@isReport = 1, '[Total Time Spent]', 'totalTimeSpent') + '
			' + iif(isnull(@udfSummaryColumnWithAlias, '') <> '', ' , ' + @udfSummaryColumnWithAlias, '') + '
		from (
			select 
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
				' + iif(@isArtifactAvailable = 1, @artifactQuery + ' ,', '') + '
				' + @iltPrePostQuery + ',
				' + @iltQuery + ',
				' + @spQuery + ',
				' + iif(@isGo1Available = 1, @go1Query + ' ,', '') + '
				' + @moocQuery + '
				' + iif(isnull(@udfSummaryColumn, '') <> '', ' , ' + @udfSummaryColumn, '') + '
			from Users
			inner join UDF_Summary on Users.User_Id = UDF_Summary.User_Id
			' + iif(@whereQuery <> '', ' where ', '') + @whereQuery + '
		) as result ' +
		iif(@isReport = 1,
			' order by [User Name] ', 
			'order by [' + @orderBy + '] ' + ISNULL(@orderByType,'asc ') + '
			OFFSET ' + ISNULL(cast(@offset as varchar(20)),'0') + ' ROWS 
			FETCH NEXT ' +ISNULL(cast(@fetchCount as varchar(20)),'2000000000')  + ' ROWS ONLY'
		) + '
	';

	exec(@query)
END
GO


