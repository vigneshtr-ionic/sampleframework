

/****** Object:  StoredProcedure [dbo].[GetFlashCardAnalyticsByUsers]    Script Date: 1/30/2020 2:42:45 PM ******/
DROP PROCEDURE [dbo].[GetFlashCardAnalyticsByUsers]
GO
/****** Object:  StoredProcedure [dbo].[GetFlashCardAnalyticsByUsers]    Script Date: 1/30/2020 2:42:45 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

--DIS-3523 END;



--Below Procedure is for get Flahcard analytics for users,along with their UDF's.
--By Amrit
CREATE     procedure [dbo].[GetFlashCardAnalyticsByUsers]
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
SET @searchQuery = 'WHERE  ( [User Full Name] like ''%' + @searchString + '%'' or [User Name] like ''%' + @searchString + '%'' or [User Email] like ''%' + @searchString + '%'' ) '
else 
SET @searchQuery = '';


CREATE TABLE #tblActivityIds
(
	Activity_Id INT
);

INSERT INTO #tblActivityIds
   SELECT Value from string_split(@activityIds,',');

SET @searchString = RTRIM(LTRIM(ISNULL(@searchString, '')))

SELECT @ColumnName= ISNULL(@ColumnName + ',','') 
       + QUOTENAME(Field_Name)
FROM (SELECT DISTINCT Field_Name,Field_Id FROM Organisation_Meta_Data_Definitions) AS columnNames;


SELECT @ColumnName2= ISNULL(@ColumnName2 + ',','') 
       + columnName
FROM (SELECT Field_Id, case when Field_Type = 'String' then 'Field_Value_' + cast(Field_ID as varchar(10)) else 'List_Item_Value_' + cast(Field_ID as varchar(10)) end + ' as [' + Field_Name + ']' as columnName FROM Organisation_Meta_Data_Definitions) AS columnNames




SELECT @TableColumns= ISNULL(@TableColumns + ',','') 
       + columnName
FROM (SELECT DISTINCT QUOTENAME(Field_Name) + ' VARCHAR(1000)' as columnName,Field_Id FROM Organisation_Meta_Data_Definitions) AS columnNames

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


CREATE TABLE #tblUserIds
	(
		UserId INT
	)

	INSERT INTO #tblUserIds
	SELECT User_Id FROM Module_Audiences WHERE User_Id in (SELECT User_Id FROM dbo.GetAllowedUserIdsForAdminAccess(@adminUserId))

	IF NOT EXISTS (SELECT 1 FROM #tblUserIds)
	BEGIN
		INSERT INTO #tblUserIds
		Select User_Id
		from FlashCard_Analytics_By_User_View 
		JOIN #tblActivityIds on FlashCard_Analytics_By_User_View.Activity_Id = #tblActivityIds.Activity_Id
	END

CREATE TABLE #tmpUserAnalytics (
User_Full_Name NVARCHAR(MAX),
Started_On Datetime,
Completed_On Datetime,
Total_Time_Spent bigint,
Score bigint,
Activity_Id int,
User_Id int
)

if @limit != -1
SET @OffSetQuery = ' OFFSET '+cast(@offset as varchar(20))+' ROWS FETCH NEXT '+cast(@limit as varchar(20))+' ROWS ONLY'
else 
SET @OffSetQuery = ''

if @searchString != ''
SET @searchQuery = ' WHERE  ( [User_Full_Name] like ''%' + @searchString + '%'' ) '
else 
SET @searchQuery = '';

SET @Query = N'SET @totalCount  = (select  COUNT(DISTINCT tu.UserId) from  #tblUserIds as tu join FlashCard_Analytics_By_User_View as u  on tu.UserId = u.User_Id '+ @searchQuery+')'

EXEC sp_executesql @Query,N'@totalCount int out',@totalCount out;


SET @Query=N'
insert into #tmpUserAnalytics
Select User_Full_Name,Started_On,Completed_On,Total_Time_Spent,Score,FlashCard_Analytics_By_User_View.Activity_Id,User_Id
from FlashCard_Analytics_By_User_View 
JOIN #tblActivityIds on FlashCard_Analytics_By_User_View.Activity_Id = #tblActivityIds.Activity_Id
JOIN #tblUserIds on FlashCard_Analytics_By_User_View.User_Id = #tblUserIds.UserId'
+@searchQuery
+' order by User_Full_Name' +@OffSetQuery
EXEC(@Query)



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
join #tmpUserAnalytics tua on Users.User_Id=tua.User_Id
left join UDF_Summary on Users.User_Id = UDF_Summary.User_Id
order by(ISNULL(First_Name,'''') + '' '' + ISNULL(Last_Name,''''))
'
EXEC(@Query)

SEt @Query = 
N'
select 
tud.[User Name] as userName,
tud.[User Full Name] as userFullName,
tud.[User Email] as userEmail,
tud.[Mobile Number],
tua.Started_On as startedOn,
tua.Completed_On as completedOn,
tua.Total_Time_Spent as timeSpent,
tua.Score as score,
tua.Activity_Id,
JSON_VALUE(mam.Mapping_Meta_Data,''$.contentLanguage'') as language,
tud.Status as userStatus,
' + @ColumnName + '
from 
#tmpUserAnalytics as tua
INNER JOIN Module_Activities_Mapping mam on tua.Activity_Id = mam.Activity_Id
join #tblUserDetails as tud  on tua.User_Id = tud.User_Id '+@searchQuery
+' order by tud.[User Full Name]'

EXEC (@Query)

END
GO
---- End of Script 1


/****** Object:  StoredProcedure [dbo].[InsertActivityUsageRecordsForModuleUser]    Script Date: 6/9/2020 12:09:21 PM ******/
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO

