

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
	@fetchCountByStatus BIT = 0,
	@primaryTags NVARCHAR(MAX) = null,
	@secondaryTags NVARCHAR(MAX) = null,
	@userIds NVARCHAR(MAX) = null,
	@datePeriodType INT = null,
	@searchStringForEncryption NVARCHAR (150)=null,
	@userNameForEncryption NVARCHAR (150)=null,
	@emailForEncryption NVARCHAR (150)=null,
	@isMyPeopleReport BIT = 0,
	@fetchDistinctBatchUsersCount BIT = 0,
	@teamFilterIds nvarchar(MAX)= null,
	@isLearnerLevelReport BIT = 0

AS

BEGIN

--DROP TABLE IF EXISTS #tblUserManagerDetails
--DROP TABLE IF EXISTS #tblFilteredUserIds
--DROP TABLE IF EXISTS #tblFilteredModuleIds
--DROP TABLE IF EXISTS #tblUserBatches
--DROP TABLE IF EXISTS #tblActivityScoresView
--DROP TABLE IF EXISTS #tblModuleDetails
--DROP TABLE IF EXISTS #tblFilteredModuleAndUserIds
--DROP TABLE IF EXISTS #tblFilteredModuleAndUserIdsWithDuplicates
--DROP TABLE IF EXISTS #tblModuleAttributes
--DROP TABLE IF EXISTS #tblStatusCounts
--DROP TABLE IF EXISTS #tblModuleJourneyNames
--DROP TABLE IF EXISTS #tblModuleAssesmentCount


DECLARE @Query AS NVARCHAR(MAX)
DECLARE @iltDetailsQuery NVARCHAR(MAX) 
DECLARE @iltActivityDetailsQuery NVARCHAR(MAX) 
DECLARE @batchDetailsQuery NVARCHAR(MAX) 
DECLARE @OrderByQuery AS NVARCHAR(MAX) 
DECLARE @moduleAudienceFilter NVARCHAR(MAX) 
DECLARE @timeZone VARCHAR(50) 
DECLARE @fullDayHours DECIMAL
DECLARE @dateType NVARCHAR(30)
DECLARE @moduleDetails NVARCHAR(MAX) 
DECLARE @timeSpentDetails NVARCHAR(MAX)

DECLARE @ColumnEncrytpionEnabled BIT
SET @ColumnEncrytpionEnabled = (SELECT JSON_VALUE(Setting_Value,'$.piiDataEncyrpted') From Application_Settings Where Setting_Id = 41)

DECLARE @isJourneyFlow BIT = 0
IF @journeyId is not null
BEGIN
	SET @isJourneyFlow = 1
END

SET @iltDetailsQuery  = ''
SET @iltActivityDetailsQuery  = ''
SET @batchDetailsQuery  = ''
SET @OrderByQuery   = ''
SET @moduleAudienceFilter  = ''
SET @timeZone  = (select Setting_Value from Application_Settings where Setting_Id = 13)
SET @fullDayHours  = 8;
SET @moduleDetails  = ''


SET @fullDayHours = (select cast(JSON_Value(Setting_Value,'$.classroomModuleConfig.fullDayHours') as DECIMAL) from Application_Settings where Setting_Id = 44 and Setting_Value is not null and Setting_Value <> '' and ISJSON(Setting_Value) > 0)
DECLARE @displayTime BIT 
SET @displayTime = (Select JSON_VALUE(Setting_Value, '$.clientDefaults.displayTimeInCompletionReport')  from Application_Settings where Setting_Id = 42);
DECLARE @UdfSummaryColumnName AS NVARCHAR(MAX)
DECLARE @ModuleAttributes AS NVARCHAR(MAX)
DECLARE @applyDateFilterOn NVARCHAR(MAX) 
SET @applyDateFilterOn  = ''

DECLARE @ManagerHeaderColumnName AS NVARCHAR(MAX)
DECLARE @ManagerHeaderColumnUserName AS NVARCHAR(MAX)
DECLARE @ManagerColumnName AS NVARCHAR(MAX)
DECLARE @ManagerColumnUserName AS NVARCHAR(MAX)
DECLARE @ManagerTableColumns AS NVARCHAR(MAX)
DECLARE @SelectColumns NVARCHAR(MAX) 

DECLARE @enableSessionsForBatches BIT
DECLARE @externalTrainingEnabled BIT
DECLARE @displayProgramCategory BIT 
DECLARE @isClassroomModulesExists BIT;
SET @displayProgramCategory = 0
SET @isClassroomModulesExists = 0;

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
declare @aliasModuleAuthorId varchar(50) = IIF(ISNULL(@isReport,0) = 0, 'ModuleAuthorId','[' + @moduleTerminology + ' Author Id]') 
declare @aliasModuleAuthorName varchar(50) = IIF(ISNULL(@isReport,0) = 0, 'ModuleAuthorName','[' + @moduleTerminology + ' Author Name]') 
declare @aliasEstimatedDuration varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'EstimatedDuration','[Estimated Duration (mins)]') 
declare @aliasPrimaryTag varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'PrimaryTag','[Primary Tag]') 
declare @aliasSecondaryTag varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'SecondaryTag','[Secondary Tag]') 
declare @aliasEnrollmentTypeDescription varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'EnrollmentTypeDescription','[Enrollment Type]')
declare @aliasModuleStatus varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'ModuleStatus','[' + @moduleTerminology + ' Status]')
declare @aliasCompletionPercentage varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'CompletionPercentage','[Completion Percentage]')
declare @aliasPublishedOn varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'PublishedOn','[Enrolled On]')
declare @aliasStartedOn varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'StartedOn','[Started On]')
declare @aliasTimeSpent varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'TimeSpent','[Time Spent (mins)]')
declare @aliasCompletedOn varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'CompletedOn','[Completed On]')
declare @aliasLatestActivityOn varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'LastAccessedOn','[Last Accessed On]')
declare @aliasIsComplete varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'IsComplete','[Is Complete]')
declare @aliasProgramName varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'ProgramName','[' + @programTerminology + ' Name]')
declare @aliasProgramCategoryName varchar(50) = IIF(ISNULL(@isReport,0) = 0, 'ProgramCategoryName','[' + @programTerminology + ' Category Name]')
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
declare @aliasVenuedetails varchar(50) = IIF(ISNULL(@isReport,0) = 0, 'Venue','[Venue]')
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
	totalUserCount INT,
	completedCount INT,
	inprogressCount INT,
	notStartedCount INT	
)

IF @isReport = 1
BEGIN 

DECLARE @ModuleAttributeColumns as VARCHAR(MAX)
SET @ModuleAttributeColumns = NULL
IF @isLearnerLevelReport = 0
BEGIN
    SELECT @ModuleAttributeColumns = COALESCE(@ModuleAttributeColumns + ', ','') + QUOTENAME(Attribute_Name)
    FROM
        (SELECT DISTINCT Attribute_Name
         FROM Module_Attribute_Definitions
        ) AS B
END

DECLARE @TableColumns NVARCHAR(MAX);
SET @TableColumns=NULL
SELECT @TableColumns= ISNULL(@TableColumns + ',','') 
       + columnName
FROM (SELECT DISTINCT QUOTENAME(Attribute_Name) + ' VARCHAR(1000)' as columnName,Attribute_Name FROM Module_Attribute_Definitions) AS columnNames
ORDER BY Attribute_Name

SET @Query = 'ALTER TABLE #tblModuleAttributes ADD ' + @TableColumns
EXEC(@query)



IF @ModuleAttributeColumns <> '' AND @isLearnerLevelReport = 0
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

IF @fetchManagerDetails = 1 AND @isLearnerLevelReport = 0
BEGIN
	SELECT @ManagerHeaderColumnName = ISNULL(@ManagerHeaderColumnName + ',', '') + managerHeaderColumnName
            FROM   (SELECT '(select Display_Name from Users where User_Id = #tblUserManagerDetails.[' + Manager_Type_Name + ' User Id]) as [' + Manager_Type_Name + ']' AS managerHeaderColumnName
                    FROM   Manager_Type_Definitions) AS columnNames;

    SELECT @ManagerHeaderColumnUserName = ISNULL(@ManagerHeaderColumnUserName + ',', '') + managerColumnUserName
            FROM   (SELECT '(select User_Name from Users where User_Id = #tblUserManagerDetails.[' + Manager_Type_Name + ' User Id]) as [' + Manager_Type_Name + ' User Id]' AS managerColumnUserName
                    FROM   Manager_Type_Definitions) AS columnNames;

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
Result NVARCHAR(20)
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
Batch_Id INT,
TotalCount INT
)

CREATE TABLE #tblFilteredModuleAndUserIds
(
User_Id INT,
Module_Id INT,
Batch_Id INT,
TotalCount INT
)

IF @journeyId = 0 AND @fetchJourneySpecificDetails = CAST(1 AS bit)
BEGIN
select @journeyIds = coalesce(@journeyIds + ', ', '') + cast(Journey_Id as nvarchar(5))
from Learner_Journeys WHERE Journey_Type != 2
SET @journeyId = null
END


if(ISNULL(@ColumnEncrytpionEnabled,0) = 1)
BEGIN
	insert into #tblFilteredUserIds
	exec FilterUserIdsForEncryptedDB @udfFilterJson,@managerId,@managerTypeId,@fetchNestedReportees,@userId,@adminUserId,@firstName,@lastName,@userNameForEncryption,@emailForEncryption,@userContexts,@userStatus,@journeyId,@includeInActiveUsers,@searchStringForEncryption,@journeyIds,null,@userIds,null,@skillId,@moduleId,@teamFilterIds
END
ELSE
BEGIN
	insert into #tblFilteredUserIds
	exec FilterUserIds @udfFilterJson,@managerId,@managerTypeId,@fetchNestedReportees,@userId,@adminUserId,@firstName,@lastName,@userName,@email,@userContexts,@userStatus,@journeyId,@includeInActiveUsers,@searchText,@journeyIds,null,@userIds,null,@skillId,@moduleId,@teamFilterIds
END
insert into #tblFilteredModuleIds
exec FilterModuleIds @programId,@skillId,@moduleId,@moduleType,@partnerId,@moduleIds,@journeyId,@journeyIds,@primaryTags,@secondaryTags

CREATE TABLE #tblModuleAssesmentCount
(
	Module_Id INT,
	Assesment_Count INT
)

IF EXISTS (Select 1 from Modules m JOIN #tblFilteredModuleIds on m.Module_ID = #tblFilteredModuleIds.Module_Id 
WHERE m.Module_Type = 4) AND ISNULL(@fetchIltDetails, 0) = 0
BEGIN
	SET @isClassroomModulesExists = 1;
END
	
CREATE TABLE #tblUserBatches
(
	User_Id INT,
	Module_Id INT,
	Batch_Id INT,
	Batch_Status INT
)

CREATE TABLE #tblModuleJourneyNames
(
Module_Id INT,
Journey_Name NVARCHAR(MAX),
User_Id INT 
)

IF(@isClassroomModulesExists = 1 AND ISNULL(@fetchDistinctBatchUsersCount,0) = 1)
BEGIN
	INSERT INTO #tblUserBatches
	SELECT 
		ma.User_Id, ma.Module_Id,ma.Audience_Batch_Id,mb.Batch_Status 
	FROM Module_Audiences ma	
	JOIN #tblFilteredModuleIds ON ma.Module_ID = #tblFilteredModuleIds.Module_Id
	JOIN #tblFilteredUserIds ON ma.User_Id = #tblFilteredUserIds.User_Id
	JOIN Module_Batches mb ON ma.Module_ID = mb.Module_Id and mb.Batch_Id = ma.Audience_Batch_Id 
	WHERE mb.Batch_Status <> 1
END


IF(@isClassroomModulesExists = 1 AND ISNULL(@fetchDistinctBatchUsersCount,0) = 0)
BEGIN
	INSERT INTO #tblUserBatches
	SELECT 
		ma.User_Id, ma.Module_Id,ma.Audience_Batch_Id,mb.Batch_Status 
	FROM Module_Audiences ma	
	JOIN #tblFilteredModuleIds ON ma.Module_ID = #tblFilteredModuleIds.Module_Id
	JOIN #tblFilteredUserIds ON ma.User_Id = #tblFilteredUserIds.User_Id
	JOIN Module_Batches mb ON ma.Module_ID = mb.Module_Id and mb.Batch_Id = ma.Audience_Batch_Id 
	WHERE mb.Batch_Status <> 1

	INSERT INTO #tblUserBatches
	SELECT
		#tblUserBatches.User_Id,
		#tblUserBatches.Module_Id,
		batchId,
		Batch_Status
	FROM #tblUserBatches
	JOIN Module_Audiences ON Module_Audiences.Module_ID = #tblUserBatches.Module_Id AND Module_Audiences.User_Id = #tblUserBatches.User_Id
	CROSS APPLY 
	OPENJSON(Audience_Metadata,'$.additionalBatches')
	WITH (
		batchId int '$.batchId'
	)
END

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
			Select p1.User_Id, ' + @managerColumnName + ',' + @managerColumnUserName + ' from
			(select * from
			(
				select 
				Users.User_Id,
				Manager_Type_Name as Manager_Type_Name,     
				User_Managers.Manager_Id as Manager_Id
				from Users
				left join User_Managers on Users.User_Id = User_Managers.User_Id
				left join Manager_Type_Definitions on User_Managers.Manager_Type_Id = Manager_Type_Definitions.Manager_Type_Id
			) as sourcetable
			PIVOT 
			(
				MAX(Manager_Id) FOR Manager_Type_Name in (' + @managerColumnName + ')
			) as PivotTable) as p1
			JOIN
			(select * from
			(
				select 
				Users.User_Id,
				case when Manager_Type_Name is not null then CONCAT(Manager_Type_Name,'' '',''User Id'')  else null end as Manager_Type_User_Id,
				User_Managers.Manager_Id as Manager_User_Id
				from Users
				left join User_Managers on Users.User_Id = User_Managers.User_Id
				left join Manager_Type_Definitions on User_Managers.Manager_Type_Id = Manager_Type_Definitions.Manager_Type_Id
			) as sourcetable
			PIVOT 
			(
				MAX(Manager_User_Id) FOR Manager_Type_User_Id in (' + @managerColumnUserName + ')
			) as PivotTable) as p2
			ON p1.User_Id = p2.User_Id
		'
	EXEC(@Query)
END

IF @fetchAssesmentDetail = 1 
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
	inner join #tblFilteredUserIds on  ActivityScores_View.UserId = #tblFilteredUserIds.User_Id

	Insert Into #tblModuleAssesmentCount
	Select distinct
			tblIds.Module_Id,Count(1) over(Partition by tblIds.Module_Id)
			From #tblFilteredModuleIds tblIds
			Join Module_Activities_Mapping mam on mam.Module_ID = tblIds.Module_Id
			Join Activities a on a.Activity_ID = mam.Activity_ID 
			Where
			(a.Activity_Type_Id = 2 AND dbo.IsGradingAllowedOnAssignmentActivity(mam.Activity_Id) = 1
			or Activity_Type_Id IN (3) or (Activity_Type_Id = 6 and Activity_Meta_Information like '%thetrainingarcade.com%'))
			group by JSON_VALUE(mam.Mapping_Meta_Data,'$.groupId'),tblIds.Module_Id
			order by tblIds.Module_Id

END


IF @fetchModuleSpecificDetails = 1
BEGIN
	insert into #tblModuleDetails
	select 
	Modules.Module_ID,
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
		select STRING_AGG(Tag_Name,'|') from Module_Tag_Mapping
		inner join Module_Tags on 
		Module_Tag_Mapping.Tag_Id = Module_Tags.Tag_Id
		where Module_Id = Modules.Module_ID
		and Is_Primary = 1 AND Tag_Name IS NOT NULL AND Tag_Name <> ''
	) as [Primary_Tag],
	(
		select STRING_AGG(Tag_Name,'|') from Module_Tag_Mapping
		inner join Module_Tags on 
		Module_Tag_Mapping.Tag_Id = Module_Tags.Tag_Id
		where Module_Id = Modules.Module_ID
		and Is_Primary = 0 AND Tag_Name IS NOT NULL AND Tag_Name <> ''
	) as [Secondary_Tag]
	from Modules
	inner join #tblFilteredModuleIds on Modules.Module_ID = #tblFilteredModuleIds.Module_Id
	inner join Constants_Module_Types on Modules.Module_Type = Constants_Module_Types.Type_Id
	left join MOOC_PARTNERS on Module_Type = 1 and IIF(Module_Metadata = '',0,cast(JSON_VALUE(Module_Metadata,'$.moduleCourseType') as int)) = Partner_Id
	where
	(Module_State in (2,4)  or (Module_Type = 4 and Module_State in (2,3)) or (Module_Type =  2 and Module_State = 1))
END

DECLARE @ModuleAudiencesTable NVARCHAR(30) 
SET @ModuleAudiencesTable =  'Module_Audiences'

IF(@moduleId is null and @moduleIds is null)
BEGIN
	SET @ModuleAudiencesTable = 'Module_Audiences_Copy'
END

IF EXISTS (Select top 1 * from Program_Categories)
BEGIN
	SET @displayProgramCategory = 1
END

SET @moduleDetails = N''+ IIF(@fetchIltDetails = 1, ' CASE WHEN Modules.Module_Type = 4 THEN Batch_Start_Date ELSE Completion_Due_Date end as ', '
Completion_Due_Date as ')+ @aliasModuleDueDate +
', case when Modules.Module_Type = 1 or Modules.Module_Type = 3 then NULLIF(Module_Est_Time,0)
'+IIF(@fetchIltDetails = 1 , 'when Modules.Module_Type = 4  then NULLIF(dbo.GetEstimatedDurationForClassroom(Modules.Module_Id,iltDetails.Batch_Id,''' + @timeZone + ''',' + cast(@fullDayHours as varchar(10)) + '),0)' ,
'when Modules.Module_Type = 4 and Audience_Metadata is not null and Audience_Metadata <> '''' and ISJSON(Audience_Metadata) > 0 then NULLIF(dbo.GetEstimatedDurationForClassroom(Modules.Module_Id,cast(ISNULL(JSON_VALUE(Audience_Metadata,''$.batchId''),0) as int),''' + @timeZone + ''',' + cast(@fullDayHours as varchar(10)) + '),0)') +
'when Modules.Module_Type = 2 and Module_Metadata is not null and Module_Metadata <> '''' and ISJSON(Module_Metadata) > 0 then NULLIF(cast(COALESCE(JSON_VALUE(Module_Metadata,''$.actualSessionDuration''),JSON_VALUE(Module_Metadata,''$.sessionDuration'')) as decimal(18,2)),0)
else null end as ' + @aliasEstimatedDuration + ',
'

SET @timeSpentDetails = N' case
							when Modules.Module_Type = 1 or Modules.Module_Type = 3 then NULLIF(Module_Est_Time,0)
							'+IIF(@fetchIltDetails = 1 , 'when Modules.Module_Type = 4  then NULLIF(dbo.GetEstimatedDurationForClassroom(Modules.Module_Id,iltDetails.Batch_Id,''' + @timeZone + ''',' + cast(@fullDayHours as varchar(10)) + '),0)' ,
								'when Modules.Module_Type = 4 and Audience_Metadata is not null and Audience_Metadata <> '''' and ISJSON(Audience_Metadata) > 0 then NULLIF(dbo.GetEstimatedDurationForClassroom(Modules.Module_Id,cast(ISNULL(JSON_VALUE(Audience_Metadata,''$.batchId''),0) as int),''' + @timeZone + ''',' + cast(@fullDayHours as varchar(10)) + '),0)')+
							'when Modules.Module_Type = 2 and Module_Metadata is not null and Module_Metadata <> '''' and ISJSON(Module_Metadata) > 0 then NULLIF(cast(COALESCE(JSON_VALUE(Module_Metadata,''$.actualSessionDuration''),JSON_VALUE(Module_Metadata,''$.sessionDuration'')) as decimal(18,2)),0)
							else null end as ' + @aliasEstimatedDuration + ',
						   case
							when Modules.Module_Type = 1 AND Cumulative_Time_Spent > 0 AND Module_Est_Time > 0 AND Cumulative_Time_Spent > (2 * Module_Est_Time) THEN CONVERT(varchar(20),(2 * Module_Est_Time))
							when ((Modules.Module_Type = 1 or Modules.Module_Type = 2) AND Is_Complete=1 AND Cumulative_Time_Spent = 0) then CONVERT(varchar(20),''< 1'')
							when Modules.Module_Type = 1 or Modules.Module_Type = 2 then CONVERT(varchar(20),NULLIF(Cumulative_Time_Spent,0))
							'+IIF(@fetchIltDetails = 1 ,'when Modules.Module_Type = 4 AND iltDetails.attendance = ''present'' AND iltDetails.batchStatus = 3 AND (iltDetails.survey = ''NA''  OR iltDetails.survey = ''Submitted'') then CONVERT(varchar(20),NULLIF(dbo.GetCumulativeTimeSpentForClassroom(Modules.Module_Id,iltDetails.Batch_Id,Users.User_Id,''' + @timeZone + ''',' + cast(@fullDayHours as varchar(10)) + ',null,null,1,1),0))',
							    'when Modules.Module_Type = 4 and Audience_Metadata is not null and Audience_Metadata <> '''' and ISJSON(Audience_Metadata) > 0 and Is_Complete = 1 then CONVERT(varchar(20),NULLIF(dbo.GetCumulativeTimeSpentForClassroom(Modules.Module_Id,cast(ISNULL(JSON_VALUE(Audience_Metadata,''$.batchId''),0) as int),Users.User_Id,''' + @timeZone + ''',' + cast(@fullDayHours as varchar(10)) + ',null,null,null,null),0))')+
							'when Modules.Module_Type = 3 and Cumulative_Time_Spent > 0 then CONVERT(varchar(20),Cumulative_Time_Spent)
							when Modules.Module_Type = 3 and Module_Est_Time > 0 and Completion_Percentage > 0 then CONVERT(varchar(20),cast((Module_Est_Time * Completion_Percentage) / 100 as int))
							else null end as ' + @aliasTimeSpent + ','

--The case statements inside the @SelectColumns is causing field name fetch issue while splitting only with comma. So add an extra space (', ') for seperating columns and avoid adding extra space inside inner case statement. The logic for UTIL_SplitString(@SelectColumns,', ') has been changed to split based on extra space.
SET @SelectColumns = N'
' + IIF(@fetchTotalCount = 1 and ISNULL(@isReport,0) = 0, 'TotalCount as ' + @aliasTotalCount + ', ','') + '
' + IIF(ISNULL(@isReport,0) = 1 OR @isLearnerLevelReport = 1 ,'', ' Users.User_Id as UserId, ') + '
' + IIF(@isLearnerLevelReport = 0 , ' User_Name as ' + @aliasUserName + ', ','') + '
' + IIF(@fetchCountByStatus = 1 and ISNULL(@isReport,0) = 0,' totalUserCount, completedCount, notStartedCount, inProgressCount, ','') + ' 
' + IIF(@isLearnerLevelReport = 0 ,' Display_Name as ' + @aliasUserDisplayName + ',  Email, ','') + '
' + IIF(@isLearnerLevelReport = 0 , 'case when User_Status = 1 then ''Active'' when User_Status = 2 then ''Inactive'' when User_Status = 3 then ''Locked'' else ''Active'' end as ' + @aliasUserStatus + ', ','')
+ IIF(@fetchModuleSpecificDetails = 1 AND @fetchJourneySpecificDetails = 1,' Journey_Name as ' + @aliasJourneyName+', ','') +
+IIF(ISNULL(@isReport,0) = 0, ' Modules.Module_Id as ModuleId, ','') + ' '
+IIF(ISNULL(@isReport,0) = 0, ' #tblFilteredModuleAndUserIds.Batch_Id as Batch_Id, ','') + ' '
+ IIF(@isClassroomModulesExists = 1 AND ISNULL(@fetchIltDetails, 0) = 0, 'Module_Name + CASE WHEN (Batch_Name is not null) then ''-'' + Batch_Name else '''' end', 'Module_Name') + ' as ' + @aliasModuleName + ', ' 
+ ' (Select TOP 1 User_Name from Users where User_Id = Module_Author) as ' + @aliasModuleAuthorId + ', '
+ ' (
		SELECT TOP 1 Display_Name from Users
		WHERE User_Id = Module_Author
	)  as ' + @aliasModuleAuthorName + ', ' 
