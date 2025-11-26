

CREATE OR ALTER       PROCEDURE [dbo].[GetAssignmentAnalytics]
	@assignmentIds NVARCHAR(MAX),
	@isPaginated bit = 0,
	@adminUserId INT,
	@offSet INT = 0,
	@rowCount INT = 100,
	@isUDFFilterToBeApplied bit = 0,
	@udfFilterJson NVARCHAR(MAX) = null,
	@totalUserCount INT = 0 OUTPUT,
	@viewType INT = 10,
	@isReport BIT = 0,
	@firstName NVARCHAR(100) = null,
	@lastName NVARCHAR(100) = null,
	@userName NVARCHAR(150) = null,
	@email NVARCHAR(150) = null,
	@searchText NVARCHAR(150) = null,
	@searchStringForEncryption NVARCHAR (150)=null,
	@userNameForEncryption NVARCHAR (150)=null,
	@emailForEncryption NVARCHAR (150)=null
AS
BEGIN

DECLARE @ColumnEncrytpionEnabled BIT
SET @ColumnEncrytpionEnabled = (SELECT JSON_VALUE(Setting_Value,'$.piiDataEncyrpted') From Application_Settings Where Setting_Id = 41)

CREATE TABLE #tblActivityIds
(
  Activity_ID INT
);