CREATE OR ALTER   PROCEDURE [dbo].[MarkModuleCompletionForUser]
@ModuleId INT,
@UserId INT,
@completionDate DateTime = NULL
AS
BEGIN
DECLARE @ActivityId INT;
DECLARE @ActivityCount INT = 0;
DECLARE @CompletedOn DATETIME = ISNULL(@completionDate,GETUTCDATE());
DECLARE @totalEstimatedDurationForActivities INT = 0;

DECLARE db_cursor CURSOR FOR
SELECT Activity_ID
FROM Module_Activities_Mapping
WHERE Module_ID = @ModuleId;

OPEN db_cursor  
FETCH NEXT FROM db_cursor INTO @ActivityId  

WHILE @@FETCH_STATUS = 0  
BEGIN  

DECLARE @AccessedOn DATETIME;
DECLARE @StartTime DATETIME;
DECLARE @estimatedDuration INT;

SET @estimatedDuration = (Select top 1 Estimated_Duration from Activities where Activity_ID = @ActivityId);

SET @totalEstimatedDurationForActivities = @totalEstimatedDurationForActivities + @estimatedDuration;

SET @AccessedOn = ISNULL(@completionDate,GETUTCDATE());
SET @StartTime = DATEADD(SECOND, -@estimatedDuration, @AccessedOn);
-- Insert into Learner_Activity_Analytics
INSERT INTO [dbo].[Learner_Activity_Analytics]
  ([User_Id]
  ,[Activity_Id]
  ,[Start_Time]
  ,[End_Time]
  ,[Meta_Data]
  ,[Updated_On]
  ,[Is_Accessed_Online])
VALUES
  (@UserId
  ,@ActivityId
  ,@StartTime
  ,@AccessedOn
  ,''
  ,@AccessedOn
  ,1);

-- Insert into Learner_Activity_Completion
INSERT INTO [dbo].[Learner_Activity_Completion]
  ([Activity_Id]
  ,[User_Id]
  ,[Completion_Metadata]
  ,[Is_Complete]
  ,[Completed_On]
  ,[Cumulative_Time_Spent]
  ,[Updated_On])
VALUES
  (@ActivityId
  ,@UserId
  ,''
  ,1
  ,@CompletedOn
  ,0
  ,GETUTCDATE());
 
 FETCH NEXT FROM db_cursor INTO @ActivityId  
END

CLOSE db_cursor  
DEALLOCATE db_cursor

Update Module_Audiences set Is_Complete = 1, Updated_On = GETUTCDATE() , Completed_On = @CompletedOn, Completion_Percentage = 100, Cumulative_Time_Spent = (@totalEstimatedDurationForActivities / 60),  Audience_Metadata = JSON_MODIFY(Audience_Metadata, '$.isTrainerCompletion', CAST(1 AS BIT)) where Module_Id = @ModuleId AND User_Id = @UserId

END
GO
---- End of Script 2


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
	@userIds NVARCHAR(MAX) = null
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

DECLARE @Query AS NVARCHAR(MAX)
DECLARE @iltDetailsQuery NVARCHAR(MAX) = ''
DECLARE @iltActivityDetailsQuery NVARCHAR(MAX) = ''
DECLARE @batchDetailsQuery NVARCHAR(MAX) = ''
DECLARE @OrderByQuery AS NVARCHAR(MAX) = ''
DECLARE @moduleAudienceFilter NVARCHAR(MAX) = ''
DECLARE @timeZone VARCHAR(50) = (select Setting_Value from Application_Settings where Setting_Id = 13)
DECLARE @fullDayHours DECIMAL = 8;
DECLARE @dateType NVARCHAR(30)

SET @fullDayHours = (select cast(JSON_Value(Setting_Value,'$.classroomModuleConfig.fullDayHours') as DECIMAL) from Application_Settings where Setting_Id = 44 and Setting_Value is not null and Setting_Value <> '' and ISJSON(Setting_Value) > 0)
DECLARE @displayTime BIT = (Select JSON_VALUE(Setting_Value, '$.clientDefaults.displayTimeInCompletionReport')  from Application_Settings where Setting_Id = 42);

DECLARE @UdfSummaryColumnName AS NVARCHAR(MAX)
DECLARE @ModuleAttributes AS NVARCHAR(MAX)

DECLARE @ManagerColumnName AS NVARCHAR(MAX)
DECLARE @ManagerColumnUserName AS NVARCHAR(MAX)
DECLARE @ManagerTableColumns AS NVARCHAR(MAX)
DECLARE @SelectColumns NVARCHAR(MAX) 

