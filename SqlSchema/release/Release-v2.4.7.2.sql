

Update Application_Settings SET Setting_Value = JSON_MODIFY(Setting_Value,'$.clientDefaults.classroomGeoLocationRadius',250) WHERE Setting_Id = 42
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
    WHEN 'batchId'     THEN batchId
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
    WHEN 'batchId'     THEN batchId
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
---- End of Script 2


CREATE OR ALTER  PROCEDURE [dbo].[GetModulesForTrainer]
     @skillId INT,
    @userId INT,
    @createdBy  NVARCHAR(500),
    @searchTextList  NVARCHAR(MAX),
    @orderBy NVARCHAR(50),
    @orderByType NVARCHAR(50),
    @offset  INT,
    @limit INT
AS

BEGIN
	DECLARE @sqlquery NVARCHAR(MAX) = ''
        DECLARE @searchCount INT = 0 
	DECLARE @totalCount INT = 0 
	DECLARE @relevantCount INT = 0 
	DECLARE @othersCount INT = 0 
	DECLARE @onlyMeCount INT = 0 

	CREATE TABLE #tmpModule
	(
	     moduleId INT,
	     modulename NVARCHAR(150)
	)

	CREATE TABLE #tmpModuleIdToSearch
	(searchmoduleId INT)

	CREATE TABLE #tmpModuleIdRelevant
	(relevantmoduleId INT)

	CREATE TABLE #tmpModuleIdOthers
	(OthermoduleId INT)

	INSERT INTO #tmpModule
		SELECT Module_ID,Module_Name FROM MODULES WHERE Skill_ID = @skillId

    INSERT INTO #tmpModuleIdOthers
        SELECT DISTINCT module.Module_ID FROM #tmpModule tmpmodule 
        INNER JOIN Modules module
		ON module.Module_Author != @userId and module.Module_ID= tmpmodule.moduleId

	INSERT INTO #tmpModuleIdRelevant
		SELECT DISTINCT modulesaccessibility.Module_ID FROM #tmpModule 
		INNER JOIN Skill_Master_Modules_Accessibility_View modulesaccessibility 
		ON modulesaccessibility.User_Id = @userId AND modulesaccessibility.Skill_Id = @skillId
			AND #tmpModule.moduleId = modulesaccessibility.Module_ID	

	SET @totalCount = (SELECT COUNT(moduleId) FROM #tmpModule)
	SET @othersCount = (SELECT COUNT(OthermoduleId) FROM #tmpModuleIdOthers)
	SET @relevantCount = (SELECT COUNT(relevantmoduleId) FROM #tmpModuleIdRelevant)	
	SET @onlyMeCount = @totalCount-@othersCount

	IF(@createdBy = 'me')
	BEGIN
		DELETE FROM #tmpModule WHERE moduleId NOT IN
			(SELECT relevantmoduleId FROM #tmpModuleIdRelevant)
	END
	ELSE
	IF(@createdBy = 'onlyme') 
	BEGIN	                           
		DELETE FROM #tmpModule WHERE moduleId IN
			(SELECT othermoduleId FROM #tmpModuleIdOthers)
	END
	ELSE
	IF(@createdBy = 'others') 
	BEGIN	                           
		DELETE FROM #tmpModule WHERE moduleId NOT IN
			(SELECT othermoduleId FROM #tmpModuleIdOthers)
	END

	IF(0 <> LEN(@searchTextList))
	BEGIN	
		INSERT INTO #tmpModuleIdToSearch
		SELECT DISTINCT moduleId FROM 
		(
		SELECT DISTINCT Value as searchstring FROM STRING_SPLIT(@searchTextList,',') WHERE Value <> ''
		) SearchQuery
		INNER JOIN #tmpModule ON moduleName LIKE '%'+ SearchQuery.searchstring +'%' 

		SET @searchCount = (SELECT COUNT(searchmoduleId) FROM #tmpModuleIdToSearch)
		DELETE FROM #tmpModule WHERE moduleId NOT IN
			(SELECT searchmoduleId FROM #tmpModuleIdToSearch)
	END

	SELECT @totalCount as totalCount,@onlyMeCount as onlyMeCount,@relevantCount as relevantCount,@searchCount as searchCount,@othersCount as OthersCount
                          
	SET @sqlquery = '
		SELECT 
			module.Module_ID As moduleId,
			module.Module_Name As name,
			module.Updated_On As updatedOn,
			module.Module_State As state,
			module.Module_Type As moduleType,    
			module.Module_Author as author,
			module.Module_Author as authorUserId,
			CAST(module.Allow_Self_Enrollment AS BIT) as allowSelfEnrollment,
			module.Skill_ID  as skillId,
			module.Module_Due_Date as moduleDueDate,
			module.Module_Est_Time as estimatedTime,
			module.Module_LessonId as lessonId,
			module.Module_Description as description,
			module.Module_Activity_Count as activityCount,
			module.Module_Publish_Date as publishDate,
			module.Module_Image_URL as moduleImageUrl,
			module.Module_Metadata as metaInformation,
			module.Target_Competency_Level as targetCompetencyLevel,
			module.Provider_Meeting_Id as providerMeetingId,
			CAST(IIF(EXISTS(Select 1 FROM #tmpModuleIdRelevant tmpRelevant WHERE tmpRelevant.relevantmoduleId = module.module_ID),1,0) AS BIT) as isAccessible,
			(Select Skill_CourseId from Skills where Skill_ID =  module.Skill_ID)  as skillCourseId,		
			(Select First_Name  + '' '' + Last_Name  FROM Users where Users.User_Id = module.Module_Author) as authorName,
			(Select count(*) from Module_Audiences
				WHERE module_id = module.module_id) as allLearnersCount,
			(Select count(*) from Module_Audiences
				WHERE module_id = module.module_id and Is_Complete=1) as completedLearnersCount,
			(Select STRING_AGG(Modules.Module_Name,'','') from Modules INNER JOIN Module_Prerequisites modulePrerequistes ON Modules.module_id = modulePrerequistes.module_id WHERE modulePrerequistes.Prerequesite_Module_Id = module.module_ID) as prerequisiteToModulesList,
			(Select STRING_AGG(Modules.Module_Name,'','') from Modules INNER JOIN Module_Remedial_Courses moduleremedialcourses ON Modules.module_id = moduleremedialcourses.module_ID WHERE moduleremedialcourses.Remedial_Module_Id = module.module_ID ) as remedialToModulesList,	
			(Select Activities.Activity_ID as activityId, Activity_Type_ID as activityType, Activity_Meta_Information as metaInformation, Mapping_Meta_Data as mappingMetadata, Estimated_Duration as estimatedDuration, ISNULL(Activity_Volume,0) as volume FROM Module_Activities_Mapping INNER JOIN Activities ON Module_Activities_Mapping.Activity_ID = Activities.Activity_ID WHERE Module_Activities_Mapping.Module_ID = module.module_id 
				FOR JSON PATH, INCLUDE_NULL_VALUES  
			) as activitiesJson,
			(
				Select  
				Field_Id AS fieldId, 
				List_Item_Id AS listItemId
				FROM Module_User_Defined_Field_Associations WHERE
				Module_User_Defined_Field_Associations.Module_Id = module.module_id 
				FOR JSON PATH, INCLUDE_NULL_VALUES  
			) as moduleUdfMappingJson,
			(
				Select  
				Module_Tags.Tag_Id AS tagId, 
				Tag_Name AS tagName, 
				Is_Primary AS isPrimary
				FROM Module_Tag_Mapping INNER JOIN Module_Tags ON 
				Module_Tags.Tag_Id =  Module_Tag_Mapping.Tag_Id WHERE
				Module_Tag_Mapping.Module_Id = module.module_id 
				FOR JSON PATH, INCLUDE_NULL_VALUES  
			) as moduleTagMappingsJson
			FROM MODULES module INNER JOIN #tmpModule tmpModule ON
			module.module_ID = tmpmodule.moduleId
		'
		SET @sqlquery = @sqlquery + ' ORDER BY ' + 
							CASE WHEN @orderBy  = 'name'  THEN 'name'
							WHEN @orderBy  = 'recent'  THEN 'updatedOn'
							WHEN @orderBy  = 'modulestate'  THEN 'state'
							WHEN @orderBy  = 'moduletype'  THEN 'moduleType'
							ELSE 'name'
							END  + ' ' 
                    + ISNULL(@orderByType,'Asc')  
                            
        SET @sqlquery = @sqlquery + 
                            ' OFFSET ' + ISNULL(CAST(@offset as NVARCHAR(20)),'0') + ' ROWS ' +
						        IIF((ISNULL(CAST(@limit as NVARCHAR(20)),'20') != '-1'), 
                              ' FETCH NEXT ' + ISNULL(CAST(@limit as NVARCHAR(20)),'20') +' ROWS ONLY', '')
        EXEC(@sqlquery)		 

END

---- End of Script 3


CREATE OR ALTER PROCEDURE [dbo].[GetHomePageAnalyticsSummaryForLearner]
	@userId INT,
	@enrolledModulesCount INT OUTPUT,
	@completedModulesCount INT OUTPUT,
	@missedModulesCount INT OUTPUT,
	@timeSpentMinutes INT OUTPUT,
	@enrolledSkillCount INT OUTPUT,
	@pushedSkillCount INT OUTPUT,
	@pulledSkillCount INT OUTPUT,
	@confirmedTeamsCount INT OUTPUT,
	@buzzPostsPosted INT OUTPUT,
	@certificatesEarnedCount INT OUTPUT
AS
BEGIN

DECLARE @timeZone VARCHAR(50) = (select Setting_Value from Application_Settings where Setting_Id = 13)

DECLARE @fullDayHours DECIMAL = 8;

DECLARE @excludeMissedModulesInTodo BIT = (SELECT JSON_VALUE(Setting_Value,'$.clientDefaults.excludePastDueModulesInTodo') FROM Application_Settings  WHERE Setting_Id = 42)

SET @fullDayHours = (select cast(JSON_Value(Setting_Value,'$.classroomModuleConfig.fullDayHours') as DECIMAL) from Application_Settings where Setting_Id = 44 and Setting_Value is not null and Setting_Value <> '' and ISJSON(Setting_Value) > 0)

-- ArtifactTimeSpent refers to Artifact Learning Hours here. 
-- The estimated duration of the artifact is considered if the time spent by the user is greater than the estimated time for the artifact.
DECLARE @artifactTimeSpentMinutes INT = 0;
-- Check whether artifact is enabled and then get the artifact time spent
IF (select JSON_VALUE(Setting_Value, '$.artifactModuleConfig.enabled') from Application_Settings where Setting_Id = 44) = 'true' 
BEGIN
	select  
		@artifactTimeSpentMinutes = isnull(
			sum(
				case when Artifacts.Estimated_Duration_Seconds < Artifact_Audiences.Cumulative_Time_Spent then
					Artifacts.Estimated_Duration_Seconds
				else 
					Artifact_Audiences.Cumulative_Time_Spent
				end
			) / 60, 0
		)
		from Artifact_Audiences
		inner join Artifacts on Artifacts.Artifact_Id = Artifact_Audiences.Artifact_Id
		where user_id = @userId
END

-- Module Related Analytics
--DROP TABLE IF EXISTS #tblSelfPacedModules
--DROP TABLE IF EXISTS #tblClassRoomModules
--DROP TABLE IF EXISTS #tblUserModuleDetails

CREATE TABLE #tblClassRoomModules
(
	Module_Id INT,
	Batch_Id INT,
	Batch_Status INT,
	Attendance INT
)

CREATE TABLE #tblSelfPacedModules
(
	Module_Id INT,
	Estimated_Duration INT
)

CREATE TABLE #tblUserModuleDetails
(
	Module_Id INT,
	Module_Type INT,
	Module_Due_Date DATETIME,
	Completion_Due_Date DATETIME,
	Module_Metadata NVARCHAR(MAX),
	Module_State INT,
	Module_Est_Time INT,
	Audience_Metadata NVARCHAR(MAX),
	Is_Complete BIT,
	Completion_Percentage FLOAT,
	Cumulative_Time_Spent INT
)

insert into #tblUserModuleDetails
select
distinct Module_Audiences.Module_Id,
Module_Type,
Module_Due_Date,
Completion_Due_Date,
Module_Metadata,
Module_State,
Module_Est_Time,
Audience_Metadata,
Is_Complete,
Completion_Percentage,
Cumulative_Time_Spent
from Module_Audiences
inner join Modules on Module_Audiences.Module_Id = Modules.Module_Id
where User_Id = @userId
and 
(
	Module_State = 2 or Module_State = 4
	or 
	(
		(Module_State = 3 or Module_State = 2) 
		and Module_Type = 4
	)
	or 
	(
		(Module_State = 1 or Module_State =  2)
		and
		Module_Type = 2
	)
)

insert into #tblClassRoomModules
select Module_Id,cast(JSON_VALUE(Audience_Metadata,'$.batchId') as int),
(
	select TOP 1 Batch_Status from Module_Batches where  Batch_Id = cast(JSON_VALUE(Audience_Metadata,'$.batchId') as int) 
)batchStatus
,
(
	select TOP 1 1 as attendance from Classroom_Module_Session_Users where Module_Id = #tblUserModuleDetails.Module_Id and User_Id = @userId and Batch_Id = cast(JSON_VALUE(Audience_Metadata,'$.batchId') as int) and Attendance_Status = 1
) 
from #tblUserModuleDetails
where
Module_Type = 4

insert into #tblSelfPacedModules
select
#tblUserModuleDetails.Module_Id,
SUM(Estimated_Duration/60) as Estimated_Duration
from #tblUserModuleDetails
inner join Module_Activities_Mapping on #tblUserModuleDetails.Module_Id = Module_Activities_Mapping.Module_Id
inner join Learner_Activity_Completion on Module_Activities_Mapping.Activity_Id = Learner_Activity_Completion.Activity_Id 
inner join Activities on Learner_Activity_Completion.Activity_Id = Activities.Activity_Id
where 
User_Id = @userId
and Module_Type = 1
group by #tblUserModuleDetails.Module_Id

select 
@enrolledModulesCount = COUNT(#tblUserModuleDetails.Module_Id),
@completedModulesCount = COUNT(case when Is_Complete = 1 then 1 else null end),
@missedModulesCount = COUNT
(
	case when Is_Complete <> 1 
	then
		case when Module_Type = 1
		then
			case when --SP Modules locked after due date, and due date is before current time, is considered Missed
				Module_Metadata is not null and Module_Metadata <> '' and ISJSON(Module_Metadata) > 0 and cast(JSON_VALUE(Module_Metadata,'$.isDueLockNeeded') as bit) = 1
				and Module_Due_Date is not null and DATEDIFF(MINUTE,Module_Due_Date,GETUTCDATE()) > 0
			then 
				1
			WHEN 
			(@excludeMissedModulesInTodo = 1 AND Completion_Due_Date < GETUTCDATE())
			THEN
			 1
			else
				null
			end
		when Module_Type = 2
		then
			 case when
				Module_Metadata is not null and Module_Metadata <> '' and ISJSON(Module_Metadata) > 0 and
				(
					(Module_State = 2 and cast(JSON_VALUE(Module_Metadata,'$.recordSession') as bit) = 0 and Completion_Percentage < 80) -- Completed Live Modules locked where learner has attended less than 80% and recording is not available
					-- Shouldn't count the non started module for missed module count as per the ticket DIS-8224
					--or(Module_State = 1 and DATEDIFF(minute,GETUTCDATE(),cast(JSON_VALUE(Module_Metadata,'$.scheduledDate') as datetime)) < 60) -- when a trainer has forgot to start the session with-in an hour from scheduled time it should get rescheduled. From learner pperspective this will be a missed module
				)
				then
					1
				else
					null
				end
		when Module_Type = 4
		then
			case when Batch_Status = 3 and (attendance is null or attendance = 1) then 1 else null end -- Completed ILT Modules where the user's batch attendance is not marked or where he is. marked as absent.
		else
			null
		end
	else
	null
	end
),
@timeSpentMinutes = 
(
	ISNULL
	(
		SUM
		(
			case 
				when Module_Type = 1 then NULLIF(Estimated_Duration,0)
				when Module_Type = 2 and Is_Complete = 1 and Module_Metadata is not null and Module_Metadata <> '' and ISJSON(Module_Metadata) > 0 then NULLIF(cast(COALESCE(JSON_VALUE(Module_Metadata,'$.actualSessionDuration'),JSON_VALUE(Module_Metadata,'$.sessionDuration')) as decimal(18,2)),0)
				when Module_Type = 4 and Is_Complete = 1 and Audience_Metadata is not null and Audience_Metadata <> '' and ISJSON(Audience_Metadata) > 0 then NULLIF(dbo.GetEstimatedDurationForClassroom(#tblUserModuleDetails.Module_Id,cast(ISNULL(JSON_VALUE(Audience_Metadata,'$.batchId'),0) as int),@timeZone,@fullDayHours),0)
				when Module_Type = 3 and Cumulative_Time_Spent > 0 then Cumulative_Time_Spent 
				when Module_Type = 3 and Module_Est_Time > 0 and Completion_Percentage > 0 then cast((Completion_Percentage * Module_Est_Time) / 100.0 as int)
			else 
				null 
			end
		)
	,0)
	+
	ISNULL
	(
		(
			select TOP 1 cast(JSON_VALUE(ISNULL(NULLIF(User_Preference,''),'{}'),'$.unEnrolledModulesCumulativeTimeSpent') as int) from User_Preference where User_Id = @userId
		)
	,0)
)
from #tblUserModuleDetails
left join #tblSelfPacedModules on #tblUserModuleDetails.Module_Id = #tblSelfPacedModules.Module_Id
left join #tblClassRoomModules on #tblUserModuleDetails.Module_Id = #tblClassRoomModules.Module_Id

set @timeSpentMinutes = @timeSpentMinutes + @artifactTimeSpentMinutes

-- Skill Related Analytics
select 
@enrolledSkillCount = COUNT(Skill_ID),
@pulledSkillCount = COUNT(case when Is_User_Self_Enrolled = 1 then 1 else null end),
@pushedSkillCount = COUNT(case when ISNULL(Is_User_Self_Enrolled,0) = 0 then 1 else null end)
from
Skill_Users_Mapping
where User_Id = @userId and User_Context_Id = 2


-- Team Count
select
@confirmedTeamsCount = COUNT(Teams.Team_Id)
from
Teams inner join Team_Members on Teams.Team_Id = Team_Members.Team_Id
where Member_Id = @userId and Is_Disabled <> 1 and Member_Status = 2

-- BuzzPosts posted count
select
@buzzPostsPosted = COUNT(BuzzPost_Id) from BuzzPosts
where Created_By = @userId and Status <> 1

-- Certificates earned
select
@certificatesEarnedCount = COUNT(User_Certificate_Id)
from
User_Certificates
where User_Id = @userId

END

GO

---- End of Script 4


CREATE OR ALTER FUNCTION [dbo].[GetTimeSpentQuery](@inputJson NVARCHAR(MAX))  
RETURNS NVARCHAR(MAX)  
AS  
BEGIN  
  

-- @fetchType 1 = Pagination Details, 2 = Results  
DECLARE @fetchType INT = JSON_VALUE(@inputJson, '$.fetchType')  
DECLARE @moduleType INT = JSON_VALUE(@inputJson, '$.moduleType')  
DECLARE @activityType INT = JSON_VALUE(@inputJson, '$.activityType')  
DECLARE @provider INT = JSON_VALUE(@inputJson, '$.provider')  
DECLARE @offset INT = JSON_VALUE(@inputJson, '$.offset')  
DECLARE @fetchCount INT = JSON_VALUE(@inputJson, '$.fetchCount')  
DECLARE @orderBy NVARCHAR(50) = JSON_VALUE(@inputJson, '$.orderBy')  
DECLARE @orderByType NVARCHAR(50) = JSON_VALUE(@inputJson, '$.orderByType')  
DECLARE @fromTimePeriod DATETIME = JSON_VALUE(@inputJson, '$.fromTimePeriod')  
DECLARE @toTimePeriod DATETIME = JSON_VALUE(@inputJson, '$.toTimePeriod')  
DECLARE @whereQuery nvarchar(max) = JSON_VALUE(@inputJson, '$.whereQuery')  
DECLARE @isReport bit = JSON_VALUE(@inputJson, '$.isReport')  
DECLARE @includeTotalCount bit = JSON_VALUE(@inputJson, '$.includeTotalCount')  
DECLARE @timezoneOffsetInMins int = JSON_VALUE(@inputJson, '$.timezoneOffsetInMins')  
DECLARE @isudFilter int = JSON_VALUE(@inputJson, '$.isudfFilter')  
DECLARE @hasUserFilter int = JSON_VALUE(@inputJson, '$.hasUserFilter')  
  
DECLARE @spSelectColumns NVARCHAR(MAX)  
DECLARE @spQuery NVARCHAR(MAX) = ''  
DECLARE @iltQuery NVARCHAR(MAX) = '' 
DECLARE @iltPrePostQuery NVARCHAR(MAX) = '' 
DECLARE @moocQuery NVARCHAR(MAX) = '' 
DECLARE @artifactQuery  NVARCHAR(MAX) = '' 

DECLARE @Query NVARCHAR(MAX)  
DECLARE @udfSummaryColumnName NVARCHAR(MAX)  
DECLARE @udfSummaryFields NVARCHAR(MAX)  
DECLARE @isUdfOrderBy BIT   
DECLARE @managerColumnName nvarchar(max)  
DECLARE @managerColumnUserName nvarchar(max)  
 
SELECT @udfSummaryColumnName = ISNULL(@udfSummaryColumnName + ',','')   
        + columnName  
FROM (SELECT Field_Id, case when Field_Type = 'String' then 'MAX(Field_Value_' + cast(Field_ID as varchar(10)) else 'MAX(List_Item_Value_' + cast(Field_ID as varchar(10)) end + ') as [' + IIF(ISNULL(@isReport,0) = 0, REPLACE(Field_Name,' ','_'),Field_Name
) + ']' as columnName FROM Organisation_Meta_Data_Definitions) AS columnNames  
  


SELECT @udfSummaryFields = ISNULL(@udfSummaryFields + ',','')   
        + columnName  
FROM (SELECT Field_Id, IIF(ISNULL(@isReport,0) = 0, REPLACE(Field_Name,' ','_'),Field_Name) as columnName FROM Organisation_Meta_Data_Definitions) AS columnNames  
  
IF EXISTS(select value from string_split(@udfSummaryFields,',') where value = @orderBy)  
    SET @isUdfOrderBy = 1  

IF @isReport = 1  
BEGIN  
     SELECT @managerColumnName = ISNULL(@managerColumnName + ',','')   
     + 'MAX(' + QUOTENAME(Manager_Type_Name) + ') AS ' + QUOTENAME(Manager_Type_Name)  
        FROM (SELECT   
        DISTINCT Manager_Type_Name as Manager_Type_Name,Manager_Type_Id FROM Manager_Type_Definitions) AS columnNames;  
  
        SELECT @managerColumnUserName= ISNULL(@managerColumnUserName + ',','')   
            + 'MAX(' + QUOTENAME(Manager_Type_Name) + ') AS ' + QUOTENAME(Manager_Type_Name)  
        FROM (SELECT   
        DISTINCT CONCAT(Manager_Type_Name,' ','User Id') as Manager_Type_Name,Manager_Type_Id FROM Manager_Type_Definitions) AS columnUserIds;  
END  
  
declare @moduleTerminology VARCHAR(300) = (select SingularForm from Terminology_View where ItemIdentifier = 'term_module' and Language = 'en')  
declare @artifactTerminology VARCHAR(300) = (select SingularForm from Terminology_View where ItemIdentifier = 'term_artefact' and Language = 'en')  
declare @spTerminology VARCHAR(300) = (select SingularForm from Terminology_View where ItemIdentifier = 'term_selfpaced_module' and Language = 'en')  
declare @iltTerminology VARCHAR(300) = (select SingularForm from Terminology_View where ItemIdentifier = 'term_classroom_module' and Language = 'en')    
declare @moocTerminology VARCHAR(300) = (select SingularForm from Terminology_View where ItemIdentifier = 'term_mooc_module' and Language = 'en')    
declare @batchTerminology VARCHAR(300) = 'Batch'    
  
declare @activityTypeHeaderAlias VARCHAR(300) = iif(@isReport = 1, '[Activity Type]', 'activityType')  
declare @activityNameHeaderAlias VARCHAR(300) = iif(@isReport = 1, '[Activity Name]', 'activityName')  
declare @providerHeaderAlias VARCHAR(300) = iif(@isReport = 1, '[Provider]', 'provider')  
declare @moduleTypeHeaderAlias VARCHAR(300) = iif(@isReport = 1, '[' + @moduleTerminology + ' Type]', 'moduleType')  
declare @moduleNameHeaderAlias VARCHAR(300) = iif(@isReport = 1, '[' + @moduleTerminology + ' Name]', 'moduleName')  
declare @activityStatusHeaderAlias VARCHAR(300) = iif(@isReport = 1, '[Activity Status]', 'activityStatus')  
declare @durationHeaderAlias VARCHAR(300) = iif(@isReport = 1, '[Duration (mins)]', 'duration')  
declare @enrolledOnHeaderAlias VARCHAR(300) = iif(@isReport = 1, '[Enrolled On]', 'enrolledOn')  
declare @completedOnHeaderAlias VARCHAR(300) = iif(@isReport = 1, '[Completed On]', 'completedOn')  
declare @languageHeaderAlias VARCHAR(300) = iif(@isReport = 1, '[Language]', 'language')  
declare @userIdAlias VARCHAR(300) = iif(@isReport = 1, '[User ID]', 'userId')  
declare @userNameAlias VARCHAR(300) = iif(@isReport = 1, '[User Name]', 'userName')  
declare @emailAlias VARCHAR(300) = iif(@isReport = 1, '[Email]', 'email')  
declare @userStatusAlias VARCHAR(300) = iif(@isReport = 1, '[User Status]', 'userStatus')  

DECLARE @isArtifactAvailable bit = iif(exists (select 1 from Application_Settings where Setting_Id = 44 and JSON_VALUE(Setting_Value, '$.artifactModuleConfig.enabled') = 'true'), 1, 0);  

declare @userDetailsColumns nvarchar(max) = '';
declare @dummySelectQuery nvarchar(max) = '';


	set @userDetailsColumns = N'
		MAX(Users.User_Name) ' + iif(@isReport = 1, '[User ID]', 'userId') + ',
		MAX(Users.First_Name) + '' '' + MAX(Users.Last_Name) ' + iif(@isReport = 1, '[User Name]', 'userName') + ',
		MAX(Users.Email) ' + iif(@isReport = 1, '[Email]', 'email') + ',
		MAX(Users.User_Status) ' + iif(@isReport = 1, '[User Status]', 'userStatus') + '
	'

	set @dummySelectQuery = N' 
		select top 0 
			' + @userDetailsColumns + '
			' + IIF(@managerColumnName is not null, ',' + @managerColumnName,'') + '
			' + IIF(@managerColumnUserName is not null, ',' + @managerColumnUserName,'') + ',
			null ' + @languageHeaderAlias + ',
			null ' + @moduleNameHeaderAlias + ',
			null ' + @moduleTypeHeaderAlias + ',
			null ' + @providerHeaderAlias +',
			null ' + @activityTypeHeaderAlias + ',
			null ' + @activityNameHeaderAlias + ',
			null ' + @activityStatusHeaderAlias + ',
			null ' + @durationHeaderAlias + ',
			null timeSpent,
			null ' + @enrolledOnHeaderAlias + ',
			null ' + @completedOnHeaderAlias + '
			' + iif(isnull(@udfSummaryColumnName, '') <> '', ' , ' + @udfSummaryColumnName, '') + '
		from Users
		LEFT JOIN UDF_Summary on Users.User_Id = UDF_Summary.User_Id
		' + iif(@isReport = 1, 'LEFT JOIN #tblUserManagerMapping on #tblUserManagerMapping.User_Id = Users.User_Id', '') + '
	'

IF isnull(@moduleType, 1) = 1  
BEGIN  
        SET @spSelectColumns = N'  
        ' + IIF(@fetchType = 1,'null as TotalCount,',iif(@includeTotalCount = 1 and isnull(@isReport, 0) <> 1,'MAX(TotalCount) as TotalCount','')) + '  
        ' + IIF(@fetchType = 1,'Learner_Activity_Analytics.User_Id,','') + '  
        ' + IIF(@fetchType = 1,'cast(Activities.Activity_Id as nvarchar(100)) as Entity_Id,','') + '  
        ' + IIF(@fetchType = 1,'1 as Entity_Type','') + '  
        ' + IIF(@orderBy = 'userId' or @fetchType = 2, iif((@includeTotalCount = 1 and isnull(@isReport, 0) <> 1) OR (@orderBy = 'userId' AND @fetchType = 1),',','') + 'Users.User_Name ' + @userIdAlias,'') + ' 
        ' + IIF(@orderBy = 'userName' or @fetchType = 2,',Users.First_Name + '' '' + Users.Last_Name ' + @userNameAlias,'') + '  
        ' + IIF(@orderBy = 'email' or @fetchType = 2,',[Email] ' + @emailAlias,'') + '  
        ' + IIF(@orderBy = 'userStatus' or @fetchType = 2,',case  
                                            when Users.User_Status = 1 then  
                                                ''Active''  
                                            when Users.User_Status = 2 then  
                                                ''Inactive''  
                                            when Users.User_Status = 3 then  
                                                ''Locked''  
                                            when Users.User_Status = 4 then  
                                                ''Guest''  
                                            else ''Unknown''  
                                        end as  ' + @userStatusAlias,'') + '  
        ' + IIF(@fetchType = 2 and @isReport = 1 and @managerColumnName is not null, ',' + @managerColumnName,'') + '  
        ' + IIF(@fetchType = 2 and @isReport = 1 and @managerColumnUserName is not null, ',' + @managerColumnUserName,'') + '  
        ' + IIF(@orderBy = 'language' or @fetchType = 2, ',isnull(Constants_Language.Language_Name, ''English'') ' + @languageHeaderAlias ,'') + '  
        ' + IIF(@orderBy = 'moduleName' or @fetchType = 2,',Modules.Module_Name ' + @moduleNameHeaderAlias,'') + '  
        ' + IIF(@orderBy = 'moduleType' or @fetchType = 2,',''' + @spTerminology + ''' ' + @moduleTypeHeaderAlias,'') + '  
        ' + IIF(@orderBy = 'provider' or @fetchType = 2,',MOOC_PARTNERS.Partner_Name ' + @providerHeaderAlias,'') + '  
        ' + IIF(@orderBy = 'activityType' or @fetchType = 2,',case   
            when Document_Activity_Details.Activity_Id is not null then  
                ''Go1 Activity''  
            else Constants_Activity_Types.Type_Name   
            end as ' + @activityTypeHeaderAlias,'') + '  
        ' + IIF(@orderBy = 'activityName' or @fetchType = 2,',Activities.Activity_Name ' + @activityNameHeaderAlias,'') + '  
        ' + IIF(@orderBy = 'activityStatus' or @fetchType = 2,',case when Learner_Activity_Completion.Is_Complete = 1   
        then ''Completed''  
        else ''In Progress''  
        end as ' + @activityStatusHeaderAlias,'') + '  
        ' + IIF(@orderBy = 'duration' or @fetchType = 2,',CAST(Activities.Estimated_Duration/60.0 as decimal(18,2)) as ' + @durationHeaderAlias,'') + '  
          
        ' + IIF((@orderBy = 'timeSpent' or @fetchType = 2) and ISNULL(@isReport,0) <> 1,',cast(dbo.MinOfTwo(  
            sum(DATEDIFF(second, Learner_Activity_Analytics.start_time, Learner_Activity_Analytics.end_time)),   
            2 * MAX(Activities.Estimated_Duration)  
        ) / 60.0 as decimal(18,2)) timeSpent','') + '  
		' +  IIF((@orderBy = 'timeSpent' or @fetchType = 2) and ISNULL(@isReport,0) = 1,',IIF(cast(dbo.MinOfTwo(  
            sum(DATEDIFF(second, Learner_Activity_Analytics.start_time, Learner_Activity_Analytics.end_time)),   
            2 * MAX(Activities.Estimated_Duration)  
        ) / 60.0 as decimal(18,2)) between 0.01 and 0.99,''< 1 Minute'',cast(cast(dbo.MinOfTwo(  
            sum(DATEDIFF(second, Learner_Activity_Analytics.start_time, Learner_Activity_Analytics.end_time)),   
            2 * MAX(Activities.Estimated_Duration)  
        ) / 60.0 as decimal(18,2)) as nvarchar(150))) [Time Spent (mins)]','') + '   
        ' + IIF(@orderBy = 'enrolledOn' or @fetchType = 2,',cast(SWITCHOFFSET(Activity_Audiences.start_time, ' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') as Datetime) ' + @enrolledOnHeaderAlias,'') + '  
        ' + IIF(@orderBy = 'completedOn' or @fetchType = 2,',cast(SWITCHOFFSET(Learner_Activity_Completion.Completed_On, ' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') as Datetime) ' + @completedOnHeaderAlias,'') + '  
        ' + iif((@isUdfOrderBy = 1 or @fetchType = 2) and isnull(@udfSummaryColumnName, '') <> '', ' , ' + @udfSummaryColumnName, '') + '  
        '  
  
        set @spQuery = N'               
        select  
            ' + @spSelectColumns + '  
        from   
        ' + IIF(@fetchType = 1,'Learner_Activity_Analytics','#tblEntities inner join Learner_Activity_Analytics on #tblEntities.User_Id = Learner_Activity_Analytics.User_Id and #tblEntities.Entity_Id = Learner_Activity_Analytics.Activity_Id and Entity_Type = 1') + '  
        inner join Module_Activities_Mapping on  Module_Activities_Mapping.Activity_ID = Learner_Activity_Analytics.Activity_Id  
        inner join Activities on Activities.Activity_Id = Learner_Activity_Analytics.Activity_Id  
        inner join Modules on Modules.Module_ID = Module_Activities_Mapping.Module_Id  
         
        ' + IIF(@orderBy = 'activityType' or @fetchType = 2,'inner join Constants_Activity_Types on Constants_Activity_Types.Type_Id = Activities.Activity_Type_Id','') + '  
        ' + IIF(@orderBy in ('activityStatus','completedOn') or @fetchType = 2,'left join Learner_Activity_Completion on Learner_Activity_Completion.Activity_Id = Learner_Activity_Analytics.Activity_Id and Learner_Activity_Completion.User_Id = Learner_Activity_Analytics.User_Id','') + '  
        ' + IIF(@orderBy = 'language' or @fetchType = 2, 'left join Constants_Language   
            on Constants_Language.Disprz_Language_Code in (  
                iif(isjson(Module_Activities_Mapping.Mapping_Meta_Data) = 1, json_value(Module_Activities_Mapping.Mapping_Meta_Data, ''$.contentLanguage''), null),  
                iif(isjson(Modules.Module_Metadata) = 1, json_value(Modules.Module_Metadata, ''$.language''), null)  
            )','') + '  
        ' + IIF(@orderBy = 'activityType' or @activityType is not null or @fetchType = 2,'left join Document_Activity_Details on Document_Activity_Details.Activity_Id = Learner_Activity_Analytics.Activity_Id  
            and Document_Activity_Details.file_extn=''zip''  
            and isnumeric(substring(reverse(Original_File_Url), 4, charindex(''/'', reverse(Original_File_Url)) - 4)) = 1','') + '  
        ' + IIF(@orderBy = 'provider' or @provider is not null or @fetchType = 2,'left join MOOC_PARTNERS on IIF(Modules.Module_Metadata = '''',0,cast(JSON_VALUE(Modules.Module_Metadata,''$.moduleCourseType'') as int)) = Partner_Id','') + '  
        ' + IIF(@hasUserFilter=1 or @orderBy in ('userId','userName','email','userStatus') or @isUdfOrderBy = 1 or @isudFilter = 1 or @fetchType = 2,'INNER JOIN Users on Learner_Activity_Analytics.User_Id = Users.User_Id','') + '  
        ' + IIF(@isUdfOrderBy = 1 or @isudFilter = 1 or @fetchType = 2,'LEFT JOIN UDF_Summary on Learner_Activity_Analytics.User_Id = UDF_Summary.User_Id','') + '  
        ' + iif(@fetchType = 2 and @isReport = 1, 'LEFT JOIN #tblUserManagerMapping on #tblUserManagerMapping.User_Id = Users.User_Id', '') + '  
        ' + IIF(@orderBy = 'enrolledOn' or @fetchType = 2,'cross apply (  
                select min(start_time) start_time, activity_id, user_id   
                from Learner_Activity_Analytics innerActAnalytics  
                where innerActAnalytics.Activity_Id = Learner_Activity_Analytics.Activity_Id and innerActAnalytics.User_Id = Learner_Activity_Analytics.User_Id  
                group by activity_id, user_id   
            ) Activity_Audiences ','') + '  
  
        where Learner_Activity_Analytics.start_time >= ''' + cast(@fromTimePeriod as varchar(100)) + '''  
        and Learner_Activity_Analytics.start_time <= ''' + cast(@toTimePeriod as varchar(100)) + '''  
        and Modules.Module_Type=1  
        ' + iif(  
                @activityType is not null,   
                iif(  
                    @activityType = 100,   
                    ' and Document_Activity_Details.Activity_Id is not null '  
                    , ' and Document_Activity_Details.Activity_Id is null and Activities.Activity_Type_Id = ' + cast(@activityType as varchar(50)))   
            , '') + '  
        ' + iif(@provider is not null, ' and MOOC_PARTNERS.Partner_Id = ' + cast(@provider as nvarchar(50)), '') + '  
        ' + iif(@whereQuery <> '', ' and ', '') + @whereQuery + '  
        group by   
            Learner_Activity_Analytics.User_Id,  
            Activities.Activity_ID  
            ' + IIF(@orderBy = 'activityName' or @fetchType = 2,',Activities.Activity_Name','') + '  
            ' + IIF(@orderBy in ('duration','timeSpent') or @fetchType = 2,',Activities.Estimated_Duration','') + '  
            ' + IIF(@orderBy = 'moduleName' or @fetchType = 2,',Modules.Module_Name','') + '   
            ' + IIF(@orderBy = 'activityType' or @fetchType = 2,',Document_Activity_Details.Activity_Id','') + '  
            ' + IIF(@orderBy = 'activityType' or @fetchType = 2,',Constants_Activity_Types.Type_Name','') + '  
            ' + IIF(@orderBy = 'language' or @fetchType = 2, ',Constants_Language.Language_Name','') + '  
            ' + IIF(@orderBy = 'provider' or @fetchType = 2,',MOOC_PARTNERS.Partner_Name','') + '  
            ' + IIF(@orderBy = 'activityStatus' or @fetchType = 2,',Learner_Activity_Completion.Is_Complete','') + '  
            ' + IIF(@orderBy = 'enrolledOn' or @fetchType = 2,',Activity_Audiences.start_time','') + '  
            ' + IIF(@orderBy = 'completedOn' or @fetchType = 2,',Learner_Activity_Completion.Completed_On','') + '  
            ' + IIF(@orderBy = 'userId' or @fetchType = 2,',Users.User_Name','') + '  
            ' + IIF(@orderBy = 'userName' or @fetchType = 2,',Users.First_Name + '' '' + Users.Last_Name','') + '  
            ' + IIF(@orderBy = 'email' or @fetchType = 2,',[Email]','') + '  
            ' + IIF(@orderBy = 'userStatus' or @fetchType = 2,',Users.User_Status','') + '              
        ' 
END  
 
IF isnull(@moduleType, 4) = 4 and isnull(@activityType, 101) = 101 and @provider is null  
BEGIN  
    set @iltQuery = N'  
    select   
            ' + IIF(@fetchType = 1,'null as TotalCount,',iif(@includeTotalCount = 1 and isnull(@isReport, 0) <> 1,'MAX(TotalCount) as TotalCount','')) + '  
            ' + IIF(@fetchType = 1,'Module_Audiences.User_Id,','') + '  
            ' + IIF(@fetchType = 1,'cast(Modules.Module_Id  as nvarchar(100))as Entity_Id,','') + '  
            ' + IIF(@fetchType = 1,'4 as Entity_Type','') + '  
  
			' + IIF(@orderBy = 'userId' or @fetchType = 2, iif((@includeTotalCount = 1 and isnull(@isReport, 0) <> 1) OR (@orderBy = 'userId' AND @fetchType = 1),',','') + 'Users.User_Name ' + @userIdAlias,'') + '  
            ' + IIF(@orderBy = 'userName' or @fetchType = 2,',Users.First_Name + '' '' + Users.Last_Name ' + @userNameAlias,'') + '  
            ' + IIF(@orderBy = 'email' or @fetchType = 2,',[Email] ' + @emailAlias,'') + '  
            ' + IIF(@orderBy = 'userStatus' or @fetchType = 2,',case  
                                                when Users.User_Status = 1 then  
                                                    ''Active''  
                                                when Users.User_Status = 2 then  
                                                    ''Inactive''  
                                                when Users.User_Status = 3 then  
                                                    ''Locked''  
                                                when Users.User_Status = 4 then  
                                                    ''Guest''  
                                                else ''Unknown''  
                                            end as  ' + @userStatusAlias,'') + '  
            ' + IIF(@fetchType = 2 and @isReport = 1 and @managerColumnName is not null, ',' + @managerColumnName,'') + '  
   ' + IIF(@fetchType = 2 and @isReport = 1 and @managerColumnUserName is not null, ',' + @managerColumnUserName,'') + '  
            ' + IIF(@orderBy = 'language' or @fetchType = 2, ',''English'' ' + @languageHeaderAlias,'') + '  
            ' + IIF(@orderBy = 'moduleName' or @fetchType = 2,',Modules.Module_Name ' + @moduleNameHeaderAlias,'') + '  
            ' + IIF(@orderBy = 'moduleType' or @fetchType = 2,',''' + @iltTerminology + ''' ' + @moduleTypeHeaderAlias,'') + '  
            ' + IIF(@orderBy = 'provider' or @fetchType = 2,',null ' + @providerHeaderAlias,'') + '  
            ' + IIF(@orderBy = 'activityType' or @fetchType = 2,',''' + @batchTerminology + ''' ' + @activityTypeHeaderAlias,'') + '  
            ' + IIF(@orderBy = 'activityName' or @fetchType = 2,',Module_Batches.Batch_Name ' + @activityNameHeaderAlias,'') + '  
            ' + IIF(@orderBy = 'activityStatus' or @fetchType = 2,',case when (Module_Audiences.Is_Complete = 1 and Module_Audiences.Completion_Percentage > 0)  
                then ''Completed''  
                when (Module_Audiences.Is_Complete = 0 and Module_Audiences.Completion_Percentage > 0 and  Module_Audiences.Completion_Percentage < 100)  
                then ''In Progress''  
                else  
                ''Not Started''  
                end as ' + @activityStatusHeaderAlias,'') + '  
            ' + IIF(@orderBy = 'duration' or @fetchType = 2,',CAST(Modules.Module_Est_Time/60.0 as decimal(18,2)) as ' + @durationHeaderAlias,'') + '  
            ' + IIF((@orderBy = 'timeSpent' or @fetchType = 2) and ISNULL(@isReport,0) <> 1,',SUM(Cumulative_Time_Spent)  timeSpent','') + '  
			' + IIF((@orderBy = 'timeSpent' or @fetchType = 2) and ISNULL(@isReport,0) = 1,',IIF(SUM(Cumulative_Time_Spent) between 0.01 and 0.99,''< 1 Minute'',cast(SUM(Cumulative_Time_Spent) as nvarchar(150))) [Time Spent (mins)]','') + '   
            ' + IIF(@orderBy = 'enrolledOn' or @fetchType = 2,',cast(SWITCHOFFSET(Module_Audiences.Published_On, ' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') as Datetime) ' + @enrolledOnHeaderAlias,'') + '  
            ' + IIF(@orderBy = 'completedOn' or @fetchType = 2,',cast(SWITCHOFFSET(Module_Audiences.Completed_On, ' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') as Datetime) ' + @completedOnHeaderAlias,'') + '  
            ' + iif((@isUdfOrderBy = 1 or @fetchType = 2) and isnull(@udfSummaryColumnName, '') <> '', ' , ' + @udfSummaryColumnName, '') + '  
        FROM   
        ' + IIF(@fetchType = 1,'Module_Audiences','#tblEntities inner join Module_Audiences on #tblEntities.User_Id = Module_Audiences.User_Id and #tblEntities.Entity_Id = Module_Audiences.Module_Id and Entity_Type = 4') + '  
          
        INNER JOIN Modules ON Modules.Module_ID = Module_Audiences.Module_ID  
        INNER JOIN Module_Batches on Module_Batches.Module_Id = Module_Audiences.Module_ID   
            AND Module_Batches.Batch_Id = Module_Audiences.Audience_Batch_Id  
        ' + IIF(@hasUserFilter=1 or @orderBy in ('userId','userName','email','userStatus') or @isUdfOrderBy = 1 or @isudFilter = 1 or @fetchType = 2,'INNER JOIN Users on Module_Audiences.User_Id = Users.User_Id','') + '  
        ' + IIF(@isUdfOrderBy = 1 or @isudFilter = 1 or @fetchType = 2,'LEFT JOIN UDF_Summary on Users.User_Id = UDF_Summary.User_Id','') + '  
        ' + iif(@fetchType = 2 and @isReport = 1, 'LEFT JOIN #tblUserManagerMapping on #tblUserManagerMapping.User_Id = Users.User_Id', '') + '  
        WHERE Modules.Module_Type = 4  
        AND Audience_Metadata IS NOT NULL and Audience_Metadata <> ''''  
        and Module_Audiences.Is_Complete = 1  
        and Module_Batches.Batch_Start_Date >= ''' + cast(@fromTimePeriod as varchar(100)) + '''  
        and Module_Batches.Batch_Start_Date <= ''' + cast(@toTimePeriod as varchar(100)) + '''  
        ' + iif(@whereQuery <> '', ' and ', '') + @whereQuery + '  
        group by   
            Modules.Module_Id,   
            Modules.Module_Name,   
            Module_Audiences.User_Id,   
            Module_Batches.Batch_Name,  
            Modules.Module_Est_Time,  
            Module_Audiences.Is_Complete,  
            Module_Audiences.Completion_Percentage,  
            Module_Audiences.Published_On,  
            Module_Audiences.Completed_On  
            ' + IIF(@orderBy = 'userId' or @fetchType = 2,',Users.User_Name','') + '  
            ' + IIF(@orderBy = 'userName' or @fetchType = 2,',Users.First_Name + '' '' + Users.Last_Name','') + '  
            ' + IIF(@orderBy = 'email' or @fetchType = 2,',[Email]','') + '  
            ' + IIF(@orderBy = 'userStatus' or @fetchType = 2,',Users.User_Status','') + '  
    '  
END  

if isnull(@moduleType, 4) = 4 and isnull(@activityType, 0) <> 100 and @provider is null
BEGIN  
     SET @spSelectColumns = N'  
        ' + IIF(@fetchType = 1,'null as TotalCount,',iif(@includeTotalCount = 1 and isnull(@isReport, 0) <> 1,'MAX(TotalCount) as TotalCount','')) + '  
        ' + IIF(@fetchType = 1,'Learner_Activity_Analytics.User_Id,','') + '  
        ' + IIF(@fetchType = 1,'cast(Learner_Activity_Analytics.Activity_Id  as nvarchar(100)) as Entity_Id,','') + '  
        ' + IIF(@fetchType = 1,'40 as Entity_Type','') + '  
        ' + IIF(@orderBy = 'userId' or @fetchType = 2, iif((@includeTotalCount = 1 and isnull(@isReport, 0) <> 1) OR (@orderBy = 'userId' AND @fetchType = 1),',','') + 'Users.User_Name ' + @userIdAlias,'') + ' 
        ' + IIF(@orderBy = 'userName' or @fetchType = 2,',Users.First_Name + '' '' + Users.Last_Name ' + @userNameAlias,'') + '  
        ' + IIF(@orderBy = 'email' or @fetchType = 2,',[Email] ' + @emailAlias,'') + '  
        ' + IIF(@orderBy = 'userStatus' or @fetchType = 2,',case  
                                            when Users.User_Status = 1 then  
                                                ''Active''  
                                            when Users.User_Status = 2 then  
                                                ''Inactive''  
                                            when Users.User_Status = 3 then  
                                                ''Locked''  
                                            when Users.User_Status = 4 then  
                                                ''Guest''  
                                            else ''Unknown''  
                                        end as  ' + @userStatusAlias,'') + '  
        ' + IIF(@fetchType = 2 and @isReport = 1 and @managerColumnName is not null, ',' + @managerColumnName,'') + '  
        ' + IIF(@fetchType = 2 and @isReport = 1 and @managerColumnUserName is not null, ',' + @managerColumnUserName,'') + '  
        ' + IIF(@orderBy = 'language' or @fetchType = 2, ',isnull(Constants_Language.Language_Name, ''English'') ' + @languageHeaderAlias ,'') + '  
        ' + IIF(@orderBy = 'moduleName' or @fetchType = 2,',Modules.Module_Name ' + @moduleNameHeaderAlias,'') + '  
        ' + IIF(@orderBy = 'moduleType' or @fetchType = 2,',''' + @iltTerminology + ''' ' + @moduleTypeHeaderAlias,'') + '  
        ' + IIF(@orderBy = 'provider' or @fetchType = 2,',null ' + @providerHeaderAlias,'') + '  
        ' + IIF(@orderBy = 'activityType' or @fetchType = 2,',Constants_Activity_Types.Type_Name ' + @activityTypeHeaderAlias,'') + '  
        ' + IIF(@orderBy = 'activityName' or @fetchType = 2,',Activities.Activity_Name ' + @activityNameHeaderAlias,'') + '  
        ' + IIF(@orderBy = 'activityStatus' or @fetchType = 2,',case when Learner_Activity_Completion.Is_Complete = 1 
					then ''Completed''
					else ''In Progress''
					end as ' + @activityStatusHeaderAlias,'') + '  
        ' + IIF(@orderBy = 'duration' or @fetchType = 2,',CAST(Activities.Estimated_Duration/60.0 as decimal(18,2)) as ' + @durationHeaderAlias,'') + '  
          
        ' + IIF((@orderBy = 'timeSpent' or @fetchType = 2) and ISNULL(@isReport,0) <> 1,',cast(dbo.MinOfTwo(
						sum(DATEDIFF(second, Learner_Activity_Analytics.start_time, Learner_Activity_Analytics.end_time)), 
						(2 * MAX(Activities.Estimated_Duration))
					) / 60.0 as decimal(18,2)) timeSpent','') + '  
		' +  IIF((@orderBy = 'timeSpent' or @fetchType = 2) and ISNULL(@isReport,0) = 1,',IIF(cast(dbo.MinOfTwo(  
					sum(DATEDIFF(second, Learner_Activity_Analytics.start_time, Learner_Activity_Analytics.end_time)),   
					2 * MAX(Activities.Estimated_Duration)  
				) / 60.0 as decimal(18,2)) between 0.01 and 0.99,''< 1 Minute'',cast(cast(dbo.MinOfTwo(  
					sum(DATEDIFF(second, Learner_Activity_Analytics.start_time, Learner_Activity_Analytics.end_time)),   
					2 * MAX(Activities.Estimated_Duration)  
				) / 60.0 as decimal(18,2)) as nvarchar(150))) [Time Spent (mins)]','') + '   
        ' + IIF(@orderBy = 'enrolledOn' or @fetchType = 2,',cast(SWITCHOFFSET(Activity_Audiences.start_time, ' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') as Datetime) ' + @enrolledOnHeaderAlias,'') + '  
        ' + IIF(@orderBy = 'completedOn' or @fetchType = 2,',cast(SWITCHOFFSET(Learner_Activity_Completion.Completed_On, ' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') as Datetime) ' + @completedOnHeaderAlias,'') + '  
        ' + iif((@isUdfOrderBy = 1 or @fetchType = 2) and isnull(@udfSummaryColumnName, '') <> '', ' , ' + @udfSummaryColumnName, '') + '  
        '  
  
        set @iltPrePostQuery = N'  
              
        select  
            ' + @spSelectColumns + '  
        from   
        ' + IIF(@fetchType = 1,'Learner_Activity_Analytics','#tblEntities inner join Learner_Activity_Analytics on #tblEntities.User_Id = Learner_Activity_Analytics.User_Id and #tblEntities.Entity_Id = Learner_Activity_Analytics.Activity_Id and Entity_Type = 40') + '  
        inner join Module_Activities_Mapping on  Module_Activities_Mapping.Activity_ID = Learner_Activity_Analytics.Activity_Id  
        inner join Activities on Activities.Activity_Id = Learner_Activity_Analytics.Activity_Id  
        inner join Modules on Modules.Module_ID = Module_Activities_Mapping.Module_Id  
         
        ' + IIF(@orderBy = 'activityType' or @fetchType = 2,'inner join Constants_Activity_Types on Constants_Activity_Types.Type_Id = Activities.Activity_Type_Id','') + '  
        ' + IIF(@orderBy in ('activityStatus','completedOn') or @fetchType = 2,'left join Learner_Activity_Completion on Learner_Activity_Completion.Activity_Id = Learner_Activity_Analytics.Activity_Id and Learner_Activity_Completion.User_Id = Learner_Activity_Analytics.User_Id','') + '  
        ' + IIF(@orderBy = 'language' or @fetchType = 2, 'left join Constants_Language   
            on Constants_Language.Disprz_Language_Code in (  
                iif(isjson(Module_Activities_Mapping.Mapping_Meta_Data) = 1, json_value(Module_Activities_Mapping.Mapping_Meta_Data, ''$.contentLanguage''), null),  
                iif(isjson(Modules.Module_Metadata) = 1, json_value(Modules.Module_Metadata, ''$.language''), null)  
            )','') + '
        ' + IIF(@hasUserFilter=1 or @orderBy in ('userId','userName','email','userStatus') or @isUdfOrderBy = 1 or @isudFilter = 1 or @fetchType = 2,'INNER JOIN Users on Learner_Activity_Analytics.User_Id = Users.User_Id','') + '  
        ' + IIF(@isUdfOrderBy = 1 or @isudFilter = 1 or @fetchType = 2,'LEFT JOIN UDF_Summary on Learner_Activity_Analytics.User_Id = UDF_Summary.User_Id','') + '  
        ' + iif(@fetchType = 2 and @isReport = 1, 'LEFT JOIN #tblUserManagerMapping on #tblUserManagerMapping.User_Id = Users.User_Id', '') + '  
        ' + IIF(@orderBy = 'enrolledOn' or @fetchType = 2,'cross apply (  
                select min(start_time) start_time, activity_id, user_id   
                from Learner_Activity_Analytics innerActAnalytics  
                where innerActAnalytics.Activity_Id = Learner_Activity_Analytics.Activity_Id and innerActAnalytics.User_Id = Learner_Activity_Analytics.User_Id  
                group by activity_id, user_id   
            ) Activity_Audiences ','') + '  
  
        where Learner_Activity_Analytics.start_time >= ''' + cast(@fromTimePeriod as varchar(100)) + '''  
        and Learner_Activity_Analytics.start_time <= ''' + cast(@toTimePeriod as varchar(100)) + '''  
        and Modules.Module_Type=4  
        ' + iif(@activityType is not null, ' and Activities.Activity_Type_Id = ' + cast(@activityType as varchar(50)), '') + '   
        ' + iif(@whereQuery <> '', ' and ', '') + @whereQuery + '  
        group by   
            Learner_Activity_Analytics.User_Id,  
            Learner_Activity_Analytics.Activity_Id 
            ' + IIF(@orderBy = 'activityName' or @fetchType = 2,',Activities.Activity_Name','') + '  
            ' + IIF(@orderBy in ('duration','timeSpent') or @fetchType = 2,',Activities.Estimated_Duration','') + '  
            ' + IIF(@orderBy = 'moduleName' or @fetchType = 2,',Modules.Module_Name','') + '   
            '  + IIF(@orderBy = 'activityType' or @fetchType = 2,',Constants_Activity_Types.Type_Name','') + '  
            ' + IIF(@orderBy = 'language' or @fetchType = 2, ',Constants_Language.Language_Name','') + '  
            ' + IIF(@orderBy = 'activityStatus' or @fetchType = 2,',Learner_Activity_Completion.Is_Complete','') + '  
            ' + IIF(@orderBy = 'enrolledOn' or @fetchType = 2,',Activity_Audiences.start_time','') + '  
            ' + IIF(@orderBy = 'completedOn' or @fetchType = 2,',Learner_Activity_Completion.Completed_On','') + '  
            ' + IIF(@orderBy = 'userId' or @fetchType = 2,',Users.User_Name','') + '  
            ' + IIF(@orderBy = 'userName' or @fetchType = 2,',Users.First_Name + '' '' + Users.Last_Name','') + '  
            ' + IIF(@orderBy = 'email' or @fetchType = 2,',[Email]','') + '  
            ' + IIF(@orderBy = 'userStatus' or @fetchType = 2,',Users.User_Status','') + '
    '  
END   

if isnull(@moduleType, 3) = 3 and @activityType is null
BEGIN  
        SET @spSelectColumns = N'  
        ' + IIF(@fetchType = 1,'null as TotalCount,',iif(@includeTotalCount = 1 and isnull(@isReport, 0) <> 1,'MAX(TotalCount) as TotalCount','')) + '  
        ' + IIF(@fetchType = 1,'Module_Audiences.User_Id,','') + '  
        ' + IIF(@fetchType = 1,'cast(Modules.Module_Id as nvarchar(100)) as Entity_Id,','') + '  
        ' + IIF(@fetchType = 1,'3 as Entity_Type','') + '  
        ' + IIF(@orderBy = 'userId' or @fetchType = 2, iif((@includeTotalCount = 1 and isnull(@isReport, 0) <> 1) OR (@orderBy = 'userId' AND @fetchType = 1),',','') + 'Users.User_Name ' + @userIdAlias,'') + ' 
        ' + IIF(@orderBy = 'userName' or @fetchType = 2,',Users.First_Name + '' '' + Users.Last_Name ' + @userNameAlias,'') + '  
        ' + IIF(@orderBy = 'email' or @fetchType = 2,',[Email] ' + @emailAlias,'') + '  
        ' + IIF(@orderBy = 'userStatus' or @fetchType = 2,',case  
                                            when Users.User_Status = 1 then  
                                                ''Active''  
                                            when Users.User_Status = 2 then  
                                                ''Inactive''  
                                            when Users.User_Status = 3 then  
                                                ''Locked''  
                                            when Users.User_Status = 4 then  
                                                ''Guest''  
                                            else ''Unknown''  
                                        end as  ' + @userStatusAlias,'') + '  
        ' + IIF(@fetchType = 2 and @isReport = 1 and @managerColumnName is not null, ',' + @managerColumnName,'') + '  
        ' + IIF(@fetchType = 2 and @isReport = 1 and @managerColumnUserName is not null, ',' + @managerColumnUserName,'') + '  
        ' + IIF(@orderBy = 'language' or @fetchType = 2, ',isnull(Constants_Language.Language_Name, ''English'') ' + @languageHeaderAlias ,'') + '  
        ' + IIF(@orderBy = 'moduleName' or @fetchType = 2,',Modules.Module_Name ' + @moduleNameHeaderAlias,'') + '  
        ' + IIF(@orderBy = 'moduleType' or @fetchType = 2,',''' + @moocTerminology + ''' ' + @moduleTypeHeaderAlias,'') + ' 		
        ' + IIF(@orderBy = 'provider' or @fetchType = 2,',MOOC_PARTNERS.Partner_Name ' + @providerHeaderAlias,'') + '  
        ' + IIF(@orderBy = 'activityType' or @fetchType = 2,',null ' + @activityTypeHeaderAlias,'') + '  
        ' + IIF(@orderBy = 'activityName' or @fetchType = 2,',null ' + @activityNameHeaderAlias,'') + '  
         ' + IIF(@orderBy = 'activityStatus' or @fetchType = 2,',case when (Module_Audiences.Is_Complete = 1 and Module_Audiences.Completion_Percentage > 0)
					then ''Completed''
					when (Module_Audiences.Is_Complete = 0 and Module_Audiences.Completion_Percentage > 0 and  Module_Audiences.Completion_Percentage < 100)
					then ''In Progress''
					else
					''Not Started''
					end as ' + @activityStatusHeaderAlias,'') + '   
		 ' + IIF(@orderBy = 'duration' or @fetchType = 2,',CAST(Modules.Module_Est_Time/60.0 as decimal(18,2)) ' + @durationHeaderAlias,'') + '  
		 ' + IIF((@orderBy = 'timeSpent' or @fetchType = 2) and ISNULL(@isReport,0) <> 1,',cast(case when Module_Audiences.Cumulative_Time_Spent > 0 then
							dbo.MinOfTwo(Module_Audiences.Cumulative_Time_Spent, 2 * Modules.Module_Est_Time)
						else 
							(Modules.Module_Est_Time * Module_Audiences.Completion_Percentage) / 100.0
						end as decimal(18,2)) as timeSpent','') + '  
		' +  IIF((@orderBy = 'timeSpent' or @fetchType = 2) and ISNULL(@isReport,0) = 1,',IIF(cast(case when Module_Audiences.Cumulative_Time_Spent > 0 then
							dbo.MinOfTwo(Module_Audiences.Cumulative_Time_Spent, 2 * Modules.Module_Est_Time)
						else 
							(Modules.Module_Est_Time * Module_Audiences.Completion_Percentage) / 100.0
						end as decimal(18,2)) between 0.01 and 0.99,''< 1 Minute'',cast(cast(case when Module_Audiences.Cumulative_Time_Spent > 0 then
							dbo.MinOfTwo(Module_Audiences.Cumulative_Time_Spent, 2 * Modules.Module_Est_Time)
						else 
							(Modules.Module_Est_Time * Module_Audiences.Completion_Percentage) / 100.0
						end as decimal(18,2)) as nvarchar(150))) [Time Spent (mins)]','') + '   
        ' + IIF(@orderBy = 'enrolledOn' or @fetchType = 2,',cast(SWITCHOFFSET(Module_Audiences.Published_On, ' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') as Datetime) ' + @enrolledOnHeaderAlias,'') + '  
        ' + IIF(@orderBy = 'completedOn' or @fetchType = 2,',cast(SWITCHOFFSET(Module_Audiences.Completed_On, ' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') as Datetime) ' + @completedOnHeaderAlias,'') + '  
        ' + iif((@isUdfOrderBy = 1 or @fetchType = 2) and isnull(@udfSummaryColumnName, '') <> '', ' , ' + @udfSummaryColumnName, '') + '  
        '  
  
        set @moocQuery = N'               
        select  
            ' + @spSelectColumns + '  
        from   
         ' + IIF(@fetchType = 1,'Module_Audiences','#tblEntities inner join Module_Audiences on #tblEntities.User_Id = Module_Audiences.User_Id and #tblEntities.Entity_Id = Module_Audiences.Module_Id and Entity_Type = 3') + ' 
			INNER JOIN Modules ON Modules.Module_ID = Module_Audiences.Module_ID 
			inner join MOOC_Course_Catalog on MOOC_Course_Catalog.MOOC_Course_ID = Modules.Module_LessonId
			inner join MOOC_PARTNERS on MOOC_PARTNERS.Partner_Id = MOOC_Course_Catalog.Partner_Id        
        ' + IIF(@hasUserFilter=1 or @orderBy in ('userId','userName','email','userStatus') or @isUdfOrderBy = 1 or @isudFilter = 1 or @fetchType = 2,'INNER JOIN Users on Module_Audiences.User_Id = Users.User_Id','') + '  
        ' + IIF(@isUdfOrderBy = 1 or @isudFilter = 1 or @fetchType = 2,'LEFT JOIN UDF_Summary on Users.User_Id = UDF_Summary.User_Id','') + '  
		' + IIF(@orderBy = 'language' or @fetchType = 2, 'left join Constants_Language   
            on Constants_Language.Disprz_Language_Code = iif(isjson(Modules.Module_Metadata) = 1, json_value(Modules.Module_Metadata, ''$.language''), null)','') + '  
        ' + iif(@fetchType = 2 and @isReport = 1, 'LEFT JOIN #tblUserManagerMapping on #tblUserManagerMapping.User_Id = Users.User_Id', '') + '  
        WHERE Modules.Module_Type = 3
        and Module_Audiences.Published_On >= ''' + cast(@fromTimePeriod as varchar(100)) + '''  
        and Module_Audiences.Published_On <= ''' + cast(@toTimePeriod as varchar(100)) + '''  
		' + iif(@provider is not null, ' and MOOC_PARTNERS.Partner_Id = ' + cast(@provider as nvarchar(50)), '') + '
        ' + iif(@whereQuery <> '', ' and ', '') + @whereQuery + '  
        group by   
            Modules.Module_Id,   
            Modules.Module_Name,   
            Module_Audiences.User_Id,   
		    Module_Audiences.Cumulative_Time_Spent,
            Modules.Module_Est_Time,  
            Module_Audiences.Is_Complete,  
            Module_Audiences.Completion_Percentage,  
            Module_Audiences.Published_On,  
            Module_Audiences.Completed_On,
			MOOC_PARTNERS.Partner_Name
            ' + IIF(@orderBy = 'userId' or @fetchType = 2,',Users.User_Name','') + '  
            ' + IIF(@orderBy = 'userName' or @fetchType = 2,',Users.First_Name + '' '' + Users.Last_Name','') + '  
            ' + IIF(@orderBy = 'email' or @fetchType = 2,',[Email]','') + '  
            ' + IIF(@orderBy = 'userStatus' or @fetchType = 2,',Users.User_Status','') + '  			 
			' + IIF(@orderBy = 'language' or @fetchType = 2, ',Constants_Language.Language_Name','') + '  			
            ' + IIF(@orderBy = 'moduleName' or @fetchType = 2,',Modules.Module_Name','') + '                    
        ' 
END  

if @activityType is null and isnull(@moduleType, 5) = 5 and @isArtifactAvailable = 1 and isnull(@provider, 60000) between 60000 and 69999
BEGIN 
	SET @spSelectColumns = N'  
        ' + IIF(@fetchType = 1,'null as TotalCount,',iif(@includeTotalCount = 1 and isnull(@isReport, 0) <> 1,'MAX(TotalCount) as TotalCount','')) + '  
        ' + IIF(@fetchType = 1,'Learner_Artifact_Analytics.User_Id,','') + '  
        ' + IIF(@fetchType = 1,'Artifacts.Artifact_Id as Entity_Id,','') + '  
        ' + IIF(@fetchType = 1,'5 as Entity_Type','') + '  
        ' + IIF(@orderBy = 'userId' or @fetchType = 2, iif((@includeTotalCount = 1 and isnull(@isReport, 0) <> 1) OR (@orderBy = 'userId' AND @fetchType = 1),',','') + 'Users.User_Name ' + @userIdAlias,'') + '  
        ' + IIF(@orderBy = 'userName' or @fetchType = 2,',Users.First_Name + '' '' + Users.Last_Name ' + @userNameAlias,'') + '  
        ' + IIF(@orderBy = 'email' or @fetchType = 2,',[Email] ' + @emailAlias,'') + '  
        ' + IIF(@orderBy = 'userStatus' or @fetchType = 2,',case  
                                            when Users.User_Status = 1 then  
                                                ''Active''  
                                            when Users.User_Status = 2 then  
                                                ''Inactive''  
                                            when Users.User_Status = 3 then  
                                                ''Locked''  
                                            when Users.User_Status = 4 then  
                                                ''Guest''  
                                            else ''Unknown''  
                                        end as  ' + @userStatusAlias,'') + '  
        ' + IIF(@fetchType = 2 and @isReport = 1 and @managerColumnName is not null, ',' + @managerColumnName,'') + '  
        ' + IIF(@fetchType = 2 and @isReport = 1 and @managerColumnUserName is not null, ',' + @managerColumnUserName,'') + '  
        ' + IIF(@orderBy = 'language' or @fetchType = 2, ',''English''' + @languageHeaderAlias ,'') + '  
        ' + IIF(@orderBy = 'moduleName' or @fetchType = 2,',Artifacts.Artifact_Name ' + @moduleNameHeaderAlias,'') + '  
        ' + IIF(@orderBy = 'moduleType' or @fetchType = 2,',''' + @artifactTerminology + ''' ' + @moduleTypeHeaderAlias,'') + ' 		
        ' + IIF(@orderBy = 'provider' or @fetchType = 2,',concat(Constants_Artifact_Providers.Provider_Name, '' - '', Constants_Artifact_Providers.Provider_Type)  ' + @providerHeaderAlias,'') + '  
        ' + IIF(@orderBy = 'activityType' or @fetchType = 2,',null ' + @activityTypeHeaderAlias,'') + '  
        ' + IIF(@orderBy = 'activityName' or @fetchType = 2,',null ' + @activityNameHeaderAlias,'') + '  
         ' + IIF(@orderBy = 'activityStatus' or @fetchType = 2,',case when Artifact_Audiences.Is_Complete = 1
					then ''Completed''
					else ''In Progress'' end as ' + @activityStatusHeaderAlias,'') + '   
		 ' + IIF(@orderBy = 'duration' or @fetchType = 2,',CAST(Artifacts.Estimated_Duration_Seconds/60.0 as decimal(18,2)) as ' + @durationHeaderAlias,'') + '  
		 ' + IIF((@orderBy = 'timeSpent' or @fetchType = 2) and ISNULL(@isReport,0) <> 1,',cast(
						dbo.MinOfTwo(
							sum(Learner_Artifact_Analytics.Time_Spent), 
							1.5 * max(Artifacts.Estimated_Duration_Seconds)
						) / 60.0 
					as decimal(18,2)) as timeSpent','') + '  
		' +  IIF((@orderBy = 'timeSpent' or @fetchType = 2) and ISNULL(@isReport,0) = 1,',IIF(cast(
						dbo.MinOfTwo(
							sum(Learner_Artifact_Analytics.Time_Spent), 
							1.5 * max(Artifacts.Estimated_Duration_Seconds)
						) / 60.0 
					as decimal(18,2)) between 0.01 and 0.99,''< 1 Minute'',cast(cast(
						dbo.MinOfTwo(
							sum(Learner_Artifact_Analytics.Time_Spent), 
							1.5 * max(Artifacts.Estimated_Duration_Seconds)
						) / 60.0 
					as decimal(18,2)) as nvarchar(150))) [Time Spent (mins)]','') + '   
        ' + IIF(@orderBy = 'enrolledOn' or @fetchType = 2,',cast(SWITCHOFFSET(Artifact_Audiences.Enrolled_On, ' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') as Datetime) ' + @enrolledOnHeaderAlias,'') + ' 
        ' + IIF(@orderBy = 'completedOn' or @fetchType = 2,',cast(SWITCHOFFSET(Artifact_Audiences.Completed_On, ' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') as Datetime) ' + @completedOnHeaderAlias,'') + '   
        ' + iif((@isUdfOrderBy = 1 or @fetchType = 2) and isnull(@udfSummaryColumnName, '') <> '', ' , ' + @udfSummaryColumnName, '') + '  
        '  
  
        set @artifactQuery = N'               
          select  
            ' + @spSelectColumns + '  
        from   
         ' + IIF(@fetchType = 1,'Learner_Artifact_Analytics','#tblEntities INNER JOIN Learner_Artifact_Analytics
		  on  #tblEntities.User_Id = Learner_Artifact_Analytics.User_Id and #tblEntities.Entity_Id = Learner_Artifact_Analytics.Artifact_Id and Entity_Type = 5') + ' 
				INNER JOIN Artifacts ON Learner_Artifact_Analytics.Artifact_Id = Artifacts.Artifact_Id
				INNER JOIN Artifact_Audiences on Artifact_Audiences.User_Id = Learner_Artifact_Analytics.User_Id and Artifact_Audiences.Artifact_Id = Learner_Artifact_Analytics.Artifact_Id
				INNER JOIN Constants_Artifact_Providers 
					on Artifacts.Artifact_Provider = Constants_Artifact_Providers.Provider_Code
					and Artifacts.Artifact_Provider_Type = Constants_Artifact_Providers.Provider_Type   
        ' + IIF(@hasUserFilter=1 or @orderBy in ('userId','userName','email','userStatus') or @isUdfOrderBy = 1 or @isudFilter = 1 or @fetchType = 2,'INNER JOIN Users on Learner_Artifact_Analytics.User_Id = Users.User_Id','') + '  
        ' + IIF(@isUdfOrderBy = 1 or @isudFilter = 1 or @fetchType = 2,'LEFT JOIN UDF_Summary on Users.User_Id = UDF_Summary.User_Id','') + ' 		
        ' + iif(@fetchType = 2 and @isReport = 1, 'LEFT JOIN #tblUserManagerMapping on #tblUserManagerMapping.User_Id = Users.User_Id', '') + '  		
        WHERE  Learner_Artifact_Analytics.Viewed_On >= ''' + cast(@fromTimePeriod as varchar(100)) + '''  
        and Learner_Artifact_Analytics.Viewed_On <= ''' + cast(@toTimePeriod as varchar(100)) + '''  
		' + iif(@provider is not null, ' and Constants_Artifact_Providers.Provider_Id = ' + cast(@provider as varchar(100)), '') + '
        ' + iif(@whereQuery <> '', ' and ', '') + @whereQuery + '  
        group by   
           Artifacts.Artifact_Id, 
			Artifacts.Artifact_Name, 
			Learner_Artifact_Analytics.User_Id, 
			Artifacts.Estimated_Duration_Seconds,
			Artifact_Audiences.Is_Complete,
			Artifact_Audiences.Enrolled_On,
			Artifact_Audiences.Completed_On,
			Constants_Artifact_Providers.Provider_Type,
			Constants_Artifact_Providers.Provider_Name
            ' + IIF(@orderBy = 'userId' or @fetchType = 2,',Users.User_Name','') + '  
            ' + IIF(@orderBy = 'userName' or @fetchType = 2,',Users.First_Name + '' '' + Users.Last_Name','') + '  
            ' + IIF(@orderBy = 'email' or @fetchType = 2,',[Email]','') + '  
            ' + IIF(@orderBy = 'userStatus' or @fetchType = 2,',Users.User_Status','') + '  		        
        ' 
END  

DECLARE @subQuery NVARCHAR(MAX) = ''  
IF @spQuery <> ''  
    SET @subQuery = @spQuery  
  
IF @iltQuery <> ''  
BEGIN  
    IF @subQuery <> ''  
        SET @subQuery = @subQuery + ' UNION ALL ' + @iltQuery  
    ELSE  
        SET @subQuery = @iltQuery  
END  

IF @iltPrePostQuery <> ''  
BEGIN  
    IF @subQuery <> ''  
        SET @subQuery = @subQuery + ' UNION ALL ' +  @iltPrePostQuery 
    ELSE  
        SET @subQuery = @iltPrePostQuery  
END

IF @moocQuery <> ''  
BEGIN  
    IF @subQuery <> ''  
        SET @subQuery = @subQuery + ' UNION ALL ' +  @moocQuery 
    ELSE  
        SET @subQuery = @moocQuery  
END

IF @artifactQuery <> ''  
BEGIN  
    IF @subQuery <> ''  
        SET @subQuery = @subQuery + ' UNION ALL ' +  @artifactQuery 
    ELSE  
        SET @subQuery = @artifactQuery  
END

IF(@subQuery <> '')
BEGIN
	IF @fetchType = 1  
	BEGIN     
		SET @Query = N'  
		insert into #tblEntities  
		select TotalCount,User_Id,Entity_Id,Entity_Type from  
		(  
			select ' + iif(@includeTotalCount = 1 and isnull(@isReport, 0) <> 1, 'COUNT(1) OVER() as TotalCount', 'null as TotalCount') + ',User_Id,Entity_Id,Entity_Type from  
			(  
			' + @subQuery + '  
			)a ' 
			+
		   iif(@isReport = 1,
				' order by [User Name],Entity_Type,Entity_Id ','order by [' + @orderBy + '],Entity_Type,Entity_Id ') + ISNULL(@orderByType,'asc ') + '  
			' + IIF(@fetchType = 1,'OFFSET ' + ISNULL(cast(@offset as varchar(20)),'0') + ' ROWS ','') + '  
			' + IIF(@fetchType = 1,'FETCH NEXT ' +ISNULL(cast(@fetchCount as varchar(20)),'2000000000')  + ' ROWS ONLY','') + '  
		)a  
		'  
	END  
	ELSE
	BEGIN
		SET @Query = @subQuery + iif(@isReport = 1,
				' order by [User Name] ','order by [' + @orderBy + '] ') + ISNULL(@orderByType,'asc ')   
	END  
END
ELSE IF(@fetchType = 2)
BEGIN  
	SET @Query = @dummySelectQuery
END
  
RETURN @Query  
  
END
GO
---- End of Script 5


SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO

-- ========================================================
-- Author:      Arun Jayaraman
-- Create Date: 22nd March 2021
-- Description: Gets learner time spent detailed analytics 
-- ========================================================
CREATE OR ALTER   PROCEDURE [dbo].[GetLearnerTimeSpentDetailedAnalytics]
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
	@timezoneOffsetInMins INT,
	@provider INT,
	@isReport BIT,
	@includeTotalCount BIT
)
AS

BEGIN
IF @isReport = 1
BEGIN
    SET @offset = null
    SET @fetchCount = null
    SET @includeTotalCount = null
	SET @orderBy = null
END


set @fromTimePeriod = ISNULL(@fromTimePeriod, DATEADD(DAY, -30, GETUTCDATE()));
set @toTimePeriod = ISNULL(@toTimePeriod, GETUTCDATE());

declare @subAdminFilter nvarchar(max);
declare @whereQuery nvarchar(max) = '';
declare @query nvarchar(max) = '';
declare @managerColumnName AS nvarchar(max);
declare @managerColumnUserName AS nvarchar(max);
declare @managerTableColumns AS nvarchar(max);


SET @timezoneOffsetInMins = @timezoneOffsetInMins * -1


-- default order by field

SET  @orderBy = ISNULL(@orderBy,'userName')
DECLARE @includeUDFFilter INT = 0
DECLARE @hasUserFilter INT = 0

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

if(CHARINDEX('udf_summary',@whereQuery) > 0)
	SET @includeUDFFilter = 1
 
-- first name filter
if ISNULL(@firstName, '') <> ''
BEGIN
	SET @hasUserFilter =  1
    set @whereQuery += iif(@whereQuery <> '', ' and ', '') + ' Users.First_Name like ''%' + @firstName + '%'''
END
    
-- last name filter
if ISNULL(@lastName, '') <> ''
BEGIN
	SET @hasUserFilter =  1
    set @whereQuery += iif(@whereQuery <> '', ' and ', '') + ' Users.Last_Name like ''%' + @lastName + '%'''
END
 
-- user name filter
if ISNULL(@userName, '') <> ''
BEGIN
	SET @hasUserFilter =  1
    set @whereQuery += iif(@whereQuery <> '', ' and ', '') + ' Users.User_Name like ''%' + @userName + '%'''
END

-- email filter
if ISNULL(@email, '') <> ''
BEGIN
	SET @hasUserFilter =  1
    set @whereQuery += iif(@whereQuery <> '', ' and ', '') + ' Users.Email like ''%' + @email + '%'''
 END
 
-- user status filter
if ISNULL(@userStatus, '') <> ''
BEGIN
	SET @hasUserFilter =  1
    set @whereQuery += iif(@whereQuery <> '', ' and ', '') + ' Users.User_Status = ' + cast(@userStatus as nvarchar(10))
END

if ISNULL(@searchText, '') <> ''
BEGIN
	SET @hasUserFilter =  1
    set @whereQuery += iif(@whereQuery <> '', ' and ', '') + N' 
    (
        Users.First_Name like ''%' + @searchText + '%''
        or Users.Last_Name like ''%' + @searchText + '%''
        or Users.User_Name like ''%' + @searchText + '%''
        or Users.Email like ''%' + @searchText + '%''
    )
    '
END

-- fetching manager info when @isReport = 1 and is only enabled for report's export functionality

if @isReport = 1
BEGIN
SELECT @managerColumnName = ISNULL(@managerColumnName + ',','') 
        + QUOTENAME(Manager_Type_Name)
FROM (SELECT 
DISTINCT Manager_Type_Name as Manager_Type_Name,Manager_Type_Id FROM Manager_Type_Definitions) AS columnNames;

SELECT @managerColumnUserName= ISNULL(@managerColumnUserName + ',','') 
        + QUOTENAME(Manager_Type_Name)
FROM (SELECT 
DISTINCT CONCAT(Manager_Type_Name,' ','User Id') as Manager_Type_Name,Manager_Type_Id FROM Manager_Type_Definitions) AS columnUserIds;

SELECT @managerTableColumns= ISNULL(@managerTableColumns + ',','') 
        + columnName 
FROM (SELECT DISTINCT QUOTENAME(Manager_Type_Name) + ' VARCHAR(1000)' as columnName,
Manager_Type_Id FROM Manager_Type_Definitions)
AS columnNames

SELECT @ManagerTableColumns= ISNULL(@ManagerTableColumns + ',','') 
        + columnUserId 
FROM (SELECT QUOTENAME(Manager_Type_Name + ' User Id') + ' VARCHAR(1000)' as columnUserId
FROM Manager_Type_Definitions)
AS columnUserIds

    drop table if exists #tblUserManagerMapping

    Create TABLE #tblUserManagerMapping
    (
        User_Id INT
    )

    SET @Query = 'ALTER TABLE #tblUserManagerMapping ADD ' + @managerTableColumns
EXEC(@Query)

SET @Query =
N'
    insert into #tblUserManagerMapping
    Select p1.User_Id, ' + @managerColumnName + ',' + @managerColumnUserName + ' from
    (select * from
    (
        select 
        Users.User_Id,
        Manager_Type_Name as Manager_Type_Name,     
        (
            select top 1 (First_Name + '' '' + Last_Name) from Users
            where User_Id = User_Managers.Manager_Id
        ) as Manager_Name
        from Users
        left join User_Managers on Users.User_Id = User_Managers.User_Id
        left join Manager_Type_Definitions on User_Managers.Manager_Type_Id = Manager_Type_Definitions.Manager_Type_Id
    ) as sourcetable
    PIVOT 
    (
        MAX(Manager_Name) FOR Manager_Type_Name in (' + @managerColumnName + ')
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


DROP TABLE IF EXISTS #tblEntities
CREATE TABLE #tblEntities
(
    TotalCount INT,
    User_Id INT,
    Entity_Id  NVARCHAR(MAX),
    Entity_Type INT
)

DECLARE @inputJson NVARCHAR(MAX)

SET @inputJson = 
(
    SELECT
    1 as fetchType,
    @moduleType as moduleType,
    @activityType as activityType,
    @provider as [provider],
    @offset as offset,
    @fetchCount as fetchCount,
    @orderBy as orderBy,
    @orderByType as orderByType,
    @fromTimePeriod as fromTimePeriod,
    @toTimePeriod as toTimePeriod,
    @whereQuery as whereQuery,
    @isReport as isReport,
    @includeTotalCount as includeTotalCount,
    @timezoneOffsetInMins as timezoneOffsetInMins,
    @includeUDFFilter as isudfFilter,
    @hasUserFilter as hasUserFilter
    FOR JSON PATH, WITHOUT_ARRAY_WRAPPER
)

SET @Query = dbo.GetTimeSpentQuery(@inputJson)
EXEC(@Query)

SET @inputJson = JSON_MODIFY(@inputJson, '$.fetchType', 2)

SET @Query = dbo.GetTimeSpentQuery(@inputJson)
EXEC(@Query)
	
END
GO


---- End of Script 6



Delete Duplicate_Certificates 
from 
(select ROW_NUMBER() over 
(partition by User_id,certificate_type,Certificate_Entity_id order by user_id) 
DuplicateCertificteCount,User_id,certificate_type,Certificate_Entity_id 
from User_Certificates 
where Certificate_Entity_id is NOT NULL )
Duplicate_Certificates 
where Duplicate_Certificates.DuplicateCertificteCount > 1

GO
---- End of Script 7


IF (SELECT CAST(JSON_VALUE(Setting_Value, '$.passwordExpiryDays') AS NVARCHAR(max)) FROM Application_settings WHERE Setting_Id = 41) IS NULL
BEGIN
    UPDATE Application_settings set Setting_Value = JSON_MODIFY(Setting_Value,'$."passwordExpiryDays"', CAST(0 as INT)) where Setting_Id=41
END
ELSE 
    PRINT 'Setting already present under Setting_Id = 41';
GO
---- End of Script 8


IF NOT EXISTS (Select Email_Type_Id from Constants_Email_Types where Email_Type_Id = 90)
BEGIN
	INSERT INTO Constants_Email_Types(Email_Type_Id,Email_Type_Description,Template_File_Path,Email_Placeholders,Email_Subject,Email_Header_Text,Email_Footer_Text,Email_Footer_Image,Configuration_MetaData,Locale_Settings)
	VALUES
	(
	90,
	'When a User password is expired',
	'https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/EmailTemplates/PasswordExpiredNotificationEmail.html',
	'passwordResetLink,firstName,lastName',
	'Your Password reset link for Disprz',
	'Dear {{firstName}} {{lastName}},<br /><br />Your Password has expired.<br /><br />Click on this <a href="{{passwordResetLink}}">link</a> to generate a new password.<br /><br />Please note that this link will expire in 30 minutes. If for some reason you are unable to open the link, just copy the following link {{passwordResetLink}} and paste in a new browser tab.',
	'Happy learning and collaboration with Disprz!<br/><br/>The Disprz Team',
	'https://disprzblobindia.blob.core.windows.net/skilltronassetspublic/logo/disprzlogo.png',
	'{"category":"General","categoryOrder":1}',
	NULL
	)
END
GO
---- End of Script 9