+ IIF(@fetchModuleSpecificDetails = 1, '#tblModuleDetails.Module_Type as ' + @aliasModuleType + ', ' + IIF(ISNULL(@isReport,0) = 0, '#tblModuleDetails.Module_Type_Id as ' + @aliasModuleTypeId + ', ' + ' Partner_Id as PartnerId, ','')  
+ IIF(@journeyId IS NULL AND @isLearnerLevelReport = 0,' Primary_Tag as ' + @aliasPrimaryTag + ', Secondary_Tag as ' + @aliasSecondaryTag + ', ',''),'') + '
' + IIF(@fetchIltDetails = 1,'(
	CASE WHEN Modules.Module_Type = 4
		THEN
			CASE WHEN 
				iltDetails.attendance = ''present'' AND iltDetails.batchStatus = 3
			THEN Batch_Start_Date
			ELSE NULL
		END
	ELSE
		case when (Is_Complete = 1 and Completion_Percentage > 0)
			then ISNULL(Started_On,Published_On)
			when (Is_Complete = 0 and Completion_Percentage = 0)
			then NULL
			else
			Started_On
		END
	end
) 
as '+ @aliasStartedOn + ',', IIF((@fetchModuleSpecificDetails = 1 OR @fetchActivityAnalytics = 1) AND @journeyId IS NULL, 'case when Modules.Module_Type = 1 and (Is_Complete = 1 or Completion_Percentage > 0) then ISNULL(Started_On,Published_On) else Started_On end as ' + @aliasStartedOn + ',', '')) + '
' + IIF((@fetchModuleSpecificDetails = 1 OR @fetchActivityAnalytics = 1) AND @journeyId IS NULL, 
' ' + @moduleDetails + '','') 
 + IIF(@fetchModuleSpecificDetails = 1 AND @journeyId IS NULL, 
' case 
 when Modules.Module_Type = 1 AND Cumulative_Time_Spent > 0 AND Module_Est_Time > 0 AND Cumulative_Time_Spent > (2 * Module_Est_Time) THEN CONVERT(varchar(20),(2 * Module_Est_Time)) 
 when ((Modules.Module_Type = 1 or Modules.Module_Type = 2) AND Is_Complete=1 AND Cumulative_Time_Spent = 0) then CONVERT(varchar(20),''< 1'')
 when Modules.Module_Type = 1 or Modules.Module_Type = 2 then CONVERT(varchar(20),NULLIF(Cumulative_Time_Spent,0))
 '+IIF(@fetchIltDetails = 1 ,'when Modules.Module_Type = 4 AND iltDetails.attendance = ''present'' AND iltDetails.batchStatus = 3 AND ( iltDetails.survey = ''NA''  OR iltDetails.survey = ''Submitted'') then CONVERT(varchar(20),NULLIF(dbo.GetCumulativeTimeSpentForClassroom(Modules.Module_Id,iltDetails.Batch_Id,Users.User_Id,''' + @timeZone + ''',' + cast(@fullDayHours as varchar(10)) + ',null,null,1,1),0))',
	'when Modules.Module_Type = 4 and Audience_Metadata is not null and Audience_Metadata <> '''' and ISJSON(Audience_Metadata) > 0 and Is_Complete = 1 then CONVERT(varchar(20),NULLIF(dbo.GetCumulativeTimeSpentForClassroom(Modules.Module_Id,cast(ISNULL(JSON_VALUE(Audience_Metadata,''$.batchId''),0) as int),Users.User_Id,''' + @timeZone + ''',' + cast(@fullDayHours as varchar(10)) + ',null,null,null,null),0))')+
 'when Modules.Module_Type = 3 and Cumulative_Time_Spent > 0 then CONVERT(varchar(20),Cumulative_Time_Spent) 
 when Modules.Module_Type = 3 and Module_Est_Time > 0 and Completion_Percentage > 0 then CONVERT(varchar(20),cast((Module_Est_Time * Completion_Percentage) / 100 as int))
 else null end as ' + @aliasTimeSpent + ', ','')
 +IIF(ISNULL(@fetchModuleSpecificDetails,0) = 0 AND ISNULL(@fetchActivityAnalytics,0) = 0  AND @isMyPeopleReport = 1,''+@timeSpentDetails +'','')
 + IIF(ISNULL(@isReport,0) = 0, ' Enrollment_Type as EnrollmentType, ','')
+IIF(@journeyId IS NULL,'(
	case
		when Enrollment_Type = 1 then ''Push Enrollment''
		when Enrollment_Type = 2 then ''Self Enrollment''
		when Enrollment_Type = 3 then ''Manager Enrolled''
	end
) as ' + @aliasEnrollmentTypeDescription + ', ','')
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
			when ((Is_Complete = 0 and Completion_Percentage > 0 and  Completion_Percentage < 100) OR Started_On is not null)
			then ''In Progress''
			else
			''Not Started''
		END
	end
) 
as ','(case when (Is_Complete = 1 and Completion_Percentage > 0)
			then ''Completed''
			when ((Is_Complete = 0 and Completion_Percentage > 0 and  Completion_Percentage < 100) OR Started_On is not null)
			then ''In Progress''
			else
			''Not Started''
		END
) 
as ') + @aliasModuleStatus + ', ','')
 + IIF(@fetchCompletionDetails = 1,IIF(@fetchIltDetails = 1, '(
	CASE WHEN Modules.Module_Type = 4
		THEN
			CASE WHEN 
				iltDetails.attendance = ''present'' AND iltDetails.batchStatus = 3
			THEN 100
			ELSE 0
		END
	ELSE Completion_Percentage END) as ','Completion_Percentage as ')  + @aliasCompletionPercentage + ', ','') + '
' + IIF(ISNULL(@isReport,0) = 0, ' Module_LessonId as ModuleLessonId, ','') + 'CASE WHEN Modules.Module_Type = 4
		THEN '+ IIF(@fetchIltDetails = 1,' Batch_Start_Date ','
Published_On ') + ' ELSE Published_On END as ' + @aliasPublishedOn + ', ' + '
' + IIF(@fetchCompletionDetails = 1, 'CASE WHEN Modules.Module_Type = 4
		THEN '+ IIF(@fetchIltDetails = 1,' CASE WHEN 
				iltDetails.attendance = ''present'' AND iltDetails.batchStatus = 3
			THEN Batch_End_Date
			ELSE NULL END',' Completed_On') + ' ELSE Completed_On END as ' + @aliasCompletedOn + ', ','') + '
' + IIF(@fetchCompletionDetails = 1 AND @journeyId IS NULL, 

			IIF(ISNULL(@isReport,0) = 0,
							'Is_Complete as ',
								IIF(@fetchIltDetails = 1,
								'(
										CASE WHEN Modules.Module_Type = 4
											THEN
												CASE WHEN 
													iltDetails.attendance = ''present'' AND iltDetails.batchStatus = 3 AND (iltDetails.survey = ''NA''  OR iltDetails.survey = ''Submitted'')
												THEN ''Yes''
												ELSE ''No''
											END
										ELSE
											case when Is_Complete = 1 then ''Yes'' else ''No'' end 
											end
									) AS ',
								'case when Is_Complete = 1 then ''Yes'' else ''No'' end AS ' )) + @aliasIsComplete + ', ','') +' 
' + IIF(ISNULL(@isReport,0) = 0, 'case when Program_Categories.Category_Id is null then ''-'' else Program_Categories.Category_Id end as ProgramCategoryId, ','') + '
' + IIF(@journeyId IS NULL and @displayProgramCategory = 1,'case when Category_Name is null then ''-'' else Category_Name end as ' + @aliasProgramCategoryName+', ','') + '
' + IIF(ISNULL(@isReport,0) = 0, ' Programs.Program_Id as ProgramId, ','') + '
' + IIF(@journeyId IS NULL,' Program_Name as ' + @aliasProgramName+', ','') + '
' + IIF(ISNULL(@isReport,0) = 0, ' Skills.Skill_Id as SkillId, ','') + '
Skill_Name as ' + @aliasSkillName + '
' + IIF(@fetchAssesmentDetail = 1, ',ISNULL(#tblModuleAssesmentCount.Assesment_Count,0) as ' + @aliasAssesmentCount + ''+IIF(@isLearnerLevelReport = 0,', ISNULL(PassCount,0) as ' + @aliasPassCount + '',' ')+', AverageScore as ' + @aliasAverageScore  + IIF(@fetchAssesmentResult = 1, ', AssesmentResult as ' + @aliasAssesmentResult,''),'') + '
' + IIF(@fetchIltDetails = 1, ', Attendance, Comments, PreRead as ' + @aliasPreRead + ', InclassMaterial as ' + @aliasInclassMaterial + 
', PostRead as ' + @aliasPostRead + ', Survey, Batch_Name as ' + @aliasBatchName 
+ ', Batch_Start_Date as ' + @aliasBatchStartDate + ', Batch_End_Date as ' + @aliasBatchEndDate + ', CostPerLearner as '+ @aliasCostPerLearner 
+ IIF(ISNULL(@ColumnEncrytpionEnabled,0) = 1, ' ',', Instructors, InstructorIds as '+@aliasInstructorUserIds)
,'') + '
' + IIF(@fetchIltDetails = 1, +', Venue as ' + @aliasVenueDetails,'') + '
' + IIF(@fetchIltDetails = 1 and @externalTrainingEnabled = 1, ', ILTModuleType as ' + @aliasILTModuleType,'') + '
' + IIF(@fetchIltDetails = 1 and @enableSessionsForBatches = 1, ', TotalSessions as ' + @aliasTotalSessions 
+ ', SessionsAttended as ' + @aliasSessionsAttended,'') + '
' + IIF(@fetchUdfDetails = 1, ', ' + @UdfSummaryColumnName,'') + '
' + IIF((@isReport = 1 AND @isLearnerLevelReport = 0 ) AND @ModuleAttributeColumns <> '', ', ' + @ModuleAttributeColumns,'') + '
' + IIF (@ManagerHeaderColumnName <> '', ',' + @ManagerHeaderColumnName , '') + '
' + IIF (@ManagerHeaderColumnUserName <> '', ',' + @ManagerHeaderColumnUserName , '') 

IF ISNULL(@datePeriodType, 0) = 1
BEGIN
	SET @applyDateFilterOn = 'Completed_On'
END
ELSE IF ISNULL(@datePeriodType, 0) = 2
BEGIN
	SET @applyDateFilterOn = 'Last_Accessed_On'
END
ELSE IF ISNULL(@datePeriodType, 0) = 3
BEGIN
	SET @applyDateFilterOn = 'Published_On'
END

SET @moduleAudienceFilter = 
case when @isComplete is not null or @inProgress is not null or @notStarted is not null or @moduleFromDate is not null or @moduleToDate is not null or @fromTimePeriod is not null or @toTimePeriod is not null then
TRIM
('and ' FROM
	' where '
	+ IIF(@isComplete is not null, '(Is_Complete = 1 and Completion_Percentage > 0) and','') 
	+ IIF(@inProgress is not null, '(Is_Complete = 0 and ((Completion_Percentage > 0 and  Completion_Percentage < 100) or started_on is not null)) and','') 
	+ IIF(@notStarted is not null, '(Is_Complete = 0 and Completion_Percentage = 0 and started_on is null) and','')
	+ IIF(@moduleFromDate is not null, 'Published_On >= ''' + cast(@moduleFromDate as varchar(100)) + ''' and ','')
	+ IIF(@moduleToDate is not null, 'Published_On <= ''' + cast(@moduleToDate as varchar(100)) + ''' and ','')
	+ IIF(@fromTimePeriod is not null and @toTimePeriod is not null and isnull(@datePeriodType, 0) = 0, '
	(
		(Published_On >= ''' + cast(@fromTimePeriod as varchar(100)) + ''' and Published_On <= ''' + cast(@toTimePeriod as varchar(100)) + ''')
		or 
		(Completed_On >= ''' + cast(@fromTimePeriod as varchar(100)) + ''' and Completed_On <= ''' + cast(@toTimePeriod as varchar(100)) + ''')
		or 
		(Last_Accessed_On >= ''' + cast(@fromTimePeriod as varchar(100)) + ''' and Last_Accessed_On <= ''' + cast(@toTimePeriod as varchar(100)) + ''')
	) 
	and ','')
	+ IIF(@fromTimePeriod is not null and @toTimePeriod is null and isnull(@datePeriodType, 0) = 0, '
	(
		Published_On >= ''' + cast(@fromTimePeriod as varchar(100)) + '''
		or 
		Completed_On >= ''' + cast(@fromTimePeriod as varchar(100)) + ''' 
		or 
		Last_Accessed_On >= ''' + cast(@fromTimePeriod as varchar(100)) + '''
	) 
	and ','')
	+ IIF(@toTimePeriod is not null and @fromTimePeriod is null and isnull(@datePeriodType, 0) = 0, '
	(
		Published_On <= ''' + cast(@toTimePeriod as varchar(100)) + '''
		or 
		Completed_On <= ''' + cast(@toTimePeriod as varchar(100)) + '''
		or 
		Last_Accessed_On <= ''' + cast(@toTimePeriod as varchar(100)) + '''
	) and ','')
	+ IIF(@fromTimePeriod is not null and @toTimePeriod is not null and isnull(@datePeriodType, 0) != 0, '
	(
		( ' + @applyDateFilterOn + ' >= ''' + cast(@fromTimePeriod as varchar(100)) + ''' and ' + @applyDateFilterOn + ' <= ''' + cast(@toTimePeriod as varchar(100)) + ''')
	) 
	and ','')
	+ IIF(@fromTimePeriod is not null and @toTimePeriod is null and isnull(@datePeriodType, 0) != 0, '
	(
		' + @applyDateFilterOn + ' >= ''' + cast(@fromTimePeriod as varchar(100)) + '''
	) 
	and ','')
	+ IIF(@toTimePeriod is not null and @fromTimePeriod is null and isnull(@datePeriodType, 0) != 0, '
	(
		' + @applyDateFilterOn + ' <= ''' + cast(@toTimePeriod as varchar(100)) + '''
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
	end as ILTModuleType,
	isSurveyAttended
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
	JSON_VALUE(Batch_MetaData,''$.venue'') as Venue '
	+ IIF(ISNULL(@ColumnEncrytpionEnabled,0) = 1, ' ',
	'	,STRING_AGG(Display_Name,'','') as Instructors,
		STRING_AGG(CONVERT(NVARCHAR(max),User_Name),'','') as InstructorIds')
	+'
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
			count(1) totalUserCount,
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


IF EXISTS(Select 1 from Organization_Information WHERE Organization_Identifier in ('IOCL1','Amazon','AmazonIndia2022','IOCLQA','StagingCorp','DisprzIndia','ICICIBank12')) and ISNULL(@isJourneyFlow, 0) = 0
BEGIN
	SET @Query = N'
	insert into #tblFilteredModuleAndUserIdsWithDuplicates
	select User_Id,Module_Id,Batch_Id,TotalCount
	from
	(
		SELECT
		'+@ModuleAudiencesTable+'.User_Id,
		'+@ModuleAudiencesTable+'.Module_Id,
		' + IIF(@isClassroomModulesExists = 1, '#tblUserBatches.Batch_Id', 'null') + ' as Batch_Id,
		' + IIF(@fetchTotalCount = 1 and ISNULL(@isReport,0) = 0, 'COUNT(1) OVER() as TotalCount','null as TotalCount') + '
		from '+@ModuleAudiencesTable+'
		inner join #tblFilteredUserIds on '+@ModuleAudiencesTable+'.User_Id = #tblFilteredUserIds.User_Id
		INNER JOIN #tblFilteredModuleIds on '+@ModuleAudiencesTable+'.Module_ID = #tblFilteredModuleIds.Module_ID 
		' + IIF(@isClassroomModulesExists = 1, 'LEFT JOIN #tblUserBatches ON #tblUserBatches.Module_Id = #tblFilteredModuleIds.Module_Id AND '+@ModuleAudiencesTable+'.User_Id = #tblUserBatches.User_Id', '') + '
		' + @moduleAudienceFilter + '
		order by Updated_On,'+@ModuleAudiencesTable+'.User_Id
		OFFSET ' + ISNULL(cast(@offset as varchar(20)),'0') + ' ROWS 
		FETCH NEXT ' +ISNULL(cast(@fetchCount as varchar(20)),'2000000000')  + ' ROWS ONLY
	)a
	'
END
ELSE
BEGIN
	SET @Query = N'
	insert into #tblFilteredModuleAndUserIdsWithDuplicates
	select User_Id,Module_Id,Batch_Id,TotalCount
	from
	(
		SELECT  
		Users.User_Id,
		Modules.Module_Id,
		' + IIF(@isClassroomModulesExists = 1, '#tblUserBatches.Batch_Id', 'null') + ' as Batch_Id,
		' + IIF(@fetchTotalCount = 1 and ISNULL(@isReport,0) = 0, 'COUNT(1) OVER() as TotalCount,','null as TotalCount,') + '
		' + (select TOP 1 REPLACE(Item,'Module_Audiences.',@ModuleAudiencesTable+'.') from UTIL_SplitString(@SelectColumns,', ') where Item like '%' + ISNULL(@orderBy,'User_Name') + '%') + '
		FROM #tblFilteredUserIds
		INNER JOIN Users on #tblFilteredUserIds.User_Id = Users.User_Id
		'+CASE WHEN @journeyId IS NOT NULL OR (@journeyIds IS NOT NULL AND @fetchJourneySpecificDetails = 1) THEN '
		INNER JOIN #tblModuleJourneyNames ON #tblModuleJourneyNames.User_Id = #tblFilteredUserIds.User_Id
		LEFT OUTER join '+@ModuleAudiencesTable+' on '+@ModuleAudiencesTable+'.User_Id = #tblModuleJourneyNames.User_Id AND #tblModuleJourneyNames.Module_Id = '+@ModuleAudiencesTable+'.Module_Id
		INNER JOIN #tblFilteredModuleIds on #tblModuleJourneyNames.Module_ID = #tblFilteredModuleIds.Module_ID 
		INNER JOIN Modules on #tblModuleJourneyNames.Module_ID = Modules.Module_ID '
		+ IIF(@isClassroomModulesExists = 1, ' LEFT JOIN #tblUserBatches on Modules.Module_Id = #tblUserBatches.Module_Id AND '+@ModuleAudiencesTable+'.User_Id = #tblUserBatches.User_Id AND Modules.Module_Type = 4','') + 
		 + IIF(@fetchModuleSpecificDetails = 1, 'INNER JOIN #tblModuleDetails on Modules.Module_ID = #tblModuleDetails.Module_ID','') 
		ELSE 
		'
		INNER JOIN '+@ModuleAudiencesTable+' on '+@ModuleAudiencesTable+'.User_Id = #tblFilteredUserIds.User_Id
		INNER JOIN #tblFilteredModuleIds on '+@ModuleAudiencesTable+'.Module_ID = #tblFilteredModuleIds.Module_ID 
		INNER JOIN Modules on '+@ModuleAudiencesTable+'.Module_ID = Modules.Module_ID
		LEFT JOIN #tblModuleAssesmentCount on '+@ModuleAudiencesTable+'.Module_ID = #tblModuleAssesmentCount.Module_ID
		'+ IIF(@isClassroomModulesExists = 1, ' LEFT JOIN #tblUserBatches on Modules.Module_Id = #tblUserBatches.Module_Id AND '+@ModuleAudiencesTable+'.User_Id = #tblUserBatches.User_Id AND Modules.Module_Type = 4','') + '
		' + IIF(@fetchModuleSpecificDetails = 1, 'INNER JOIN #tblModuleDetails on Modules.Module_ID = #tblModuleDetails.Module_ID','') + '
		' + IIF(@fetchModuleSpecificDetails = 1 AND  @fetchJourneySpecificDetails = 1,'INNER JOIN #tblModuleJourneyNames on #tblModuleDetails.Module_ID = #tblModuleJourneyNames.Module_Id AND #tblModuleJourneyNames.User_Id = #tblFilteredUserIds.User_Id','') + '
		' + IIF(@isClassroomModulesExists = 1, 'LEFT JOIN Module_Batches ON Module_Batches.Module_Id = Modules.Module_Id AND Module_Batches.Batch_Id = #tblUserBatches.Batch_Id', '') + '
		' 
		END+'
		INNER JOIN Skills on Modules.Skill_Id = Skills.Skill_Id
		INNER JOIN Programs on Skills.Program_Id = Programs.Program_Id'
		IF(@orderBy in('ProgramCategoryName','ProgramCategoryId','ProgramName','PublishedOn','StartedOn','CompletedOn','LastAccessedOn','IsComplete','SkillId','SkillName'))
		BEGIN
			SET @Query = @Query + ' LEFT JOIN Program_Categories on Programs.Program_Category_Id = Program_Categories.Category_Id
				INNER JOIN Constants_Module_Types on Modules.Module_Type = Constants_Module_Types.Type_Id'
		END
		IF((@orderBy IS NOT NULL AND  @orderBy<>'') and CHARINDEX('['+@orderBy+']',@UdfSummaryColumnName)>0)
		begin
			SET @Query = @Query + 		
			 + IIF(@fetchUdfDetails = 1, ' LEFT JOIN UDF_Summary on #tblFilteredUserIds.User_Id = UDF_Summary.User_Id','') + '
				' + IIF(@ManagerHeaderColumnName is not null or @ManagerHeaderColumnUserName is not null, 'LEFT JOIN #tblUserManagerDetails on #tblFilteredUserIds.User_Id = #tblUserManagerDetails.User_Id','') + ' '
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
				'+
	case when @fetchAssesmentResult = 1 and @isLearnerLevelReport = 1 then
	' 	case when COUNT(case when Activity_Type_Id = 3 AND ISJSON(Activity_Meta_Information) = 1 AND CAST(JSON_VALUE(Activity_Meta_Information, ''$.canHideResults'') AS BIT) = 1 then Module_Activities_Mapping.Activity_Id else null end) > 0 then null 
			 ELSE AVG(UserScorePercentage) 
		END 
	'
	else
	' AVG(UserScorePercentage)'
	end
	+ 
	' as AverageScore'
	+ 
	case when @fetchAssesmentResult = 1 and @isLearnerLevelReport = 0 then
	',case when COUNT(case when ((Activity_Type_Id = 2 AND dbo.IsGradingAllowedOnAssignmentActivity(Module_Activities_Mapping.Activity_Id) = 1) or Activity_Type_Id IN (3) or (Activity_Type_Id = 6 and Activity_Meta_Information like ''%thetrainingarcade.com%'')) then Module_Activities_Mapping.Activity_Id else null end)  < 2 then
		MAX(Result)
	else
		cast(COUNT(case when Result = ''Pass'' then 1 else null end) as varchar(5)) + '' Pass ,'' + cast(COUNT(case when Result = ''Pending Evaluation'' then 1 else null end) as varchar(20)) + '' Pending Evaluation and '' + cast(COUNT(case when Result = ''Fail'' then 1 else null end) as varchar(5)) + '' Fail''
	end'
	when @fetchAssesmentResult = 1 and @isLearnerLevelReport = 1 then
	',case  when COUNT(case when Activity_Type_Id = 3 AND ISJSON(Activity_Meta_Information) = 1 AND CAST(JSON_VALUE(Activity_Meta_Information, ''$.canHideResults'') AS BIT) = 1 then Module_Activities_Mapping.Activity_Id else null end) > 0 then ''N/A'' 
		    ELSE
			CASE 
				when 
				COUNT(case when ((Activity_Type_Id = 2 AND dbo.IsGradingAllowedOnAssignmentActivity(Module_Activities_Mapping.Activity_Id) = 1) or Activity_Type_Id IN (3) or (Activity_Type_Id = 6 and Activity_Meta_Information like ''%thetrainingarcade.com%'')) then Module_Activities_Mapping.Activity_Id else null end) < 2 then
				MAX(Result)
				else
				cast(COUNT(case when Result = ''Pass'' then 1 else null end) as varchar(5)) + '' Pass ,'' + cast(COUNT(case when Result = ''Pending Evaluation'' then 1 else null end) as varchar(20)) + '' Pending Evaluation and '' + cast(COUNT(case when Result = ''Fail'' then 1 else null end) as varchar(5)) + '' Fail''
			END
		END'
	else
	',null'
	end
	+
	' as AssesmentResult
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
		IIF(@isClassroomModulesExists = 1, IIF(@moduleAudienceFilter <> '',' AND',' WHERE') + ' (Modules.Module_Type <> 4 OR (#tblUserBatches.User_Id IS NOT NULL)) ','') 
		+ IIF(ISNULL(@ColumnEncrytpionEnabled,0) = 1, 
		 ' order by Users.Updated_On '  + ISNULL(@orderByType,'Asc') ,
		 ' order by '+' '
         + IIF(@orderBy ='completedOn',' case when Completed_On is null then CASE  when (Is_Complete = 1 and Completion_Percentage > 0) then 1 when (Is_Complete = 0 and Completion_Percentage = 0) then 2 when (Is_Complete = 0 and Completion_Percentage > 0 and Completion_Percentage < 100) then 3 END else Completed_On end ',' [' + ISNULL(@orderBy,'User_Name') + '] ') 
		 + ISNULL(@orderByType,'Asc') + IIF(@orderBy IN ('AssesmentCount','PassCount','AverageScore','AssesmentResult'), ',Modules.Module_Id ','') + IIF(@orderBy <> 'UserDisplayName', ',Display_Name ','')  )
		+ ' OFFSET ' + ISNULL(cast(@offset as varchar(20)),'0') + ' ROWS 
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

IF @displayTime = 1
	SET @dateType = 'DATETIME'
ELSE
	SET @dateType = 'DATE'

SET @SelectColumns = REPLACE(@SelectColumns,'Published_On','CAST(SWITCHOFFSET(Published_On,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS ' + @dateType + ')')
SET @SelectColumns = REPLACE(@SelectColumns,'Started_On','CAST(SWITCHOFFSET(Started_On,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS ' + @dateType + ')')
SET @SelectColumns = REPLACE(@SelectColumns,'Completed_On','CAST(SWITCHOFFSET(Completed_On,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS ' + @dateType + ')')
SET @SelectColumns = REPLACE(@SelectColumns,'Batch_Start_Date','CAST(SWITCHOFFSET(Batch_Start_Date,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS ' + @dateType + ')')
SET @SelectColumns = REPLACE(@SelectColumns,'Batch_End_Date','CAST(SWITCHOFFSET(Batch_End_Date,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS ' + @dateType + ')')
SET @SelectColumns = REPLACE(@SelectColumns,'Last_Accessed_On','CAST(SWITCHOFFSET(Last_Accessed_On,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS ' + @dateType + ')')
SET @SelectColumns = REPLACE(@SelectColumns,'Completion_Due_Date','CAST(SWITCHOFFSET(Completion_Due_Date,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS ' + @dateType + ')')


SET @Query = N'
SELECT  
' + @SelectColumns + '
FROM #tblFilteredModuleAndUserIds
INNER JOIN Users on #tblFilteredModuleAndUserIds.User_Id = Users.User_Id
LEFT JOIN #tblStatusCounts on #tblFilteredModuleAndUserIds.Module_ID = #tblStatusCounts.moduleId
LEFT JOIN #tblModuleAssesmentCount on #tblModuleAssesmentCount.Module_Id = #tblFilteredModuleAndUserIds.Module_ID
'+CASE WHEN @journeyId IS NOT NULL  OR (@journeyIds IS NOT NULL AND @fetchJourneySpecificDetails = 1) THEN 
'LEFT OUTER join Module_Audiences on #tblFilteredModuleAndUserIds.User_Id = Module_Audiences.User_Id  and #tblFilteredModuleAndUserIds.Module_ID = Module_Audiences.Module_Id'
ELSE 
'INNER join Module_Audiences on #tblFilteredModuleAndUserIds.User_Id = Module_Audiences.User_Id  and #tblFilteredModuleAndUserIds.Module_ID = Module_Audiences.Module_Id'
END +'
INNER JOIN Modules on #tblFilteredModuleAndUserIds.Module_ID = Modules.Module_ID
' + IIF(ISNULL(@fetchIltDetails, 0) = 0, 'LEFT JOIN Module_Batches ON Module_Batches.Module_Id = Modules.Module_Id AND Module_Batches.Batch_Id = #tblFilteredModuleAndUserIds.Batch_Id', '') + '
' + IIF(@fetchModuleSpecificDetails = 1, 'INNER JOIN #tblModuleDetails on #tblFilteredModuleAndUserIds.Module_ID = #tblModuleDetails.Module_ID','') + '
' + IIF(@fetchModuleSpecificDetails = 1 AND  @fetchJourneySpecificDetails = 1,'INNER JOIN #tblModuleJourneyNames on #tblModuleDetails.Module_ID = #tblModuleJourneyNames.Module_Id AND #tblModuleJourneyNames.User_Id = #tblFilteredModuleAndUserIds.User_Id','') + '
INNER JOIN Skills on Modules.Skill_Id = Skills.Skill_Id
INNER JOIN Programs on Skills.Program_Id = Programs.Program_Id
LEFT JOIN Program_Categories on Programs.Program_Category_Id = Program_Categories.Category_Id
INNER JOIN Constants_Module_Types on Modules.Module_Type = Constants_Module_Types.Type_Id
' + IIF(@fetchUdfDetails = 1, 'LEFT JOIN UDF_Summary on #tblFilteredModuleAndUserIds.User_Id = UDF_Summary.User_Id','') + '
' + IIF(@isReport = 1, 'LEFT JOIN #tblModuleAttributes on Module_Audiences.Module_Id = #tblModuleAttributes.Module_Id','') + '
' + IIF(@ManagerHeaderColumnName is not null or @ManagerHeaderColumnUserName is not null, 'LEFT JOIN #tblUserManagerDetails on #tblFilteredModuleAndUserIds.User_Id = #tblUserManagerDetails.User_Id','') + ' ' + case when @fetchAssesmentDetail = 1 then
'
OUTER APPLY
(
	select
	COUNT
	(
		DISTINCT
		(
			case when #tblActivityScoresView.Result = ''Pass'' then Module_Activities_Mapping.Activity_Id else null end
		)
	) as PassCount,
	'+
	case when @fetchAssesmentResult = 1 and @isLearnerLevelReport = 1 then
	'   case  when COUNT(case when Activity_Type_Id = 3 AND ISJSON(Activity_Meta_Information) = 1 AND CAST(JSON_VALUE(Activity_Meta_Information, ''$.canHideResults'') AS BIT) = 1 then Module_Activities_Mapping.Activity_Id else null end) > 0 then null 
			ELSE
				AVG(UserScorePercentage) 
	  	END 
	'
	else
	' AVG(UserScorePercentage)'
	end
	+ 
	' as AverageScore'
	+ 
	case when @fetchAssesmentResult = 1 and @isLearnerLevelReport = 0 then
	',case when COUNT(case when ((Activity_Type_Id = 2 AND dbo.IsGradingAllowedOnAssignmentActivity(Module_Activities_Mapping.Activity_Id) = 1) or Activity_Type_Id IN (3) or (Activity_Type_Id = 6 and Activity_Meta_Information like ''%thetrainingarcade.com%'')) then Module_Activities_Mapping.Activity_Id else null end)  < 2 then
		MAX(Result)
	else
		cast(COUNT(case when Result = ''Pass'' then 1 else null end) as varchar(5)) + '' Pass ,'' + cast(COUNT(case when Result = ''Pending Evaluation'' then 1 else null end) as varchar(20)) + '' Pending Evaluation and '' + cast(COUNT(case when Result = ''Fail'' then 1 else null end) as varchar(5)) + '' Fail''
	end'
	when @fetchAssesmentResult = 1 and @isLearnerLevelReport = 1 then
	', case when COUNT(case when Activity_Type_Id = 3 AND ISJSON(Activity_Meta_Information) = 1 AND CAST(JSON_VALUE(Activity_Meta_Information, ''$.canHideResults'') AS BIT) = 1 then Module_Activities_Mapping.Activity_Id else null end) > 0 then ''N/A'' 
			ELSE
			CASE 
				when 
				COUNT(case when ((Activity_Type_Id = 2 AND dbo.IsGradingAllowedOnAssignmentActivity(Module_Activities_Mapping.Activity_Id) = 1) or Activity_Type_Id IN (3) or (Activity_Type_Id = 6 and Activity_Meta_Information like ''%thetrainingarcade.com%'')) then Module_Activities_Mapping.Activity_Id else null end) < 2 then
				MAX(Result)
				else
				cast(COUNT(case when Result = ''Pass'' then 1 else null end) as varchar(5)) + '' Pass ,'' + cast(COUNT(case when Result = ''Pending Evaluation'' then 1 else null end) as varchar(20)) + '' Pending Evaluation and '' + cast(COUNT(case when Result = ''Fail'' then 1 else null end) as varchar(5)) + '' Fail''
			END
	    END'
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

IF (ISNULL(@ColumnEncrytpionEnabled,0) = 1)
BEGIN
	set @OrderByQuery = 'order by Users.Updated_On ' + ISNULL(@orderByType,'Asc') 
END
ELSE
BEGIN
	set @OrderByQuery = ' order by '+' '
       + IIF(@orderBy ='completedOn',' case when Completed_On is null then CASE  when (Is_Complete = 1 and Completion_Percentage > 0) then 1 when (Is_Complete = 0 and Completion_Percentage = 0) then 2 when(Is_Complete = 0 and Completion_Percentage > 0 and Completion_Percentage < 100) then 3 END else Completed_On end ',' [' + ISNULL(@orderBy,'User_Name') + '] ') + '
	'+ISNULL(@orderByType,'Asc') + IIF(@orderBy <> 'UserDisplayName', ',Display_Name ',' ')
END

EXEC(@Query + @iltDetailsQuery + @iltActivityDetailsQuery + @batchDetailsQuery + @moduleAudienceFilter + @OrderByQuery)

END

GO
---- End of Script 1


/****** Object:  View [dbo].[ActivityScores_View]    Script Date: 23/11/20 1:46:48 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO


CREATE OR ALTER  VIEW [dbo].[ActivityScores_View] AS

Select 
    Learner_Activity_Completion.Activity_Id as ActivityId,
    User_Id as UserId,
    ISNULL(Activity_Score,0) as UserScorePercentage,
    case 
		when Activity_Type_Id = 2 and ap.Participant_Status = 2 and ap.Participant_Metadata IS NOT NULL
		Then 'Pending Evaluation'
	    else 
			case 
				when Activity_Type_ID = 2 and asg.Grading_Settings <> '' and Cast(JSON_VALUE(ISNULL(asg.Grading_Settings,'{}'),'$.allowGrading') as BIT) = 0
					then null
				else 
					ISNULL(Activity_Result,'Fail') 
			end
	end as Result
from Learner_Activity_Completion
JOIN Activities on Learner_Activity_Completion.Activity_Id = Activities.Activity_ID
LEFT JOIN Assignment_Participants ap on ap.Assignment_Id = Learner_Activity_Completion.Activity_Id and Learner_Activity_Completion.User_Id = ap.Participant_User_Id
LEFT JOIN Assignments asg on asg.Assignment_Id = Learner_Activity_Completion.Activity_Id and Activity_Type_ID = 2
Where ((Activity_Type_ID IN (2,3)) 
OR (Activity_Type_Id=6 and Activity_Meta_Information like '%thetrainingarcade.com%' and Completion_Metadata != ''))

GO
---- End of Script 2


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
		DECLARE @mandatoryActivitiesCount INT  = (SELECT COUNT(DISTINCT groupId) FROM #mandatoryActivities);
		DECLARE @completedMandatoryActivitesCount INT = (SELECT COUNT(DISTINCT groupId) FROM #completedMandatoryActivites)


		-- Some mandatory activities are incomplete --
		IF EXISTS (Select activityId from #mandatoryActivities WHERE NOT EXISTS(Select 1 from #completedMandatoryActivites 
		WHERE #completedMandatoryActivites.groupId = #mandatoryActivities.groupID))
			BEGIN
				UPDATE Module_Audiences SET Completion_Percentage = CAST((CAST(@completedMandatoryActivitesCount  AS DECIMAL(18,2))
				/ @mandatoryActivitiesCount) * 100 AS decimal(18,2)),Updated_On = GETUTCDATE() WHERE Module_ID = @moduleId AND User_Id = @userId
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
						CAST((CAST(@completedMandatoryActivitesCount AS DECIMAL(18,2))
						/ @mandatoryActivitiesCount * 100) AS decimal(18,2)),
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
				ELSE
					BEGIN
						UPDATE Module_Audiences SET Completion_Percentage = 
						CAST((CAST(@completedMandatoryActivitesCount AS DECIMAL(18,2))
						/ @mandatoryActivitiesCount * 100) AS decimal(18,2)),Updated_On = GETUTCDATE()
						WHERE Module_ID = @moduleId AND User_Id = @userId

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
---- End of Script 3


SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

CREATE OR ALTER PROCEDURE [dbo].[RecomputeSelfPacedModuleProgressWithCompletion]
 @ModuleId INT,
 @UserId INT = NULL
AS  
BEGIN

	/**
	this procedure recomputes:
	- Learner_Module_Summary table - Completed_Activities count
	- Module_Audiences table - Percentage_Completion column using activity counts - completed / total
	- Module_Audiences table - Is_Complete column using mandatory activity counts - mandatory-completed / mandatory-total
	- Module_Audiences table - Cumulative_Time_Spent column using individual activity-level times spent
	- Module_Audiences table - Completed_on column using the info on recent activity completion date
	For all users in a module
	*/
	
  DECLARE @Module_Type INT;
  SELECT  @Module_Type = Module_Type FROM Modules WHERE Module_ID = @ModuleId;

  IF(@Module_Type = 4)
  BEGIN
		UPDATE Module_Audiences SET Last_Accessed_On = GETUTCDATE() 
		WHERE Module_ID = @ModuleId AND User_Id = @UserId;
		RETURN;
  END

  DECLARE @tblModuleActivityIds TABLE(Activity_Id INT, Is_Mandatory BIT,groupId varchar(100));
  INSERT INTO @tblModuleActivityIds
  SELECT      MAP.Activity_ID, ACT.Is_Mandatory,JSON_VALUE(Mapping_Meta_Data,'$.groupId') as groupId
  FROM        Module_Activities_Mapping MAP
  INNER JOIN  Activities ACT ON ACT.Activity_ID = MAP.Activity_ID
  WHERE       MAP.Module_ID = @ModuleId;

  DECLARE @TotalActivitiesCount INT 
  SET @TotalActivitiesCount = 0;
  SELECT @TotalActivitiesCount = COUNT(distinct groupId) FROM @tblModuleActivityIds

  DECLARE @MandatoryActivitiesCount INT;
  SELECT  @MandatoryActivitiesCount = COUNT(distinct groupId) FROM @tblModuleActivityIds WHERE Is_Mandatory = 1 


  IF(@TotalActivitiesCount > 0)
  BEGIN
	  
	-- Prepare this data set for user completion on activities in the module 
	-- for updating analytics tables
	DECLARE @UserActivitiesCompletionMetrics TABLE (
		User_ID INT,
		Accessed_Activities_Count INT,
		Accessed_Mandatory_Activities_Count INT,
		Activities_Total_Time_Spent_Mins INT,
		Recent_Activity_Completed_On DATETIME NULL,
		Completed_Activities_Count INT,
		Completed_Mandatory_Activities_Count INT,
		Started_On DATETIME,
		Last_Accessed_On DATETIME
	)
	INSERT INTO @UserActivitiesCompletionMetrics
	SELECT DISTINCT MA.User_ID,
		   ISNULL(ACT_ACCESS_DATA.Accessed_Activities_Count, 0),
		   ISNULL(ACT_ACCESS_MANDANT_DATA.Accessed_Mandatory_Activities_Count, 0),
		   ISNULL(ACT_ACCESS_DATA.Activities_Total_Time_Spent_Mins, 0),
		   ACT_COMP_MANDANT_DATA.Recent_Activity_Completed_On,
		   ISNULL(ACT_COMP_DATA.Completed_Activities_Count, 0),
		   ISNULL(ACT_COMP_MANDANT_DATA.Completed_Mandatory_Activities_Count, 0),
		   ACT_ACCESS_DATA.Started_On,
		   ACT_ACCESS_DATA.Last_Accessed_On
	FROM   Module_Audiences MA
	LEFT OUTER JOIN (
		  SELECT COMP.User_Id, 
					COUNT(DISTINCT IDS.groupId) AS Completed_Activities_Count
	 	  FROM Learner_Activity_Completion COMP
	 	  INNER JOIN @tblModuleActivityIds IDS ON IDS.Activity_Id = COMP.Activity_Id
	 	  WHERE COMP.Is_Complete = 1
		  AND         (@UserId IS NULL OR COMP.User_Id = @UserId)
	 	  GROUP BY COMP.User_Id
	) ACT_COMP_DATA ON MA.User_Id = ACT_COMP_DATA.User_id
	LEFT OUTER JOIN (
	 	  SELECT COMP.User_Id, 
		  		 MAX(COMP.Completed_On) AS Recent_Activity_Completed_On,
				 COUNT(Distinct IDS.groupId) AS Completed_Mandatory_Activities_Count				 	  
	 	  FROM Learner_Activity_Completion COMP
	 	  INNER JOIN @tblModuleActivityIds IDS ON IDS.Activity_Id = COMP.Activity_Id
	 	  WHERE COMP.Is_Complete = 1 AND IDS.Is_Mandatory = 1
		  AND (@UserId IS NULL OR COMP.User_Id = @UserId)
	 	  GROUP BY COMP.User_Id
	) ACT_COMP_MANDANT_DATA ON MA.User_Id = ACT_COMP_MANDANT_DATA.User_id
	LEFT OUTER JOIN (
	 	  SELECT ANALS.User_Id, 
				 COUNT(Distinct IDS.groupId) AS Accessed_Mandatory_Activities_Count				 	  
	 	  FROM Learner_Activity_Analytics ANALS
	 	  INNER JOIN @tblModuleActivityIds IDS ON IDS.Activity_Id = ANALS.Activity_Id
	 	  WHERE IDS.Is_Mandatory = 1
		  AND (@UserId IS NULL OR ANALS.User_Id = @UserId)
	 	  GROUP BY ANALS.User_Id
	) ACT_ACCESS_MANDANT_DATA ON MA.User_Id = ACT_ACCESS_MANDANT_DATA.User_id
	LEFT OUTER JOIN (
			SELECT 
				ANALS.User_Id,
				COUNT(DISTINCT IDS.groupId) AS Accessed_Activities_Count,
				CASE
					WHEN SUM(COALESCE(QP.Timespent/1000, ANALS.timeDiff)) / 60 = 0 THEN 1
					ELSE SUM(COALESCE(QP.Timespent/1000, ANALS.timeDiff)) / 60
				END AS Activities_Total_Time_Spent_Mins,
				MIN(ANALS.Started_On) AS Started_On,
				MAX(ANALS.Last_Accessed_On) AS Last_Accessed_On
			FROM @tblModuleActivityIds IDS  
			JOIN (
				SELECT 
					ANALS.User_Id,
					ANALS.Activity_Id,
					SUM(DATEDIFF(SECOND, Start_Time, End_Time)) AS timeDiff,
					MIN(Start_Time) as Started_On,
					MAX(Start_Time) as Last_Accessed_On
				FROM Learner_Activity_Analytics ANALS			
			WHERE (@UserId IS NULL OR ANALS.User_Id = @UserId)
				GROUP BY ANALS.User_Id, ANALS.Activity_Id
			) ANALS ON IDS.Activity_Id = ANALS.Activity_Id
			LEFT JOIN Quiz_Participants QP ON QP.Quiz_ID = ANALS.Activity_Id AND QP.Participant_User_Id = ANALS.User_Id
			GROUP BY ANALS.User_Id
	) ACT_ACCESS_DATA ON MA.User_Id = ACT_ACCESS_DATA.User_Id 
	WHERE  MA.Module_ID = @ModuleId
	AND    (@UserId IS NULL OR MA.User_Id = @UserId);

	-- Update all Learner_Module_Summary Records
	UPDATE Learner_Module_Summary
	SET    Learner_Module_Summary.Completed_Activities = ACT.Completed_Activities_Count,
           Updated_On = GETUTCDATE()
	FROM   Learner_Module_Summary
	INNER JOIN @UserActivitiesCompletionMetrics ACT ON ACT.User_ID = Learner_Module_Summary.User_Id
	WHERE Learner_Module_Summary.Module_Id = @ModuleId
	AND   (@UserId IS NULL OR Learner_Module_Summary.User_Id = @UserId);

	-- Update all MOdule_Audience Records
	-- Use @UserActivitiesCompletionMetrics to update Module_Audiences records
	UPDATE Module_Audiences
	SET Module_Audiences.Completion_Percentage = (
				CASE WHEN @MandatoryActivitiesCount <= ACT.Completed_Mandatory_Activities_Count
						THEN 100
					WHEN ACT.Completed_Mandatory_Activities_Count > 0 
						THEN 100 * (CAST (ACT.Completed_Mandatory_Activities_Count AS decimal(18,2)) / @MandatoryActivitiesCount)
					WHEN ACT.Accessed_Mandatory_Activities_Count > 0 
						THEN -- Each accessed activity gets 50% completion
							50 * (CAST (ACT.Accessed_Mandatory_Activities_Count AS decimal(18,2)) / @MandatoryActivitiesCount)
					ELSE 0
				END
	  	   ),
       	   Module_Audiences.Is_Complete = (
				CASE
					WHEN @MandatoryActivitiesCount > 0 THEN
						CASE 
							WHEN @MandatoryActivitiesCount <= ACT.Completed_Mandatory_Activities_Count THEN 1 ELSE 0
						END
					ELSE
						CASE 
							WHEN @TotalActivitiesCount <= ACT.Completed_Activities_Count THEN 1 ELSE 0
						END
				END
	  	   ),
		   Module_Audiences.Cumulative_Time_Spent = ACT.Activities_Total_Time_Spent_Mins,
		   Module_Audiences.Started_On = ACT.Started_On,
		   Module_Audiences.Last_Accessed_On =  ACT.Last_Accessed_On,
		   Module_Audiences.Completed_On = 
		   (
				CASE
					WHEN @MandatoryActivitiesCount > 0 THEN
						CASE 
							WHEN @MandatoryActivitiesCount <= ACT.Completed_Mandatory_Activities_Count THEN ACT.Recent_Activity_Completed_On ELSE NULL
						END
					ELSE
						CASE 
							WHEN @TotalActivitiesCount <= ACT.Completed_Activities_Count THEN ACT.Recent_Activity_Completed_On ELSE NULL
						END
				END
	  	   ),
		  Module_Audiences.Audience_Metadata = (  
		  		CASE 
					WHEN (@MandatoryActivitiesCount > 0 AND @MandatoryActivitiesCount <= ACT.Completed_Mandatory_Activities_Count) 
							OR @TotalActivitiesCount <= ACT.Completed_Activities_Count
					THEN 
						CASE 
							WHEN Audience_Metadata IS NOT NULL AND CAST(JSON_VALUE(Audience_metadata, '$.isTrainerCompletion') AS BIT) = 1
								THEN Audience_Metadata
							ELSE 
								JSON_MODIFY(ISNULL(Audience_Metadata,'{}'), '$.isTrainerCompletion', CAST(0 AS BIT)) 
						END
					ELSE 
						CASE 
							WHEN (@MandatoryActivitiesCount > ACT.Completed_Mandatory_Activities_Count 
									OR @TotalActivitiesCount > ACT.Completed_Activities_Count) 
								THEN 
									JSON_MODIFY(ISNULL(Audience_Metadata,'{}'), '$.isTrainerCompletion', CAST(0 AS BIT)) 
							ELSE
								Audience_Metadata
						END
				END
		  ),
		  Module_Audiences.Average_Score = tbl.Score,
		  Module_Audiences.Pass_Percentage = tbl.PassPercentage,
	  	  Updated_On = GETUTCDATE()
	FROM   Module_Audiences
	INNER JOIN @UserActivitiesCompletionMetrics ACT ON ACT.User_ID = Module_Audiences.User_Id
	LEFT JOIN 
	        (
		        SELECT
		        @ModuleId as moduleId,
		        lac.User_Id as userId,
		        AVG(Activity_Score) as Score,
		        CASE WHEN COUNT(Activity_Result) > 0 
			        THEN CAST(COUNT(case when Activity_Result = 'Pass' then 1 else null end) / CAST(COUNT(Activity_Result) as decimal(18,2)) * 100 as INT)
			        ELSE 0
		        END as PassPercentage 
		        FROM Learner_Activity_Completion lac
		        JOIN Module_Activities_Mapping mam on lac.Activity_Id = mam.Activity_ID
		        WHERE mam.Module_ID = @ModuleId
		        GROUP BY lac.User_Id,mam.Module_ID
	        ) as tbl on tbl.moduleId = Module_Audiences.Module_ID AND Module_Audiences.User_Id = tbl.userId
	WHERE  Module_Audiences.Module_Id = @ModuleId
	AND    (@UserId IS NULL OR Module_Audiences.User_Id = @UserId);

  END

  ELSE
  BEGIN

	-- Update all MOdule_Audience Records
	UPDATE Module_Audiences
	SET    Completion_Percentage = 0,
		   Is_Complete = 0,
		   Started_On = null,
		   Last_Accessed_On = null,
		   Completed_On = NULL,
		   Cumulative_Time_Spent = 0,
		   Updated_On = GETUTCDATE(),
		   Audience_Metadata = JSON_MODIFY(ISNULL(Audience_Metadata,'{}'), '$.isTrainerCompletion', CAST(0 AS BIT)),
		   Average_Score = NULL,
		   Pass_Percentage = NULL
	WHERE  Module_Id = @ModuleId
	AND    (@UserId IS NULL OR User_Id = @UserId);

	-- Update all Learner_Module_Summary Records
	UPDATE Learner_Module_Summary 
	SET    Completed_Activities = 0
	WHERE  Module_Id = @ModuleId
	AND    (@UserId IS NULL OR User_Id = @UserId);

  END  

END  

GO
---- End of Script 4


/****** Object:  UserDefinedFunction [dbo].[SkillScoring_Get360AssessmentsScoreForUserSkill]    Script Date: 23/10/20 5:49:03 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE OR ALTER   FUNCTION [dbo].[SkillScoring_Get360AssessmentsScoreForUserSkill]    
	( @UserId INT, @SkillId INT, @EvaluationId INT = 0, @EvaluationRunId INT = 0 )    
RETURNS DECIMAL(18,2)    
AS    
BEGIN    
	DECLARE @Normalized_360DegreeFeedback_Score DECIMAL(18,2) = 0;
    DECLARE @json NVARCHAR(4000) =         
		(SELECT TOP 1 Setting_Value FROM Application_Settings WHERE Setting_Id = 47);      
      
	-- Gets the appraisal weightages based of Leadership Role
	DECLARE @leadershipRoleUDFId INT= CAST (JSON_VALUE(@json, '$.leadershipRoleUDFId') AS INT)      
	DECLARE @leadershipRoleListItemId INT = 
		(SELECT CAST (Field_Value AS INT) FROM User_Meta_Data WHERE Field_Id = @leadershipRoleUDFId AND User_Id = @userId);    
	DECLARE @selfAppraisalWeight DECIMAL(18,2) =0      
	DECLARE @peerAppraisalWeight DECIMAL(18,2) =0      
	DECLARE @reporteeAppraisalWeight DECIMAL(18,2) =0      
	DECLARE @managerAppraisalWeight DECIMAL(18,2) =0            
	SELECT @selfAppraisalWeight=Feedback_Self_weightage, 
	       @peerAppraisalWeight=Feedback_Peer_weightage, 
		   @managerAppraisalWeight=Feedback_Manager_weightage,      
	       @reporteeAppraisalWeight=Feedback_Reportee_weightage 
    FROM   Leadership_Role_Weightages WHERE List_Item_Id = @leadershipRoleListItemId;      
    
	--self    
	DECLARE @selfAppraisalScore DECIMAL(18,2) = 
		dbo.SkillScoring_GetAppraisalScoreForEvaluationCategoryAndUserSkill(@userId,@skillId,1, @EvaluationId, @EvaluationRunId);
	--peer    
	DECLARE @peerAppraisalScore DECIMAL(18,2) = 
		dbo.SkillScoring_GetAppraisalScoreForEvaluationCategoryAndUserSkill(@userId,@skillId,2, @EvaluationId, @EvaluationRunId);
	--reportee, Using 4 as we need this data from Evaluatee perspective
	DECLARE @reporteeAppraisalScore DECIMAL(18,2) = 
		dbo.SkillScoring_GetAppraisalScoreForEvaluationCategoryAndUserSkill(@userId,@skillId,4, @EvaluationId, @EvaluationRunId);
	--manager, Using 3 as we need this data from Evaluatee perspective
	DECLARE @managerAppraisalScore DECIMAL(18,2) = 
		dbo.SkillScoring_GetAppraisalScoreForEvaluationCategoryAndUserSkill(@userId,@skillId,3, @EvaluationId, @EvaluationRunId);    
    
	DECLARE @Nr DECIMAL(18,2) = 0;
	DECLARE @Dr DECIMAL(18,2) = 0;
	IF @selfAppraisalScore IS NOT NULL    
	BEGIN    
		SET @Nr = @Nr + (@selfAppraisalWeight * @selfAppraisalScore);    
		SET @Dr = @Dr + @selfAppraisalWeight;  
		--PRINT CONCAT('@selfAppraisalWeight * @selfAppraisalScore = ', @selfAppraisalWeight, ' * ', @selfAppraisalScore);
	END    
	IF @peerAppraisalScore IS NOT NULL    
	BEGIN    
		SET @Nr = @Nr + (@peerAppraisalWeight * @peerAppraisalScore);    
		SET @Dr = @Dr + @peerAppraisalWeight;    
		--PRINT CONCAT('@peerAppraisalWeight * @peerAppraisalScore = ', @peerAppraisalWeight, ' * ', @peerAppraisalScore);
	END    
	IF @reporteeAppraisalScore IS NOT NULL    
	BEGIN    
		SET @Nr = @Nr + (@reporteeAppraisalWeight * @reporteeAppraisalScore);    
		SET @Dr = @Dr + @reporteeAppraisalWeight;    
		--PRINT CONCAT('@reporteeAppraisalWeight * @reporteeAppraisalScore = ', @reporteeAppraisalWeight, ' * ', @reporteeAppraisalScore);
	END    
	IF @managerAppraisalScore IS NOT NULL    
	BEGIN    
		SET @Nr = @Nr + (@managerAppraisalWeight * @managerAppraisalScore);    
		SET @Dr = @Dr + @managerAppraisalWeight;    
		--PRINT CONCAT('@managerAppraisalWeight * @managerAppraisalScore = ', @managerAppraisalWeight, ' * ', @managerAppraisalScore);
	END    

	IF @Dr > 0
	BEGIN
		DECLARE @360DegreeFeedbackScore DECIMAL(18,2) = 0;
		DECLARE @MAX_360FEEDBACK_SCORE DECIMAL(18,2) = 125;
		SET @360DegreeFeedbackScore = @Nr / @Dr;
		SET @Normalized_360DegreeFeedback_Score = (@360DegreeFeedbackScore / @MAX_360FEEDBACK_SCORE) * 100;
		-- Normalize 360 degree score to 100 out of 125
	END

	RETURN @Normalized_360DegreeFeedback_Score;    
    
END;
GO
---- End of Script 5


CREATE OR ALTER PROCEDURE [dbo].[GetAccessiblePendingModuleIds]  
@userId INT,  
@sortColumn INT = 0,  
@sortType BIT = 0,  
@rowCount INT,  
@offSet INT,  
@totalModuleCount INT OUTPUT,  
@selfPacedModuleCount INT OUTPUT,
@liveModuleCount INT OUTPUT,
@iltModuleCount INT OUTPUT,
@moocModuleCount INT OUTPUT,
@moduleTypes NVARCHAR(MAX),
@moduleProviders NVARCHAR(MAX),
@skills NVARCHAR(MAX),
@programs NVARCHAR(MAX) = null,
@status NVARCHAR(100),
@enrolledPeriods NVARCHAR(MAX),
@duePeriods NVARCHAR(MAX),
@filteredModulesCount INT OUTPUT, 
@timeZoneOffset INT =0,
@forSkills NVARCHAR(MAX) = null,
@excludeSkills NVARCHAR(MAX) = null,
@excludePastDueModules BIT = 0,
@searchText NVARCHAR(MAX) = null
AS  
  
BEGIN  
  
--DROP TABLE IF EXISTS #tblSPModules
--DROP TABLE IF EXISTS #tblLiveModules
--DROP TABLE IF EXISTS #tblILTModules
--DROP TABLE IF EXISTS #tblMoocModules
--DROP TABLE IF EXISTS #tblAccessibleModules
--DROP TABLE IF EXISTS #tblDefaultSorted
--DROP TABLE IF EXISTS #tblFinalResult
--DROP TABLE IF EXISTS #allModulesToFilter
--DROP TABLE IF EXISTS #applicableFilters
--DROP TABLE IF EXISTS #FilteredSkillIds
--DROP TABLE IF EXISTS #tblIncompleteModuleIds
--DROP TABLE IF EXISTS #tblIncompleteSPModuleDetails
--DROP TABLE IF EXISTS #tblIncompleteLiveModuleDetails
--DROP TABLE IF EXISTS #tblIncompleteMoocModuleDetails
--DROP TABLE IF EXISTS #tblIncompleteILTModuleDetails

create table #tblIncompleteModuleIds
(
	Module_Id int
)

create table #tblIncompleteSPModuleDetails
(
	Module_Id int,
	Module_Type int,
	Module_Metadata nvarchar(max),
	Module_Due_Date datetime
)

create table #tblIncompleteLiveModuleDetails
(
	Module_Id int,
	Module_Type int,
	Module_State int,
	Module_Metadata nvarchar(max)
)

create table #tblIncompleteMoocModuleDetails
(
	Module_Id int,
	Module_Type int
)

create table #tblIncompleteILTModuleDetails
(
	Module_Id int,
	Module_Type int
)

CREATE TABLE #tblAccessibleModules  
(  
 moduleId INT,
 moduleType INT,
 modulePriority INT, -- 1 - ILT, 2 - Live, 3 - SP, 4 - MOOC  
 dueDate DATETIME,
 lastAccessedOn DATETIME, 
 enrolledOn DATETIME  
);  

CREATE TABLE #tblSPModules 
(  
 moduleId INT,
 moduleType INT, 
 modulePriority INT,
 dueDate DATETIME,  
 lastAccessedOn DATETIME,
 enrolledOn DATETIME  
); 

CREATE TABLE #tblLiveModules  
(  
 moduleId INT,  
 moduleType INT,
 modulePriority INT,
 dueDate DATETIME, 
 lastAccessedOn DATETIME,
 enrolledOn DATETIME  
);  

CREATE TABLE #tblILTModules  
( 
 moduleId INT,  
 moduleType INT, 
 modulePriority INT,
 dueDate DATETIME,  
 lastAccessedOn DATETIME,
 enrolledOn DATETIME  
);

CREATE TABLE #tblMoocModules  
(  
 moduleId INT,  
 moduleType INT, 
 modulePriority INT,
 dueDate DATETIME,  
 lastAccessedOn DATETIME,
 enrolledOn DATETIME  
); 

CREATE TABLE #FilteredSkillIds  
(  
	Skill_Id INT 
)

insert into #tblIncompleteModuleIds
select Module_Id from Module_Audiences where User_Id = @userId and Is_Complete = 0

-- All SkillIds or if @forSkills is provided only @forSkills or if @excludeSkills is provided SkillIds excluding @excludeSkills from either all skills or @forSkills will be inserted below.

insert into #FilteredSkillIds
select Skill_Id from Skills
LEFT JOIN
(
	select value as forSkillId from STRING_SPLIT(@forSkills,',')
)forSkills ON Skills.Skill_Id = forSkills.forSkillId
LEFT JOIN
(
	select value as excludeSkillId  from STRING_SPLIT(@excludeSkills,',')
)excludeSkills on Skills.Skill_Id = excludeSkills.excludeSkillId
where (@forSkills is null or forSkillId is not null) and (@excludeSkills is null or excludeSkillId is null)

insert into #tblIncompleteSPModuleDetails
select #tblIncompleteModuleIds.Module_Id,Module_Type,Module_Metadata,Module_Due_Date from #tblIncompleteModuleIds
inner join Modules on #tblIncompleteModuleIds.Module_Id = Modules.Module_Id
join #FilteredSkillIds on Modules.Skill_Id = #FilteredSkillIds.Skill_Id
where Module_Type = 1 and Module_State IN (2,4)

insert into #tblIncompleteLiveModuleDetails
select #tblIncompleteModuleIds.Module_Id,Module_Type,Module_State,Module_Metadata from #tblIncompleteModuleIds
inner join Modules on #tblIncompleteModuleIds.Module_Id = Modules.Module_Id
inner join #FilteredSkillIds on Modules.Skill_Id = #FilteredSkillIds.Skill_Id
where Module_Type = 2

insert into #tblIncompleteMoocModuleDetails
select #tblIncompleteModuleIds.Module_Id,Module_Type from #tblIncompleteModuleIds
inner join Modules on #tblIncompleteModuleIds.Module_Id = Modules.Module_Id
inner join #FilteredSkillIds on Modules.Skill_Id = #FilteredSkillIds.Skill_Id
where Module_Type = 3

insert into #tblIncompleteILTModuleDetails
select #tblIncompleteModuleIds.Module_Id,Module_Type from #tblIncompleteModuleIds
inner join Modules on #tblIncompleteModuleIds.Module_Id = Modules.Module_Id
inner join #FilteredSkillIds on Modules.Skill_Id = #FilteredSkillIds.Skill_Id
where Module_Type = 4 and Module_State IN (2,4,3)

Insert Into #tblSPModules
 Select ma.Module_Id, 
    Incomp.Module_Type as moduleType,
 3 as modulePriority,
 ma.Completion_Due_Date AS dueDate,
 last_accessed_on
 AS lastAccessedOn,
 ma.Published_On as enrolledOn
 from #tblIncompleteSPModuleDetails as Incomp
 join Module_Audiences AS ma  on Incomp.Module_Id = ma.Module_Id
 join Modules m on m.Module_ID = ma.Module_ID
 where 
 ma.User_Id = @userId AND
 (
	 (
		 (
			 @excludePastDueModules = 0
			 OR
			 @excludePastDueModules = 1 AND ma.Completion_Due_Date > GETUTCDATE()
		 )
		 AND
		 (
		 Incomp.Module_Metadata IS NULL OR Incomp.Module_Metadata = '' OR 
		 ISJSON(Incomp.Module_Metadata) = 0   
		 OR 
			(
			(Incomp.Module_Metadata IS NOT NULL AND Incomp.Module_Metadata <> '' AND LEN(Incomp.Module_Metadata) > 0)
			AND
			(
			(
			CAST(JSON_VALUE(ISNULL(NULLIF(Incomp.Module_Metadata,''),'{}'),'$.isDueLockNeeded') AS BIT) = 1 AND 
			(
			 (CAST(JSON_VALUE(ISNULL(NULLIF(Incomp.Module_Metadata,''),'{}'),'$.isFixedDueDate') AS BIT) = 1 AND ma.Completion_Due_Date >= GETUTCDATE()) 
			  OR   
			  Incomp.Module_Due_Date >= GETUTCDATE()  
			)  
		  )  
		  OR 
			(
				JSON_VALUE(ISNULL(NULLIF(Incomp.Module_Metadata,''),'{}'),'$.isDueLockNeeded') IS NULL 
				OR
				CAST(JSON_VALUE(ISNULL(NULLIF(Incomp.Module_Metadata,''),'{}'),'$.isDueLockNeeded') AS BIT) = 0
			)  
		  )  
		  )  
		 ) 
	)
)
AND m.Module_Name LIKE CASE WHEN @searchText IS NOT NULL THEN '%' + @searchText + '%' ELSE '%' END

Insert Into #tblLiveModules  
Select ma.Module_Id,  
 Incomp.Module_Type as moduleType,  
 2 as modulePriority,  
    CASE WHEN  
 (  
  (Incomp.Module_Metadata IS NOT NULL AND LEN(Incomp.Module_Metadata) > 0) AND  
  ISJSON(Incomp.Module_Metadata) > 0 AND   
  (JSON_VALUE(Incomp.Module_Metadata,'$.scheduledDate') != '' AND  
  JSON_VALUE(Incomp.Module_Metadata,'$.scheduledDate') IS NOT NULL)
 )  
 THEN
 TRY_PARSE(JSON_VALUE(Incomp.Module_Metadata,'$.scheduledDate') AS DATETIME)  
 else ma.Completion_Due_Date END as dueDate,  
 ma.Updated_On as lastAccessedOn,  
 ma.Published_On as enrolledOn  
 from #tblIncompleteLiveModuleDetails as Incomp
 join Module_Audiences AS ma  on Incomp.Module_Id = ma.Module_Id 
 join Modules m on m.Module_ID = ma.Module_ID
 where 
 ma.User_Id = @userId AND   
 ma.Is_Complete = 0 AND  
 (  
 Incomp.Module_Metadata IS NULL OR Incomp.Module_Metadata = '' OR 
 ISJSON(Incomp.Module_Metadata) = 0 OR    
    ((CAST(JSON_VALUE(Incomp.Module_Metadata,'$.recordSession') AS BIT) = 1 AND   
    CAST(JSON_VALUE(Incomp.Module_Metadata,'$.isRecordingAvailable') AS BIT) = 1) 
  OR  
    ( 
    ((Incomp.Module_Metadata IS NOT NULL AND Incomp.Module_Metadata <> '' 
    AND LEN(Incomp.Module_Metadata) > 0)   
    AND ISJSON(Incomp.Module_Metadata) > 0)
    AND TRY_PARSE(JSON_VALUE(Incomp.Module_Metadata,'$.scheduledDate') AS DATETIME) >= GETUTCDATE() AND Incomp.Module_State = 1 
    )  
   ))
   AND m.Module_Name LIKE CASE WHEN @searchText IS NOT NULL THEN '%' + @searchText + '%' ELSE '%' END
   
Insert Into #tblMoocModules  
Select ma.Module_Id,  
    Incomp.Module_Type as moduleType,  
    4 as modulePriority,  
    dateadd(yy,2,ma.Completion_Due_Date) AS dueDate, 
    ma.Updated_On as lastAccessedOn,  
    ma.Published_On as enrolledOn  
 from #tblIncompleteMoocModuleDetails as Incomp
 join Module_Audiences AS ma  on Incomp.Module_Id = ma.Module_Id
 join Modules m on m.Module_ID = ma.Module_ID
 where  ma.User_Id = @userId
 and m.Module_Name like case when @searchText is not null then '%' + @searchText + '%' else '%' end
  
Insert Into #tblILTModules 
select Module_Id,moduleType,modulePriority,dueDate,lastAccessedOn,enrolledOn from
(
Select cmu.Module_Id,  
     Incomp.Module_Type as moduleType, 
     1 as modulePriority,  
     CASE WHEN @excludePastDueModules = 0
	 THEN mb.Batch_Start_Date
	 ELSE mb.Batch_End_Date END as dueDate,  
     CASE 
		WHEN(ma.Last_Accessed_On IS NOT NULL AND ma.Last_Accessed_On > ma.Updated_On) 
			THEN ma.Last_Accessed_On
		ELSE 
			ma.Updated_On
	 END as lastAccessedOn,
     ma.Published_On as enrolledOn,
	  ROW_NUMBER() OVER (Partition by Incomp.Module_Id order by Incomp.Module_Id)rn
 from #tblIncompleteILTModuleDetails as Incomp
 join Classroom_Module_Users AS cmu  on Incomp.Module_Id = cmu.Module_id
     join Module_Audiences ma on cmu.Module_Id = ma.Module_ID AND cmu.User_Id = ma.User_Id   
  join Module_Batches mb on cmu.batch_id = mb.Batch_Id AND cmu.Module_Id = mb.Module_Id 
  join Modules m on m.Module_ID = Incomp.Module_ID
  where 
	 (
		 (@excludePastDueModules = 0 
		 OR (@excludePastDueModules = 1 AND mb.Batch_End_Date > GETUTCDATE())
		 )
		 AND
		 (ma.User_Id = @userId AND  
		 (  
		  --Draft and Completed
		(cmu.batchStatus != 3 AND cmu.batchStatus != 1) OR
		  (  
		   cmu.isSurveyAvailable = 1 AND 
		   cmu.isSurveyAttended = 0 AND  
		   cmu.Attendance_status = 'present'
		  ) 
		 ))
	 )
	 and m.Module_Name like case when @searchText is not null then '%' + @searchText + '%' else '%' end
	)a where rn = 1

 --Default Sort Selfpaced,Live and ILT modules sorted by due date then mooc module sort by Last accessed on
 CREATE TABLE #tblFinalResult  
(  
 Id INT IDENTITY(1,1),
 moduleId INT,  
 moduleType INT,
 modulePriority INT,
 dueDate DATETIME,  
 lastAccessedOn DATETIME,
 enrolledOn DATETIME 
);  

 CREATE TABLE #allModulesToFilter
(  
 moduleId INT,  
 moduleType INT,
 modulePriority INT,
 dueDate DATETIME,  
 lastAccessedOn DATETIME,
 enrolledOn DATETIME  
);  

INSERT INTO #allModulesToFilter
select * from #tblSPModules
union
select * from #tblLiveModules
union
select * from #tblILTModules
union
select * from #tblMoocModules

SET @totalModuleCount = (Select Count(moduleId) from #allModulesToFilter);

DECLARE @currentDateTime DATETIME;
SELECT @currentDateTime=DATEADD(MINUTE,@timeZoneOffset,GETUTCDATE());
PRINT @currentDateTime	

--Applicable Filters
CREATE TABLE #applicableFilters
(
FilterSection varchar(1000),
FilterName varchar(1000),
FilterValueId int,
FilterCount int
);

--Getting applicable filters
--IF(@offSet=0 AND @rowCount>1)
--BEGIN
--Module Type FilterSection
DECLARE @countoffilter int =0;
DECLARE @tmpCount int=0;

INSERT INTO #applicableFilters(FilterSection,FilterName,FilterValueId,FilterCount)
SELECT 'moduleType',moduleType,moduleType,Count(moduleId)
FROM #allModulesToFilter GROUP BY moduleType;

--ModuleProvider FilterSection
--Module Providers for mooc modules
SET @tmpCount=(Select count(*) from #applicableFilters where FilterSection='moduleType' and FilterValueId=3);--to check whether mooc filter is applicable

IF(@tmpCount>0)
	INSERT INTO #applicableFilters(FilterName,FilterValueId,FilterSection,FilterCount)
	Select DISTINCT mp.Partner_Name,mp.Partner_Id,'moduleProvider',COUNT(mcc.MOOC_Course_ID) from MOOC_Partners as mp
	inner join MOOC_Course_Catalog as mcc on mp.Partner_Id=mcc.Partner_ID
	AND mcc.MOOC_Course_ID IN (select Module_LessonId FROM Modules where Module_Id IN  (Select moduleId from #allModulesToFilter))
	GROUP BY mp.Partner_Id,mp.Partner_Name;
	SET @tmpCount=0;
	
--Module Providers for selfpaced modules
SET @tmpCount=(Select count(*) from #applicableFilters where FilterSection='moduleType' and FilterValueId=1);
DECLARE @tblSPModulePartners table (Module_ID INT, ModuleCourseType INT);
IF(@tmpCount>0)
BEGIN
	SET @tmpCount=0;
	INSERT INTO @tblSPModulePartners
	select Module_ID,
			ModuleCourseType
			from Modules
			CROSS APPLY OPENJSON(Module_Metadata) WITH(moduleCourseType INT '$.moduleCourseType')
			WHERE Module_ID IN (SELECT moduleId from #allModulesToFilter WHERE moduleType=1)  AND moduleCourseType>100 AND Module_Metadata!='' AND LEN(Module_MetaData)>0;

	Select @tmpCount=count(*) from @tblSPModulePartners;
	IF(@tmpCount>0)
	BEGIN
	INSERT INTO #applicableFilters(FilterName,FilterValueId,FilterSection,FilterCount)
	SELECT DISTINCT mp.Partner_Name,mp.Partner_Id,'moduleProvider',Count(Module_ID)
	FROM MOOC_Partners as mp
	inner join @tblSPModulePartners as spm on mp.Partner_Id=spm.ModuleCourseType
	GROUP BY mp.Partner_Id,mp.Partner_Name;
	SET @tmpCount=0;
	END
END

--Skills FilterSection
INSERT INTO #applicableFilters(FilterName,FilterValueId,FilterSection,FilterCount)
SELECT DISTINCT s.Skill_Name,s.Skill_Id,'skills',Count(Module_ID) FROM Skills as s
INNER JOIN Modules as m on s.Skill_ID=m.Skill_ID
WHERE m.Module_ID IN (Select moduleId from #allModulesToFilter)
GROUP BY s.Skill_Name,s.Skill_ID;


--Programs FilterSection
INSERT INTO #applicableFilters(FilterName,FilterValueId,FilterSection,FilterCount)
SELECT DISTINCT p.Program_Name,p.Program_Id,'programs',Count(Module_ID) 
FROM Skills as s
JOIN Programs p on s.Program_Id = p.Program_Id
INNER JOIN Modules as m on s.Skill_ID=m.Skill_ID
WHERE m.Module_ID IN (Select moduleId from #allModulesToFilter)
GROUP BY p.Program_Name,p.Program_Id;

--Due Date Section
SELECT @tmpCount=Count(*) from #allModulesToFilter WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))<0;
IF(@excludePastDueModules = 0 AND @tmpCount>0)
	BEGIN
	INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
	VALUES('Past Due Date','dueDate',-1,@tmpCount);
	SET @tmpCount=0;
	END

SELECT @tmpCount=Count(*) from #allModulesToFilter WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))=0;
IF(@tmpCount>0)
	BEGIN
	INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
	VALUES('Today','dueDate',2,@tmpCount);
	SET @tmpCount=0;
	END

SELECT @tmpCount=Count(*) from #allModulesToFilter WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))=1;
IF(@tmpCount>0)
	BEGIN
	INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
	VALUES('Tomorrow','dueDate',3,@tmpCount);
	SET @tmpCount=0;
	END

SELECT @tmpCount=Count(*) from #allModulesToFilter WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))>=0 AND DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))<=7;
IF(@tmpCount>0)
	BEGIN
	INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
	VALUES('Next 7 days','dueDate',10,@tmpCount);
	SET @tmpCount=0;
	END

SELECT @tmpCount=Count(*) from #allModulesToFilter WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))>=0 AND DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))<=30;
IF(@tmpCount>0)
	BEGIN
	INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
	VALUES('Next 30 days','dueDate',11,@tmpCount);
	SET @tmpCount=0;
	END
	
SELECT @tmpCount=Count(*) from #allModulesToFilter WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))>=0 AND DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))<=90;
IF(@tmpCount>0)
	BEGIN
	INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
	VALUES('Next 90 days','dueDate',12,@tmpCount);
	SET @tmpCount=0;
	END

SELECT @tmpCount=Count(*) from #allModulesToFilter WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))>=0 AND DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))<=180;
IF(@tmpCount>0)
	BEGIN
	INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
	VALUES('Next 180 days','dueDate',13,@tmpCount);
	SET @tmpCount=0;
	END
	
SELECT @tmpCount=Count(*) from #allModulesToFilter WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))>=0 AND DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))<=365;
IF(@tmpCount>0)
	BEGIN
	INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
	VALUES('Next 365 days','dueDate',14,@tmpCount);
	SET @tmpCount=0;
	END
	
SELECT @tmpCount=Count(*) from #allModulesToFilter WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))>365;
IF(@tmpCount>0)
	BEGIN
	INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
	VALUES('> 365 days','dueDate',15,@tmpCount);
	SET @tmpCount=0;
	END
	
--Enrolled Section
SELECT @tmpCount=Count(*) from #allModulesToFilter WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,enrolledOn),@currentDateTime)=1;
IF(@excludePastDueModules = 0 AND @tmpCount>0)
	BEGIN
	INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
	VALUES('Yesterday','enrolledDate',1,@tmpCount);
	SET @tmpCount=0;
	END
	
SELECT @tmpCount=Count(*) from #allModulesToFilter WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,enrolledOn),@currentDateTime)=0;
IF(@tmpCount>0)
	BEGIN
	INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
	VALUES('Today','enrolledDate',2,@tmpCount);
	SET @tmpCount=0;
	END
	
SELECT @tmpCount=Count(*) from #allModulesToFilter WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,enrolledOn),@currentDateTime)<=7;
IF(@tmpCount>0)
	BEGIN
	INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
	VALUES('Last 7 days','enrolledDate',4,@tmpCount);
	SET @tmpCount=0;
	END

SELECT @tmpCount=Count(*) from #allModulesToFilter WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,enrolledOn),@currentDateTime)<=30;
IF(@tmpCount>0)
	BEGIN
	INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
	VALUES('Last 30 days','enrolledDate',5,@tmpCount);
	SET @tmpCount=0;
	END

SELECT @tmpCount=Count(*) from #allModulesToFilter WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,enrolledOn),@currentDateTime)<=90;
IF(@tmpCount>0)
	BEGIN
	INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
	VALUES('Last 90 days','enrolledDate',6,@tmpCount);
	SET @tmpCount=0;
	END

SELECT @tmpCount=Count(*) from #allModulesToFilter WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,enrolledOn),@currentDateTime)<=180;
IF(@tmpCount>0)
	BEGIN
	INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
	VALUES('Last 180 days','enrolledDate',7,@tmpCount)
	SET @tmpCount=0;
	END

SELECT @tmpCount=Count(*) from #allModulesToFilter WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,enrolledOn),@currentDateTime)<=365;
IF(@tmpCount>0)
	BEGIN
	INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
	VALUES('Last 365 days','enrolledDate',8,@tmpCount);
	SET @tmpCount=0;
	END

SELECT @tmpCount=Count(*) from #allModulesToFilter WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,enrolledOn),@currentDateTime)>365;
IF(@tmpCount>0)
	BEGIN
	INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
	VALUES('> 365 days ago','enrolledDate',9,@tmpCount);
	SET @tmpCount=0;
	END
SET @tmpCount=0;

--Check for in progress, not started and insert
	SELECT @tmpCount=Count(Module_ID) FROM #allModulesToFilter as m INNER JOIN Module_Audiences as ma on m.moduleId=ma.Module_ID
	AND ma.User_Id=@userId AND (ma.Is_Complete=0 AND ma.Completion_Percentage>0);
	
	IF(@tmpCount>0)
	BEGIN
		INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
		VALUES('','status',1,@tmpCount);
		SET @tmpCount=0;
	END
	
	SELECT @tmpCount=Count(Module_ID) FROM #allModulesToFilter as m INNER JOIN Module_Audiences as ma on m.moduleId=ma.Module_ID
	AND ma.User_Id=@userId AND (ma.Is_Complete=0 AND ma.Completion_Percentage=0);
	IF(@tmpCount>0)
	BEGIN
		INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
		VALUES('','status',0,@tmpCount);
		SET @tmpCount=0;
	END	
--END

--Filter initializations to filter out modules

--Module providers
DECLARE @tblFilterModuleProviders table(Module_Provider int);
IF (@moduleProviders IS NOT NULL and LEN(@moduleProviders) > 0)
BEGIN
	insert into @tblFilterModuleProviders SELECT Item FROM UTIL_SplitString(@moduleProviders,',');
END

--Skill Ids
DECLARE @tblFilterSkillIds table(Skill_ID int);
IF (@skills IS NOT NULL and LEN(@skills) > 0)
BEGIN
	insert into @tblFilterSkillIds SELECT Item FROM UTIL_SplitString(@skills,',');
END

--Program Ids
DECLARE @tblFilterProgramIds table(Program_Id int);
IF (@programs IS NOT NULL and LEN(@programs) > 0)
BEGIN
	insert into @tblFilterProgramIds SELECT Item FROM UTIL_SplitString(@programs,',');
END

--Status
DECLARE @tblFilterStatus table(Status int);
IF (@status IS NOT NULL and LEN(@status) > 0)
BEGIN
	insert into @tblFilterStatus SELECT Item FROM UTIL_SplitString(@status,',');
END

--Enrolled Periods
DECLARE @tblFilterEnrollPeriods table(EnrollPeriods int);
IF (@enrolledPeriods IS NOT NULL and LEN(@enrolledPeriods) > 0)
BEGIN
	insert into @tblFilterEnrollPeriods SELECT Item FROM UTIL_SplitString(@enrolledPeriods,',');
END

--Due Periods
DECLARE @tblFilterDuePeriods table(DuePeriods int);
IF (@duePeriods IS NOT NULL and LEN(@duePeriods) > 0)
BEGIN
	insert into @tblFilterDuePeriods SELECT Item FROM UTIL_SplitString(@duePeriods,',');
END

DECLARE @tblEnrolledModuleIds table(moduleId int);
DECLARE @tblDueModuleIds table(moduleId int);
DECLARE @tblModuleProviderFilterIds table(moduleId int);

--Deleting Filtered values from #allModulesToFilter
IF(@moduleProviders IS NOT NULL and LEN(@moduleProviders) > 0)
	BEGIN
		INSERT INTO @tblModuleProviderFilterIds Select moduleId from #allModulesToFilter AS am inner join Modules as m on am.moduleId=m.Module_ID
														inner join MOOC_Course_Catalog AS mcc on mcc.MOOC_Course_ID=m.Module_LessonId
														inner join MOOC_Partners as mp on mp.Partner_ID=mcc.Partner_ID
														AND mcc.Partner_ID IN (Select Module_Provider from @tblFilterModuleProviders)
		INSERT INTO @tblModuleProviderFilterIds 
		SELECT Module_ID FROM Modules 
		WHERE  Module_ID IN (SELECT moduleId FROM #allModulesToFilter)
		AND    Module_Metadata IS NOT NULL AND LEN(Module_Metadata) > 0
		AND    JSON_VALUE(Module_Metadata, '$.moduleCourseType') IN (SELECT Module_Provider FROM @tblFilterModuleProviders);
		DELETE FROM #allModulesToFilter WHERE moduleId NOT IN (SELECT moduleId from @tblModuleProviderFilterIds);
	END

IF(@skills IS NOT NULL and LEN(@skills) > 0)
	DELETE FROM #allModulesToFilter WHERE moduleId NOT IN (
	SELECT moduleId from #allModulesToFilter as m 
	inner join Modules as mod on mod.Module_ID=m.moduleId 
	inner join Skills as s on mod.Skill_ID=s.Skill_ID
	AND s.Skill_ID IN (Select Skill_ID from @tblFilterSkillIds));	

IF(@programs IS NOT NULL and LEN(@programs) > 0)
	DELETE FROM #allModulesToFilter WHERE moduleId NOT IN (
	SELECT moduleId from #allModulesToFilter as m 
	inner join Modules as mod on mod.Module_ID=m.moduleId 
	inner join Skills as s on mod.Skill_ID=s.Skill_ID
	AND s.Program_Id IN (Select Program_Id from @tblFilterProgramIds));	

IF(@status IS NOT NULL and LEN(@status) > 0)
BEGIN
	IF(LEN(@status)=1)
	BEGIN
		IF(EXISTS(SELECT Status from @tblFilterStatus WHERE Status=1)) --In Progress
			BEGIN
			DELETE FROM #allModulesToFilter WHERE moduleId NOT IN (Select moduleId from #allModulesToFilter AS m inner join Module_Audiences as ma on m.moduleId=ma.Module_ID
																AND ma.User_Id=@userId
																AND (ma.Is_Complete=0 AND ma.Completion_Percentage>0));
			END
		IF(EXISTS(SELECT Status from @tblFilterStatus WHERE Status=0)) --Not Started
		BEGIN
			DELETE FROM #allModulesToFilter WHERE moduleId NOT IN (Select moduleId from #allModulesToFilter AS m inner join Module_Audiences as ma on m.moduleId=ma.Module_ID
																AND ma.User_Id=@userId
															AND (ma.Is_Complete=0 AND ma.Completion_Percentage=0));
		END
	END	
END

IF(@enrolledPeriods IS NOT NULL AND LEN(@enrolledPeriods)>0)
BEGIN
	IF(EXISTS(SELECT EnrollPeriods from @tblFilterEnrollPeriods WHERE EnrollPeriods=1)) --YESTERDAY
		INSERT INTO @tblEnrolledModuleIds SELECT moduleId from #allModulesToFilter WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,enrolledOn),@currentDateTime)=1;		
	IF(EXISTS(SELECT EnrollPeriods from @tblFilterEnrollPeriods WHERE EnrollPeriods=2)) --Today
		INSERT INTO @tblEnrolledModuleIds SELECT moduleId from #allModulesToFilter WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,enrolledOn),@currentDateTime)=0;		
	IF(EXISTS(SELECT EnrollPeriods from @tblFilterEnrollPeriods WHERE EnrollPeriods=4)) --LAST 7 Days
		INSERT INTO @tblEnrolledModuleIds SELECT moduleId from #allModulesToFilter WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,enrolledOn),@currentDateTime)<=7;		
	IF(EXISTS(SELECT EnrollPeriods from @tblFilterEnrollPeriods WHERE EnrollPeriods=5)) --LAST 30 Days
		INSERT INTO @tblEnrolledModuleIds SELECT moduleId from #allModulesToFilter WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,enrolledOn),@currentDateTime)<=30;		
	IF(EXISTS(SELECT EnrollPeriods from @tblFilterEnrollPeriods WHERE EnrollPeriods=6)) --LAST 90 Days
		INSERT INTO @tblEnrolledModuleIds SELECT moduleId from #allModulesToFilter WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,enrolledOn),@currentDateTime)<=90;
	IF(EXISTS(SELECT EnrollPeriods from @tblFilterEnrollPeriods WHERE EnrollPeriods=7)) --LAST 180 Days
		INSERT INTO @tblEnrolledModuleIds SELECT moduleId from #allModulesToFilter WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,enrolledOn),@currentDateTime)<=180;
	IF(EXISTS(SELECT EnrollPeriods from @tblFilterEnrollPeriods WHERE EnrollPeriods=8)) --LAST 365 Days
		INSERT INTO @tblEnrolledModuleIds SELECT moduleId from #allModulesToFilter WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,enrolledOn),@currentDateTime)<=365;
	IF(EXISTS(SELECT EnrollPeriods from @tblFilterEnrollPeriods WHERE EnrollPeriods=9)) --Greater than 365 Days ago
		INSERT INTO @tblEnrolledModuleIds SELECT moduleId from #allModulesToFilter WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,enrolledOn),@currentDateTime)>365;
	DELETE FROM #allModulesToFilter WHERE moduleId NOT IN (SELECT moduleId from @tblEnrolledModuleIds);
END

IF(@duePeriods IS NOT NULL AND LEN(@duePeriods)>0)
BEGIN
	IF(@excludePastDueModules = 0 AND EXISTS(SELECT DuePeriods from @tblFilterDuePeriods WHERE DuePeriods=-1)) --Past Due Date
		INSERT INTO @tblDueModuleIds SELECT moduleId from #allModulesToFilter WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))<0;	
	IF(EXISTS(SELECT DuePeriods from @tblFilterDuePeriods WHERE DuePeriods=2)) --Today
		INSERT INTO @tblDueModuleIds SELECT moduleId from #allModulesToFilter WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))=0;	
	IF(EXISTS(SELECT DuePeriods from @tblFilterDuePeriods WHERE DuePeriods=3)) --Tomorrow
		INSERT INTO @tblDueModuleIds SELECT moduleId from #allModulesToFilter WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))=1;
	IF(EXISTS(SELECT DuePeriods from @tblFilterDuePeriods WHERE DuePeriods=10)) --Next 7 days
		INSERT INTO @tblDueModuleIds SELECT moduleId from #allModulesToFilter WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))>=0 AND  DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))<=7;
	IF(EXISTS(SELECT DuePeriods from @tblFilterDuePeriods WHERE DuePeriods=11)) --Next 30 days
		INSERT INTO @tblDueModuleIds SELECT moduleId from #allModulesToFilter WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))>=0 AND DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))<=30;
	IF(EXISTS(SELECT DuePeriods from @tblFilterDuePeriods WHERE DuePeriods=12)) --Next 90 days
		INSERT INTO @tblDueModuleIds SELECT moduleId from #allModulesToFilter WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))>=0 AND DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))<=90;
	IF(EXISTS(SELECT DuePeriods from @tblFilterDuePeriods WHERE DuePeriods=13)) --Next 180 days
		INSERT INTO @tblDueModuleIds SELECT moduleId from #allModulesToFilter WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))>=0 AND DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))<=180;
	IF(EXISTS(SELECT DuePeriods from @tblFilterDuePeriods WHERE DuePeriods=14)) --Next 365 days
		INSERT INTO @tblDueModuleIds SELECT moduleId from #allModulesToFilter WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))>=0 AND DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))<=365;
	IF(EXISTS(SELECT DuePeriods from @tblFilterDuePeriods WHERE DuePeriods=15)) --Greater than 365 days
		INSERT INTO @tblDueModuleIds SELECT moduleId from #allModulesToFilter WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))>365;

	DELETE FROM #allModulesToFilter WHERE moduleId NOT IN (SELECT moduleId from @tblDueModuleIds);
END

SET @selfPacedModuleCount = (Select Count(moduleId) from #allModulesToFilter where ModuleType = 1);
SET @liveModuleCount = (Select Count(moduleId) from #allModulesToFilter where ModuleType = 2);
SET @moocModuleCount = (Select Count(moduleId) from #allModulesToFilter where ModuleType = 3);
SET @iltModuleCount = (Select Count(moduleId) from #allModulesToFilter where ModuleType = 4);

--Filtering Module types after fetching module types count
DECLARE @tblFilterModuleTypes table(Module_Type int);
IF (@moduleTypes IS NOT NULL and LEN(@moduleTypes) > 0)
BEGIN
	insert into @tblFilterModuleTypes SELECT Item FROM UTIL_SplitString(@moduleTypes,',');
END

SET @selfPacedModuleCount = (Select Count(moduleId) from #allModulesToFilter where ModuleType = 1);
SET @liveModuleCount = (Select Count(moduleId) from #allModulesToFilter where ModuleType = 2);
SET @moocModuleCount = (Select Count(moduleId) from #allModulesToFilter where ModuleType = 3);
SET @iltModuleCount = (Select Count(moduleId) from #allModulesToFilter where ModuleType = 4);

--Filtering Module types after fetching module types count
IF (@moduleTypes IS NOT NULL and LEN(@moduleTypes) > 0)
BEGIN
	insert into @tblFilterModuleTypes SELECT Item FROM UTIL_SplitString(@moduleTypes,',');
END

--Deleting Filtered values from #@tblFilterModuleTypes
IF(@moduleTypes IS NOT NULL and LEN(@moduleTypes) > 0)
	DELETE FROM #allModulesToFilter WHERE moduleType NOT IN (SELECT Module_Type from @tblFilterModuleTypes);

SET @filteredModulesCount = (Select Count(moduleId) from #allModulesToFilter);

--
IF @sortColumn = 0  
BEGIN  
 INSERT INTO  
 #tblAccessibleModules  
  Select * from #tblSPModules   
  union  
  Select * from #tblLiveModules 
  union  
  Select * from #tblILTModules  Order By lastAccessedOn DESC, enrolledOn DESC
  
INSERT INTO #tblAccessibleModules
Select * from #tblMoocModules Order by lastAccessedOn DESC, enrolledOn DESC;

DELETE FROM #tblAccessibleModules where moduleId NOT IN(Select moduleId from #allModulesToFilter);

IF @rowCount > 0 
	BEGIN
	 INSERT INTO #tblFinalResult (moduleId,moduleType,modulePriority,dueDate,lastAccessedOn,enrolledOn)  
	 Select * from #tblAccessibleModules order by lastAccessedOn DESC, enrolledOn DESC   
	 OFFSET @offset ROWS FETCH NEXT @rowCount ROWS ONLY  
	END
Else  
 INSERT INTO #tblFinalResult (moduleId,moduleType,modulePriority,dueDate,lastAccessedOn,enrolledOn)  
 Select * from #tblAccessibleModules order by lastAccessedOn DESC, enrolledOn DESC   
END  
ELSE
BEGIN
	INSERT INTO  
	 #tblAccessibleModules  	
	  Select * from #tblSPModules
	  union  
	  Select * from #tblLiveModules  
	  union  
	  Select * from #tblILTModules  
	  union  
	  Select * from #tblMoocModules 

	--Filtering out results based on filter
	DELETE FROM #tblAccessibleModules where moduleId NOT IN(Select moduleId from #allModulesToFilter);
	-- Sort by Due Date  
	IF @sortColumn = 1  
	BEGIN  
	IF @rowCount > 0  
	IF @sortType = 0  
	 INSERT INTO #tblFinalResult (moduleId,moduleType,modulePriority,dueDate,lastAccessedOn,enrolledOn)  
	 Select * from #tblAccessibleModules Order By dueDate,modulePriority   
	 ASC OFFSET @offset ROWS FETCH NEXT @rowCount ROWS ONLY  
	ELSE  
	 INSERT INTO #tblFinalResult (moduleId,moduleType,modulePriority,dueDate,lastAccessedOn,enrolledOn)  
	 Select * from #tblAccessibleModules Order By dueDate DESC,modulePriority ASC  
	 OFFSET @offset ROWS FETCH NEXT @rowCount ROWS ONLY  
	Else  
	IF @sortType = 0  
	 INSERT INTO #tblFinalResult (moduleId,moduleType,modulePriority,dueDate,lastAccessedOn,enrolledOn)  
	 Select * from #tblAccessibleModules Order By dueDate,modulePriority   
	ELSE  
	 INSERT INTO #tblFinalResult (moduleId,moduleType,modulePriority,dueDate,lastAccessedOn,enrolledOn)  
	 Select * from #tblAccessibleModules Order By dueDate DESC,modulePriority   
	END  
	-- Sort by Enrollment Date  
	ELSE IF @sortColumn = 2  
	BEGIN  
	IF @rowCount > 0  
	IF @sortType = 0  
	 INSERT INTO #tblFinalResult (moduleId,moduleType,modulePriority,dueDate,lastAccessedOn,enrolledOn)  
	 Select * from #tblAccessibleModules Order By enrolledOn,modulePriority ASC  
	 OFFSET @offset ROWS FETCH NEXT @rowCount ROWS ONLY  
	ELSE  
	 INSERT INTO #tblFinalResult (moduleId,moduleType,modulePriority,dueDate,lastAccessedOn,enrolledOn)  
	 Select * from #tblAccessibleModules Order By enrolledOn DESC,modulePriority ASC  
	 OFFSET @offset ROWS FETCH NEXT @rowCount ROWS ONLY  
	else  
	IF @sortType = 0  
	 INSERT INTO #tblFinalResult (moduleId,moduleType,modulePriority,dueDate,lastAccessedOn,enrolledOn)  
	 Select * from #tblAccessibleModules Order By enrolledOn,modulePriority ASC  
	ELSE  
	 INSERT INTO #tblFinalResult (moduleId,moduleType,modulePriority,dueDate,lastAccessedOn,enrolledOn)  
	 Select * from #tblAccessibleModules Order By enrolledOn DESC,modulePriority ASC  
	END  
	
	-- Sort by Last accessed on  
	ELSE IF @sortColumn = 3  
	BEGIN  
	IF @rowCount > 0  
	IF @sortType = 0  
	 INSERT INTO #tblFinalResult (moduleId,moduleType,modulePriority,dueDate,lastAccessedOn,enrolledOn)  
	 Select * from #tblAccessibleModules Order By lastAccessedOn,modulePriority ASC  
	 OFFSET @offset ROWS FETCH NEXT @rowCount ROWS ONLY  
	ELSE  
	 INSERT INTO #tblFinalResult (moduleId,moduleType,modulePriority,dueDate,lastAccessedOn,enrolledOn)  
	 Select * from #tblAccessibleModules Order By lastAccessedOn DESC,modulePriority ASC  
	 OFFSET @offset ROWS FETCH NEXT @rowCount ROWS ONLY  
	Else  
	IF @sortType = 0  
	 INSERT INTO #tblFinalResult (moduleId,moduleType,modulePriority,dueDate,lastAccessedOn,enrolledOn)  
	 Select * from #tblAccessibleModules Order By lastAccessedOn,modulePriority ASC  
	ELSE  
	 INSERT INTO #tblFinalResult (moduleId,moduleType,modulePriority,dueDate,lastAccessedOn,enrolledOn)  
	 Select * from #tblAccessibleModules Order By lastAccessedOn DESC,modulePriority ASC  
	END  
END

select   
moduleId,  
moduleType,  
modulePriority,  
dueDate,  
lastAccessedOn,  
enrolledOn,  
(  
 select TOP 1  
 Module_ID as moduleId,  
 Enrollment_Type as enrollmentType,  
 Audience_Metadata as audienceMeta,  
 Participation_Log as participationLog,  
 Completion_Percentage as completionPercentage,  
 Is_Complete as isCompleted,  
 Completion_Due_Date as completionDueDate,  
 Started_on as startedOn,
 Published_On as publishedDate,  
 Updated_On as updatedOn  
 from Module_Audiences where Module_Id = moduleId and User_Id = @userId  
 FOR JSON PATH, WITHOUT_ARRAY_WRAPPER  
) as moduleAudienceJSON,  
(  
 select TOP 1  
 Module_Type as moduleType,  
 Module_LessonId as lessonId,  
 Module_ID as moduleId,  
 Module_Name as name,  
 Module_Activity_Count as activityCount,  
 Module_Metadata as metaInformation,  
 Module_Due_Date as moduleDueDate,  
 Module_State as state,  
 Skill_ID as skillId,  
 Module_Description as description,  
 Module_Auto_Publish as autoPublish,  
 Allow_Self_Enrollment as allowSelfEnrollment,
 Module_Image_URL as imageUrl  
 from Modules where Module_Id = moduleId   
 FOR JSON PATH, WITHOUT_ARRAY_WRAPPER  
) as moduleJSON,  
(  
 select  
 mpq.Prerequesite_Module_Id as PrerequesiteModuleId,  
 mpq.Module_Id as ModuleId,
 m.Module_Name as name,
 ma.Is_Complete as isComplete
 from Module_Prerequisites mpq
 JOIN Modules m on mpq.Prerequesite_Module_Id = m.Module_ID
 LEFT JOIN Module_Audiences ma on mpq.Prerequesite_Module_Id = ma.Module_ID and ma.User_Id = @userId
 where mpq.Module_Id = moduleId
 FOR JSON PATH  
) as modulePrerequisitesJSON,  
(  
 select  
 Module_Activities_Mapping.Activity_ID as activityId,  
 cast  
 (  
 case   
 when exists (select 1 from Learner_Activity_Completion where Activity_ID = Module_Activities_Mapping.Activity_ID and User_Id = @userId and Is_Complete = 1) then 1  
 else 0  
 end  
 as bit) as isConsumed,  
 Activity_Type_ID as activityType  
 from Module_Activities_Mapping inner join Activities on Module_Activities_Mapping.Activity_ID = Activities.Activity_ID  
 where Module_Id = moduleId   
 FOR JSON PATH  
) as activitiesJSON,  
(  
 select TOP 1  
 Program_Id as programId,  
 Skill_Name as name  
 from Modules inner join Skills on Modules.Skill_Id = Skills.Skill_Id  
 where Module_Id = moduleId   
 FOR JSON PATH, WITHOUT_ARRAY_WRAPPER  
) as moduleSkillJSON  
from #tblFinalResult ORDER BY Id  

SELECT * FROM #applicableFilters;
END    
GO
---- End of Script 6


CREATE OR ALTER TRIGGER TrgAfterDelete_Evaluation_Responses ON Evaluation_Responses
FOR DELETE
AS  

DECLARE @evaluationId INT;
DECLARE @evaluationRunId INT;
DECLARE @evaluatorUserId INT;
DECLARE @evaluationQuestionId INT;
DECLARE @externalQuestionId NVARCHAR(100);
DECLARE @points INT;
DECLARE @yesOrNo INT;
DECLARE @choice NVARCHAR(MAX);

DECLARE evaluation_responses_delete_trg_cursor CURSOR LOCAL FOR 
SELECT 
	DELETED.Evaluation_Id, DELETED.Evaluation_Run_Id, DELETED.Evaluator_User_Id, 
	DELETED.Evaluation_Question_Id, DELETED.External_Question_Id, DELETED.Points,
	DELETED.Yes_Or_No, DELETED.Choice 
FROM DELETED
JOIN Evaluations E ON E.Evaluation_Id = DELETED.Evaluation_Id
WHERE
	-- restricting OJT checkpoints here to support partial save
	E.Evaluation_Type not in (3,5) OR (E.Evaluation_Type = 3 AND (SELECT TOP 1 Evaluation_Status FROM Evaluation_Audiences WHERE Evaluation_Id = DELETED.Evaluation_Id AND Evaluator_User_Id = DELETED.Evaluator_User_Id AND Evaluation_Run_Id = DELETED.Evaluation_Run_Id) = 1)

OPEN evaluation_responses_delete_trg_cursor  
FETCH NEXT FROM evaluation_responses_delete_trg_cursor INTO @evaluationId,@evaluationRunId,@evaluatorUserId,@evaluationQuestionId,@externalQuestionId,@points,@yesOrNo,@choice

WHILE @@FETCH_STATUS = 0  
BEGIN
	DECLARE @count INT
	DECLARE @sum DECIMAL
	DECLARE @questionType INT = null

	select @questionType = Evaluation_Question_Type  from Evaluation_Questions 
	where 
	Evaluation_Id  = @evaluationId 
	and (Evaluation_Question_Id = @evaluationQuestionId or @evaluationQuestionId is null)
	and (External_Question_Id = @externalQuestionId or @externalQuestionId is null)


	-- Update Count Aggregate
	UPDATE Evaluation_Aggregations set Updated_On = GETUTCDATE(), @count = ISNULL(Aggregation_Value,0) - 1,Aggregation_Value = ISNULL(Aggregation_Value,0) - 1 
	where 
	Evaluation_Id  = @evaluationId 
	and (Evaluation_Run_Id = @evaluationRunId or Evaluation_Run_Id is null)
	and (Evaluation_Question_Id = @evaluationQuestionId or @evaluationQuestionId is null)
	and (External_Question_Id = @externalQuestionId or @externalQuestionId is null)
	and Aggregation_Type = 1
	and ISNULL(Aggregation_Value,0) <> 0

	-- Update SUM Aggregate
	UPDATE Evaluation_Aggregations set Updated_On = GETUTCDATE(), @sum =  ISNULL(Aggregation_Value,0) - ISNULL(@points,0),Aggregation_Value = ISNULL(Aggregation_Value,0) - ISNULL(@points,0) 
	where 
	Evaluation_Id  = @evaluationId 
	and (Evaluation_Run_Id = @evaluationRunId or Evaluation_Run_Id is null)
	and (Evaluation_Question_Id = @evaluationQuestionId or @evaluationQuestionId is null)
	and (External_Question_Id = @externalQuestionId or @externalQuestionId is null)
	and Aggregation_Type = 2
	and ISNULL(Aggregation_Value,0) <> 0

	--Update AVG Aggregate
	UPDATE Evaluation_Aggregations set Updated_On = GETUTCDATE(), Aggregation_Value = case when @count <> 0 then  @sum/@count else 0 end
	where 
	Evaluation_Id  = @evaluationId 
	and (Evaluation_Run_Id = @evaluationRunId or Evaluation_Run_Id is null)
	and (Evaluation_Question_Id = @evaluationQuestionId or @evaluationQuestionId is null)
	and (External_Question_Id = @externalQuestionId or @externalQuestionId is null)
	and Aggregation_Type = 3
	and ISNULL(Aggregation_Value,0) <> 0

	
	-- Updating Choices for COUNT
	IF @questionType = 1
	BEGIN
		UPDATE Evaluation_Aggregations set Choices = 
		(
			select label,
			case 
			when label = CAST(@points as varchar(5)) and aggregateValue > 0 then aggregateValue - 1 
			else aggregateValue 
			end as aggregateValue 
			from OPENJSON(Choices)
			WITH
			(
				label NVARCHAR(200) '$.label',
				aggregateValue DECIMAL '$.aggregateValue'
			)
			FOR JSON PATH
		),
		Updated_On = GETUTCDATE()
		where 
		Evaluation_Id  = @evaluationId 
		and (Evaluation_Run_Id = @evaluationRunId or Evaluation_Run_Id is null)
		and (Evaluation_Question_Id = @evaluationQuestionId or @evaluationQuestionId is null)
		and (External_Question_Id = @externalQuestionId or @externalQuestionId is null)
		and Aggregation_Type in (1,3)
	END
	ELSE IF @questionType = 2
	BEGIN
		UPDATE Evaluation_Aggregations set Choices = 
		(
			select label,
			case 
			when label = 'yes' and @yesOrNo = 1 and aggregateValue > 0 then aggregateValue - 1 
			when label = 'no' and @yesOrNo = 0 and aggregateValue > 0 then aggregateValue - 1 
			else aggregateValue 
			end as aggregateValue 
			from OPENJSON(Choices)
			WITH
			(
				label NVARCHAR(200) '$.label',
				aggregateValue DECIMAL '$.aggregateValue'
			)
			FOR JSON PATH
		),
		Updated_On = GETUTCDATE()
		where 
		Evaluation_Id  = @evaluationId 
		and (Evaluation_Run_Id = @evaluationRunId or Evaluation_Run_Id is null)
		and (Evaluation_Question_Id = @evaluationQuestionId or @evaluationQuestionId is null)
		and (External_Question_Id = @externalQuestionId or @externalQuestionId is null)
		and Aggregation_Type in (1,3)
	END
	ELSE IF @questionType = 3
	BEGIN
		UPDATE Evaluation_Aggregations set Choices = 
		(
			select label,
			case 
			when 
				(
					label = @choice 
					or
					(
						ISJSON(@choice) = 1
						and 
						exists
						(
							select 
							[value]
							from
							OPENJSON(@choice)
							where [value] = label
						)
					)
				)
				and aggregateValue > 0 
			then aggregateValue - 1 
			else aggregateValue 
			end as aggregateValue 
			from OPENJSON(Choices)
			WITH
			(
				label NVARCHAR(300) '$.label',
				aggregateValue DECIMAL '$.aggregateValue'
			)
			FOR JSON PATH
		),
		Updated_On = GETUTCDATE()
		where 
		Evaluation_Id  = @evaluationId 
		and (Evaluation_Run_Id = @evaluationRunId or Evaluation_Run_Id is null)
		and (Evaluation_Question_Id = @evaluationQuestionId or @evaluationQuestionId is null)
		and (External_Question_Id = @externalQuestionId or @externalQuestionId is null)
		and Aggregation_Type in (1,3)
	END

	FETCH NEXT FROM evaluation_responses_delete_trg_cursor INTO @evaluationId,@evaluationRunId,@evaluatorUserId,@evaluationQuestionId,@externalQuestionId,@points,@yesOrNo,@choice
END

CLOSE evaluation_responses_delete_trg_cursor  
DEALLOCATE evaluation_responses_delete_trg_cursor 

GO
---- End of Script 7


CREATE OR ALTER TRIGGER [dbo].[TrgAfterInsert_Evaluation_Responses] ON [dbo].[Evaluation_Responses]
FOR INSERT
AS  

DECLARE @evaluationId INT;
DECLARE @evaluationRunId INT;
DECLARE @evaluatorUserId INT;
DECLARE @evaluationQuestionId INT;
DECLARE @externalQuestionId NVARCHAR(100);
DECLARE @points INT;
DECLARE @yesOrNo BIT;
DECLARE @choice NVARCHAR(MAX);

DECLARE evaluation_responses_insert_trg_cursor CURSOR LOCAL FOR 
SELECT 
	INSERTED.Evaluation_Id, INSERTED.Evaluation_Run_Id, INSERTED.Evaluator_User_Id, 
	INSERTED.Evaluation_Question_Id, INSERTED.External_Question_Id, INSERTED.Points,
	INSERTED.Yes_Or_No, INSERTED.Choice 
FROM INSERTED
JOIN Evaluations E ON E.Evaluation_Id = INSERTED.Evaluation_Id
WHERE
 -- restricting OJT checkpoints here to support partial save
	E.Evaluation_Type not in (3,5) 

OPEN evaluation_responses_insert_trg_cursor  
FETCH NEXT FROM evaluation_responses_insert_trg_cursor INTO @evaluationId,@evaluationRunId,@evaluatorUserId,@evaluationQuestionId,@externalQuestionId,@points,@yesOrNo,@choice

WHILE @@FETCH_STATUS = 0  
BEGIN
	DECLARE @count INT = null
	DECLARE @sum DECIMAL = null
	DECLARE @choices NVARCHAR(MAX) = null
	DECLARE @questionType INT = null

	select @questionType = Evaluation_Question_Type  from Evaluation_Questions 
		where 
		Evaluation_Id  = @evaluationId 
		and (Evaluation_Question_Id = @evaluationQuestionId or @evaluationQuestionId is null)
		and (External_Question_Id = @externalQuestionId or @externalQuestionId is null)


	-- Count Aggregation for NULL
	IF @questionType != 1 or (@questionType = 1 and @points is not null)
	Begin
		UPDATE Evaluation_Aggregations set Updated_On = GETUTCDATE(), @count = ISNULL(Aggregation_Value,0) + 1,Aggregation_Value = ISNULL(Aggregation_Value,0) + 1 
		where 
		Evaluation_Id  = @evaluationId 
		and Evaluation_Run_Id is null
		and (Evaluation_Question_Id = @evaluationQuestionId or @evaluationQuestionId is null)
		and (External_Question_Id = @externalQuestionId or @externalQuestionId is null)
		and Aggregation_Type = 1

		-- SUM Aggregation  for NULL
		UPDATE Evaluation_Aggregations set Updated_On = GETUTCDATE(), @sum =  ISNULL(Aggregation_Value,0) + ISNULL(@points,0),Aggregation_Value = ISNULL(Aggregation_Value,0) + ISNULL(@points,0) 
		where 
		Evaluation_Id  = @evaluationId 
		and Evaluation_Run_Id is null
		and (Evaluation_Question_Id = @evaluationQuestionId or @evaluationQuestionId is null)
		and (External_Question_Id = @externalQuestionId or @externalQuestionId is null)
		and Aggregation_Type = 2

		-- AVG Aggregation for NULL
		UPDATE Evaluation_Aggregations set Updated_On = GETUTCDATE(), Aggregation_Value = case when @count <> 0 then  @sum/@count else 0 end 
		where 
		Evaluation_Id  = @evaluationId 
		and Evaluation_Run_Id is null
		and (Evaluation_Question_Id = @evaluationQuestionId or @evaluationQuestionId is null)
		and (External_Question_Id = @externalQuestionId or @externalQuestionId is null)
		and Aggregation_Type = 3
	End

		IF @evaluationRunId IS NOT NULL
		BEGIN 
			-- Count Aggregation
			IF @questionType != 1 or (@questionType = 1 and @points is not null)
			Begin
				UPDATE Evaluation_Aggregations set Updated_On = GETUTCDATE(), @count = ISNULL(Aggregation_Value,0) + 1,Aggregation_Value = ISNULL(Aggregation_Value,0) + 1 
				where
				Evaluation_Id  = @evaluationId 
				and Evaluation_Run_Id = @evaluationRunId
				and (Evaluation_Question_Id = @evaluationQuestionId or @evaluationQuestionId is null)
				and (External_Question_Id = @externalQuestionId or @externalQuestionId is null)
				and Aggregation_Type = 1		

				-- SUM Aggregation
				UPDATE Evaluation_Aggregations set Updated_On = GETUTCDATE(), @sum =  ISNULL(Aggregation_Value,0) + ISNULL(@points,0),Aggregation_Value = ISNULL(Aggregation_Value,0) + ISNULL(@points,0) 
				where 
				Evaluation_Id  = @evaluationId 
				and Evaluation_Run_Id = @evaluationRunId
				and (Evaluation_Question_Id = @evaluationQuestionId or @evaluationQuestionId is null)
				and (External_Question_Id = @externalQuestionId or @externalQuestionId is null)
				and Aggregation_Type = 2

				-- AVG Aggregation
				UPDATE Evaluation_Aggregations set Updated_On = GETUTCDATE(), Aggregation_Value = case when @count <> 0 then  @sum/@count else 0 end 
				where 
				Evaluation_Id  = @evaluationId 
				and Evaluation_Run_Id = @evaluationRunId
				and (Evaluation_Question_Id = @evaluationQuestionId or @evaluationQuestionId is null)
				and (External_Question_Id = @externalQuestionId or @externalQuestionId is null)
				and Aggregation_Type = 3
			End
		END

		-- Updating Choices for COUNT
		IF @questionType = 1
		BEGIN
			UPDATE Evaluation_Aggregations set Choices = 
			(
				select label,
				case 
				when label = cast(@points as varchar(5)) then aggregateValue + 1 
				else aggregateValue 
				end as aggregateValue 
				from OPENJSON(Choices)
				WITH
				(
					label NVARCHAR(200) '$.label',
					aggregateValue DECIMAL '$.aggregateValue'
				)
				FOR JSON PATH
			),
			Updated_On = GETUTCDATE()
			where 
			Evaluation_Id  = @evaluationId 
			and (Evaluation_Run_Id = @evaluationRunId or Evaluation_Run_Id is null)
			and (Evaluation_Question_Id = @evaluationQuestionId or @evaluationQuestionId is null)
			and (External_Question_Id = @externalQuestionId or @externalQuestionId is null)
			and Aggregation_Type in (1,3)
		END
		ELSE IF @questionType = 2
		BEGIN
			UPDATE Evaluation_Aggregations set Choices = 
			(
				select label,
				case 
				when label = 'yes' and @yesOrNo = 1 then aggregateValue + 1 
				when label = 'no' and @yesOrNo = 0 then aggregateValue + 1 
				else aggregateValue 
				end as aggregateValue 
				from OPENJSON(Choices)
				WITH
				(
					label NVARCHAR(200) '$.label',
					aggregateValue DECIMAL '$.aggregateValue'
				)
				FOR JSON PATH
			),
			Updated_On = GETUTCDATE()
			where 
			Evaluation_Id  = @evaluationId 
			and (Evaluation_Run_Id = @evaluationRunId or Evaluation_Run_Id is null)
			and (Evaluation_Question_Id = @evaluationQuestionId or @evaluationQuestionId is null)
			and (External_Question_Id = @externalQuestionId or @externalQuestionId is null)
			and Aggregation_Type in (1,3)
		END
		ELSE IF @questionType = 3
		BEGIN
			UPDATE Evaluation_Aggregations set Choices = 
			(
				select label,
				case 
				when 
					label = @choice 
					or
					(
						ISJSON(@choice) = 1
						and 
						exists
						(
							select 
							[value]
							from
							OPENJSON(@choice)
							where [value] = label
						)
					)
				then aggregateValue + 1 
				else aggregateValue 
				end as aggregateValue 
				from OPENJSON(Choices)
				WITH
				(
					label NVARCHAR(300) '$.label',
					aggregateValue DECIMAL '$.aggregateValue'
				)
				FOR JSON PATH
			),
			Updated_On = GETUTCDATE()
			where 
			Evaluation_Id  = @evaluationId 
			and (Evaluation_Run_Id = @evaluationRunId or Evaluation_Run_Id is null)
			and (Evaluation_Question_Id = @evaluationQuestionId or @evaluationQuestionId is null)
			and (External_Question_Id = @externalQuestionId or @externalQuestionId is null)
			and Aggregation_Type in (1,3)
		END

	FETCH NEXT FROM evaluation_responses_insert_trg_cursor INTO @evaluationId,@evaluationRunId,@evaluatorUserId,@evaluationQuestionId,@externalQuestionId,@points,@yesOrNo,@choice
END

CLOSE evaluation_responses_insert_trg_cursor  
DEALLOCATE evaluation_responses_insert_trg_cursor 
GO
---- End of Script 8


CREATE OR ALTER TRIGGER [dbo].[TrgAfterUpdated_Evaluation_Audience_Completion] ON [dbo].[Evaluation_Audiences]
FOR UPDATE
AS  
IF UPDATE(Evaluation_Status) 
BEGIN
	DECLARE @evaluationId INT;
	DECLARE @evaluationRunId INT;
	DECLARE @evaluatorUserId INT;
	DECLARE @evaluationQuestionId INT;
	DECLARE @externalQuestionId NVARCHAR(100);
	DECLARE @points INT;
	DECLARE @yesOrNo BIT;
	DECLARE @choice NVARCHAR(MAX);

	DECLARE evaluation_responses_cursor CURSOR LOCAL FOR 
	SELECT 
		ER.Evaluation_Id, ER.Evaluation_Run_Id, ER.Evaluator_User_Id, 
		ER.Evaluation_Question_Id, ER.External_Question_Id, ER.Points,
		ER.Yes_Or_No, ER.Choice 
	FROM INSERTED EA
	JOIN DELETED DEA ON EA.Evaluation_Audience_Id = DEA.Evaluation_Audience_Id
	JOIN Evaluations E 
		ON E.Evaluation_Id = EA.Evaluation_Id
	JOIN Evaluation_Responses ER 
		ON ER.Evaluation_Id = EA.Evaluation_Id 
		AND ER.Evaluation_Run_Id = EA.Evaluation_Run_Id 
		AND ER.Evaluator_User_Id = EA.Evaluator_User_Id 
	WHERE
	-- including OJT type also to support partial save	  
		E.Evaluation_Type IN (3,5)
		AND EA.Evaluation_Status  = 
								CASE
									WHEN E.Evaluation_Type = 5 THEN  7 
									ELSE 1 
								END
		AND DEA.Evaluation_Status <> 
								CASE 
									WHEN E.Evaluation_Type = 5 THEN  7 
									ELSE 1 
								END

	OPEN evaluation_responses_cursor  
	FETCH NEXT FROM evaluation_responses_cursor INTO @evaluationId,@evaluationRunId,@evaluatorUserId,@evaluationQuestionId,@externalQuestionId,@points,@yesOrNo,@choice

	WHILE @@FETCH_STATUS = 0  
	BEGIN
		DECLARE @count INT = null
		DECLARE @sum DECIMAL = null
		DECLARE @choices NVARCHAR(MAX) = null
		DECLARE @questionType INT = null

		select @questionType = Evaluation_Question_Type  from Evaluation_Questions 
			where 
			Evaluation_Id  = @evaluationId 
			and (Evaluation_Question_Id = @evaluationQuestionId or @evaluationQuestionId is null)
			and (External_Question_Id = @externalQuestionId or @externalQuestionId is null)


		-- Count Aggregation for NULL
		UPDATE Evaluation_Aggregations set Updated_On = GETUTCDATE(), @count = ISNULL(Aggregation_Value,0) + 1,Aggregation_Value = ISNULL(Aggregation_Value,0) + 1 
		where 
		Evaluation_Id  = @evaluationId 
		and Evaluation_Run_Id is null
		and (Evaluation_Question_Id = @evaluationQuestionId or @evaluationQuestionId is null)
		and (External_Question_Id = @externalQuestionId or @externalQuestionId is null)
		and Aggregation_Type = 1

		-- SUM Aggregation  for NULL
		UPDATE Evaluation_Aggregations set Updated_On = GETUTCDATE(), @sum =  ISNULL(Aggregation_Value,0) + ISNULL(@points,0),Aggregation_Value = ISNULL(Aggregation_Value,0) + ISNULL(@points,0) 
		where 
		Evaluation_Id  = @evaluationId 
		and Evaluation_Run_Id is null
		and (Evaluation_Question_Id = @evaluationQuestionId or @evaluationQuestionId is null)
		and (External_Question_Id = @externalQuestionId or @externalQuestionId is null)
		and Aggregation_Type = 2

		-- AVG Aggregation for NULL
		UPDATE Evaluation_Aggregations set Updated_On = GETUTCDATE(), Aggregation_Value = case when @count <> 0 then  @sum/@count else 0 end 
		where 
		Evaluation_Id  = @evaluationId 
		and Evaluation_Run_Id is null
		and (Evaluation_Question_Id = @evaluationQuestionId or @evaluationQuestionId is null)
		and (External_Question_Id = @externalQuestionId or @externalQuestionId is null)
		and Aggregation_Type = 3
	
		IF @evaluationRunId IS NOT NULL
		BEGIN 
			-- Count Aggregation
			UPDATE Evaluation_Aggregations set Updated_On = GETUTCDATE(), @count = ISNULL(Aggregation_Value,0) + 1,Aggregation_Value = ISNULL(Aggregation_Value,0) + 1 
			where
			Evaluation_Id  = @evaluationId 
			and Evaluation_Run_Id = @evaluationRunId
			and (Evaluation_Question_Id = @evaluationQuestionId or @evaluationQuestionId is null)
			and (External_Question_Id = @externalQuestionId or @externalQuestionId is null)
			and Aggregation_Type = 1		

			-- SUM Aggregation
			UPDATE Evaluation_Aggregations set Updated_On = GETUTCDATE(), @sum =  ISNULL(Aggregation_Value,0) + ISNULL(@points,0),Aggregation_Value = ISNULL(Aggregation_Value,0) + ISNULL(@points,0) 
			where 
			Evaluation_Id  = @evaluationId 
			and Evaluation_Run_Id = @evaluationRunId
			and (Evaluation_Question_Id = @evaluationQuestionId or @evaluationQuestionId is null)
			and (External_Question_Id = @externalQuestionId or @externalQuestionId is null)
			and Aggregation_Type = 2

			-- AVG Aggregation
			UPDATE Evaluation_Aggregations set Updated_On = GETUTCDATE(), Aggregation_Value = case when @count <> 0 then  @sum/@count else 0 end 
			where 
			Evaluation_Id  = @evaluationId 
			and Evaluation_Run_Id = @evaluationRunId
			and (Evaluation_Question_Id = @evaluationQuestionId or @evaluationQuestionId is null)
			and (External_Question_Id = @externalQuestionId or @externalQuestionId is null)
			and Aggregation_Type = 3
		
		END

		-- Updating Choices for COUNT
		IF @questionType = 1
		BEGIN
			UPDATE Evaluation_Aggregations set Choices = 
			(
				select label,
				case 
				when label = cast(@points as varchar(5)) then aggregateValue + 1 
				else aggregateValue 
				end as aggregateValue 
				from OPENJSON(Choices)
				WITH
				(
					label NVARCHAR(200) '$.label',
					aggregateValue DECIMAL '$.aggregateValue'
				)
				FOR JSON PATH
			), 
			Updated_On = GETUTCDATE()
			where 
			Evaluation_Id  = @evaluationId 
			and (Evaluation_Run_Id = @evaluationRunId or Evaluation_Run_Id is null)
			and (Evaluation_Question_Id = @evaluationQuestionId or @evaluationQuestionId is null)
			and (External_Question_Id = @externalQuestionId or @externalQuestionId is null)
			and Aggregation_Type in (1,3)
		END
		ELSE IF @questionType = 2
		BEGIN
			UPDATE Evaluation_Aggregations set Choices = 
			(
				select label,
				case 
				when label = 'yes' and @yesOrNo = 1 then aggregateValue + 1 
				when label = 'no' and @yesOrNo = 0 then aggregateValue + 1 
				else aggregateValue 
				end as aggregateValue 
				from OPENJSON(Choices)
				WITH
				(
					label NVARCHAR(200) '$.label',
					aggregateValue DECIMAL '$.aggregateValue'
				)
				FOR JSON PATH
			),
			Updated_On = GETUTCDATE()
			where 
			Evaluation_Id  = @evaluationId 
			and (Evaluation_Run_Id = @evaluationRunId or Evaluation_Run_Id is null)
			and (Evaluation_Question_Id = @evaluationQuestionId or @evaluationQuestionId is null)
			and (External_Question_Id = @externalQuestionId or @externalQuestionId is null)
			and Aggregation_Type in (1,3)
		END
		ELSE IF @questionType = 3
		BEGIN
			UPDATE Evaluation_Aggregations set Choices = 
			(
				select label,
				case 
				when 
					label = @choice 
					or
					(
						ISJSON(@choice) = 1
						and 
						exists
						(
							select 
							[value]
							from
							OPENJSON(@choice)
							where [value] = label
						)
					)
				then aggregateValue + 1 
				else aggregateValue 
				end as aggregateValue 
				from OPENJSON(Choices)
				WITH
				(
					label NVARCHAR(300) '$.label',
					aggregateValue DECIMAL '$.aggregateValue'
				)
				FOR JSON PATH
			),
			Updated_On = GETUTCDATE()
			where 
			Evaluation_Id  = @evaluationId 
			and (Evaluation_Run_Id = @evaluationRunId or Evaluation_Run_Id is null)
			and (Evaluation_Question_Id = @evaluationQuestionId or @evaluationQuestionId is null)
			and (External_Question_Id = @externalQuestionId or @externalQuestionId is null)
			and Aggregation_Type in (1,3)
		END

		FETCH NEXT FROM evaluation_responses_cursor INTO @evaluationId,@evaluationRunId,@evaluatorUserId,@evaluationQuestionId,@externalQuestionId,@points,@yesOrNo,@choice
	END

	CLOSE evaluation_responses_cursor  
	DEALLOCATE evaluation_responses_cursor 
END
GO
---- End of Script 9


CREATE OR ALTER  PROCEDURE [dbo].[GetDocumentAnalyticsByUser]
  @activityIds NVARCHAR(MAX),
  @adminUserId INT,
  @offset INT = 0,
  @rowCount INT = 0,
 @totalUserCount INT = 0 OUTPUT
AS
BEGIN

DECLARE @UdfColumnName AS NVARCHAR(MAX);
DECLARE @Query AS NVARCHAR(MAX)

CREATE TABLE #tblActivityIds
(
  Activity_ID INT
);

CREATE TABLE #analyticDetails
(
  userId INT,
  userStatus INT,
  viewedPageCount INT,
  endDate DATETIME,
  completedOn DATETIME,
  mappingMetaData NVARCHAR(MAX),
  activityId INT
);

DECLARE @ColumnEncrytpionEnabled NVARCHAR(50)
SET @ColumnEncrytpionEnabled = (SELECT JSON_VALUE(Setting_Value,'$.piiDataEncyrpted') From Application_Settings Where Setting_Id = 41)

INSERT INTO #tblActivityIds
   SELECT VALUE from string_split(@activityIds,',');

CREATE TABLE #tblAllowedUserIds
(
  userId INT
);

INSERT INTO #tblAllowedUserIds
   SELECT User_Id FROM dbo.GetAllowedUserIdsForAdminAccess(@adminUserId)

DECLARE @allowedUserCount INT 
SET @allowedUserCount = (SELECT COUNT(userId) FROM #tblAllowedUserIds);

IF(@allowedUserCount = 0)
BEGIN
INSERT INTO #tblAllowedUserIds
  Select Distinct User_ID from Learner_Activity_Analytics
	JOIN #tblActivityIds on Learner_Activity_Analytics.Activity_Id = #tblActivityIds.Activity_ID
END


CREATE TABLE #tblUserIds 
( 
	UserId INT 
);

CREATE TABLE #tblActivityUsers
(
  Activity_ID INT,
  User_Id INT
);


INSERT INTO #tblActivityUsers
Select Distinct #tblActivityIds.Activity_ID,User_ID from Learner_Activity_Analytics 
JOIN #tblActivityIds on Learner_Activity_Analytics.Activity_Id = #tblActivityIds.Activity_ID
JOIN #tblAllowedUserIds on Learner_Activity_Analytics.User_Id = #tblAllowedUserIds.userId

INSERT INTO #tblUserIds
Select Distinct User_ID from #tblActivityUsers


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

INSERT INTO #analyticDetails
Select u.user_Id as userId,
u.User_Status as userStatus,
(
	select COUNT(distinct [key]) from
	(
		select [key]
		from Learner_Activity_Analytics 
		inner join #tblActivityIds
		on #tblActivityIds.Activity_ID = Learner_Activity_Analytics.Activity_Id
		CROSS APPLY 
		(
			select
			[key]
			from
			OPENJSON(Meta_data)
			where value > 0
		)
		as pageViews
		where Learner_Activity_Analytics.Activity_Id = actUsers.Activity_Id and Learner_Activity_Analytics.User_Id = u.User_Id and Meta_data is not null and Meta_data <> '' and ISJSON(Meta_data) > 0
	)a
) as viewedPageCount,
(
	select max(End_Time)
	from Learner_Activity_Analytics 
	where Activity_Id = actUsers.Activity_Id and User_Id = u.User_Id 
) as endDate,
lac.Completed_On as completedOn,
mam.Mapping_Meta_Data as mappingMetaData,
actUsers.Activity_Id as activityId
from #tblActivityUsers actUsers
JOIN Module_Activities_Mapping mam on actUsers.Activity_Id = mam.Activity_ID
LEFT JOIN Learner_Activity_Completion lac on actUsers.Activity_Id = lac.Activity_Id AND actUsers.User_Id = lac.User_Id
JOIN #tblUserDetails u on actUsers.User_Id = u.User_Id
JOIN #tblActivityIds on actUsers.Activity_Id = #tblActivityIds.Activity_ID		
group by u.User_Id,u.User_Status,mam.Mapping_Meta_Data,actUsers.Activity_Id,lac.Completed_On



SET @totalUserCount = (Select count(*) from #analyticDetails)

IF(@rowCount > 0)
BEGIN
SET @Query =
N'
Select 
userId,
users.User_Name as userName,
users.First_Name as firstName,
users.Display_Name as userFullName,
users.Last_Name as lastName,
userStatus,
viewedPageCount,
endDate,
completedOn,
mappingMetaData,
activityId,
'+ @ColumnName + '
from #analyticDetails ad
join #tblUserDetails u on ad.userId = u.User_Id
inner join users on u.user_Id = users.User_Id
'+
IIF('true' = @ColumnEncrytpionEnabled,' ORDER BY users.UPDATED_ON',' ORDER BY Display_Name')
+'
OFFSET '+ (cast(@offset as varchar(10))) +
' Rows FETCH NEXT '+ (cast(@rowCount as varchar(10))) +' ROWS ONLY'

EXEC(@Query)

END
ELSE
BEGIN
SET @Query =
N'
Select 
userId,
users.User_Name as userName,
users.First_Name as firstName,
users.Display_Name as userFullName,
users.Last_Name as lastName,
userStatus,
viewedPageCount,
endDate,
completedOn,
mappingMetaData,
activityId,
'+ @ColumnName + '
from #analyticDetails ad
join #tblUserDetails u on ad.userId = u.User_Id
inner join users on u.user_Id = users.User_Id'

EXEC(@Query)
END
END
GO
---- End of Script 10


CREATE OR ALTER PROCEDURE [dbo].[GetAssignmentParticipantIdsForStatus]
	@assignmentId INT,
	@adminUserId INT,
	@participantStatus INT,
	@offset INT,
	@fetchCount INT
AS

BEGIN

--DROP TABLE IF EXISTS #tblAssignmentParticipantStatus
--DROP TABLE IF EXISTS #tblUserIdList
--DROP TABLE IF EXISTS #tblAdditionalEvaluators
--DROP TABLE IF EXISTS #tblManagerEvaluators

DECLARE @ColumnEncrytpionEnabled BIT
SET @ColumnEncrytpionEnabled = (SELECT JSON_VALUE(Setting_Value,'$.piiDataEncyrpted') From Application_Settings Where Setting_Id = 41)

DECLARE @moduleId INT 
SET @moduleId = (SELECT TOP 1 Module_Id FROM Module_Activities_Mapping
						WHERE Activity_ID = @assignmentId);

DECLARE @moduleAuthorId INT = (SELECT 
								TOP 1 Module_Author 
                               FROM Modules 
                               WHERE Module_ID = @moduleId);

DECLARE @isModuleAuthor BIT = CASE  WHEN @moduleAuthorId = @adminUserId THEN CAST (1 AS BIT)
									ELSE CAST(0 AS BIT)
							  END;


DECLARE @allowGrading BIT = (SELECT CAST(JSON_VALUE(Grading_Settings,'$.allowGrading') as BIT) 
							 FROM Assignments WHERE Assignment_Id  = @assignmentId 
							 AND ISJSON(Grading_Settings) = 1);
							
DECLARE @evaluatorType INT = (SELECT 
								JSON_VALUE(a.Activity_Meta_Information,'$.evaluatorType')
							  FROM Activities a
							  WHERE ISJSON(a.Activity_Meta_Information) = 1
							  AND a.Activity_Id = @assignmentId);

CREATE TABLE #tblAdditionalEvaluators
(
	evaluatorId INT
);

CREATE TABLE #tblManagerEvaluators
(
	evaluatorId INT,
	participantUserId INT
);

CREATE TABLE #tblAssignmentParticipantStatus
(
	assignmentId INT,
	ParticipantUserId INT,
	participantStatus INT
);

CREATE TABLE #tblUserIdList ( 
	UserId INT 
);

/*Get all assignment evaluators to check whether the current user is evaluator or not.
Hence to update the participant status*/

IF @isModuleAuthor = 0 AND @allowGrading = 1
BEGIN
	IF @evaluatorType > 0
		BEGIN
			INSERT INTO #tblManagerEvaluators
				SELECT 
					um.Manager_Id,
					ap.Participant_User_Id
				FROM user_managers um 
				JOIN Assignment_Participants ap ON um.User_Id = ap.Participant_User_Id
				WHERE um.Manager_Type_Id = @evaluatorType
				AND ap.Assignment_Id = @assignmentId
		END
	ELSE
		BEGIN
			INSERT INTO #tblAdditionalEvaluators
				SELECT 
					e.VALUE
				FROM Activities a
				CROSS APPLY OPENJSON(a.Activity_Meta_Information,'$.evaluators')e
				WHERE ISJSON(a.Activity_Meta_Information) = 1
				AND a.Activity_Id = @assignmentId
		END
END

DECLARE @isEvaluator BIT = (SELECT CASE WHEN EXISTS (SELECT 1 FROM #tblAdditionalEvaluators WHERE evaluatorId = @adminUserId) OR EXISTS (SELECT 1 FROM #tblManagerEvaluators WHERE evaluatorId = @adminUserId) THEN 1 ELSE 0 END);
/*Handling subadmin case*/
INSERT INTO #tblUserIdList  
	SELECT User_Id FROM Module_Audiences WHERE Module_ID = @moduleId
	and User_Id in (SELECT User_Id FROM dbo.GetAllowedUserIdsForAdminAccess(@adminUserId))  
  
	IF NOT EXISTS (SELECT 1 FROM #tblUserIdList)  
	BEGIN  
		INSERT INTO #tblUserIdList  
		SELECT User_Id FROM Module_Audiences  
		WHERE Module_Id = @moduleId;
	END

IF (@isEvaluator = 1 AND @evaluatorType = 0) OR @isModuleAuthor = 1
BEGIN
	INSERT INTO #tblAssignmentParticipantStatus
	SELECT 
		Assignment_Id,
		Participant_User_Id,
		(CASE  WHEN Participant_Status = 1 THEN 1  
			   WHEN @allowGrading = 1 AND isEvaluated IS NOT  NULL AND Participant_Status > 1
					THEN 
						CASE WHEN isEvaluated = 1 
								THEN 4 
								ELSE 3 
						END -- 3 - Submitted and not graded, 4 - Submitted and graded
					ELSE  
						CASE WHEN Participant_Status = 4
								THEN 6 
								ELSE 5
						END -- 5 - Submitted and not viewed, 6 - Submitted and viewed
		END) AS participantStatus
	FROM Assignment_participants 
	OUTER APPLY OPENJSON(participant_metadata)
	WITH (
		evaluatorId INT,
		isEvaluated BIT
	)
	WHERE Assignment_Id=@assignmentId
	AND (evaluatorId = @adminUserId  OR evaluatorId IS NULL)
	AND ( @allowGrading = 0 
          OR (
            @allowGrading = 1 
            AND (
			Participant_Status = 1 
			OR
			(Participant_Status > 1 AND
              participant_metadata IS NOT NULL 
              AND ISJSON(participant_metadata) = 1) 
            )
        ))
END
ELSE IF @isEvaluator = 1 AND @evaluatorType > 0
BEGIN 
	INSERT INTO #tblAssignmentParticipantStatus
	SELECT 
		ap.Assignment_Id,
		ap.Participant_User_Id,
		(CASE  WHEN ap.Participant_Status = 1 THEN 1  -- 1 - Inprogress
			   WHEN ap.Participant_Status = 7 AND tme.evaluatorId = @adminUserId THEN 4  --4 - Submitted and graded
			   ELSE 3
		END) AS participantStatus
	FROM Assignment_participants ap
	LEFT JOIN #tblManagerEvaluators tme ON tme.participantUserId = ap.Participant_User_Id
	WHERE Assignment_Id=@assignmentId
END
ELSE
BEGIN
	INSERT INTO #tblAssignmentParticipantStatus
	SELECT
		Assignment_Id,
		Participant_User_Id,
		CASE WHEN Participant_Status = 1 THEN 1 -- 1 - Inprogress
			 WHEN @allowGrading = 0 THEN 5 -- 5 - Submitted and not viewed
			 ELSE 3 -- 3 - Submitted and not graded
		END AS participantStatus 
	FROM Assignment_Participants
	WHERE Assignment_Id=@assignmentId
END

DECLARE @Query NVARCHAR(MAX) = N'SELECT
	ma.User_Id
FROM
Module_Audiences ma 
JOIN Users on ma.User_Id = Users.User_Id 
JOIN Module_activities_mapping mam ON mam.Module_Id=ma.Module_Id
LEFT JOIN #tblAssignmentParticipantStatus ap ON mam.Activity_Id=ap.assignmentId AND ma.user_Id=ap.ParticipantUserId
JOIN #tblUserIdList USER_IDS ON USER_IDS.UserId = ma.User_Id
WHERE mam.Activity_Id = '+ CAST(@assignmentId AS NVARCHAR(20)) +'
AND ISNULL(participantStatus,0) = '+ CAST(@participantStatus AS NVARCHAR(20)) +'
ORDER BY '+IIF( ISNULL(@ColumnEncrytpionEnabled,0) = 1,'Users.UPDATED_ON',' Users.Display_Name') +'
OFFSET '+ CAST(@offset AS NVARCHAR(20)) +' ROWS   
FETCH NEXT '+ CAST(@fetchCount AS NVARCHAR(20)) +' ROWS ONLY'

	EXEC(@Query)
END


GO
---- End of Script 11


CREATE OR ALTER PROCEDURE [dbo].[GetAssignmentSubmissionsCount]
	@assignmentId INT,
	@adminUserId INT
AS

BEGIN

--DROP TABLE IF EXISTS #tblAssignmentParticipantStatus
--DROP TABLE IF EXISTS #tblAdditionalEvaluators
--DROP TABLE IF EXISTS #tblManagerEvaluators
--DROP TABLE IF EXISTS #tblUserIds

DECLARE @moduleId INT = (SELECT 
							TOP 1 Module_Id 
						 FROM Module_Activities_Mapping
						 WHERE Activity_ID = @assignmentId);

DECLARE @moduleAuthorId INT = (SELECT 
								TOP 1 Module_Author 
                               FROM Modules 
                               WHERE Module_ID = @moduleId);

DECLARE @isModuleAuthor BIT = CASE  WHEN @moduleAuthorId = @adminUserId THEN CAST (1 AS BIT)
									ELSE CAST(0 AS BIT)
							  END;

DECLARE @evaluatorType INT = (SELECT 
								JSON_VALUE(a.Activity_Meta_Information,'$.evaluatorType')
							  FROM Activities a
							  WHERE ISJSON(a.Activity_Meta_Information) = 1
							  AND a.Activity_Id = @assignmentId);

DECLARE @attachmentCount INT = (SELECT COUNT(1) FROM Question_Collection qc
							    JOIN File_Attachments fa ON qc.Question_Id = fa.Attachment_Context_Id
								WHERE 
								Question_Context_Type = 2 
								and Attachment_Context_Type = 4 and qc.Question_Context_Id = @assignmentId);

DECLARE @allowGrading BIT = (SELECT CAST(JSON_VALUE(Grading_Settings,'$.allowGrading') as BIT) 
							 FROM Assignments WHERE Assignment_Id  = @assignmentId 
							 AND ISJSON(Grading_Settings) = 1);

CREATE TABLE #tblAdditionalEvaluators
(
	evaluatorId INT
);

CREATE TABLE #tblManagerEvaluators
(
	evaluatorId INT,
	participantUserId INT
);

CREATE TABLE #tblAssignmentParticipantStatus
(
	assignmentId INT,
	ParticipantUserId INT,
	participantStatus INT
);

CREATE TABLE #tblUserIds ( 
	UserId INT
);

/*Handling subadmin case*/
INSERT INTO #tblUserIds  
	SELECT 
		User_Id 
	FROM Module_Audiences 
	WHERE Module_ID = @moduleId
	AND User_Id IN (SELECT User_Id FROM dbo.GetAllowedUserIdsForAdminAccess(@adminUserId))  

IF NOT EXISTS (SELECT 1 FROM #tblUserIds)  
BEGIN  
	INSERT INTO #tblUserIds  
		SELECT 
			User_Id 
		FROM Module_Audiences  
		WHERE Module_Id = @moduleId;
END

/*Get all assignment evaluators to check whether the current user is evaluator or not.
Hence to update the participant status*/

IF @isModuleAuthor = 0 AND @allowGrading = 1
BEGIN
	IF @evaluatorType > 0
		BEGIN
			INSERT INTO #tblManagerEvaluators
				SELECT 
					um.Manager_Id,
					ap.Participant_User_Id
				FROM user_managers um 
				JOIN Assignment_Participants ap ON um.User_Id = ap.Participant_User_Id
				WHERE um.Manager_Type_Id = @evaluatorType
				AND ap.Assignment_Id = @assignmentId
		END
	ELSE
		BEGIN
			INSERT INTO #tblAdditionalEvaluators
				SELECT 
					e.VALUE
				FROM Activities a
				CROSS APPLY OPENJSON(a.Activity_Meta_Information,'$.evaluators')e
				WHERE ISJSON(a.Activity_Meta_Information) = 1
				AND a.Activity_Id = @assignmentId
		END
END

DECLARE @isEvaluator BIT = (SELECT CASE WHEN EXISTS (SELECT 1 FROM #tblAdditionalEvaluators WHERE evaluatorId = @adminUserId) OR EXISTS (SELECT 1 FROM #tblManagerEvaluators WHERE evaluatorId = @adminUserId) THEN 1 ELSE 0 END);

IF (@isEvaluator = 1 AND @evaluatorType = 0) OR @isModuleAuthor = 1
BEGIN
	INSERT INTO #tblAssignmentParticipantStatus
	SELECT 
		Assignment_Id,
		Participant_User_Id,
		(CASE  WHEN Participant_Status = 1 THEN 1  
			   WHEN @allowGrading = 1 AND isEvaluated IS NOT  NULL AND Participant_Status > 1
					THEN 
						CASE WHEN isEvaluated = 1 
								THEN 4 
								ELSE 3 
						END -- 3 - Submitted and not graded, 4 - Submitted and graded
					ELSE  
						CASE WHEN Participant_Status = 4
								THEN 6 
								ELSE 5
						END -- 5 - Submitted and not viewed, 6 - Submitted and viewed
		END) AS participantStatus
	FROM Assignment_participants 
	OUTER APPLY OPENJSON(participant_metadata)
	WITH (
		evaluatorId INT,
		isEvaluated BIT
	)
	WHERE Assignment_Id=@assignmentId
	AND (evaluatorId = @adminUserId  OR evaluatorId IS NULL)
	AND ( @allowGrading = 0 
          OR (
            @allowGrading = 1 
            AND (
			Participant_Status = 1 
			OR
			(Participant_Status > 1 AND
              participant_metadata IS NOT NULL 
              AND ISJSON(participant_metadata) = 1) 
            )
        ))
END
ELSE IF @isEvaluator = 1 AND @evaluatorType > 0
BEGIN
	INSERT INTO #tblAssignmentParticipantStatus
	SELECT 
		ap.Assignment_Id,
		ap.Participant_User_Id,
		(CASE  WHEN ap.Participant_Status = 1 THEN 1  -- 1 - Inprogress
			   WHEN ap.Participant_Status = 7 AND tme.evaluatorId = @adminUserId THEN 4  --4 - Submitted and graded
			   ELSE 3
		END) AS participantStatus
	FROM Assignment_participants ap
	LEFT JOIN #tblManagerEvaluators tme ON tme.participantUserId = ap.Participant_User_Id
	WHERE Assignment_Id=@assignmentId
END
ELSE
BEGIN
	INSERT INTO #tblAssignmentParticipantStatus
		SELECT
			Assignment_Id,
			Participant_User_Id,
			CASE WHEN Participant_Status = 1 THEN 1 -- 1 - Inprogress
				 WHEN @allowGrading = 0 THEN 5 -- 5 - Submitted and not viewed
				 ELSE 3 -- 3 - Submitted and not graded
			END AS participantStatus 
		FROM Assignment_Participants
		WHERE Assignment_Id=@assignmentId
END
 
SELECT  
	ISNULL(participantStatus, 0) AS participantStatus,
	COUNT(1) AS statusCount,
	@attachmentCount AS attachmentCount
FROM
Module_Audiences ma
JOIN Module_activities_mapping mam ON mam.Module_Id=ma.Module_Id
LEFT JOIN #tblAssignmentParticipantStatus ap ON mam.Activity_Id=ap.assignmentId AND ma.user_Id=ap.ParticipantUserId
JOIN #tblUserIds USER_IDS ON USER_IDS.UserId = ma.User_Id
WHERE mam.Activity_Id = @assignmentId
GROUP BY participantStatus

END

GO
---- End of Script 12


CREATE OR ALTER   PROCEDURE [dbo].[GetJourneyAnalyticsBySkill]
	@journeyId INT,
	@offset INT = 0,
	@fetchCount INT = 50,
	@isPaginated BIT = 1,
	@adminUserId INT = null,
	@orderBy NVARCHAR(50) = null,
	@orderByType NVARCHAR(50) = null,
	@skillId INT = null,
	@isReport BIT = 0,
	@searchText NVARCHAR(MAX) = null,
	@includeInactiveUsers BIT = 0

AS
BEGIN

DECLARE @journeyLaunchedDate DATETIME = (SELECT JSON_VALUE(Journey_MetaData,'$.publishedOn') FROM Learner_Journeys where Journey_Id = @journeyId)

CREATE TABLE #tmpJourneySkillDetails
(
	skillId INT,
	disprzSkillId INT,
	skillName NVARCHAR(MAX),
	journeyId INT
)

CREATE TABLE #tmpUserSkillDetails
(
	skillId INT,
	userId INT,
	timeSpent decimal(18,2),
	targetLearningHours decimal(18,2),
	userStatus NVARCHAR(100),
	currentSkillScore decimal(18,2),
	initialSkillScore decimal(18,2),
	totalCompletedLearningHoursOnModules  decimal(18,2),
	totalCompletedLearningHoursOnArtefacts  decimal(18,2)
)

CREATE TABLE #tblFilteredUserIds
(
User_Id INT
)

insert into #tblFilteredUserIds
exec FilterUserIds null,null,null,null,null,@adminUserId,null,null,null,null,null,null,@journeyId,@includeInactiveUsers,null,null

DECLARE @usersCount INT = (SELECT Count(1) FROM #tblFilteredUserIds)

DECLARE @query NVARCHAR(MAX);

DECLARE @totalCount INT = 0;

SET @query = N'INSERT INTO #tmpJourneySkillDetails
SELECT 
s.Skill_Id,
s.Disprz_Skill_Id,
s.Skill_Name,
'+CAST(@journeyId as nvarchar(20))+'
FROM
Journey_Skills_Plan jsp
INNER JOIN Skills s on jsp.Skill_Id = s.Skill_ID
WHERE jsp.Journey_Id = '+CAST(@journeyId as nvarchar(20))
+
CASE WHEN @searchText IS NOT NULL OR @searchText <> ''
THEN
' and s.Skill_Name like(''%'+@searchText+'%'')'
ELSE 
''
END
+
case when @isReport = 0 AND  @isPaginated = 1
then
'
order by s.Skill_Name
OFFSET '+cast(@offSet as varchar(20))+' ROWS 
FETCH NEXT '+cast(@fetchCount as varchar(20))+' ROWS ONLY
'
else '' end

EXEC(@Query)

SET @totalCount = (SELECT COUNT(1) FROM Journey_Skills_Plan WHERE Journey_Id = @journeyId)

INSERT INTO #tmpUserSkillDetails
SELECT
jsp.skillId,
ju.User_Id,
dbo.GetLearningHoursCompletedOnSkillByLearner(ju.User_Id,jsp.skillId,@journeyLaunchedDate,1,1)/60,
jse.Target_Learning_Hours,
(
	CASE WHEN (jse.Target_Learning_Hours IS NULL OR jse.Target_Learning_Hours = 0)
	THEN
	'Completed'
	WHEN dbo.GetLearningHoursCompletedOnSkillByLearner(ju.User_Id,jsp.skillId,@journeyLaunchedDate,1,1) = 0
	THEN 
	'Not-Started'
	WHEN (dbo.GetLearningHoursCompletedOnSkillByLearner(ju.User_Id,jsp.skillId,@journeyLaunchedDate,1,1)/60) > jse.Target_Learning_Hours
	THEN 
	'Completed'
	ELSE 
	'In-Progress'
	END
),
ISNULL(suma.Current_Skill_Score, 0),
ISNULL(jse.Initial_Skill_Score, 0),
(dbo.GetLearningHoursCompletedOnSkillByLearner(ju.User_Id,jsp.skillId,@journeyLaunchedDate,1,0)/60),
(dbo.GetLearningHoursCompletedOnSkillByLearner(ju.User_Id,jsp.skillId,@journeyLaunchedDate,0,1)/60)
FROM
#tmpJourneySkillDetails jsp
INNER JOIN Journey_Users ju on ju.Journey_Id = jsp.journeyId
INNER JOIN #tblFilteredUserIds #tblFilteredUserIds on #tblFilteredUserIds.User_Id = ju.User_Id
INNER JOIN Journey_Skill_Enrollments jse on jsp.skillId = jse.Skill_Id and ju.User_Id = jse.User_Id and ju.Journey_Id = jse.Journey_Id
INNER JOIN Skill_Users_Mapping suma on jsp.skillId = suma.Skill_ID and ju.User_Id = suma.User_Id and suma.user_context_id=2

CREATE TABLE #tmpSkillAnalytics
(
	skillId INT,
	skillName NVARCHAR(MAX),
	disprzSkillId INT,
	avgSkillScore decimal(18,2),
	avgInitialSkillScore decimal(18,2),
	minSkillScore decimal(18,2),
	maxSkillScore decimal(18,2),
	overallCompletion decimal(18,2),
	usersMapped INT,
	completedUsersCount INT,
	inProgressUsersCount INT,
	notStartedUsersCount INT,
	totalCompletedLearningHrs decimal(18,2),
	totalTargetLearningHrs decimal(18,2),
	avgCompletedLearningHousOnModules decimal(18,2),
	avgCompletedLearningHousOnArtefacts decimal(18,2)

)

INSERT INTO #tmpSkillAnalytics
SELECT
tjsd.skillId,
tjsd.skillName,
tjsd.disprzSkillId,
CAST((
	SELECT AVG(currentSkillScore) FROM #tmpUserSkillDetails WHERE #tmpUserSkillDetails.skillId = tjsd.skillId
) as decimal(18,2)) as avgSkillScore,
CAST((
	SELECT AVG(initialSkillScore) FROM #tmpUserSkillDetails WHERE #tmpUserSkillDetails.skillId = tjsd.skillId
) as decimal(18,2)) as avgInitialSkillScore,
(SELECT TOP(1) currentSkillScore  from #tmpUserSkillDetails WHERE #tmpUserSkillDetails.skillId = tjsd.skillId ORDER BY currentSkillScore) as minSkillScore,
(SELECT TOP(1) currentSkillScore  from #tmpUserSkillDetails WHERE #tmpUserSkillDetails.skillId = tjsd.skillId ORDER BY currentSkillScore DESC) as maxSkillScore,
(
CAST((CAST((select count(1) from #tmpUserSkillDetails where #tmpUserSkillDetails.skillId = tjsd.skillId and #tmpUserSkillDetails.userStatus = 'Completed')as decimal(18,2))/@usersCount) as decimal(18,2))*100
) as overallCompletion,
@usersCount as usersMapped,
(select count(1) from #tmpUserSkillDetails where #tmpUserSkillDetails.skillId = tjsd.skillId and #tmpUserSkillDetails.userStatus = 'Completed') as completedUsersCount,
(select count(1) from #tmpUserSkillDetails where #tmpUserSkillDetails.skillId = tjsd.skillId and #tmpUserSkillDetails.userStatus = 'In-Progress') as inProgressUsersCount,
(select count(1) from #tmpUserSkillDetails where #tmpUserSkillDetails.skillId = tjsd.skillId and #tmpUserSkillDetails.userStatus = 'Not-Started') as notStartedUsersCount,
(select SUM(timeSpent) from #tmpUserSkillDetails where #tmpUserSkillDetails.skillId = tjsd.skillId) as totalCompletedLearningHrs,
(select SUM(targetLearningHours) from #tmpUserSkillDetails where #tmpUserSkillDetails.skillId = tjsd.skillId) as totalTargetLearningHrs,
CAST((
	SELECT AVG(totalCompletedLearningHoursOnModules) FROM #tmpUserSkillDetails WHERE #tmpUserSkillDetails.skillId = tjsd.skillId
) as decimal(18,2)) as avgCompletedLearningHousOnModules,
CAST((
	SELECT AVG(totalCompletedLearningHoursOnArtefacts) FROM #tmpUserSkillDetails WHERE #tmpUserSkillDetails.skillId = tjsd.skillId
) as decimal(18,2)) as avgCompletedLearningHousOnArtefacts
FROM #tmpJourneySkillDetails tjsd

IF @isReport = 0
BEGIN
SET @query = 
N'
SELECT
'+CAST(@totalCount as NVARCHAR(20))+' as totalCount,
skillId,
skillName,
disprzSkillId,
IIF(ISNULL(avgSkillScore, 0) < 100, avgSkillScore, 100) as avgSkillScore,
IIF(ISNULL(avgInitialSkillScore, 0) < 100, avgInitialSkillScore, 100) as avgInitialSkillScore,
IIF(ISNULL(minSkillScore, 0) < 100, minSkillScore, 100) as minSkillScore,
IIF(ISNULL(maxSkillScore, 0) < 100, maxSkillScore, 100) as maxSkillScore,
overallCompletion,
usersMapped,
completedUsersCount,
inProgressUsersCount,
notStartedUsersCount,
CAST((totalCompletedLearningHrs/'+cast(@usersCount as nvarchar(100))+') as decimal(18,2)) as totalCompletedLearningHrs,
CAST((totalTargetLearningHrs/'+cast(@usersCount as nvarchar(100))+') as decimal(18,2)) as totalTargetLearningHrs,
avgCompletedLearningHousOnModules,
avgCompletedLearningHousOnArtefacts
FROM
#tmpSkillAnalytics
ORDER BY '+  CASE WHEN @orderBy IS NULL THEN 'skillName' ELSE @orderBy END +' '+ 
CASE WHEN @orderBy IS NULL THEN 'ASC' ELSE @orderBy END
END
ELSE
BEGIN
DECLARE @skillTerminology_1 VARCHAR(300) = (select SingularForm from Terminology_View where ItemIdentifier = 'term_skill_short' and Language = 'en')
DECLARE @moduleTerminology_n VARCHAR(300) = (select PluralForm from Terminology_View where ItemIdentifier = 'term_module' and Language = 'en')
DECLARE @artefactTerminology_n VARCHAR(300) = (select PluralForm from Terminology_View where ItemIdentifier = 'term_artefact' and Language = 'en')

SET @query = 
N'
SELECT
skillName as ['+@skillTerminology_1+' Name],
IIF(ISNULL(avgSkillScore, 0) < 100, avgSkillScore, 100) as ['+@skillTerminology_1+' Score(Avg.)],
IIF(ISNULL(minSkillScore, 0) < 100, minSkillScore, 100) as ['+@skillTerminology_1+' Score(Min.)],
IIF(ISNULL(maxSkillScore, 0) < 100, maxSkillScore, 100) as ['+@skillTerminology_1+' Score(Max.)],
overallCompletion as [% Overall Completion],
usersMapped as [Users Mapped],
completedUsersCount as [# Users-Learning completed],
inProgressUsersCount as [# Users-Learning in-progress],
notStartedUsersCount as [# Users-Learning not started],
CAST((totalTargetLearningHrs/'+cast(@usersCount as nvarchar(100))+') as decimal(18,2)) as [Avg. Recommended learning hrs],
CAST((totalCompletedLearningHrs/'+cast(@usersCount as nvarchar(100))+') as decimal(18,2)) as [Avg. Completed learning hrs],
avgCompletedLearningHousOnModules as  [Avg. Learning Hours Spent on '+@moduleTerminology_n+'],
avgCompletedLearningHousOnArtefacts as  [Avg. Learning Hours Spent on '+@artefactTerminology_n+']
FROM
#tmpSkillAnalytics
ORDER BY '+  CASE WHEN @orderBy IS NULL THEN 'skillName' ELSE @orderBy END +' '+ 
CASE WHEN @orderBy IS NULL THEN 'ASC' ELSE @orderBy END
END

EXEC(@query)

END
GO
---- End of Script 13


SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

CREATE OR ALTER PROCEDURE [dbo].[GetBatchDetailListForLearner]
(
    @userId INT = 0,
	@moduleId INT,
	@fetchCount INT = 10,
	@offset INT = 0,
	@filter INT  = 1, -- 1 - ALL 2 - Enrolled Modules
	@sortOrder NVARCHAR(10) = 'asc',
	@batchIds nvarchar(max),
	@sortColumn nvarchar(max) = 'batchStartDate',
	@includeCompletedBatch BIT = 1,
	@searchText NVARCHAR(MAX) = NULL
)
AS

BEGIN
--declare @userId INT = 274249
--declare	@moduleId INT = 24481
--declare	@fetchCount INT = 10
--declare	@offset INT = 0
--declare	@filter INT  = 1 -- 1 - ALL 2 - Enrolled Modules
--declare	@sortOrder NVARCHAR(10) = 'asc'
--declare	@batchIds nvarchar(max) = null
--declare	@sortColumn nvarchar(max) = 'batchName'

--DROP TABLE IF EXISTS #userBatches
--DROP TABLE IF EXISTS #batchesList
--DROP TABLE IF EXISTS #tblfilterBatches
--DROP TABLE IF EXISTS #approvalRules

DECLARE @Query NVARCHAR(MAX);
DECLARE @totalCountQuery NVARCHAR(MAX);
DECLARE @audiencesQuery NVARCHAR(MAX);

SET @audiencesQuery = '';


CREATE TABLE #userBatches
(
	batchId INT
)

CREATE TABLE #batchesList
(
	batchId INT,
	batchName NVARCHAR(MAX),
	batchStartDate DATETIME,
	batchEndDate DATETIME,
	batchMetaData NVARCHAR(MAX),
	batchStatus INT,
	batchAuthorId INT,
	moduleId INT,
	batchSessionsJson NVARCHAR(MAX),
	batchAttachmentsJson NVARCHAR(MAX)
)

create table #approvalRules
(
	minThreshold int,
	maxThreshold int, 
	levels int
)

Declare @isBatchFilter bit = 0
IF @batchIds is not null
BEGIN
	CREATE TABLE #tblfilterBatches
	(
		batchId INT
	)
	INSERT INTO #tblfilterBatches
	Select value From string_split(@batchIds,',')

	IF EXISTS(Select batchId From #tblfilterBatches)
		SET @isBatchFilter = Cast(1 as bit)
END

IF(@filter = 2 OR @includeCompletedBatch = 0)
BEGIN
	INSERT INTO #userBatches
		SELECT batchId from Module_Audiences
		cross apply 
		(
			select Audience_Batch_Id as batchId

			UNION ALL

			SELECT batchId from openjson(Audience_metadata,'$.additionalBatches')
			with (
				batchId INT '$.batchId'
			)
		) mbt
		WHERE Module_ID = @moduleId AND User_Id = @userId
END

	
	SET @totalCountQuery = 'SELECT count(1)
	from Module_Batches mb
	'+ IIF((@filter = 2), ' JOIN #userBatches on mb.Batch_Id = #userBatches.batchId ','') +'
	' + IIF(@includeCompletedBatch = 0 AND @filter <> 2, ' LEFT JOIN #userBatches on mb.Batch_Id = #userBatches.batchId ', '') + '
	'+IIF(@isBatchFilter = 1, 'INNER JOIN #tblfilterBatches on mb.Batch_Id = #tblfilterBatches.batchId','')+'
	WHERE mb.Batch_Status <> 1 
	' + IIF(@includeCompletedBatch = 0 AND @filter <> 2, ' AND (mb.Batch_Id = #userBatches.batchId OR mb.Batch_Status <> 3) ', '') + ' 
	AND mb.Module_Id = '+ CAST(@moduleId as NVARCHAR(100))  +
	CASE WHEN @searchText IS NOT NULL OR @searchText <> ''
	THEN
	' and mb.Batch_Name like(''%'+@searchText+'%'')'
	ELSE 
	''
	END

	EXEC(@totalCountQuery);

	SET @Query = 'SELECT 
	mb.Batch_Id as batchId,
	mb.Batch_Name as batchName,
	mb.Batch_Start_Date as batchStartDate,
	mb.Batch_End_Date as batchEndDate,
	mb.Batch_MetaData as batchMetaData,
	mb.Batch_Status as batchStatus,
	u.User_Id as batchAuthorId,
	mb.Module_Id as moduleId,
	(
		SELECT Batch_Id as batchId, Module_Id as moduleId,Module_SessionRecord_Id as moduleSessionRecordId,Session_Start_Date as sessionStartDate, Session_End_Date as sessionEndDate,Session_Name as sessionName,Session_metadata as Session_metadata from Batch_Sessions WHERE Batch_Id = mb.Batch_Id FOR JSON path
	) as batchSessionsJson,
	(
		SELECT fa.Orginal_File_Url as fileUrl, fa.Attachment_Id as attachmentId
			FROM File_Attachments as fa
			WHERE ( fa.Attachment_Context_Id = mb.Module_Id AND fa.Attachment_Context_Type = 8 )
				OR ( fa.Attachment_Context_Id = mb.Batch_Id AND fa.Attachment_Context_Type = 7 )
			FOR JSON PATH
	) as batchAttachmentsJson
	from Module_Batches mb
	JOIN Users u on mb.Created_By = u.User_Id
	'+ IIF((@filter = 2), ' JOIN #userBatches on mb.Batch_Id = #userBatches.batchId ','') +'
	' + IIF(@includeCompletedBatch = 0 AND @filter <> 2, ' LEFT JOIN #userBatches on mb.Batch_Id = #userBatches.batchId ', '') + '
	'+IIF(@isBatchFilter = 1, 'INNER JOIN #tblfilterBatches on mb.Batch_Id = #tblfilterBatches.batchId','')+'
	WHERE mb.Batch_Status <> 1 
	' + IIF(@includeCompletedBatch = 0 AND @filter <> 2, ' AND (mb.Batch_Id = #userBatches.batchId OR mb.Batch_Status <> 3) ', '') + '
	AND mb.Module_Id = '+ CAST(@moduleId as NVARCHAR(100)) +
	+
	CASE WHEN @searchText IS NOT NULL OR @searchText <> ''
	THEN
	' and mb.Batch_Name like(''%'+@searchText+'%'')'
	ELSE 
	''
	END
	+
	' ORDER BY '+	
	  CASE
        WHEN  @sortColumn = 'batchName' THEN 'mb.Batch_Name' 
		WHEN  @sortColumn = 'batchStartDate' THEN 'mb.Batch_Start_Date'
        WHEN @sortColumn = 'batchEndDate' THEN 'mb.Batch_End_Date'
        ELSE 'mb.Batch_Id' 
		END+' 
	   '+ @sortOrder +
	' OFFSET '+CAST(@offset as NVARCHAR(100)) +' ROWS FETCH NEXT '+CAST(@fetchCount as NVARCHAR(100)) +' ROWS ONLY'

	INSERT INTO #batchesList
			EXEC(@Query);

	SET @audiencesQuery= 'select distinct ma.User_id as participantId,
	Audience_Metadata as metaInfo,
	Email as emailId,
	Display_Name as participantName,
	ma.Module_ID as moduleId,
	ma.Participation_Log as participationLog,
	u.User_Name as userName,
	ma.Published_On as enrolledDate,
	u.First_Name as FirstName,
	u.Last_Name as LastName,
	ma.User_Id as userId
	from Module_Audiences ma
	cross apply
	(
		select ma.Audience_Batch_Id as batchId
		union all
		select batchId from openjson(ma.Audience_Metadata,''$.additionalBatches'')
		with
		(
			batchId INT ''$.batchId''
		)
	) bat
	JOIN Users u on ma.User_Id = u.User_Id
	JOIN #batchesList on bat.batchId = #batchesList.batchId
	WHERE ma.Module_ID ='+ CAST(@moduleId as NVARCHAR(100))

select batchId,
	batchName,
	batchStartDate,
	batchEndDate,
	batchMetaData,
	batchStatus,
	Users.Display_Name as batchAuthorName,
	moduleId,
	batchSessionsJson,
	batchAttachmentsJson from #batchesList INNER JOIN Users ON #batchesList.batchAuthorId = Users.User_Id
EXEC(@audiencesQuery);

insert into #approvalRules
	select minThreshold, maxThreshold, levels   from Application_Settings 
		cross apply openjson(JSON_QUERY(Setting_Value, '$.classroomModuleConfig.approvalRules'))
		with (
			minThreshold int,
			maxThreshold int,
			levels int
		)
		where Setting_Id = 44

;WITH cteIltRequestLog AS
(
   SELECT top 1 *
   FROM ILT_Request_Log where User_Id = @userId ORDER BY Updated_On DESC
)


select mb.BatchId,
	min(IIF(Event_Type = 1 or (Event_Type = 2 and cte.Level < a.levels), 1, 0)) as isApprovalPending
	from #batchesList mb
	join #approvalRules a on 
	(JSON_VALUE(batchMetaData, '$.costperlearner') >= a.minThreshold and JSON_VALUE(batchMetaData, '$.costperlearner') <= a.maxThreshold)
	left join cteIltRequestLog cte
	on cte.Batch_Id = mb.BatchId
	where mb.ModuleId = @moduleId
	and cte.User_Id is not null
	group by mb.batchId
END
GO
---- End of Script 14


SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

CREATE OR ALTER PROCEDURE [dbo].[GetContentProvidersForUser]
	@userId INT
AS
BEGIN
	
	DECLARE @UDF_ENTITY_TYPE__CONTENT_PROVIDERS INT = 4;
	DECLARE @APPLICATION_SETTINGS__CLIENT_ENTITLEMENTS INT = 33;

	DECLARE @isContentPermissionsEnabled BIT = 0
	SELECT @isContentPermissionsEnabled = 
		CAST(ISNULL(JSON_VALUE(Setting_Value, '$.webEntitlements.isContentPermissionsEnabled'), 0) AS BIT) 
	FROM Application_Settings 
	WHERE Setting_Id = @APPLICATION_SETTINGS__CLIENT_ENTITLEMENTS

	SELECT @isContentPermissionsEnabled

	IF @isContentPermissionsEnabled = 1
	BEGIN
		DECLARE @query VARCHAR(MAX)
		SELECT 
			@query = '  SELECT JSON_QUERY(cpp.Mooc_Access, ''$.providerIds'') as moocPartnerIds, JSON_QUERY(cpp.Artifact_Access, ''$.types'') as artifactTypes 
						FROM 
						('+
							STRING_AGG
								(
								CAST('
								SELECT DISTINCT
									CASE  WHEN '+contentPermissionSettings.whereCondition+' THEN '+CAST(ruleId AS VARCHAR(15))+' END AS ruleId     
								FROM 
									UDF_Summary 
								WHERE User_Id = '+ CAST(@userId AS VARCHAR(15)) +'' AS VARCHAR(MAX)), 
								' UNION '
								)
						+') p
						JOIN Content_Provider_Permissions cpp ON p.ruleId = cpp.Rule_Id
					'
		FROM
			(
				SELECT
					rules.ruleId,
					STRING_AGG(udfName+' IN '+ udfValue, ' AND ') AS whereCondition
				FROM	
				(
					SELECT 
						cpp.Rule_Id as ruleId, 
						'Field_Value_'+CAST(eudfa.Field_Id AS VARCHAR(15)) AS udfName, 
						'('+STRING_AGG(''''+CAST(eudfa.List_Item_Id AS VARCHAR(15))+'''', ',')+')'  AS udfValue
					FROM 
						Content_Provider_Permissions cpp
					JOIN Entity_User_Defined_Field_Associations eudfa ON eudfa.Context_Id = cpp.Rule_Id
					WHERE 
						eudfa.Context_Type = @UDF_ENTITY_TYPE__CONTENT_PROVIDERS
					GROUP BY cpp.Rule_Id, 'Field_Value_'+CAST(eudfa.Field_Id AS VARCHAR(15))
				) rules
				GROUP BY rules.ruleId
			) contentPermissionSettings
		
		SET @query = ISNULL(@query, ' SELECT JSON_QUERY(''["0"]'') as moocPartnerIds, JSON_QUERY(''[]'') as artifactTypes ')
		
		EXEC(@query)
	END

END
GO
---- End of Script 15


SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO

CREATE OR ALTER  PROCEDURE [dbo].[DeleteUsers]    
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

      DELETE FROM Journey_User_Summary WHERE Journey_Id IN (SELECT Journey_Id FROM Learner_Journeys WHERE Created_By IN (SELECT UserId FROM @tblUserIds));      
      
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

    EXEC InsertToDeletedTable 'User_Sessions_Archived',@whereConditionForUser_Id;      
    DELETE FROM User_Sessions_Archived WHERE User_Id IN (SELECT UserId FROM @tblUserIds);   
      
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

    DELETE FROM Journey_User_Summary WHERE User_Id IN (SELECT UserId FROM @tblUserIds);  
  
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

    DELETE FROM Live_Session_To_Entity_Module_Audiences WHERE User_Id IN (SELECT UserId FROM @tblUserIds);
     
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
  
 -----OJT TABLES---  
DELETE FROM OJT_Attempts where Evaluatee_Id in (SELECT UserId FROM @tblUserIds);   
DELETE FROM OJT_Audience_Summary Where Audience_User_Id in (SELECT UserId FROM @tblUserIds);   
Delete from OJT_Durations where Evaluatee_Id in (SELECT UserId FROM @tblUserIds);   
  
-------------OJT Tables ends-------  
  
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
 where Evaluation_Type in (2,5) and Evaluatee_User_Id  IN (SELECT UserId FROM @tblUserIds);  
    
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
 where Evaluation_Type in (2,5) and Evaluatee_User_Id  IN (SELECT UserId FROM @tblUserIds);    
  
    
 --- Evaluations Delete End      
  
    DELETE FROM Leaderboard_Redemption_Log WHERE User_Id IN (SELECT UserId FROM @tblUserIds);   

    -- Proctored Tables
    DELETE FROM User_FacialImage WHERE User_Id IN (SELECT UserId FROM @tblUserIds);
	
	-- User Skill Proficiency Table
	DELETE FROM User_Skill_Progress WHERE User_Id IN (SELECT UserId FROM @tblUserIds);

	
	-- User Career Progression Table
	DELETE FROM User_career_progression WHERE User_Id IN (SELECT UserId FROM @tblUserIds);	


   -- Artifact_Audiences Table
   EXEC InsertToDeletedTable 'Artifact_Audiences',@whereConditionForUser_Id;      
	DELETE FROM Artifact_Audiences WHERE User_Id IN (SELECT UserId FROM @tblUserIds);	
  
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
---- End of Script 16


GO

--DECLARE @moduleId INT , @userId INT
 
DROP TABLE IF EXISTS #tblModulesToCorrectData
SELECT 
	M.Module_ID AS moduleId,
	Q.Quiz_ID AS activityId,
	QP.Participant_User_Id as user_id,
	ISNULL(CAST(JSON_VALUE(Quiz_Metadata, '$.allowedDuration')as bigint),0) * 60 * 1000 AS quizTimeLimitInMins,
	QP.Timespent as timeSpentInTable
	INTO #tblModulesToCorrectData
	FROM Modules M
	JOIN Module_Activities_Mapping MAM ON MAM.Module_ID = M.Module_Id
	JOIN Quizzes Q ON Q.Quiz_ID = MAM.Activity_ID
	JOIN Quiz_Participants QP on QP.Quiz_ID = Q.Quiz_ID
	WHERE ISJSON(Q.Quiz_Metadata) = 1 
		  AND Quiz_Metadata IS NOT NULL
		  AND JSON_VALUE(Quiz_Metadata, '$.allowedDuration') > 0
		  AND M.Module_Type = 1
		  AND QP.Timespent  > ISNULL(CAST(JSON_VALUE(Quiz_Metadata, '$.allowedDuration')as bigint),0) * 60 * 1000 

UPDATE   QP SET QP.Timespent = tblMTCD.quizTimeLimitInMins
FROM Quiz_Participants QP
JOIN #tblModulesToCorrectData tblMTCD on tblMTCD.activityId = QP.Quiz_ID AND tblMTCD.user_id = QP.Participant_User_Id


DROP TABLE IF EXISTS #tblFinalizedTimeSpent

CREATE TABLE #tblFinalizedTimeSpent 
(
Module_Id INT,
User_Id INT,
Accessed_Activities_Count INT,
Activities_Total_Time_Spent_Mins INT
)


DECLARE @tblModuleActivityIds TABLE(Module_Id INT,Activity_Id INT, Is_Mandatory BIT,groupId varchar(100));
	INSERT INTO @tblModuleActivityIds
	SELECT  DISTINCT   MAP.Module_ID, MAP.Activity_ID, ACT.Is_Mandatory,JSON_VALUE(Mapping_Meta_Data,'$.groupId') as groupId
	FROM        Module_Activities_Mapping MAP
	INNER JOIN  Activities ACT ON ACT.Activity_ID = MAP.Activity_ID
	JOIN #tblModulesToCorrectData on #tblModulesToCorrectData.moduleId  = MAP.Module_ID;
	
		INSERT INTO #tblFinalizedTimeSpent
			SELECT	
			IDS.Module_Id,
			ANALS.User_Id,
			COUNT(DISTINCT IDS.groupId) AS Accessed_Activities_Count,
			CASE
				WHEN SUM(COALESCE(QP.Timespent/1000, ANALS.timeDiff)) / 60 = 0 THEN 1
				ELSE SUM(COALESCE(QP.Timespent/1000, ANALS.timeDiff)) / 60
			END AS Activities_Total_Time_Spent_Mins
		FROM @tblModuleActivityIds IDS  
		JOIN (
			SELECT 
				ANALS.User_Id,
				ANALS.Activity_Id,
				SUM(DATEDIFF(SECOND, Start_Time, End_Time)) AS timeDiff,
				MIN(Start_Time) as Started_On,
				MAX(Start_Time) as Last_Accessed_On
			FROM Learner_Activity_Analytics ANALS
			GROUP BY ANALS.User_Id, ANALS.Activity_Id
		) ANALS ON IDS.Activity_Id = ANALS.Activity_Id
		LEFT JOIN Quiz_Participants QP ON QP.Quiz_ID = ANALS.Activity_Id AND QP.Participant_User_Id = ANALS.User_Id
		GROUP BY IDS.Module_Id,ANALS.User_Id


	UPDATE   MA SET MA.Cumulative_Time_Spent = fts.Activities_Total_Time_Spent_Mins
	FROM Module_Audiences MA
	JOIN #tblModulesToCorrectData on #tblModulesToCorrectData.moduleId =  MA.Module_ID AND #tblModulesToCorrectData.user_id = MA.User_Id
	JOIN #tblFinalizedTimeSpent fts on fts.Module_Id = #tblModulesToCorrectData.moduleId AND fts.User_Id = #tblModulesToCorrectData.user_id
	
GO
---- End of Script 17


ALTER TABLE Quiz_participants
ADD CONSTRAINT UK_Quiz_Participants UNIQUE (Quiz_Id,Participant_User_Id);
GO

ALTER TABLE Quiz_Participants_Past_Attempts
ADD CONSTRAINT UK_Quiz_Participants_Past_Attempts UNIQUE (Quiz_Id,Participant_User_Id,Attempt_Number);
GO

ALTER TABLE Quiz_Participant_Answers
ADD CONSTRAINT UK_Quiz_Participant_Answers UNIQUE (Quiz_Id,Question_No,Participant_User_Id);
GO

ALTER TABLE Quiz_Participant_Answers_Past_Attempts
ADD CONSTRAINT UK_Quiz_Participant_Answers_Past_Attempts UNIQUE (Quiz_Id,Question_No,Participant_User_Id,Attempt_Number);
GO
---- End of Script 18


UPDATE Application_Settings
SET Setting_Value = JSON_MODIFY(Setting_Value,'$.liveModuleConfig.isByPassLobbyEnabled',CAST(0 as BIT))
WHERE Setting_Id = 44
GO
---- End of Script 19


GO

-- UPDATE BuzzPosts TABLE
-- Drop the default constraint
ALTER TABLE BuzzPosts
DROP CONSTRAINT DF_BuzzPosts_BuzzPost_MetaData;

-- Alter the column data type
ALTER TABLE BuzzPosts
ALTER COLUMN BuzzPost_MetaData NVARCHAR(MAX) NOT NULL;

-- Recreate the default constraint
ALTER TABLE BuzzPosts
ADD CONSTRAINT DF_BuzzPosts_BuzzPost_MetaData DEFAULT ('') FOR BuzzPost_MetaData;
GO

-- UPDATE BuzzPosts_DELETED TABLE
-- Drop the default constraint
ALTER TABLE BuzzPosts_DELETED
DROP CONSTRAINT DF_BuzzPosts_DELETED_BuzzPost_MetaData;

-- Alter the column data type
ALTER TABLE BuzzPosts_DELETED
ALTER COLUMN BuzzPost_MetaData NVARCHAR(MAX) NOT NULL;

-- Recreate the default constraint
ALTER TABLE BuzzPosts_DELETED
ADD CONSTRAINT DF_BuzzPosts_DELETED_BuzzPost_MetaData DEFAULT ('') FOR BuzzPost_MetaData;
GO
---- End of Script 20


IF (SELECT CAST(JSON_VALUE(Setting_Value, '$.ipRestrictedForLogin') AS NVARCHAR(max)) FROM Application_settings WHERE Setting_Id = 41) IS NULL
BEGIN
    UPDATE Application_settings set Setting_Value = JSON_MODIFY(Setting_Value,'$."ipRestrictedForLogin"', CAST(0 as BIT)) where Setting_Id=41
END
ELSE 
    PRINT 'Setting already present under Setting_Id = 41';
GO
---- End of Script 21

Update Application_Settings
    SET Setting_Value = JSON_MODIFY(Setting_Value,'$.classroomModuleConfig.bulkCreateAllowed',CAST(0 AS BIT))
        WHERE Setting_Id = 44
GO

Update Application_Settings
    SET Setting_Value = JSON_MODIFY(Setting_Value,'$.classroomModuleConfig.bulkCreateFeatureBeta',CAST(1 AS BIT))
        WHERE Setting_Id = 44
GO

---- End of Script 22