DECLARE @enableSessionsForBatches BIT
DECLARE @externalTrainingEnabled BIT
DECLARE @displayProgramCategory BIT = 0
DECLARE @isClassroomModulesExists BIT = 0;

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
exec FilterUserIds @udfFilterJson,@managerId,@managerTypeId,@fetchNestedReportees,@userId,@adminUserId,@firstName,@lastName,@userName,@email,@userContexts,@userStatus,@journeyId,@includeInActiveUsers,@searchText,@journeyIds,null,@userIds

insert into #tblFilteredModuleIds
exec FilterModuleIds @programId,@skillId,@moduleId,@moduleType,@partnerId,@moduleIds,@journeyId,@journeyIds,@primaryTags,@secondaryTags

IF EXISTS (Select 1 from Modules m JOIN #tblFilteredModuleIds on m.Module_ID = #tblFilteredModuleIds.Module_Id 
WHERE m.Module_Type = 4)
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


IF(@isClassroomModulesExists = 1)
BEGIN
	INSERT INTO #tblUserBatches
	select ma.User_Id, ma.Module_Id,batchId,Batch_Status from 
	Module_Audiences ma	
	JOIN #tblFilteredModuleIds on ma.Module_ID = #tblFilteredModuleIds.Module_Id
	JOIN #tblFilteredUserIds on ma.User_Id = #tblFilteredUserIds.User_Id
	cross apply
		(
			select Audience_Batch_Id as batchId
			UNION ALL
			select batchId from
				openjson(Audience_metadata,'$.additionalBatches')
			with
			(
				batchId INT '$.batchId'
			)
		) mbt
		JOIN Module_Batches mb on ma.Module_ID = mb.Module_Id and mb.Batch_Id = batchId 
		WHERE mb.Batch_Status <> 1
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

DECLARE @ModuleAudiencesTable NVARCHAR(30) = 'Module_Audiences'

IF(@moduleId is null and @moduleIds is null)
BEGIN
	SET @ModuleAudiencesTable = 'Module_Audiences_Copy'
END

IF EXISTS (Select top 1 * from Program_Categories)
BEGIN
	SET @displayProgramCategory = 1
END

--The case statements inside the @SelectColumns is causing field name fetch issue while splitting only with comma. So add an extra space (', ') for seperating columns and avoid adding extra space inside inner case statement. The logic for UTIL_SplitString(@SelectColumns,', ') has been changed to split based on extra space.
SET @SelectColumns = N'
' + IIF(@fetchTotalCount = 1 and ISNULL(@isReport,0) = 0, 'TotalCount as ' + @aliasTotalCount + ', ','') + '
' + IIF(ISNULL(@isReport,0) = 0,' Users.User_Id as UserId, ','') + ' User_Name as ' + @aliasUserName + ', ' + IIF(@fetchCountByStatus = 1 and ISNULL(@isReport,0) = 0,' totalUserCount, completedCount, notStartedCount, inProgressCount, ','') + ' 
(First_Name + '' '' + Last_Name) as ' + @aliasUserDisplayName + ', Email, case when User_Status = 1 then ''Active'' when User_Status = 2 then ''Inactive'' when User_Status = 3 then ''Locked'' else ''Active'' end as ' + @aliasUserStatus + ', '
+ IIF(@fetchModuleSpecificDetails = 1 AND @fetchJourneySpecificDetails = 1,' Journey_Name as ' + @aliasJourneyName+', ','') +
+IIF(ISNULL(@isReport,0) = 0, ' Modules.Module_Id as ModuleId, ','') + ' Module_Name as ' + @aliasModuleName + ', ' 
+ ' (Select TOP 1 User_Name from Users where User_Id = Module_Author) as ' + @aliasModuleAuthorId + ', '
+ ' (
		SELECT TOP 1 (First_Name + '' '' + Last_Name) from Users
		WHERE User_Id = Module_Author
	)  as ' + @aliasModuleAuthorName + ', ' 