INSERT INTO #tblActivityIds
   SELECT VALUE from string_split(@assignmentIds,',');

	DECLARE @Query AS NVARCHAR(MAX);

	CREATE TABLE #tblGradings
	(
	  assignmentId INT,
	  totalGrading decimal(18,2)
	);

	DECLARE @moduleId INT 
	SET @moduleId = (SELECT TOP 1 Module_Id FROM Module_Activities_Mapping
							WHERE Activity_ID = (Select top 1 Activity_ID from #tblActivityIds));

	CREATE TABLE #tblFilteredUserIds
	(
	User_Id INT
	)
	IF (ISNULL(@columnEncrytpionEnabled, 0) = 1)
	BEGIN
		INSERT INTO #tblFilteredUserIds
		EXEC FilterUserIdsForEncryptedDB @udfFilterJson,null,null,null,null,@adminUserId,@firstName,@lastName,@userNameForEncryption,@emailForEncryption,null,null,null,null,@searchStringForEncryption,null,null,null
	END
	ELSE
	BEGIN		
		insert into #tblFilteredUserIds
		EXEC FilterUserIds @udfFilterJson,null,null,null,null,@adminUserId,@firstName,@lastName,@userName,@email,null,null,null,null,@searchText,null,null,null
	END
	CREATE TABLE #tblUserIds ( UserId INT )
	  
	INSERT INTO #tblUserIds  
	SELECT DISTINCT Module_Audiences.User_Id FROM Module_Audiences 
	INNER JOIN #tblFilteredUserIds ON #tblFilteredUserIds.User_Id = Module_Audiences.User_Id
	WHERE Module_ID = @moduleId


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


INSERT INTO #tblGradings
		select Assignment_Id,SUM(cast(ROUND(maxPoint,2) as decimal(18,2))) from Assignments 
		JOIN #tblActivityIds on Assignment_Id = #tblActivityIds.Activity_ID	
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
		ISNULL(maxPoint,'') <> '' 
		group by Assignment_Id


	CREATE TABLE #tblAssignmentUserScores
	(
		User_Id int,
		Assignment_Id INT,
		Total_Score decimal(18,2),
		User_Score decimal(18,2),
		Participant_Status int
	)

	INSERT INTO #tblAssignmentUserScores
	SELECT 
	User_Id as User_Id,
	Assignment_Scores_View.Activity_Id as Assignment_Id,
	(select top 1 totalGrading from #tblGradings where assignmentId = Assignment_Scores_View.Activity_Id) as Total_Score,
	Avg_Score as User_Score,
	CASE WHEN Avg_Score IS NOT NULL THEN 4 ELSE Participant_Status END as Participant_Status
	from Assignment_Scores_View 
	JOIN #tblActivityIds on Assignment_Scores_View.Activity_Id = #tblActivityIds.Activity_ID

	INSERT INTO #tblAssignmentUserScores
	SELECT 
	UserId as User_Id,
	Assignment_Id,
	(select top 1 totalGrading from #tblGradings Where assignmentId = Assignment_Id) as Total_Score,
	NULL as User_Score,
	0 as Participant_Status
	FROM #tblUserIds 
	left join #tblAssignmentUserScores ON #tblUserIds.UserId = #tblAssignmentUserScores.User_Id
	WHERE #tblAssignmentUserScores.User_Id IS NULL

	DECLARE @filterQuery NVARCHAR(MAX) 
	SET @filterQuery = '';
	IF @viewType = 10
	Begin
		SET @totalUserCount =  (SELECT COUNT(User_Id) FROM #tblAssignmentUserScores)
	End
	ELSE 
	Begin
		SET @totalUserCount =  (SELECT COUNT(User_Id) FROM #tblAssignmentUserScores where Participant_Status =  @viewType)
		SET @filterQuery = ' where Participant_Status = '+cast(@viewType as varchar(10))+' '
	END

	DECLARE @aliasForUserFullName NVARCHAR(100) 
	SET @aliasForUserFullName = case when @isReport = 1 then '[User Name]' else '[User Full Name]' end
	DECLARE @aliasForUserName NVARCHAR(100) 
	SET @aliasForUserName = case when @isReport = 1 then '[User Id]' else '[User Name]' end

	--Mark Score as NULL if not completed--
	DECLARE @activityId int = (select top 1 Activity_ID from #tblActivityIds)
	DECLARE @json NvarChar(MAX) = (select Activity_Meta_Information from Activities where Activity_ID=@activityId)
	Declare @minEvaluators int = (select minEvaluatorCount
	from openjson(@json)
	with (minEvaluatorCount int))
	print (@minEvaluators)
	DECLARE @passPercentage int = (select passPercentage
	from openjson(@json)
	with (passPercentage int)) 
	Declare @isPassNeeded bit = (select isPassNeeded
	from openjson(@json)
	with (isPassNeeded bit))
	print (@isPassNeeded)
	if (@isPassNeeded=1)
	begin
		--drop table #gradedByEvaluators
		create table #gradedByEvaluators (User_Id int, Graded_By_Evaluators_Count int)
		--drop table #evaluatorMapping
		create table #evaluatorMapping (User_Id int, jsonValue nvarchar(max))
		insert into #evaluatorMapping select u.UserId, User_Response_MetaData from Question_User_Responses q
		join #tblUserIds u on q.User_Id=u.UserId
		where Question_Id = (select top 1 Question_Id from Question_Collection where Question_Context_Id=@ActivityId)
	
		insert into #gradedByEvaluators
		SELECT e.User_Id, 
		count(additionalEvaluations.gradedByUserId)
		FROM #tblUserIds u
		join #evaluatorMapping e on u.UserId=e.User_Id
		CROSS APPLY OPENJSON (jsonValue, N'$.additionalEvaluations')
		  WITH (
			gradedByUserId int)
			  AS additionalEvaluations		
		group by e.User_Id
		
		update #gradedByEvaluators
		set Graded_By_Evaluators_Count = Graded_By_Evaluators_Count+(select count(gradedByUserId) from openjson(jsonValue)
		with (gradedByUserId varchar(20) '$.gradedByUserId')) from #evaluatorMapping e join #tblUserIds u on e.User_Id=u.UserId

		update #tblAssignmentUserScores
		set User_Score = null where User_Id in 
		(Select User_Id from #gradedByEvaluators where Graded_By_Evaluators_Count < @minEvaluators)
	end

		delete from #evaluatorMapping
		where jsonValue=''

		insert into #gradedByEvaluators
		SELECT e.User_Id, 
		count(additionalEvaluations.gradedByUserId)
		FROM #tblUserIds u
		join #evaluatorMapping e on u.UserId=e.User_Id
		OUTER APPLY OPENJSON (jsonValue, N'$.additionalEvaluations')
		  WITH (
			gradedByUserId int)
			  AS additionalEvaluations		
		group by e.User_Id
		
		update #gradedByEvaluators
		set Graded_By_Evaluators_Count = Graded_By_Evaluators_Count+(select count(gradedByUserId) from openjson(jsonValue)
		with (gradedByUserId varchar(20) '$.gradedByUserId')) from #evaluatorMapping e join #tblUserIds u on e.User_Id=u.UserId
		where #gradedByEvaluators.User_id=e.User_Id

		update #tblAssignmentUserScores
		set User_Score = null where User_Id in 
		(Select User_Id from #gradedByEvaluators where Graded_By_Evaluators_Count < @minEvaluators)
	end

	SET @Query = 
	N'	
	select 
	participantUserDetails.Display_Name as '+@aliasForUserFullName+',
	participantUserDetails.User_Name as '+@aliasForUserName+',
	'+case when @isReport = 0
	then
	'participantUser.User_Id,'
	else  '' end +'
	participantUserDetails.Email as [User Email],
	Total_Score as [Total Score],
	case when Participant_Status = 3 then null else User_Score end as [User Score],
	case when User_Score is not null then cast((User_Score/Total_Score*100) as decimal(18,2)) else null end as [Score Percentage],
	'+case when @passPercentage > 0
	then+
		'case when User_Score is not null then 
		case when cast((User_Score/Total_Score*100) as int)>='+CAST(@passPercentage AS varchar)+' then ''PASS''
		else ''FAIL'' end
		else null end'
	else  +
		' case when User_Score is not null then
		''PASS''
		else null end' end +' as [Result],'+
	' case when User_Score is not null then (select count(Attempt_Number)+1 from Assignment_Participants_Past_Attempts 
	where Assignment_Id = Learner_Activity_Completion.Activity_Id and Participant_User_Id = participantUser.User_Id)
	else null end
	as [AttemptCount],
	case when Participant_Status = 0 then
	''Not Started''
	when Participant_Status = 1 then
	''In Progress''
	when Participant_Status = 3 then
	''Submitted and Not Graded''
	when Participant_Status = 4 then
	''Submitted and Graded'' else
		null
	end as [Participant Status],
	Module_Audiences.Published_On as [Enrolled On],
	case when Participant_Status != 0 then
	(
		SELECT MIN(Start_Time) from Learner_Activity_Analytics where Activity_Id IN ('+ @assignmentIds +') and USER_ID = #tblAssignmentUserScores.User_Id
	)else
		null
	end as [Started On],
	(select count(Attempt_Number) from Assignment_Participants_Past_Attempts 
	where Assignment_Id = Learner_Activity_Completion.Activity_Id and Participant_User_Id = participantUser.User_Id) as [ReattemptCount],
	Learner_Activity_Completion.Completed_On as [Completed On],
	'+ @ColumnName + '
	from #tblAssignmentUserScores 
	LEFT JOIN Module_Audiences on #tblAssignmentUserScores.User_Id = Module_Audiences.User_Id and Module_Audiences.Module_ID = '+ (cast( @moduleId as varchar(10))) +'
	LEFT JOIN Learner_Activity_Completion on #tblAssignmentUserScores.User_Id = Learner_Activity_Completion.User_Id and Learner_Activity_Completion.Activity_Id IN ('+ @assignmentIds +')
	INNER JOIN #tblUserDetails as participantUser ON participantUser.User_Id = #tblAssignmentUserScores.User_Id
	INNER JOIN Users as participantUserDetails on participantUserDetails.User_Id = participantUser.User_Id 
	'+@filterQuery + case when @isPaginated = 1
	then
	+' ORDER BY '+IIF('true' = @ColumnEncrytpionEnabled,' participantUserDetails.UPDATED_ON',' participantUserDetails.Display_Name') 
	+' OFFSET '+cast(@offSet as varchar(20))+' ROWS 
	FETCH NEXT '+cast(@rowCount as varchar(20))+' ROWS ONLY
	'
	else ' ORDER BY '+IIF('true' = @ColumnEncrytpionEnabled,' participantUserDetails.UPDATED_ON',' participantUserDetails.Display_Name')   end
	+
	''

	EXEC(@Query)

END


GO
---- End of Script 1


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

DECLARE @ColumnEncrytpionEnabled NVARCHAR(50)
SET @ColumnEncrytpionEnabled = (SELECT JSON_VALUE(Setting_Value,'$.piiDataEncyrpted') From Application_Settings Where Setting_Id = 41)

IF(@orderBy is null OR @orderBy = '' OR ('true' = @ColumnEncrytpionEnabled AND @orderBy = 'batchAuthorName'))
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
	batchAuthorId INT,
	moduleId INT
)
SELECT
[batch].[Batch_Id] batchId,
[batch].[Batch_Name] batchName,
[batch].[Batch_Start_Date] batchStartDate,
[batch].[Batch_End_Date] batchEndDate,
[batch].[Batch_MetaData] batchMetaData,
[batch].[Batch_Status] batchStatus,
[batch].[Created_By] batchAuthorId,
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
    WHEN 'moduleId' THEN cast(moduleId as nvarchar(10))
END
END DESC
OFFSET @offset ROWS FETCH NEXT @limit ROWS ONLY

select #tblFilteredBatches.*,Users.Display_Name as batchAuthorName  from #tblFilteredBatches INNER JOIN USERS ON Users.User_Id = batchAuthorId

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
                                           invite.User_Id = clUsers.User_Id AND 
										   clUsers.Batch_user_status = 1 
WHERE invite.Module_ID = @moduleId 
AND clUsers.User_Id IS NULL

END
---- End of Script 2


/****** Object:  Table [dbo].[ScoreCards]    Script Date: 9/9/2022 11:39:08 AM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
IF NOT EXISTS(SELECT * FROM INFORMATION_SCHEMA.TABLES WHERE TABLE_SCHEMA = 'dbo' AND TABLE_NAME in ('Scorecards'))
BEGIN
	CREATE TABLE [dbo].[ScoreCards](
	[Global_Row_Id] [timestamp] NOT NULL,
	[Entity_Id] [int] NOT NULL,
	[ScoreCard_Id] [int] IDENTITY(1,1) NOT NULL,
	[Entity_Type] [int] NOT NULL,
	[ScoreCard_Name] [nvarchar](200) NOT NULL,
	[Status] [int] NOT NULL,
	[Last_Run_Date] [datetime] NULL,
	[Updated_On] [datetime] NOT NULL,
	[Scorecard_Certificate_HTML_Template] [nvarchar](500) NULL,
	[Pass_Criteria_Score] [decimal](18, 2) NULL,
	[ScoreCard_MetaData] [nvarchar](1000) NULL,
 CONSTRAINT [PK_ScoreCards] PRIMARY KEY CLUSTERED 
(
	[ScoreCard_Id] ASC
)WITH (STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY]
END
GO

/****** Object:  Table [dbo].[ScoreCard_Components]    Script Date: 9/9/2022 11:39:08 AM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
IF NOT EXISTS(SELECT * FROM INFORMATION_SCHEMA.TABLES WHERE TABLE_SCHEMA = 'dbo' AND TABLE_NAME in ('ScoreCard_Components'))
BEGIN
	CREATE TABLE [dbo].[ScoreCard_Components](
	[Global_Row_Id] [timestamp] NOT NULL,
	[ScoreCard_Id] [int] NOT NULL,
	[Component_Id] [int] NOT NULL,
	[Component_Type] [int] NOT NULL,
	[Weightage] [float] NOT NULL,
	[Threshold] [float] NOT NULL,
	[Updated_On] [datetime] NOT NULL,
	[Component_Name] [nvarchar](500) NOT NULL,
	[Component_MetaData] [nvarchar](max) NOT NULL,
	[Max_Points] [float] NOT NULL,
	[Parent_Component_Id] [int] NOT NULL,
	[Order_No] [int] NOT NULL,
 CONSTRAINT [PK_ScoreCard_Components] PRIMARY KEY CLUSTERED 
(
	[Global_Row_Id] ASC
)WITH (STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY] TEXTIMAGE_ON [PRIMARY]
END
GO

/****** Object:  Table [dbo].[ScoreCard_Container_Component]    Script Date: 9/9/2022 11:39:08 AM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
IF NOT EXISTS(SELECT * FROM INFORMATION_SCHEMA.TABLES WHERE TABLE_SCHEMA = 'dbo' AND TABLE_NAME in ('ScoreCard_Container_Component'))
BEGIN
	CREATE TABLE [dbo].[ScoreCard_Container_Component](
		[Global_Row_Id] [timestamp] NOT NULL,
		[ScoreCard_Id] [int] NOT NULL,
		[Container_Component_Id] [int] IDENTITY(1,1) NOT NULL,
		[Container_Component_Name] [nvarchar](500) NOT NULL,
		[Max_Points] [float] NOT NULL,
		[Container_Component_MetaData] [nvarchar](max) NOT NULL,
		[Updated_On] [datetime] NOT NULL,
		[Is_Custom] [int] NULL,
	 CONSTRAINT [PK_ScoreCard_Container_Component] PRIMARY KEY CLUSTERED 
	(
		[Global_Row_Id] ASC
	)WITH (STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF) ON [PRIMARY]
	) ON [PRIMARY] TEXTIMAGE_ON [PRIMARY]
END
GO

/****** Object:  Table [dbo].[ScoreCard_Custom_Component_User_Scores]    Script Date: 9/9/2022 11:39:08 AM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
IF NOT EXISTS(SELECT * FROM INFORMATION_SCHEMA.TABLES WHERE TABLE_SCHEMA = 'dbo' AND TABLE_NAME in ('ScoreCard_Custom_Component_User_Scores'))
BEGIN
	CREATE TABLE [dbo].[ScoreCard_Custom_Component_User_Scores](
		[Global_Row_Id] [timestamp] NOT NULL,
		[ScoreCard_Id] [int] NOT NULL,
		[Custom_Component_Id] [int] NOT NULL,
		[User_Id] [int] NOT NULL,
		[User_Score] [float] NOT NULL,
		[Score_Metadata] [nvarchar](max) NOT NULL,
		[Updated_On] [datetime] NOT NULL,
	 CONSTRAINT [PK_ScoreCard_Custom_Component_User_Scores] PRIMARY KEY CLUSTERED 
	(
		[Global_Row_Id] ASC
	)WITH (STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF) ON [PRIMARY]
	) ON [PRIMARY] TEXTIMAGE_ON [PRIMARY]
END
GO

/****** Object:  Table [dbo].[Scorecard_Templates]    Script Date: 9/9/2022 11:39:08 AM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
IF NOT EXISTS(SELECT * FROM INFORMATION_SCHEMA.TABLES WHERE TABLE_SCHEMA = 'dbo' AND TABLE_NAME in ('Scorecard_Templates'))
BEGIN
	CREATE TABLE [dbo].[Scorecard_Templates](
		[Template_Id] [int] IDENTITY(1,1) NOT NULL,
		[Template_Name] [nvarchar](1000) NULL,
		[Template_Url_Path] [nvarchar](1000) NULL,
		[Template_MetaData] [nvarchar](max) NULL
	) ON [PRIMARY] TEXTIMAGE_ON [PRIMARY]
END
GO

/****** Object:  Table [dbo].[ScoreCard_User_Component_Score]    Script Date: 9/9/2022 11:39:08 AM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
IF NOT EXISTS(SELECT * FROM INFORMATION_SCHEMA.TABLES WHERE TABLE_SCHEMA = 'dbo' AND TABLE_NAME in ('ScoreCard_User_Component_Score'))
BEGIN
	CREATE TABLE [dbo].[ScoreCard_User_Component_Score](
		[Global_Row_Id] [timestamp] NOT NULL,
		[ScoreCard_Id] [int] NOT NULL,
		[Component_Id] [int] NOT NULL,
		[Component_Type] [int] NOT NULL,
		[User_ID] [int] NOT NULL,
		[Score] [decimal](18, 2) NULL,
		[Updated_On] [datetime] NOT NULL,
		[Pass_Result] [nvarchar](100) NULL,
	 CONSTRAINT [PK_ScoreCard_User_Component_Score] PRIMARY KEY CLUSTERED 
	(
		[Global_Row_Id] ASC
	)WITH (STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF) ON [PRIMARY]
	) ON [PRIMARY]
END
GO

/****** Object:  Table [dbo].[Scorecard_User_Score]    Script Date: 9/9/2022 11:39:08 AM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
IF NOT EXISTS(SELECT * FROM INFORMATION_SCHEMA.TABLES WHERE TABLE_SCHEMA = 'dbo' AND TABLE_NAME in ('ScoreCard_User_Score'))
BEGIN
	CREATE TABLE [dbo].[Scorecard_User_Score](
		[Scorecard_Id] [int] NOT NULL,
		[User_Id] [int] NOT NULL,
		[Score] [decimal](18, 2) NULL,
		[Is_Final] [bit] NOT NULL,
		[Pass_Result] [nvarchar](20) NULL,
		[Updated_On] [datetime] NOT NULL,
	 CONSTRAINT [PK_Scorecard_User_Score] PRIMARY KEY CLUSTERED 
	(
		[Scorecard_Id] ASC,
		[User_Id] ASC
	)WITH (STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF) ON [PRIMARY]
	) ON [PRIMARY]
END
GO

/****** Object:  Table [dbo].[Custom_Components]    Script Date: 10/11/2022 12:43:08 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
IF NOT EXISTS(SELECT * FROM INFORMATION_SCHEMA.TABLES WHERE TABLE_SCHEMA = 'dbo' AND TABLE_NAME in ('Custom_Components'))
BEGIN
	CREATE TABLE [dbo].[Custom_Components](
	[Global_Row_Id] [timestamp] NOT NULL,
	[Custom_Component_Id] [int] NOT NULL,
	[Custom_Component_Name] [nvarchar](max) NULL,
	[Meta_Data] [nvarchar](max) NULL,
	CONSTRAINT [PK_Custom_Components] PRIMARY KEY CLUSTERED 
	(
		[Global_Row_Id] ASC
	)WITH (STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF) ON [PRIMARY]
	) ON [PRIMARY] TEXTIMAGE_ON [PRIMARY]
END
GO

IF NOT EXISTS(SELECT * FROM INFORMATION_SCHEMA.TABLES WHERE TABLE_SCHEMA = 'dbo' AND
				 TABLE_NAME in ('Scorecards','ScoreCard_Components','ScoreCard_Container_Component','ScoreCard_Custom_Component_User_Scores','Scorecard_Templates','ScoreCard_User_Component_Score','ScoreCard_User_Score'))
BEGIN 
	ALTER TABLE [dbo].[ScoreCards] ADD  CONSTRAINT [DF_ScoreCards_Updated_On]  DEFAULT (getutcdate()) FOR [Updated_On]
	ALTER TABLE [dbo].[ScoreCard_Components] ADD  CONSTRAINT [DF_ScoreCard_Components_Updated_On]  DEFAULT (getutcdate()) FOR [Updated_On]
	ALTER TABLE [dbo].[ScoreCard_Components] ADD  CONSTRAINT [DF_ScoreCard_Components_Component_Name]  DEFAULT ('') FOR [Component_Name]
	ALTER TABLE [dbo].[ScoreCard_Components] ADD  CONSTRAINT [DF_ScoreCard_Components_Component_MetaData]  DEFAULT ('') FOR [Component_MetaData]
	ALTER TABLE [dbo].[ScoreCard_Components] ADD  CONSTRAINT [DF_ScoreCard_Components_Max_Points]  DEFAULT ((0.0)) FOR [Max_Points]
	ALTER TABLE [dbo].[ScoreCard_Components] ADD  CONSTRAINT [DF_ScoreCard_Components_Parent_Component_Id]  DEFAULT ((0)) FOR [Parent_Component_Id]
	ALTER TABLE [dbo].[ScoreCard_Container_Component] ADD  CONSTRAINT [DF_ScoreCard_Custom_Component_Definitions_Custom_Component_MetaData]  DEFAULT ('') FOR [Container_Component_MetaData]
	ALTER TABLE [dbo].[ScoreCard_Container_Component] ADD  CONSTRAINT [DF_ScoreCard_Custom_Component_Definitions_Updated_On]  DEFAULT (getutcdate()) FOR [Updated_On]
	ALTER TABLE [dbo].[ScoreCard_Custom_Component_User_Scores] ADD  CONSTRAINT [DF_ScoreCard_Custom_Component_User_Scores_Score_Metadata]  DEFAULT ('') FOR [Score_Metadata]
	ALTER TABLE [dbo].[ScoreCard_Custom_Component_User_Scores] ADD  CONSTRAINT [DF_ScoreCard_Custom_Component_User_Scores_Updated_On]  DEFAULT (getutcdate()) FOR [Updated_On]
	ALTER TABLE [dbo].[Scorecard_User_Score] ADD  CONSTRAINT [DF_Scorecard_Users_Updated_On]  DEFAULT (getutcdate()) FOR [Updated_On]
	ALTER TABLE [dbo].[ScoreCard_Components]  WITH CHECK ADD  CONSTRAINT [FK_ScoreCard_Components_ScoreCards] FOREIGN KEY([ScoreCard_Id])
	REFERENCES [dbo].[ScoreCards] ([ScoreCard_Id])
	ALTER TABLE [dbo].[ScoreCard_Components] CHECK CONSTRAINT [FK_ScoreCard_Components_ScoreCards]
	ALTER TABLE [dbo].[ScoreCard_Container_Component]  WITH CHECK ADD  CONSTRAINT [FK_ScoreCard_Custom_Component_Definitions_ScoreCards] FOREIGN KEY([ScoreCard_Id])
	REFERENCES [dbo].[ScoreCards] ([ScoreCard_Id])
	ALTER TABLE [dbo].[ScoreCard_Container_Component] CHECK CONSTRAINT [FK_ScoreCard_Custom_Component_Definitions_ScoreCards]
	ALTER TABLE [dbo].[ScoreCard_Custom_Component_User_Scores]  WITH CHECK ADD  CONSTRAINT [FK_ScoreCard_Custom_Component_User_Scores_ScoreCards] FOREIGN KEY([ScoreCard_Id])
	REFERENCES [dbo].[ScoreCards] ([ScoreCard_Id])
	ALTER TABLE [dbo].[ScoreCard_Custom_Component_User_Scores] CHECK CONSTRAINT [FK_ScoreCard_Custom_Component_User_Scores_ScoreCards]
	ALTER TABLE [dbo].[ScoreCard_Custom_Component_User_Scores]  WITH CHECK ADD  CONSTRAINT [FK_ScoreCard_Custom_Component_User_Scores_Users] FOREIGN KEY([User_Id])
	REFERENCES [dbo].[Users] ([User_Id])
	ALTER TABLE [dbo].[ScoreCard_Custom_Component_User_Scores] CHECK CONSTRAINT [FK_ScoreCard_Custom_Component_User_Scores_Users]
	ALTER TABLE [dbo].[ScoreCard_User_Component_Score]  WITH CHECK ADD  CONSTRAINT [FK_ScoreCard_User_Component_Score_ScoreCard_User_Component_Score] FOREIGN KEY([ScoreCard_Id])
	REFERENCES [dbo].[ScoreCards] ([ScoreCard_Id])
	ALTER TABLE [dbo].[ScoreCard_User_Component_Score] CHECK CONSTRAINT [FK_ScoreCard_User_Component_Score_ScoreCard_User_Component_Score]
	EXEC sys.sp_addextendedproperty @name=N'MS_Description', @value=N'This will the Scorecard_ID from Scorecard table' , @level0type=N'SCHEMA',@level0name=N'dbo', @level1type=N'TABLE',@level1name=N'Scorecard_User_Score', @level2type=N'COLUMN',@level2name=N'Scorecard_Id'
END
GO
---- End of Script 3


update Application_Settings set setting_value = JSON_MODIFY(setting_value, '$.journeyFeatureConfiguration.isJourneyScoreCardEnabled', CAST(0 as bit)) where setting_Id = 42
GO

DELETE FROM SCORECARD_TEMPLATES
GO

INSERT INTO SCORECARD_TEMPLATES (TEMPLATE_NAME, TEMPLATE_URL_PATH) 
VALUES('Template 1','https://disprzcdn.disprz.com/skilltronassetspublic/appassets/disprzproductassets/ScoreCardTemplates/ScoreCardTemplate_1/ScoreCardTemplate_1.mustache')
GO
---- End of Script 4


CREATE OR ALTER PROCEDURE [dbo].[GetModuleActivityAnalytics]
(
    @moduleId INT
)
AS

BEGIN

    -- DROP TABLE IF EXISTS #tblActivityScore
    -- DROP TABLE IF EXISTS #tblActityGroup
    -- DROP TABLE IF EXISTS #tblFilterActivityGroup
	DECLARE @ColumnEncrytpionEnabled NVARCHAR(50)
	SET @ColumnEncrytpionEnabled = (SELECT JSON_VALUE(Setting_Value,'$.piiDataEncyrpted') From Application_Settings Where Setting_Id = 41)

    DECLARE @Query AS NVARCHAR(MAX)
    DECLARE @UdfSummaryColumnName AS NVARCHAR(MAX)
    DECLARE @includeScoreColumn AS BIT
	DECLARE @includeResultColumn AS BIT

    SELECT @UdfSummaryColumnName = ISNULL(@UdfSummaryColumnName + ',','')
    + columnName
    FROM (SELECT Field_Id, case when Field_Type = 'String' then 'Field_Value_' + cast(Field_ID as varchar(10)) else 'List_Item_Value_' + cast(Field_ID as varchar(10)) end + ' as [' +  Field_Name + ']' as columnName FROM Organisation_Meta_Data_Definitions) AS columnNames

    CREATE TABLE #tblActivityScore
	(
		User_Id INT,
		Activity_Id INT,
		Activity_Score NVARCHAR(50),
		Activity_Result NVARCHAR(50)
	)

    CREATE TABLE #tblActityGroup
	(
		User_Id int,
		Activity_Id INT,
		groupId nvarchar(50),
		languageCode nvarchar(50),
		status nvarchar(50),
		priority int
	)

	CREATE TABLE #tblFilterActivityGroup
	(
		User_Id int,
		groupId nvarchar(50),
		activityStatus nvarchar(50),
		Activity_Id INT,
		languageCode nvarchar(50)

	)

    INSERT INTO #tblActivityScore
		SELECT Module_Audiences.User_Id,
		Module_Activities_Mapping.Activity_Id,
		GREATEST(Activity_Score,0),
		IIF(Activity_Type_ID = 2,null,Activity_Result) from Module_Audiences join Module_Activities_Mapping 
		on Module_Audiences.Module_Id = Module_Activities_Mapping.Module_Id 
		join Activities on Activities.Activity_ID = Module_Activities_Mapping.Activity_ID
		join Learner_Activity_Completion on Learner_Activity_Completion.Activity_ID = Module_Activities_Mapping.Activity_ID and Module_Audiences.User_Id = Learner_Activity_Completion.User_Id
		where (Activity_Score is not null or Activity_Result is not null) and Module_Audiences.Module_ID = @moduleId

    IF(select count(Activity_Result) from #tblActivityScore) > 0
	BEGIN
		set @includeResultColumn = 1
	END

	IF(select count(Activity_Score) from #tblActivityScore) > 0
	BEGIN
		set @includeScoreColumn = 1
	END

  	DECLARE @totalTimeSpent As Nvarchar(max) 
	SET @totalTimeSpent = 'sum(DATEDIFF(second, Learner_Activity_Analytics.start_time, Learner_Activity_Analytics.end_time))'

    
    INSERT INTO #tblActityGroup
		SELECT ma.User_Id, mam.Activity_Id,
		JSON_VALUE(mam.Mapping_Meta_Data,'$.groupId') as groupId,
		JSON_VALUE(mam.Mapping_Meta_Data,'$.contentLanguage') as languageCode,
		CASE 
			WHEN lac.User_Id IS NOT NULL
				THEN 
				'Completed'
			WHEN lac.User_Id IS NULL AND laa.User_Id IS NOT NULL
				THEN 'In-Progress'
			WHEN lac.User_Id IS NULL and laa.User_Id IS NULL
				THEN 'Not Started' 
			end as status,
			CASE 
			WHEN lac.User_Id IS NOT NULL THEN 1
			WHEN lac.User_Id IS NULL AND laa.User_Id IS NOT NULL THEN 2
			WHEN lac.User_Id IS NULL and laa.User_Id IS NULL THEN 3 
			end as priority
		from Module_Audiences ma
		JOIN Module_Activities_Mapping mam on ma.Module_ID = mam.Module_ID
		LEFT JOIN Learner_Activity_Completion lac on mam.Activity_ID = lac.Activity_Id and ma.User_Id = lac.User_Id
		LEFT JOIN Learner_Activity_Analytics laa on mam.Activity_ID = laa.Activity_Id and ma.User_Id = laa.User_Id
		AND lac.User_Id IS NULL
		WHERE ma.Module_ID = @moduleId
		order by ma.User_Id

	INSERT INTO #tblFilterActivityGroup
		SELECT User_Id,groupId,
	(
		select top 1 status from #tblActityGroup where User_Id = ta.User_Id and groupId = ta.groupId order by priority
		) 
		as activityStatus,
		(
		select top 1 Activity_Id from #tblActityGroup where User_Id = ta.User_Id and groupId = ta.groupId order by priority
		)
		AS Activity_Id,
		(
		select top 1 languageCode from #tblActityGroup where User_Id = ta.User_Id and groupId = ta.groupId order by priority
		)AS languageCode
		FROM #tblActityGroup ta
		GROUP BY User_Id, groupId

    SET @Query = N'
        WITH cteAllowedDurationForActivity AS(
            SELECT Activity_Id,allowedDuration
            FROM Activities
            CROSS APPLY OPENJSON(Activity_Meta_Information, '+ '''$''' +') 
            WITH (allowedDuration int ' + '''$.allowedDuration'''+')
            WHERE Activity_Type_Id = 3 and Activity_Meta_Information != ''''
		)
        select 
        Display_Name as [userFullName],
        User_Name as [userName],
        Users.User_Id as [userId],
        Activity_Name as [activityName],
        Activity_Type_ID as [activityType],
        activityStatus as [status],
        Module_Activities_Mapping.Activity_Id,
         (
            select MIN(Start_Time)
            from Learner_Activity_Analytics 
            where Learner_Activity_Analytics.Activity_Id = Learner_Activity_Completion.Activity_Id and Learner_Activity_Analytics.User_Id = Learner_Activity_Completion.User_Id 
        ) as [startedon],
        Learner_Activity_Completion.Completed_On as [completedon],
        Learner_Activity_Completion.Is_Complete as [iscomplete],
        cast(Estimated_Duration / 60.0 as decimal(18,2)) as [activityDuration],
        (select cast(
            case when Activity_Type_Id = 3 and ' + @totalTimeSpent + ' != '''' and (select allowedDuration from cteAllowedDurationForActivity where Activity_Id = Module_Activities_Mapping.Activity_Id) != -1
                then dbo.MinOfTwo(
                    (select allowedDuration from cteAllowedDurationForActivity where Activity_Id = Module_Activities_Mapping.Activity_Id),
                    dbo.MinOfTwo(
                        ' + @totalTimeSpent + ', 
                        (2 * Estimated_Duration)
                        ) / 60.0
                    )
            when ' + @totalTimeSpent + ' != ''''
                then dbo.MinOfTwo(
                    ' + @totalTimeSpent + ', 
                    (2 * Estimated_Duration)
                ) / 60.0
            else
                null
            end
            as decimal(18,2)) from Learner_Activity_Analytics
            WHERE Learner_Activity_Analytics.Activity_Id = Module_Activities_Mapping.Activity_Id
            AND  Learner_Activity_Analytics.User_Id = Module_Audiences.User_Id)  
        as timeSpent,
        JSON_VALUE(Mapping_Meta_Data,''$.contentLanguage'') as languageCode,
        ' + IIF(@includeScoreColumn = 1 ,'#tblActivityScore.Activity_Score as score,','') + '
        ' + IIF(@includeResultColumn = 1,'#tblActivityScore.Activity_Result as result,','') + '
        ' + @UdfSummaryColumnName + '
        from Module_Audiences 
        join Users on Module_Audiences.User_Id = Users.User_Id
        join Module_Activities_Mapping on Module_Audiences.Module_ID = Module_Activities_Mapping.Module_ID
        join #tblFilterActivityGroup on #tblFilterActivityGroup.User_Id = Module_Audiences.User_Id and #tblFilterActivityGroup.Activity_Id = Module_Activities_Mapping.Activity_Id
        join Activities on Activities.Activity_ID = Module_Activities_Mapping.Activity_ID
        left join Learner_Activity_Completion on Learner_Activity_Completion.Activity_ID = Module_Activities_Mapping.Activity_ID and  Learner_Activity_Completion.User_Id = Users.User_Id
        left join #tblActivityScore on #tblActivityScore.Activity_ID = Module_Activities_Mapping.Activity_ID and #tblActivityScore.User_Id = Users.User_Id
        left join UDF_Summary on Users.User_Id = UDF_Summary.User_Id
        where Module_Audiences.Module_ID = ' + cast(@moduleId as nvarchar(max))+ ' order by '+IIF('true'=@ColumnEncrytpionEnabled,'',' [UserFullName], ')+' [activityName]'

    EXEC(@Query)

END
Go

---- End of Script 5


SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

CREATE OR ALTER VIEW [dbo].[QuizScore_Attempts_View] AS      
-- This view is simlar to QuizScore_View, also including scores of past attempts.
WITH ctePassCriteriaForActivity AS
(
	SELECT Activity_Id,
	passCriteria
	FROM Activities
	CROSS APPLY OPENJSON(Activity_Meta_Information, '$' ) 
	WITH (passCriteria int '$.passCriteria')
	WHERE Activity_Type_Id = 3 and Activity_Meta_Information != ''
),
cteQuizPointsForDifficultyLevel AS
(
	SELECT Activity_Id,
	difficultyLevelId,
	positivePoints,
	negativePoints
	FROM Activities
	CROSS APPLY OPENJSON(Activity_Meta_Information, '$.markingScheme' )
	WITH (difficultyLevelId int '$.difficultyLevelId',positivePoints decimal(18,1) '$.positivePoints',negativePoints decimal(18,1) '$.negativePoints')
	WHERE Activity_Type_Id = 3 and Activity_Meta_Information != ''
),
cteQuestionScore AS
(
	SELECT Activity_Id,
	(select positivePoints from cteQuizPointsForDifficultyLevel where cteQuizPointsForDifficultyLevel.Activity_Id = Activities.Activity_Id
	and difficultyLevelId = Quiz_Question_Objects.Difficulty_Level) as Score
	FROM Activities
	INNER JOIN Quiz_Question_Objects on Activities.Activity_Id = Quiz_Question_Objects.Quiz_Id
	WHERE Activity_Type_Id = 3 and Activity_Meta_Information != ''
),
cteAggregateScore AS
(
	select Activity_Id,SUM(score) as score from cteQuestionScore group by Activity_Id
),
cteQuizDetails AS 
(
	SELECT 
	Activities.Activity_Id,
	Participant_User_Id as User_Id,
	x.Question_No,
	positivePoints as QuestionScore,
	CASE WHEN Is_Correct = 1
	THEN 
	positivePoints
	ELSE
	negativePoints
	END as score,
	Is_Correct,
	Attempt_Number as Attempt_Number

	FROM Activities  
	INNER JOIN Quiz_Question_Objects ON Activities.Activity_ID = Quiz_Question_Objects.Quiz_Id
	INNER JOIN (
		SELECT Quiz_Id,Question_No,Participant_User_Id,Is_Correct,0 as Attempt_Number from Quiz_Participant_Answers
		UNION
		SELECT Quiz_Id,Question_No,Participant_User_Id,Is_Correct,Attempt_Number from Quiz_Participant_Answers_Past_Attempts
	)as x ON Activities.Activity_ID = x.Quiz_Id and Quiz_Question_Objects.Question_No = x.Question_No 
	INNER JOIN cteQuizPointsForDifficultyLevel ON cteQuizPointsForDifficultyLevel.Activity_Id = Activities.Activity_Id and difficultyLevelId = Quiz_Question_Objects.Difficulty_Level
	WHERE Activities.Activity_Type_ID = 3
)
SELECT Activity_Id  as ActivityId,
User_Id as UserId,
SUM(Score) as UserScore,
SUM(QuestionScore) as QuestionTotalScore,
CASE WHEN SUM(isnull(Score,0)) > 0
THEN
	CASE WHEN SUM(isnull(QuestionScore,0)) > 0
	THEN
		CAST(isnull(SUM(isnull(Score,0))/SUM(QuestionScore)*100,0) AS decimal(18,0))
	ELSE
		CAST(isnull(SUM(isnull(Score,0)),0) AS decimal(18,0))
	END
ELSE
	0
END AS UserScorePercentage,
CASE WHEN 0<(select passCriteria from ctePassCriteriaForActivity where Activity_Id = cteQuizDetails.Activity_Id)
THEN
	(CASE WHEN SUM(QuestionScore) > 0
	THEN
	(
		CASE WHEN ROUND(SUM(Score)/SUM(QuestionScore)*100,0) >=
		(
			select passCriteria from ctePassCriteriaForActivity where Activity_Id = cteQuizDetails.Activity_Id
		)
		THEN 'Pass' ELSE 'Fail' END 
	)
	ELSE
		'Pass'
	END)
ELSE
	'Pass'
END
as Result,
SUM(cast(Is_Correct as int)) as CorrectCount,
(
	select Count(Question_No) from Quiz_Question_Objects where Quiz_Id = cteQuizDetails.Activity_Id
) as QuestionCount,
Attempt_Number as AttemptNumber
FROM
cteQuizDetails 
group by Activity_Id,User_Id,Attempt_Number




GO
---- End of Script 6


/****** Object:  View [dbo].[QuizScore_View]    Script Date: 1/30/2020 2:44:02 PM ******/
DROP VIEW [dbo].[QuizScore_View]
GO
/****** Object:  View [dbo].[QuizScore_View]    Script Date: 1/30/2020 2:44:02 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

-- Performance improvement after seeing issue in MNM Dealership DB

CREATE VIEW [dbo].[QuizScore_View] AS      

WITH ctePassCriteriaForActivity AS
(
	SELECT Activity_Id,
	passCriteria
	FROM Activities
	CROSS APPLY OPENJSON(Activity_Meta_Information, '$' ) 
	WITH (passCriteria int '$.passCriteria')
	WHERE Activity_Type_Id = 3 and Activity_Meta_Information != ''
),
cteQuizPointsForDifficultyLevel AS
(
	SELECT Activity_Id,
	difficultyLevelId,
	positivePoints,
	negativePoints
	FROM Activities
	CROSS APPLY OPENJSON(Activity_Meta_Information, '$.markingScheme' )
	WITH (difficultyLevelId int '$.difficultyLevelId',positivePoints decimal(18,1) '$.positivePoints',negativePoints decimal(18,1) '$.negativePoints')
	WHERE Activity_Type_Id = 3 and Activity_Meta_Information != ''
),
cteQuestionScore AS
(
	SELECT Activity_Id,
	(select positivePoints from cteQuizPointsForDifficultyLevel where cteQuizPointsForDifficultyLevel.Activity_Id = Activities.Activity_Id
	and difficultyLevelId = Quiz_Question_Objects.Difficulty_Level) as Score
	FROM Activities
	INNER JOIN Quiz_Question_Objects on Activities.Activity_Id = Quiz_Question_Objects.Quiz_Id
	WHERE Activity_Type_Id = 3 and Activity_Meta_Information != ''
),
cteAggregateScore AS
(
	select Activity_Id,SUM(score) as score from cteQuestionScore group by Activity_Id
),
cteQuizDetails AS 
(
	SELECT 
	Activities.Activity_Id,
	Participant_User_Id as User_Id,
	Quiz_Participant_Answers.Question_No,
	positivePoints as QuestionScore,
	CASE WHEN Is_Correct = 1
	THEN 
	positivePoints
	ELSE
	negativePoints
	END as score,
	Is_Correct

	FROM Activities  
	INNER JOIN Quiz_Question_Objects ON Activities.Activity_ID = Quiz_Question_Objects.Quiz_Id
	INNER JOIN Quiz_Participant_Answers ON Activities.Activity_ID = Quiz_Participant_Answers.Quiz_Id and Quiz_Question_Objects.Question_No = Quiz_Participant_Answers.Question_No 
	INNER JOIN cteQuizPointsForDifficultyLevel ON cteQuizPointsForDifficultyLevel.Activity_Id = Activities.Activity_Id and difficultyLevelId = Quiz_Question_Objects.Difficulty_Level
	WHERE Activities.Activity_Type_ID = 3
)
SELECT Activity_Id  as ActivityId,
User_Id as UserId,
SUM(Score) as UserScore,
SUM(QuestionScore) as QuestionTotalScore,
CASE WHEN SUM(isnull(Score,0)) > 0
THEN
	CASE WHEN SUM(isnull(QuestionScore,0)) > 0
	THEN
		CAST(isnull(SUM(isnull(Score,0))/SUM(QuestionScore)*100,0) AS decimal(18,0))
	ELSE
		CAST(isnull(SUM(isnull(Score,0)),0) AS decimal(18,0))
	END
ELSE
	0
END AS UserScorePercentage,
CASE WHEN 0<(select passCriteria from ctePassCriteriaForActivity where Activity_Id = cteQuizDetails.Activity_Id)
THEN
	(CASE WHEN SUM(QuestionScore) > 0
	THEN
	(
		CASE WHEN ROUND(SUM(Score)/SUM(QuestionScore)*100,0) >=
		(
			select passCriteria from ctePassCriteriaForActivity where Activity_Id = cteQuizDetails.Activity_Id
		)
		THEN 'Pass' ELSE 'Fail' END 
	)
	ELSE
		'Pass'
	END)
ELSE
	'Pass'
	END
as Result,
SUM(cast(Is_Correct as int)) as CorrectCount,
(
	select Count(Question_No) from Quiz_Question_Objects where Quiz_Id = cteQuizDetails.Activity_Id
) as QuestionCount
FROM
cteQuizDetails 
group by Activity_Id,User_Id 




GO
---- End of Script 7


SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
-- =============================================
-- Create Date: <Create Date, October 5 2022, >
-- Description: <Description, SP For Calculating Scorecard Points, >
-- =============================================
CREATE OR ALTER PROCEDURE [dbo].[CalculateScorecardPoints]
	@scorecardId INT
AS
BEGIN

--DROP Table If exists #tmpJourneyEvaluationInfo
--DROP Table If exists #tblChildElements
--DROP Table If exists #tblChildElementScore
--DROP Table If exists #tblParentScore
--DROP Table If exists #tblParentScore
--DROP Table If exists #tblJourneyScore
--Declare @scorecardId int = 2

Declare @journeyId int 
Declare @canCheckThreshold nvarchar(10)
Declare @assignmentFlow int
Declare @query nvarchar(max)
Declare @durationDays int
Declare @subjectiveAssementElementType int = 6
Declare @quizElementType int = 7

CREATE TABLE #tmpJourneyEvaluationInfo  
(  
	Journey_Id INT,  
	Evaluation_Id INT,  
	Evaluation_Run_Id INT,  
	User_Id INT  
)
CREATE TABLE #tblChildElements
(
	scorecardId int,
	userId int,
	componentId int,
	componentType int,
	parentComponentId int,
	userPercentage float null,
	weightage float,
	threshold float
)
CREATE TABLE #tblChildElementScore
(
	userId int,
	componentId int,
	componentType int,
	parentComponentId int,
	score float null,
	result nvarchar(100)
)
CREATE TABLE #tblParentScore
(
	userId int,
	componentId int,
	componentType int,
	score float,
	result nvarchar(100)
)
CREATE TABLE #tblJourneyScore
(
	userId int,
	journeyScore float,
	isFinal int,
	result nvarchar(100)
)
Set @journeyId = (Select Entity_Id from scorecards where Entity_type = 2 and Scorecard_Id = @scorecardId)
Set @canCheckThreshold = (Select Json_Value(ScoreCard_MetaData,'$.includeElementPassCriteria') From scorecards where Entity_type = 2 and Scorecard_Id = @scorecardId
							and ScoreCard_MetaData is not null and ISJSON(ScoreCard_MetaData) > 0)
Set @assignmentFlow = (Select Cast(ISNULL(JSON_VALUE(Journey_MetaData,'$.assignmentFlow'),0) as int) From Learner_Journeys where Journey_Id = @journeyId and ISJSON(Journey_MetaData)>0)
Set @durationDays = (Select ISNULL(max(Launch_Day),0) From Journey_Mandatory_Learning where Journey_Id = @journeyId)

BEGIN
	Insert Into #tmpJourneyEvaluationInfo
	Select  
	jm.Journey_Id,  
	Evaluation_Id,  
	Evaluation_Run_Id,  
	ju.User_Id  
	From   
	Journey_Mandatory_Learning jm  
	INNER JOIN Journey_Users ju on jm.Journey_Id = ju.Journey_Id  
	CROSS APPLY OPENJSON(ju.Journey_User_Meta)  
	WITH(  
	EvaluationRuns nvarchar(MAX)  '$.evaluationRuns' AS JSON  
	)  
	CROSS APPLY OPENJSON(EvaluationRuns) WITH (  
	LaunchDay INT '$.launchDay',  
	Evaluation nvarchar(max) '$.evaluations' AS JSON  
	)  
	CROSS APPLY OPENJSON(Evaluation) WITH (  
	Evaluation_Id INT '$.evaluationId',  
	Evaluation_Run_Id INT '$.evaluationRunId'  
	)  
	where jm.Journey_Id = @journeyId
	GROUP BY jm.Journey_Id, Evaluation_Id, Evaluation_Run_Id, ju.User_Id  
END
--(Activity_Type_Id + 4) For Checking Subjective element type and quiz element type in Scorecard
BEGIN
	SET @query = '
	Insert Into #tblChildElements
	Select '+Cast(@scorecardId as nvarchar(10))+',sucs.User_Id,sc.Component_Id,sucs.component_Type,sc.Parent_Component_Id,
	case when sucs.component_Type = 3 then (Select Case When Completion_Percentage = 0 then NULL else Completion_Percentage End From Module_Audiences Where user_Id = sucs.user_Id and module_Id = sucs.component_Id)
		when sucs.component_Type = 4 then (Select Case When Percentage_Completion = 0 then NULL else Percentage_Completion End From Artifact_Audiences Where user_Id = sucs.user_Id and Artifact_Id = (Select Artifact_Id from Artifacts where id = sucs.component_Id))
		when sucs.component_Type = 5 then 
			case when (Select Evaluation_Status From Evaluation_Audiences where Evaluation_Id = sucs.component_Id and Evaluatee_user_Id = sucs.user_Id and Evaluation_Run_Id =
			(Select top 1 Evaluation_Run_Id from #tmpJourneyEvaluationInfo where User_Id = sucs.user_Id and Evaluation_Id = sucs.component_Id and Journey_Id='+Cast(@journeyId as nvarchar(10))+')) = 1
			then 100 else NULL end
		When sucs.component_Type = 2 and (Select (Activity_Type_ID + 4) from Activities where activity_Id = sucs.Component_Id) = '+Cast(@subjectiveAssementElementType as nvarchar(10))+' then 
			case when (select Json_Value(Grading_Settings,''$.allowGrading'') From Assignments Where Assignment_Id = sucs.Component_Id) = ''true''
				then (Select UserScorePercentage From Assignment_grades_View where userId = sucs.user_Id and ActivityId = sucs.Component_Id) else (Select ISNULL(Is_Complete,0)*100 From Learner_Activity_Completion where User_Id = sucs.user_Id and Activity_Id = sucs.Component_Id) End
		When sucs.component_Type = 2 and (Select (Activity_Type_ID + 4) from Activities where activity_Id = sucs.Component_Id) = '+Cast(@quizElementType as nvarchar(10))+' then
		(Select case when UserScorePercentage > 0 then UserScorePercentage else NULL end From QuizScore_View where userId = sucs.user_Id and ActivityId = sucs.component_Id) 
		when sucs.component_Type = 2 and (Select ISNULL(Is_Complete,0) From Learner_Activity_Completion where user_Id = sucs.user_Id and Activity_Id = sucs.component_Id) = 1 then 100 else NULL
	end as userPercentage,
	sc.Weightage,sc.Threshold 
	From Scorecard_Components sc
	Inner Join Scorecard_user_component_score sucs on sc.component_Id = sucs.component_Id '+
	IIF(@assignmentFlow = 3,'Inner Join Journey_Users ju on ju.user_Id = sucs.user_Id','')+'
	Where sc.scorecard_Id ='+ Cast(@scorecardId as nvarchar(10)) +'and sc.component_Type <> 1 '+
	IIF(@assignmentFlow = 3, 'and DATEDIFF(DAY,ju.Launched_Date,GETUTCDATE()) <= '+Cast(@durationDays as nvarchar(10))+'', '')+''
	--print(@query)
	EXEC(@query)
END

BEGIN
	Insert Into #tblChildElementScore
	Select userId,componentId,componentType,parentComponentId,
	case when userPercentage is null then null else (ISNULL(userPercentage,0)*(ISNULL(weightage,0)/100)) end as userScore,
	Case When ISNULL(userPercentage,0) >= threshold then 'pass' else 'fail' end as result
	From #tblChildElements
END

BEGIN
	Insert Into #tblParentScore
	Select sucs.user_Id,sucs.Component_Id,sucs.Component_Type,
	(Sum(ISNULL(eleScore.Score,0))*(ISNULL(sc.Weightage,0)/100)) as parentScore,
	Case When (Sum(ISNULL(eleScore.Score,0))) >= sc.Threshold then 'pass' else 'fail' end as Result 
	From Scorecard_user_Component_Score sucs
	Inner Join scorecard_Components sc on sc.Component_Id = sucs.component_Id
	Inner Join #tblChildElements ele on ele.parentComponentId = sucs.Component_Id and ele.userId = sucs.User_Id
	Inner Join #tblChildElementScore eleScore on eleScore.componentId = ele.componentId and eleScore.userId = ele.userId 
	where sucs.Scorecard_Id = @scorecardId and sucs.Component_Type = 1 
	group by sucs.user_Id,sucs.Component_Id,sucs.Component_Type,sc.Weightage,sc.Threshold
END

BEGIN
	Update sucs
	Set sucs.Score = eleScore.Score,
	sucs.Pass_Result = eleScore.result,
	sucs.Updated_On = GETUTCDATE()
	From Scorecard_user_component_score sucs
	Inner Join #tblChildElementScore eleScore on eleScore.componentId = sucs.Component_Id and eleScore.userId = sucs.user_Id
	Where sucs.ScoreCard_Id = @scorecardId

	Update sucs
	Set sucs.Score = parentScore.score,
	sucs.Pass_Result = parentScore.result,
	sucs.Updated_On = GETUTCDATE()
	From Scorecard_user_component_score sucs
	Inner Join #tblParentScore parentScore on sucs.user_Id = parentScore.userId and sucs.Component_Id = parentScore.componentId
	Where sucs.ScoreCard_Id = @scorecardId and sucs.Component_Type = 1
END

IF EXISTS(Select componentId From #tblChildElements)
BEGIN
	Insert Into #tblJourneyScore
	Select sucs.user_Id,sum(ISNULL(sucs.Score,0)) as journeyScore,
	Case When (Select Cast(Is_Complete as int)  from Journey_user_Summary where journey_Id = @journeyId  and user_Id = sucs.user_Id) = 1 then 1 else 0 end,
	Case when @canCheckThreshold = 'false' then
		Case when (Select Pass_Criteria_Score From Scorecards where Scorecard_Id = @scorecardId) <= (sum(ISNULL(sucs.Score,0))) then 'pass' else 'fail' end else MIN(sucs.Pass_Result) end
	From scorecard_user_component_score sucs
	where sucs.scorecard_Id = @scorecardId and sucs.Component_Id in (Select Component_Id From ScoreCard_Components where ScoreCard_Id = @scorecardId and Parent_Component_Id = 0)
	group by sucs.user_Id
END

Update sus 
Set sus.Score = #tblJourneyScore.journeyScore,
sus.Is_Final = #tblJourneyScore.isFinal,
sus.Pass_Result = #tblJourneyScore.result,
sus.Updated_On = GETUTCDATE()
From scorecard_user_score sus
Inner join #tblJourneyScore on #tblJourneyScore.userId = sus.user_Id
Where sus.ScoreCard_Id = @scorecardId

END

GO
---- End of Script 8


SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

CREATE OR ALTER FUNCTION dbo.GetCurrentSkillProficiency(@targetProf INT, @skillScore INT)         
RETURNS DECIMAL(18,2)          
AS          
BEGIN   

	 DECLARE @computedProf DECIMAL(18,2) = NULL;
    IF ( @targetProf IS NULL or @skillScore IS NULL )
        SET @computedProf = NULL
    ELSE IF @skillScore > 50
        SET @computedProf = @targetProf - (100.0 - @skillScore) / 100.0
    ELSE IF @skillScore > 25
        SET @computedProf = @targetProf - 0.5 - (50.0 - @skillScore) / 50.0
    ELSE IF @skillScore > 0
        SET @computedProf = 1 + ((@targetProf - 2)/25.0) * @skillScore
    return @computedProf

END
GO
---- End of Script 9


IF COL_LENGTH('Evaluations', 'Is_Scoring_Enabled') IS NULL
BEGIN
	ALTER TABLE Evaluations ADD  Is_Scoring_Enabled BIT
END
GO

IF COL_LENGTH('Evaluations', 'Is_Question_Attachement_Allowed') IS NULL
BEGIN
	ALTER TABLE Evaluations ADD  Is_Question_Attachement_Allowed BIT
END
GO

IF COL_LENGTH('Evaluations', 'Is_Response_Attachement_Allowed') IS NULL
BEGIN
	ALTER TABLE Evaluations ADD  Is_Response_Attachement_Allowed BIT
END
GO

IF COL_LENGTH('Evaluations_DELETED', 'Is_Scoring_Enabled') IS NULL
BEGIN
	ALTER TABLE Evaluations_DELETED ADD Is_Scoring_Enabled BIT
END
GO

IF COL_LENGTH('Evaluations_DELETED', 'Is_Question_Attachement_Allowed') IS NULL
BEGIN
	ALTER TABLE Evaluations_DELETED ADD Is_Question_Attachement_Allowed BIT
END
GO

IF COL_LENGTH('Evaluations_DELETED', 'Is_Response_Attachement_Allowed') IS NULL
BEGIN
	ALTER TABLE Evaluations_DELETED ADD  Is_Response_Attachement_Allowed BIT
END
GO
IF COL_LENGTH('Evaluation_Questions', 'Is_Evidence_Required') IS NULL
BEGIN
	ALTER TABLE Evaluation_Questions ADD Is_Evidence_Required BIT
END
GO

IF COL_LENGTH('Evaluation_Questions_Deleted', 'Is_Evidence_Required') IS NULL
BEGIN
	ALTER TABLE Evaluation_Questions_Deleted ADD Is_Evidence_Required BIT
END
GO
---- End of Script 10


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
	E.Evaluation_Type <> 3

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
	UPDATE Evaluation_Aggregations set @count = ISNULL(Aggregation_Value,0) - 1,Aggregation_Value = ISNULL(Aggregation_Value,0) - 1 
	where 
	Evaluation_Id  = @evaluationId 
	and (Evaluation_Run_Id = @evaluationRunId or Evaluation_Run_Id is null)
	and (Evaluation_Question_Id = @evaluationQuestionId or @evaluationQuestionId is null)
	and (External_Question_Id = @externalQuestionId or @externalQuestionId is null)
	and Aggregation_Type = 1
	and ISNULL(Aggregation_Value,0) <> 0

	-- Update SUM Aggregate
	UPDATE Evaluation_Aggregations set @sum =  ISNULL(Aggregation_Value,0) - ISNULL(@points,0),Aggregation_Value = ISNULL(Aggregation_Value,0) - ISNULL(@points,0) 
	where 
	Evaluation_Id  = @evaluationId 
	and (Evaluation_Run_Id = @evaluationRunId or Evaluation_Run_Id is null)
	and (Evaluation_Question_Id = @evaluationQuestionId or @evaluationQuestionId is null)
	and (External_Question_Id = @externalQuestionId or @externalQuestionId is null)
	and Aggregation_Type = 2
	and ISNULL(Aggregation_Value,0) <> 0

	--Update AVG Aggregate
	UPDATE Evaluation_Aggregations set Aggregation_Value = case when @count <> 0 then  @sum/@count else 0 end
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
		)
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
		)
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
				label NVARCHAR(200) '$.label',
				aggregateValue DECIMAL '$.aggregateValue'
			)
			FOR JSON PATH
		)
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
---- End of Script 11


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
	E.Evaluation_Type <> 3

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
		UPDATE Evaluation_Aggregations set @count = ISNULL(Aggregation_Value,0) + 1,Aggregation_Value = ISNULL(Aggregation_Value,0) + 1 
		where 
		Evaluation_Id  = @evaluationId 
		and Evaluation_Run_Id is null
		and (Evaluation_Question_Id = @evaluationQuestionId or @evaluationQuestionId is null)
		and (External_Question_Id = @externalQuestionId or @externalQuestionId is null)
		and Aggregation_Type = 1

		-- SUM Aggregation  for NULL
		UPDATE Evaluation_Aggregations set @sum =  ISNULL(Aggregation_Value,0) + ISNULL(@points,0),Aggregation_Value = ISNULL(Aggregation_Value,0) + ISNULL(@points,0) 
		where 
		Evaluation_Id  = @evaluationId 
		and Evaluation_Run_Id is null
		and (Evaluation_Question_Id = @evaluationQuestionId or @evaluationQuestionId is null)
		and (External_Question_Id = @externalQuestionId or @externalQuestionId is null)
		and Aggregation_Type = 2

		-- AVG Aggregation for NULL
		UPDATE Evaluation_Aggregations set Aggregation_Value = case when @count <> 0 then  @sum/@count else 0 end 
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
				UPDATE Evaluation_Aggregations set @count = ISNULL(Aggregation_Value,0) + 1,Aggregation_Value = ISNULL(Aggregation_Value,0) + 1 
				where
				Evaluation_Id  = @evaluationId 
				and Evaluation_Run_Id = @evaluationRunId
				and (Evaluation_Question_Id = @evaluationQuestionId or @evaluationQuestionId is null)
				and (External_Question_Id = @externalQuestionId or @externalQuestionId is null)
				and Aggregation_Type = 1		

				-- SUM Aggregation
				UPDATE Evaluation_Aggregations set @sum =  ISNULL(Aggregation_Value,0) + ISNULL(@points,0),Aggregation_Value = ISNULL(Aggregation_Value,0) + ISNULL(@points,0) 
				where 
				Evaluation_Id  = @evaluationId 
				and Evaluation_Run_Id = @evaluationRunId
				and (Evaluation_Question_Id = @evaluationQuestionId or @evaluationQuestionId is null)
				and (External_Question_Id = @externalQuestionId or @externalQuestionId is null)
				and Aggregation_Type = 2

				-- AVG Aggregation
				UPDATE Evaluation_Aggregations set Aggregation_Value = case when @count <> 0 then  @sum/@count else 0 end 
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
			)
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
			)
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
					label NVARCHAR(200) '$.label',
					aggregateValue DECIMAL '$.aggregateValue'
				)
				FOR JSON PATH
			)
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
---- End of Script 12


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
		E.Evaluation_Type = 3 
		AND EA.Evaluation_Status = 1 
		AND DEA.Evaluation_Status = 0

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
		UPDATE Evaluation_Aggregations set @count = ISNULL(Aggregation_Value,0) + 1,Aggregation_Value = ISNULL(Aggregation_Value,0) + 1 
		where 
		Evaluation_Id  = @evaluationId 
		and Evaluation_Run_Id is null
		and (Evaluation_Question_Id = @evaluationQuestionId or @evaluationQuestionId is null)
		and (External_Question_Id = @externalQuestionId or @externalQuestionId is null)
		and Aggregation_Type = 1

		-- SUM Aggregation  for NULL
		UPDATE Evaluation_Aggregations set @sum =  ISNULL(Aggregation_Value,0) + ISNULL(@points,0),Aggregation_Value = ISNULL(Aggregation_Value,0) + ISNULL(@points,0) 
		where 
		Evaluation_Id  = @evaluationId 
		and Evaluation_Run_Id is null
		and (Evaluation_Question_Id = @evaluationQuestionId or @evaluationQuestionId is null)
		and (External_Question_Id = @externalQuestionId or @externalQuestionId is null)
		and Aggregation_Type = 2

		-- AVG Aggregation for NULL
		UPDATE Evaluation_Aggregations set Aggregation_Value = case when @count <> 0 then  @sum/@count else 0 end 
		where 
		Evaluation_Id  = @evaluationId 
		and Evaluation_Run_Id is null
		and (Evaluation_Question_Id = @evaluationQuestionId or @evaluationQuestionId is null)
		and (External_Question_Id = @externalQuestionId or @externalQuestionId is null)
		and Aggregation_Type = 3
	
		IF @evaluationRunId IS NOT NULL
		BEGIN 
			-- Count Aggregation
			UPDATE Evaluation_Aggregations set @count = ISNULL(Aggregation_Value,0) + 1,Aggregation_Value = ISNULL(Aggregation_Value,0) + 1 
			where
			Evaluation_Id  = @evaluationId 
			and Evaluation_Run_Id = @evaluationRunId
			and (Evaluation_Question_Id = @evaluationQuestionId or @evaluationQuestionId is null)
			and (External_Question_Id = @externalQuestionId or @externalQuestionId is null)
			and Aggregation_Type = 1		

			-- SUM Aggregation
			UPDATE Evaluation_Aggregations set @sum =  ISNULL(Aggregation_Value,0) + ISNULL(@points,0),Aggregation_Value = ISNULL(Aggregation_Value,0) + ISNULL(@points,0) 
			where 
			Evaluation_Id  = @evaluationId 
			and Evaluation_Run_Id = @evaluationRunId
			and (Evaluation_Question_Id = @evaluationQuestionId or @evaluationQuestionId is null)
			and (External_Question_Id = @externalQuestionId or @externalQuestionId is null)
			and Aggregation_Type = 2

			-- AVG Aggregation
			UPDATE Evaluation_Aggregations set Aggregation_Value = case when @count <> 0 then  @sum/@count else 0 end 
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
			)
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
			)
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
					label NVARCHAR(200) '$.label',
					aggregateValue DECIMAL '$.aggregateValue'
				)
				FOR JSON PATH
			)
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
---- End of Script 13


/****** Object:  StoredProcedure [dbo].[UpdateJourneySummaryForUser]    Script Date: 10/15/2022 8:57:29 AM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE OR ALTER PROCEDURE [dbo].[UpdateJourneySummaryForUser]
	@userIds NVARCHAR(MAX),
	@journeyId INT
AS
BEGIN  
  
DECLARE @userId INT;
DECLARE @Query NVARCHAR(MAX)

--DECLARE @journeyId INT = 5240
--DECLARE @userIds NVARCHAR(MAX) = '274322'

--drop table if exists #tmpJourneyElement  
--drop table if exists #tmpJourneyEvaluationInfo  
--drop table if exists #tmpUserIds  
--drop table if exists #tmpJourneySummary  
--drop table if exists #tblJourneyDates


CREATE TABLE #tmpJourneyElement  
(  
 elementId INT,  
 isComplete BIT,  
 userId INT  
)  
  
CREATE TABLE #tmpJourneyEvaluationInfo  
(  
 Journey_Id INT,  
 Evaluation_Id INT,  
 Evaluation_Run_Id INT,  
 User_Id INT  
)  
  
CREATE TABLE #tmpUserIds  
(  
 userId INT  
)  

CREATE TABLE #tblJourneyDates
(
	User_Id INT,
	Start_Date DATETIME,
	End_Date DATETIME
)

INSERT INTO #tmpUserIds  
Select CAST(value as INT) from string_split(@userIds,',')  
  
DECLARE @elementCount INT = (Select count(1) From Journey_Mandatory_Learning WHERE Journey_Id = @journeyId)  
  
IF @elementCount > 0  
BEGIN  
 IF exists (Select 1 from Journey_Mandatory_Learning WHERE Journey_Id = @journeyId AND Learning_Item_Type = 1 )  
 BEGIN  
  INSERT INTO #tmpJourneyElement  
  Select distinct
  jm.Learning_Item_Id,  
  ma.Is_Complete,  
  ma.User_Id  
  From  
  Journey_Mandatory_Learning jm  
  INNER JOIN Module_Audiences ma ON jm.Learning_Item_Id = ma.Module_ID  
  INNER JOIN #tmpUserIds ON ma.User_Id = #tmpUserIds.userId  
  WHERE jm.Journey_Id = @journeyId and jm.Learning_Item_Type = 1  
 END  
  
 IF exists (Select 1 from Journey_Mandatory_Learning WHERE Journey_Id = @journeyId AND Learning_Item_Type = 2 )  
 BEGIN  
  INSERT INTO #tmpJourneyElement  
  Select distinct
  jm.Learning_Item_Id,  
  aa.Is_Complete,  
  aa.User_Id  
  From  
  Journey_Mandatory_Learning jm  
  INNER JOIN Artifacts ar on ar.Id = jm.Learning_Item_Id  
  INNER JOIN Artifact_Audiences aa ON ar.Artifact_Id = aa.Artifact_Id  
  INNER JOIN #tmpUserIds ON aa.User_Id = #tmpUserIds.userId  
  WHERE jm.Journey_Id = @journeyId and jm.Learning_Item_Type = 2  
 END  
  
 IF exists (Select 1 from Journey_Mandatory_Learning WHERE Journey_Id = @journeyId AND Learning_Item_Type = 4 )  
 BEGIN  
  INSERT INTO #tmpJourneyEvaluationInfo  
  Select  
  jm.Journey_Id,  
  Evaluation_Id,  
  Evaluation_Run_Id,  
  ju.User_Id  
  From   
  Journey_Mandatory_Learning jm  
  INNER JOIN Journey_Users ju on jm.Journey_Id = ju.Journey_Id  
  CROSS APPLY OPENJSON(ju.Journey_User_Meta)  
  WITH(  
   EvaluationRuns nvarchar(MAX)  '$.evaluationRuns' AS JSON  
  )  
  CROSS APPLY OPENJSON(EvaluationRuns) WITH (  
   LaunchDay INT '$.launchDay',  
   Evaluation nvarchar(max) '$.evaluations' AS JSON  
  )  
  CROSS APPLY OPENJSON(Evaluation) WITH (  
   Evaluation_Id INT '$.evaluationId',  
   Evaluation_Run_Id INT '$.evaluationRunId'  
  )  
  Where jm.Journey_Id = @journeyId
  GROUP BY jm.Journey_Id, Evaluation_Id, Evaluation_Run_Id, ju.User_Id  
  
  INSERT INTO #tmpJourneyElement  
  Select
  ea.Evaluation_Id,  
  case when AVG(ea.Evaluation_Status) = 1 then 1 else 0 end,  
  ea.Evaluatee_User_Id  
  From  
  Journey_Mandatory_Learning jm  
  LEFT JOIN #tmpJourneyEvaluationInfo je on je.Journey_Id = jm.Journey_Id and jm.Learning_Item_Id = je.Evaluation_Id  
  LEFT JOIN Evaluation_Audiences ea on ea.Evaluation_Id = je.Evaluation_Id and ea.Evaluation_Run_Id = je.Evaluation_Run_Id and ea.Evaluatee_User_Id = je.User_Id  
  INNER JOIN #tmpUserIds ON ea.Evaluatee_User_Id = #tmpUserIds.userId  
  WHERE jm.Journey_Id = @journeyId and jm.Learning_Item_Type = 4  
  GROUP BY ea.Evaluation_Id, ea.Evaluation_Run_Id, ea.Evaluatee_User_Id  
 END  
  
 CREATE TABLE #tmpJourneySummary  
 (  
	Journey_Id INT,  
	User_Id INT,  
	Learning_Items_Assigned INT,  
	Learning_Items_Completed INT,  
	Learning_Items_Count INT,  
	Is_Complete INT  
 )  
  
 INSERT INTO #tmpJourneySummary  
  SELECT   
  @journeyId,  
  userId,  
  (SELECT COUNT(1) FROM #tmpJourneyElement where userId = #tmpUserIds.userId)  
  ,(SELECT ISNULL(SUM( CASE WHEN isComplete = 1 THEN 1 ELSE 0 END),0) FROM #tmpJourneyElement where userId = #tmpUserIds.userId)  
  ,@elementCount  
  ,(SELECT CASE WHEN (SUM( CASE WHEN isComplete = 1 THEN 1 ELSE 0 END) = @elementCount)  THEN 1 ELSE 0 END FROM #tmpJourneyElement where userId = #tmpUserIds.userId)  
  FROM #tmpUserIds  
  
 --Update Start Date and End for the Journey Users 
	SET @Query = N'
		INSERT INTO #tblJourneyDates
		Select
		a.User_Id,
		MIN(Start_Date),
		MAX(End_Date)
		from
		(
		Select Journey_Users.User_Id as User_Id, Learning_Item_Id, Module_Audiences.Started_On as Start_Date, Completed_On as End_Date from
		Journey_Mandatory_Learning
		INNER JOIN Journey_Users On Journey_Users.Journey_Id = Journey_Mandatory_Learning.Journey_Id
		INNER JOIN #tmpUserIds on Journey_Users.User_Id = #tmpUserIds.userId
		LEFT JOIN Module_Audiences ON Module_Audiences.Module_ID = Journey_Mandatory_Learning.Learning_Item_Id and Module_Audiences.User_Id = Journey_Users.User_Id
		Where Learning_Item_Type = 1 and Journey_Mandatory_Learning.Journey_Id = ' + cast(@journeyId as varchar(100)) + '
		UNION
		Select Journey_Users.User_Id as User_Id, Learning_Item_Id, Artifact_Audiences.Started_On as Start_Date, Completed_On as End_Date from
		Journey_Mandatory_Learning
		INNER JOIN Journey_Users On Journey_Users.Journey_Id = Journey_Mandatory_Learning.Journey_Id
		INNER JOIN #tmpUserIds on Journey_Users.User_Id = #tmpUserIds.userId
		INNER JOIN Artifacts ON Artifacts.Id = Journey_Mandatory_Learning.Learning_Item_Id
		LEFT JOIN Artifact_Audiences ON Artifact_Audiences.Artifact_Id = Artifacts.Artifact_Id and Artifact_Audiences.User_Id = Journey_Users.User_Id
		Where Learning_Item_Type = 2 and Journey_Mandatory_Learning.Journey_Id = ' + cast(@journeyId as varchar(100)) + '
		)a
		INNER JOIN Journey_Users on Journey_Users.User_Id = a.User_Id
		INNER JOIN Learner_Journeys on Learner_Journeys.Journey_Id = Journey_Users.Journey_Id
		INNER JOIN Users on Users.User_Id = a.User_Id
		WHERE Learner_Journeys.Journey_Id = ' + cast(@journeyId as varchar(100)) + 'GROUP BY a.User_Id'

	EXEC(@Query)

 --Updating existing records  
 UPDATE Journey_User_Summary  
  SET Is_Complete =  #tmpJourneySummary.Is_Complete,  
  Learning_Items_Assigned = #tmpJourneySummary.Learning_Items_Assigned,  
  Learning_Items_Completed = #tmpJourneySummary.Learning_Items_Completed,  
  Learning_Items_Count =  #tmpJourneySummary.Learning_Items_Count,
  Started_On = #tblJourneyDates.Start_Date,
  Completed_On = CASE WHEN #tmpJourneySummary.Is_Complete = 1 THEN #tblJourneyDates.End_Date ELSE NULL END
  FROM Journey_User_Summary  
  JOIN #tmpJourneySummary on Journey_User_Summary.User_Id = #tmpJourneySummary.User_Id  
  JOIN #tblJourneyDates on #tmpJourneySummary.User_Id = #tblJourneyDates.User_Id
  WHERE Journey_User_Summary.Journey_Id = @journeyId  
    
 --Inserting records if not already present in the table  
 INSERT INTO Journey_User_Summary(Journey_Id,User_Id,Learning_Items_Assigned,Learning_Items_Completed,Learning_Items_Count,Is_Complete,Started_On,Completed_On)  
 SELECT   
 #tmpJourneySummary.Journey_Id,  
 #tmpJourneySummary.User_Id,  
 #tmpJourneySummary.Learning_Items_Assigned,  
 #tmpJourneySummary.Learning_Items_Completed,  
 #tmpJourneySummary.Learning_Items_Count,  
 #tmpJourneySummary.Is_Complete,
 #tblJourneyDates.Start_Date,
 CASE WHEN #tmpJourneySummary.Is_Complete = 1 THEN #tblJourneyDates.End_Date ELSE NULL END
 from #tmpJourneySummary 
 INNER JOIN #tblJourneyDates ON #tmpJourneySummary.User_Id = #tblJourneyDates.User_Id
 LEFT JOIN Journey_User_Summary on #tmpJourneySummary.Journey_Id = Journey_User_Summary.Journey_Id  
 AND #tmpJourneySummary.User_Id = Journey_User_Summary.User_Id  
 WHERE Journey_User_Summary.User_Id IS NULL  
END  
ELSE  
 BEGIN  
 INSERT INTO #tmpUserIds  
 Select CAST(value as INT) from string_split(@userIds,',')  
 --Updating the Existing Records Counts to 0 when Journey has no Items.  
 UPDATE Journey_User_Summary  
  SET Is_Complete =  0,  
  Learning_Items_Assigned = 0,  
  Learning_Items_Completed = 0,  
  Learning_Items_Count =  0,
  Started_On = null,
  Completed_On = null
  FROM Journey_User_Summary  
  JOIN #tmpUserIds on Journey_User_Summary.User_Id = #tmpUserIds.userId  
  WHERE Journey_User_Summary.Journey_Id = @journeyId  
 END  
END

GO
 
---- End of Script 14


/****** Object:  StoredProcedure [dbo].[SkillScoring_CheckAndUpdateRoleScoreForUser]    Script Date: 23/10/20 5:47:21 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE OR ALTER Procedure [dbo].[SkillScoring_CheckAndUpdateRoleScoreForUser]
	@userId INT,
	@DEBUG INT = 0
AS
BEGIN

	DECLARE @NewRoleScore DECIMAL(18,2);  
	DECLARE @json NVARCHAR(MAX) =   
	  (SELECT TOP 1 Setting_Value FROM Application_Settings WHERE Setting_Id = 47);

	-- Gets the skill category weightages based of Leadership Role
	DECLARE @leadershipRoleUDFId INT= CAST (JSON_VALUE(@json, '$.leadershipRoleUDFId') AS INT)      
	DECLARE @leadershipRoleListItemId INT = 
		(SELECT CAST (Field_Value AS INT) FROM User_Meta_Data WHERE Field_Id = @leadershipRoleUDFId AND User_Id = @userId); 
	DECLARE @functionalCategoryWeight DECIMAL(18,2) =0  
	DECLARE @leadershipCategoryWeight DECIMAL(18,2) =0  
	DECLARE @mindsetCategoryWeight DECIMAL(18,2) =0  
	DECLARE @digitalCategoryWeight DECIMAL(18,2) =0    
	SELECT @functionalCategoryWeight = Role_Functional_Weightage, 
	       @leadershipCategoryWeight = Role_Leadership_Weightage, 
		   @mindsetCategoryWeight = Role_Mindset_Weightage,  
           @digitalCategoryWeight = Role_Digital_Weightage 
	FROM Leadership_Role_Weightages WHERE List_Item_Id = @leadershipRoleListItemId;
  
    -- Get average Skill Scores by Program Category
	-- DROP TABLE IF EXISTS #SkillCategoryScoreAverages;
	CREATE TABLE #SkillCategoryScoreAverages ( 
		Category_Id INT, Avg_Skill_Score DECIMAL(18,2)
	)
	INSERT INTO #SkillCategoryScoreAverages
	SELECT CAT.Category_Id, AVG(SKU.Current_Skill_Score) FROM Program_Categories CAT
	LEFT JOIN Programs P ON P.Program_Category_Id = CAT.Category_Id
	LEFT JOIN Skills S ON S.Program_Id = P.Program_Id
	LEFT JOIN Skill_Users_Mapping SKU ON SKU.Skill_ID = S.Skill_ID 
		AND SKU.User_Id = @userId AND SKU.User_Context_Id = 2 AND SKU.Is_User_Self_Enrolled = 0
	GROUP BY CAT.Category_Id;

	DECLARE @functionalCategoryScore DECIMAL(18,2) = 
		(SELECT ISNULL(Avg_Skill_Score, 0) FROM #SkillCategoryScoreAverages 
		WHERE Category_Id = CAST (JSON_VALUE(@json, '$.skillCategoryIds.functional') AS INT))
	DECLARE @leadershipCategoryScore DECIMAL(18,2) = 
		(SELECT ISNULL(Avg_Skill_Score, 0) FROM #SkillCategoryScoreAverages 
		WHERE Category_Id = CAST (JSON_VALUE(@json, '$.skillCategoryIds.leadership') AS INT))
	DECLARE @mindsetCategoryScore DECIMAL(18,2) =
		(SELECT ISNULL(Avg_Skill_Score, 0) FROM #SkillCategoryScoreAverages 
		WHERE Category_Id = CAST (JSON_VALUE(@json, '$.skillCategoryIds.mindset') AS INT))
	DECLARE @digitalCategoryScore DECIMAL(18,2) =  
		(SELECT ISNULL(Avg_Skill_Score, 0) FROM #SkillCategoryScoreAverages 
		WHERE Category_Id = CAST (JSON_VALUE(@json, '$.skillCategoryIds.digital') AS INT))  
  
	SET @NewRoleScore = (    
	  (@functionalCategoryWeight * @functionalCategoryScore) +     
	  (@leadershipCategoryWeight * @leadershipCategoryScore) +    
	  (@mindsetCategoryWeight * @mindsetCategoryScore)  +  
	  (@digitalCategoryWeight * @digitalCategoryScore)  
	 );

	IF @DEBUG = 1
	BEGIN
		PRINT CONCAT('@functionalCategoryScore = ', @functionalCategoryScore);
		PRINT CONCAT('@leadershipCategoryScore = ', @leadershipCategoryScore);
		PRINT CONCAT('@mindsetCategoryScore = ', @mindsetCategoryScore);
		PRINT CONCAT('@digitalCategoryScore = ', @digitalCategoryScore);
		PRINT CONCAT('@NewRoleScore = ', @NewRoleScore);
	END
  
	  -- Check if record exists in User_Role_Scores   
	 IF EXISTS (SELECT 1 FROM User_Role_Scores WHERE USER_Id = @UserId)  
	 BEGIN    
	   -- Update User_Role_Scores with new values  
	   UPDATE User_Role_Scores   
	   SET    Role_Fitment_Score = @NewRoleScore, Updated_On = GETUTCDATE()  
	   WHERE  USER_Id = @UserId;
	 END
	 ELSE -- Else if User_Role_Scores record does not exist
	 BEGIN  
	  -- INSERT INTO User_Role_Scores  
	  INSERT INTO [dbo].[User_Role_Scores]  
		   ([User_Id]  
		   ,[Role_Fitment_Score]
		   ,[Updated_On])  
		VALUES  
		   (@UserId  
		   ,@NewRoleScore  
		   ,GETUTCDATE())    
	 END  

END
GO
---- End of Script 15


IF NOT EXISTS (
    SELECT 1
FROM application_settings 
    CROSS APPLY OPENJSON(JSON_QUERY(Setting_Value, '$.webEntitlements'))
WHERE setting_id = 33 AND [key] = 'includeAdoptionToolkitInAdminPanel')
BEGIN
    UPDATE application_settings
    SET Setting_Value = JSON_MODIFY(Setting_Value, '$.webEntitlements.includeAdoptionToolkitInAdminPanel', CAST(0 AS BIT))
    WHERE setting_id = 33
END 
GO
---- End of Script 16

IF NOT EXISTS (
    SELECT *
    FROM INFORMATION_SCHEMA.TABLES
    WHERE TABLE_NAME = N'Organisation_Roles'
)
BEGIN
    CREATE TABLE [dbo].[Organisation_Roles]
    (
        [Id] UNIQUEIDENTIFIER PRIMARY KEY DEFAULT NEWID(),
        [Name] NVARCHAR(200) NOT NULL,
        [Designation_List_Item_Id] INT NOT NULL,
        [Department_List_Item_Id] INT NOT NULL,
        [Leadership_List_Item_Id] INT NOT NULL,
        [User_Defined_Fields_Skills_Mapping_Id] INT NOT NULL,
        [Meta_Data] NVARCHAR(max)
    );
END
GO


IF NOT EXISTS (
    SELECT *
    FROM INFORMATION_SCHEMA.TABLES
    WHERE TABLE_NAME = N'Organisation_Role_Mappings'
)
BEGIN
    CREATE TABLE [dbo].[Organisation_Role_Mappings]
    (
        [Id] UNIQUEIDENTIFIER PRIMARY KEY DEFAULT NEWID(),
        [Source_Role_Id] UNIQUEIDENTIFIER,
        [Target_Role_Id] UNIQUEIDENTIFIER,
        [Bidirectional] BIT,
        [Movement_Type] INT NOT NULL,
        CONSTRAINT FK_Organisation_Roles_Source_Role_Id FOREIGN KEY (Source_Role_Id)
        REFERENCES Organisation_Roles(Id),
        CONSTRAINT FK_Organisation_Roles_Target_Role_Id FOREIGN KEY (Target_Role_Id)
        REFERENCES Organisation_Roles(Id)
    );
END
GO


IF EXISTS (
    SELECT 1 
    FROM SYS.EXTENDED_PROPERTIES 
    WHERE [major_id] = OBJECT_ID('Organisation_Role_Mappings') 
    AND [name] = N'MS_Description' 
    AND minor_id = (SELECT column_id FROM sys.all_columns WHERE object_id = OBJECT_ID('Organisation_Role_Mappings') AND Name = 'Movement_Type')
)
BEGIN
    EXEC sys.sp_updateextendedproperty
    @name=N'MS_Description', 
    @value=N'1 - Lateral; 2 - Upward;' , 
    @level0type=N'SCHEMA',
    @level0name=N'dbo', 
    @level1type=N'TABLE',
    @level1name=N'Organisation_Role_Mappings',
    @level2type=N'COLUMN',
    @level2name=N'Movement_Type'
END
ELSE
BEGIN
    EXEC sys.sp_addextendedproperty
    @name=N'MS_Description', 
    @value=N'1 - Lateral; 2 - Upward;' , 
    @level0type=N'SCHEMA',
    @level0name=N'dbo', 
    @level1type=N'TABLE',
    @level1name=N'Organisation_Role_Mappings',
    @level2type=N'COLUMN',
    @level2name=N'Movement_Type'
END
GO


IF NOT EXISTS (
    SELECT *
    FROM INFORMATION_SCHEMA.TABLES
    WHERE TABLE_NAME = N'User_Career_Progression'
)
BEGIN
    CREATE TABLE [dbo].[User_Career_Progression]
    (
        [Id] UNIQUEIDENTIFIER DEFAULT NEWID(),
        [Version] INT DEFAULT 1,
        [User_Id] INT NOT NULL,
        [From_Role_Id] UNIQUEIDENTIFIER,
        [To_Role_Id] UNIQUEIDENTIFIER,
        [Career_Aspiration_Role_Id] UNIQUEIDENTIFIER,
        [Learner_Comments] NVARCHAR(max),
        [Manager_Id] INT NOT NULL,
        [Manager_Comments] NVARCHAR(max),
        [Status] INT NOT NULL,
        [Progression_Snapshot] NVARCHAR(max),
        [Meta_Data] NVARCHAR(max) DEFAULT NULL,
        [Created_On] DATETIME DEFAULT GETUTCDATE(),
        [Updated_On] DATETIME,
        CONSTRAINT FK_Organisation_Roles_From_Role_Id FOREIGN KEY (From_Role_Id)
        REFERENCES Organisation_Roles(Id),
        CONSTRAINT FK_Organisation_Roles_To_Role_Id FOREIGN KEY (To_Role_Id)
        REFERENCES Organisation_Roles(Id)
    );
END
GO


IF EXISTS (
    SELECT 1 
    FROM SYS.EXTENDED_PROPERTIES 
    WHERE [major_id] = OBJECT_ID('User_Career_Progression') 
    AND [name] = N'MS_Description' 
    AND minor_id = (SELECT column_id FROM sys.all_columns WHERE object_id = OBJECT_ID('User_Career_Progression') AND Name = 'Status')
)
BEGIN
    EXEC sys.sp_updateextendedproperty
    @name=N'MS_Description', 
    @value=N'1 - Requested; 2 - Approved; 3 - Rejected; 4 - Completed;' , 
    @level0type=N'SCHEMA',
    @level0name=N'dbo', 
    @level1type=N'TABLE',
    @level1name=N'User_Career_Progression',
    @level2type=N'COLUMN',
    @level2name=N'Status'
END
ELSE
BEGIN
    EXEC sys.sp_addextendedproperty
    @name=N'MS_Description', 
    @value=N'1 - Requested; 2 - Approved; 3 - Rejected; 4 - Completed;' , 
    @level0type=N'SCHEMA',
    @level0name=N'dbo', 
    @level1type=N'TABLE',
    @level1name=N'User_Career_Progression',
    @level2type=N'COLUMN',
    @level2name=N'Status'
END
GO

---- End of Script 17

CREATE OR ALTER PROCEDURE [dbo].[MapSkillToUsers]  
 @userIds NVARCHAR(max),  
 @skillId NVARCHAR(max),  
 @userContext INT,  
 @userRoleName nvarchar(200),  
 @isSelfEnrolled BIT,  
 @competencyLevel INT,
 @metaData NVARCHAR(MAX) = NULL
AS  
BEGIN   
  
  CREATE TABLE #tblUserIds
  (
	User_Id INT
  );
  
  INSERT INTO #tblUserIds 
	SELECT CAST(value AS INT) FROM string_split(@userIds,',')
  
  CREATE TABLE #tblUserIdsToInsert
  (
	User_Id INT
  );

  INSERT INTO #tblUserIdsToInsert
	SELECT #tblUserIds.User_Id from #tblUserIds
	LEFT JOIN Skill_Users_Mapping on #tblUserIds.User_Id = Skill_Users_Mapping.User_Id AND Skill_Users_Mapping.Skill_ID = @skillId AND Skill_Users_Mapping.User_Context_Id = @userContext
	WHERE Skill_Users_Mapping.User_Id IS NULL


  INSERT INTO Skill_Users_Mapping (Skill_ID,User_Id,User_Context_Id,Is_User_Self_Enrolled,Updated_On,Skill_User_Role_Name,Current_Competency_Level,Meta_Data)
    Select @skillId,User_Id,@userContext,@isSelfEnrolled,GETUTCDATE(),@userRoleName,@competencyLevel,@metaData from #tblUserIdsToInsert
  IF(@userContext = 2) -- 2 - Learner
  BEGIN
	UPDATE Skills set Skill_Learners_Count = (Skill_Learners_Count + (Select count(*) from #tblUserIds)),Updated_On = GETUTCDATE() WHERE Skill_ID = @skillId
  END

  Select * from #tblUserIdsToInsert
END  

GO

---- End of Script 18