+ IIF(@fetchModuleSpecificDetails = 1, '#tblModuleDetails.Module_Type as ' + @aliasModuleType + ', ' + IIF(ISNULL(@isReport,0) = 0, '#tblModuleDetails.Module_Type_Id as ' + @aliasModuleTypeId + ', ' + ' Partner_Id as PartnerId, ','')  + IIF(@journeyId IS NULL,' Primary_Tag as ' + @aliasPrimaryTag + ', Secondary_Tag as ' + @aliasSecondaryTag + ', ',''),'') + '
' + IIF(@fetchModuleSpecificDetails = 1 AND @journeyId IS NULL, 
' Started_on as '+ @aliasStartedOn + ', Completion_Due_Date as '+ @aliasModuleDueDate +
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
' + IIF(ISNULL(@isReport,0) = 0, ' Module_LessonId as ModuleLessonId, ','') + '
Published_On as ' + @aliasPublishedOn + ', ' + '
' + IIF(@fetchActivityAnalytics = 1, ' case when Modules.Module_Type = 1 and (Is_Complete = 1 or Completion_Percentage > 0) then ISNULL(Started_On,Published_On) when Modules.Module_Type = 1 and Is_Complete = 0 and Completion_Percentage = 0 then null else Started_On end as ' + @aliasStartedOn + ', ','') + '
' + IIF(@fetchCompletionDetails = 1, 'Completed_On as ' + @aliasCompletedOn + ', ','') + '
' + IIF(@fetchCompletionDetails = 1 AND @journeyId IS NULL, IIF(ISNULL(@isReport,0) = 0, 'Is_Complete as ' + @aliasIsComplete + ', ','case when Is_Complete = 1 then ''Yes'' else ''No'' end as ' + @aliasIsComplete + ', '),'') + '
' + IIF(ISNULL(@isReport,0) = 0, 'case when Program_Categories.Category_Id is null then ''-'' else Program_Categories.Category_Id end as ProgramCategoryId, ','') + '
' + IIF(@journeyId IS NULL and @displayProgramCategory = 1,'case when Category_Name is null then ''-'' else Category_Name end as ' + @aliasProgramCategoryName+', ','') + '
' + IIF(ISNULL(@isReport,0) = 0, ' Programs.Program_Id as ProgramId, ','') + '
' + IIF(@journeyId IS NULL,' Program_Name as ' + @aliasProgramName+', ','') + '
' + IIF(ISNULL(@isReport,0) = 0, ' Skills.Skill_Id as SkillId, ','') + '
Skill_Name as ' + @aliasSkillName + '
' + IIF(@fetchAssesmentDetail = 1, ', AssesmentCount as ' + @aliasAssesmentCount + ', PassCount as ' + @aliasPassCount + ', AverageScore as ' + @aliasAverageScore  + IIF(@fetchAssesmentResult = 1, ', AssesmentResult as ' + @aliasAssesmentResult,''),'') + '
' + IIF(@fetchIltDetails = 1, ', Attendance, Comments, PreRead as ' + @aliasPreRead + ', InclassMaterial as ' + @aliasInclassMaterial + 
', PostRead as ' + @aliasPostRead + ', Survey, Batch_Name as ' + @aliasBatchName 
+ ', Batch_Start_Date as ' + @aliasBatchStartDate + ', Batch_End_Date as ' + @aliasBatchEndDate + ', CostPerLearner as '+ @aliasCostPerLearner +', Instructors, InstructorIds as '+@aliasInstructorUserIds,'') + '
' + IIF(@fetchIltDetails = 1, +', Venue as ' + @aliasVenueDetails,'') + '
' + IIF(@fetchIltDetails = 1 and @externalTrainingEnabled = 1, ', ILTModuleType as ' + @aliasILTModuleType,'') + '
' + IIF(@fetchIltDetails = 1 and @enableSessionsForBatches = 1, ', TotalSessions as ' + @aliasTotalSessions 
+ ', SessionsAttended as ' + @aliasSessionsAttended,'') + '
' + IIF(@fetchUdfDetails = 1, ', ' + @UdfSummaryColumnName,'') + '
' + IIF(@isReport = 1 AND @ModuleAttributeColumns <> '', ', ' + @ModuleAttributeColumns,'') + '
' + IIF(@ManagerColumnName is not null, ', ' + @ManagerColumnName,'') + '
' + IIF(@ManagerColumnUserName is not null, ', ' + @ManagerColumnUserName,'') + '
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
	JSON_VALUE(Batch_MetaData,''$.venue'') as Venue,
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


IF EXISTS(Select 1 from Organization_Information WHERE Organization_Identifier in ('IOCL1','Amazon','AmazonIndia2022','IOCLQA'))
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
		+ IIF(@isClassroomModulesExists = 1, ' LEFT JOIN #tblUserBatches on Modules.Module_Id = #tblUserBatches.Module_Id AND '+@ModuleAudiencesTable+'.User_Id = #tblUserBatches.User_Id AND Modules.Module_Type = 4','') + 
		 + IIF(@fetchModuleSpecificDetails = 1, 'INNER JOIN #tblModuleDetails on Modules.Module_ID = #tblModuleDetails.Module_ID','') 
		ELSE 
		'
		INNER JOIN '+@ModuleAudiencesTable+' on '+@ModuleAudiencesTable+'.User_Id = #tblFilteredUserIds.User_Id
		INNER JOIN #tblFilteredModuleIds on '+@ModuleAudiencesTable+'.Module_ID = #tblFilteredModuleIds.Module_ID 
		INNER JOIN Modules on '+@ModuleAudiencesTable+'.Module_ID = Modules.Module_ID
		'+ IIF(@isClassroomModulesExists = 1, ' LEFT JOIN #tblUserBatches on Modules.Module_Id = #tblUserBatches.Module_Id AND '+@ModuleAudiencesTable+'.User_Id = #tblUserBatches.User_Id AND Modules.Module_Type = 4','') + '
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
		IIF(@isClassroomModulesExists = 1, IIF(@moduleAudienceFilter <> '',' AND',' WHERE') + ' (Modules.Module_Type <> 4 OR (#tblUserBatches.User_Id IS NOT NULL)) ','') + ' order by [' + ISNULL(@orderBy,'User_Name') + '] '  + ISNULL(@orderByType,'Asc') + IIF(@orderBy <> 'UserDisplayName', ',(First_Name + '' '' + Last_Name) ','') + '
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
---- End of Script 3


CREATE OR ALTER FUNCTION MaskString
(
    @inputString NVARCHAR(300),
	@maskText CHAR(1),
	@checkForNumeric BIT = 0
)
RETURNS NVARCHAR(300)
AS
BEGIN
	IF @inputString is not null AND @inputString <> '' AND LEN(@inputString) > 2
	BEGIN
		DECLARE @strLength INT = LEN(@inputString)

		IF @inputString LIKE '%_@__%.__%'
		BEGIN
			DECLARE @lenAfter@ INT = LEN(SUBSTRING(@inputString,CHARINDEX('@',@inputString),LEN(@inputString)))
		
			RETURN STUFF(@inputString, 2, CHARINDEX('@',@inputString) - 2, REPLICATE(@maskText, @strLength - @lenAfter@ - 1))
		END
		ELSE IF ISNUMERIC(@inputString) = 1 and @checkForNumeric = 1 AND LEN(@inputString) > 3
		BEGIN
			RETURN STUFF(@inputString, 2, @strLength - 3, REPLICATE(@maskText, @strLength - 3))
		END
		ELSE
		BEGIN
			RETURN STUFF(@inputString, 2, @strLength - 2, REPLICATE(@maskText, @strLength - 2))
		END
	END
	
	RETURN @inputString
END

GO


---- End of Script 4


CREATE OR ALTER TRIGGER [TrgAfterUpdate_Users] ON [dbo].[Users]
FOR UPDATE  
AS  

INSERT INTO Users_Status_Log
(
User_Id,
Old_User_Status,
New_User_Status,
Changed_On,
Updated_On
)
select
inserted.User_Id,
deleted.User_Status,
inserted.User_Status,
GETUTCDATE(),
GETUTCDATE()
from inserted
INNER JOIN deleted on inserted.User_Id = deleted.User_Id
where inserted.User_Status <> deleted.User_Status

IF (select cast(JSON_VALUE(Setting_Value,'$.maskInActiveUsers') as BIT) from Application_Settings where Setting_Id = 41) = 1
BEGIN
	Update
	Users
	SET 
	First_Name = dbo.MaskString(First_Name,'X', DEFAULT),
	Last_Name = dbo.MaskString(Last_Name,'X', DEFAULT),
	Email = dbo.MaskString(Email,'X', DEFAULT),
	Mobile_Number = dbo.MaskString(Mobile_Number,'X', 1)
	Where User_Id in
	(
		select
		inserted.User_Id
		from inserted
		INNER JOIN deleted on inserted.User_Id = deleted.User_Id
		where inserted.User_Status <> deleted.User_Status
		and inserted.User_Status = 2
	)
END


GO

ALTER TABLE [dbo].[Users] ENABLE TRIGGER [TrgAfterUpdate_Users]
GO
---- End of Script 5



GO

SET IDENTITY_INSERT Constants_Notification_Types ON

INSERT INTO [dbo].[Constants_Notification_Types]
           ([Notification_Type_Id]
           ,[Notification_Type_Name]
           ,[Notification_Text]
           ,[MetaData]
           ,[Locale_Settings]
           ,[Is_Enabled]
           ,[Notification_Description])
VALUES (63,'SP_MODULE_REMINDER','The {term_selfpaced_module_1} ''{0}'' is due by {1}',NULL,NULL,1,'Completion reminder has been sent for a {term_selfpaced_module_1}'),
(64,'MOOC_REMINDER','The {term_mooc_module_1} ''{0}'' is pending to complete',NULL,NULL,1,'Completion reminder has been sent for a {term_mooc_module_1}')

SET IDENTITY_INSERT Constants_Notification_Types OFF

GO
---- End of Script 6


UPDATE Constants_Email_Types SET Configuration_MetaData = JSON_MODIFY(JSON_MODIFY(Configuration_MetaData, '$.category', Cast('{term_journey_1}' as nvarchar(max))), '$.categoryOrder', 5)
WHERE Email_Type_Id IN (52,59,63,79,84)
GO

IF NOT EXISTS (Select Email_Type_Id from Constants_Email_Types where Email_Type_Id = 87)
BEGIN
	INSERT INTO Constants_Email_Types(Email_Type_Id,Email_Type_Description,Template_File_Path,Email_Placeholders,Email_Subject,Email_Header_Text,Email_Footer_Text,Email_Footer_Image,Configuration_MetaData,Locale_Settings)
	VALUES
	(
	87,
	'A learner has self-enrolled to a {term_journey_1}',
	'https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/JourneyAssignedNotification.html',
	'trainerName,journeyName,journeyDescription,learnerName,isAllAtOnce,journeyDuration,modulesTerminology,isRigid,moduleTerminology,moduleList,name,skillName,moduleType,skillTerminology,journeyTerminology,journeyUrl',
	'A {{journeyTerminology}} has been assigned to you',
	'Hi {{learnerName}}',
	'Happy Learning!',
	'https://disprzblobindia.blob.core.windows.net/skilltronassetspublic/logo/disprzlogo.png',
	'{"category":"{term_journey_1}","categoryOrder":5}',
	'{"Email_Type_Description":{"bh-ind":"{term_journey_1} telah ditugaskan ke {term_learner_n}","th":""}}'
	)
END
GO
---- End of Script 7


CREATE OR ALTER PROCEDURE [dbo].[GetBatchListWithCounts]
(
   @moduleId INT,
   @userId INT,
   @skillMasterUserContextsId INT,
   @deliverClassroomModulesSkillLevelPermission INT,
   @addClassroomModulesSkillLevelPermission INT,
   @viewClassroomModulesSkillLevelPermission INT,
   @addClassroomBatchesSkillLevelPermission INT,
   @searchText NVARCHAR(100),
   @offset INT,
   @fetchFutureBatches bit,
   @limit INT,
   @orderBy NVARCHAR(50),
   @orderByType NVARCHAR(4),
   @batchesToExclude NVARCHAR(MAX)
)
AS
BEGIN

DECLARE @isOnlyInstructor INT
DECLARE @isBatchCreator INT

IF(@orderBy is null OR @orderBy = '')
BEGIN
	SET @orderBy = 'batchId'
	SET @orderByType = 'desc'
END

SELECT DISTINCT [permission].User_Role_Permission_Id
INTO #userPermissions
FROM User_Roles permission
JOIN Skill_Users_Mapping [skillUser] ON permission.User_Role_Name = skillUser.Skill_User_Role_Name
JOIN Modules [module] ON skillUser.Skill_ID = module.Skill_ID 
WHERE [module].Module_Id = @moduleId AND
        [skillUser].User_Id = @userId AND
        [skillUser].User_Context_Id = @skillMasterUserContextsId

SET @isOnlyInstructor = (SELECT 1
    WHERE EXISTS (SELECT User_Role_Permission_Id FROM #userPermissions WHERE User_Role_Permission_Id = @deliverClassroomModulesSkillLevelPermission) 
    AND NOT EXISTS (SELECT User_Role_Permission_Id FROM #userPermissions WHERE User_Role_Permission_Id = @addClassroomModulesSkillLevelPermission OR 
                                                                            User_Role_Permission_Id = @viewClassroomModulesSkillLevelPermission OR 
                                                                            User_Role_Permission_Id = @addClassroomBatchesSkillLevelPermission))
                            
SET @isBatchCreator = (SELECT 1
    WHERE EXISTS (SELECT User_Role_Permission_Id FROM #userPermissions WHERE User_Role_Permission_Id = @addClassroomBatchesSkillLevelPermission) 
    AND NOT EXISTS (SELECT User_Role_Permission_Id FROM #userPermissions WHERE User_Role_Permission_Id = @addClassroomModulesSkillLevelPermission OR 
                                                                            User_Role_Permission_Id = @viewClassroomModulesSkillLevelPermission))

SET @isOnlyInstructor = ISNULL(@isOnlyInstructor,0)
SET @isBatchCreator = ISNULL(@isBatchCreator,0)

SELECT COUNT([batch].[Batch_Id])
FROM Module_Batches [batch]                                                         
WHERE Module_Id = @moduleId AND                                  
        ([batch].[Batch_Name] IS NOT NULL AND [batch].[Batch_Name] LIKE CONCAT('%',@searchText,'%')) AND 
        
        1 = CASE WHEN @fetchFutureBatches = 1 THEN CASE WHEN [batch].[Batch_End_Date] > GETDATE() THEN 1 ELSE 0 END ELSE 1 END  AND
        
        [batch].[Batch_Id] not in (select value from OPENJSON(@batchesToExclude)) AND
(
		(
		
			@isBatchCreator = 1 AND 
			(
				[batch].Created_By = @userId
				OR 
				EXISTS (SELECT Instructor_User_Id 
				FROM Module_Batch_Instructors [moduleBatchInstructor] 
				WHERE [moduleBatchInstructor].Module_Id = [batch].Module_Id AND [moduleBatchInstructor].Batch_Id = [batch].Batch_Id AND [moduleBatchInstructor].Instructor_User_Id = @userId)
			)
		)
		OR 
		(
			@isOnlyInstructor = 1 AND 
			EXISTS (SELECT Instructor_User_Id 
            FROM Module_Batch_Instructors [moduleBatchInstructor] 
            WHERE [moduleBatchInstructor].Module_Id = [batch].Module_Id AND [moduleBatchInstructor].Batch_Id = [batch].Batch_Id AND [moduleBatchInstructor].Instructor_User_Id = @userId)
		)
		OR
    (@isOnlyInstructor = 0 AND @isBatchCreator = 0)
)

drop table if exists #tblFilteredBatches

CREATE TABLE #tblFilteredBatches
(
	batchId INT,
	batchName NVARCHAR(MAX),
	batchStartDate DATETIME,
	batchEndDate DATETIME,
	batchMetaData NVARCHAR(MAX),
	batchStatus INT,
	batchAuthorName NVARCHAR(MAX),
	moduleId INT
)
                           
SELECT
[batch].[Batch_Id] batchId,
[batch].[Batch_Name] batchName,
[batch].[Batch_Start_Date] batchStartDate,
[batch].[Batch_End_Date] batchEndDate,
[batch].[Batch_MetaData] batchMetaData,
[batch].[Batch_Status] batchStatus,
[user].[First_Name] + ' ' + [user].[Last_Name] batchAuthorName,
[batch].[Module_Id] moduleId
INTO #moduleBatches
FROM Module_Batches [batch]
JOIN USERS [user] ON [batch].Created_By = [user].User_Id                             
WHERE Module_Id = @moduleId AND                                  
        ([batch].[Batch_Name] IS NOT NULL AND [batch].[Batch_Name] LIKE CONCAT('%',@searchText,'%')) AND
        1 = CASE WHEN @fetchFutureBatches = 1 THEN CASE WHEN [batch].[Batch_End_Date] > GETDATE() THEN 1 ELSE 0 END ELSE 1 END  AND

        [batch].[Batch_Id] not in (select value from OPENJSON(@batchesToExclude)) AND
(
		(
		
			@isBatchCreator = 1 AND 
			(
				[batch].Created_By = @userId
				OR 
				EXISTS (SELECT Instructor_User_Id 
				FROM Module_Batch_Instructors [moduleBatchInstructor] 
				WHERE [moduleBatchInstructor].Module_Id = [batch].Module_Id AND [moduleBatchInstructor].Batch_Id = [batch].Batch_Id AND [moduleBatchInstructor].Instructor_User_Id = @userId)
			)
		)
		OR 
		(
			@isOnlyInstructor = 1 AND 
			EXISTS (SELECT Instructor_User_Id 
            FROM Module_Batch_Instructors [moduleBatchInstructor] 
            WHERE [moduleBatchInstructor].Module_Id = [batch].Module_Id AND [moduleBatchInstructor].Batch_Id = [batch].Batch_Id AND [moduleBatchInstructor].Instructor_User_Id = @userId)
		)
		OR
    (@isOnlyInstructor = 0 AND @isBatchCreator = 0)
)

                            

INsert into #tblFilteredBatches
SELECT * FROM #moduleBatches
ORDER BY 
CASE WHEN @orderByType = 'asc' THEN
    CASE @orderBy 
    WHEN 'batchId'     THEN cast(batchId as nvarchar(10))
    WHEN 'batchName'   THEN batchName 
	WHEN 'batchStartDate'   THEN CONVERT(VARCHAR(20),batchStartDate,112)
	WHEN 'batchMetaData' THEN batchMetaData
    WHEN 'batchStatus' THEN cast(batchStatus as nvarchar(10))
    WHEN 'batchAuthorName' THEN batchAuthorName
    WHEN 'moduleId' THEN cast(moduleId as nvarchar(10))
    END
END,
CASE WHEN @orderByType = 'desc' THEN
    CASE @orderBy 
    WHEN 'batchId'     THEN cast(batchId as nvarchar(10))
    WHEN 'batchName'   THEN batchName 
	WHEN 'batchStartDate'   THEN CONVERT(VARCHAR(20),batchStartDate,112)
	WHEN 'batchMetaData' THEN batchMetaData
    WHEN 'batchStatus' THEN cast(batchStatus as nvarchar(10))
    WHEN 'batchAuthorName' THEN batchAuthorName
    WHEN 'moduleId' THEN cast(moduleId as nvarchar(10))
END
END DESC
OFFSET @offset ROWS FETCH NEXT @limit ROWS ONLY

select * from #tblFilteredBatches

SELECT
Batch_id batchId,
Module_Id moduleId,
Module_SessionRecord_Id moduleSessionRecordId,
Session_Start_Date sessionStartDate,
Session_End_Date sessionEndDate,
Session_Name sessionName,
Session_metadata iltBatchSessionMeta
FROM
Batch_Sessions
INNER JOIN #tblFilteredBatches mb ON mb.batchId = Batch_id
                
SELECT 
Module_ID,
User_Id,	
participantMode,
(SELECT attendance,sessionParticipationLog,participation.batchId FOR JSON path,WITHOUT_ARRAY_WRAPPER) AS Participation_Log
INTO #moduleAudiencesParticipationLogDetail
FROM module_audiences
CROSS APPLY
(
	SELECT 
        JSON_VALUE(Participation_Log,'$.attendance') AS attendance, 
        JSON_Query(Participation_Log,'$.sessionParticipationLog') AS sessionParticipationLog, 
        JSON_VALUE(Participation_Log,'$.batchId') AS batchId
	UNION 
	SELECT 
		attendance,
        sessionParticipationLog,
        batchId
	FROM OPENJSON(Participation_Log,'$.additionalParticipationLogs')
	WITH (
		attendance int '$.attendance',					
		sessionParticipationLog NVARCHAR(MAX)  '$.sessionParticipationLog' AS JSON, 
		batchId int '$.batchId'
	)
) AS participation
CROSS APPLY
(
	SELECT 
        JSON_VALUE(Audience_Metadata,'$.participantMode') AS participantMode, 
        JSON_VALUE(Audience_Metadata,'$.batchId') AS batchId

	UNION 
	SELECT 
		participantMode,
        batchId
	FROM OPENJSON(Audience_Metadata,'$.additionalBatches')
	WITH (participantMode int '$.participantMode',batchId int '$.batchId')
) AS audMeta 
INNER JOIN #tblFilteredBatches moduleBatch ON audMeta.batchId = moduleBatch.batchId
WHERE module_audiences.Module_ID = @moduleId AND 
      audMeta.batchId = participation.batchId

Select 
ma.Module_Id,
ma.User_Id,
mb.Batch_Id,
CAST(ma.participantMode as int) as Batch_user_status, 
CASE 
WHEN ISJSON (ma.participation_log) > 0 AND (JSON_VALUE(ma.Participation_log,'$.sessionParticipationLog') IS NULL OR JSON_VALUE(ISNULL(NULLIF(ma.Participation_log,''),'{}'),'$.sessionParticipationLog') = '[]') AND JSON_VALUE(ISNULL(NULLIF(ma.Participation_log,''),'{}'),'$.attendance') = 0 then 'present'
WHEN ISJSON (ma.participation_log) > 0 AND (select cast(JSON_VALUE(Setting_Value,'$.classroomModuleConfig.considerAllSessionAttendanceForBatchCompletion') as bit) from Application_Settings where Setting_Id = 44) = 0 AND
EXISTS (select attendance from OPENJSON(JSON_VALUE(ISNULL(NULLIF(ma.Participation_log,''),'{}'),'$.sessionParticipationLog')) with(attendance int '$.attendance') where attendance = 0) THEN 'present'
WHEN ISJSON (ma.participation_log) > 0 AND (select cast(JSON_VALUE(Setting_Value,'$.classroomModuleConfig.considerAllSessionAttendanceForBatchCompletion') as bit) from Application_Settings where Setting_Id = 44) = 1 AND
(0=ALL(select attendance from OPENJSON(JSON_VALUE(ISNULL(NULLIF(ma.Participation_log,''),'{}'),'$.sessionParticipationLog')) with (attendance int '$.attendance'))) THEN 'present' ELSE 'absent' end as Attendance_status,
mb.Batch_Status as batchStatus
into #classroomModuleUsers
from #moduleAudiencesParticipationLogDetail AS ma 
left join Module_Batches mb on CAST(JSON_VALUE(ISNULL(NULLIF(ma.Participation_Log,''),'{}'),'$.batchId') as int) = mb.batch_id 
WHERE ma.Module_ID = @moduleId

SELECT * FROM #classroomModuleUsers
                            
SELECT invite.* 
FROM Module_Nomination_Invitees invite
INNER JOIN #tblFilteredBatches mb ON mb.batchId = invite.batch_id
LEFT JOIN #classroomModuleUsers clUsers ON invite.Module_Id = clUsers.Module_Id AND 
                                           invite.Batch_Id = clUsers.Batch_Id AND 
                                           invite.User_Id = clUsers.User_Id
WHERE invite.Module_ID = @moduleId AND         
      clUsers.User_Id IS NULL

END
---- End of Script 8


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
	Score nvarchar(5),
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
INNER JOIN #tblUserIds tu ON tu.UserId =fabuc.User_Id 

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
join #tmpUserCardAnalytics tua on Users.User_Id=tua.User_Id
left join UDF_Summary on Users.User_Id = UDF_Summary.User_Id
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
---- End of Script 9


IF NOT EXISTS (Select Email_Type_Id from Constants_Email_Types where Email_Type_Id = 88)
BEGIN
	INSERT INTO Constants_Email_Types(Email_Type_Id,Email_Type_Description,Template_File_Path,Email_Placeholders,Email_Subject,Email_Header_Text,Email_Footer_Text,Email_Footer_Image,Configuration_MetaData,Locale_Settings)
	VALUES
	(
	88,
	'A reminder has been triggered for un-used accounts',
	'https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/NewUserWelcomeEmail.html',
	'firstName,lastName,activeUserCount,userName,clientAndroidAppUrl,firstTimePasswordResetLink',
	'You don''t want to miss learning!',
	'Dear {{firstName}} {{lastName}} <br/><br/>We noticed that you haven''t logged into Disprz until now. There are presently {{activeUserCount}} active users who are using the platform for their learning. The platform has several new features that will help you maximise learning and connect you with your team and leadership. Don''t miss out the fun in learning! And get noticed by updating your profile picture by clicking on your name displayed on the top bar at any time!<br/><br/>Your User ID on Disprz : <b>{{userName}}</b><br/><br/>As a first step, please set up a password for yourself by accessing <a href="{{firstTimePasswordResetLink}}">this link</a>.<br/><br/>The link will expire in 24 hours and can be used only once.<br/><br/>The mobile app for Disprz can be download from Google Play <a href="{{clientAndroidAppUrl}}">here</a>.',
	'Happy learning and collaboration with Disprz!<br/><br/>The Disprz Team',
	'https://disprzblobindia.blob.core.windows.net/skilltronassetspublic/logo/disprzlogo.png',
	'{"category":"General","categoryOrder":1}',
	NULL
	)
END
GO
---- End of Script 10


IF NOT EXISTS (
    SELECT 1
FROM application_settings 
    CROSS APPLY OPENJSON(JSON_QUERY(Setting_Value, '$.webEntitlements'))
WHERE setting_id = 33 AND [key] = 'isAdoptionToolkitEnabled')
BEGIN
    UPDATE application_settings
    SET Setting_Value = JSON_MODIFY(Setting_Value, '$.webEntitlements.isAdoptionToolkitEnabled', CAST(0 AS BIT))
    WHERE setting_id = 33
END 
GO
---- End of Script 11
