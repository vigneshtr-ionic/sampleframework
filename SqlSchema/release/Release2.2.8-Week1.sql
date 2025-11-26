
-- Added by Vasanth for DIS-3513 - START

-- Utility PROCEDURE to add a new Terminology item to existing set
CREATE OR ALTER PROCEDURE UTIL_CheckAndAddNewTerminology
	@TermIdentifier AS NVARCHAR(200),
	@TermConfig AS NVARCHAR(MAX)
AS
BEGIN

	IF NOT EXISTS (SELECT * FROM Organization_Information where Terminology_Information LIKE CONCAT('%',@TermIdentifier,'%'))
	BEGIN
		PRINT 'Adding Terminology for "' + @TermIdentifier + '"...';
		DECLARE @Terminology NVARCHAR(MAX);
		SELECT @Terminology = Terminology_Information FROM Organization_Information;
	
		IF OBJECT_ID('tempdb..#Terminology_By_Language') IS NOT NULL
		DROP TABLE #Terminology_By_Language

		SELECT x.[Key] AS Term_Identifier, x.[Value]  AS Term_Config
		INTO #Terminology_By_Language
		FROM OPENJSON(@Terminology, '$') AS x;

		UPDATE #Terminology_By_Language
		SET Term_Config = JSON_MODIFY(Term_Config, 'append $', JSON_QUERY(@TermConfig));

		SET @Terminology = '';
		SELECT @Terminology = 
			@Terminology + CONCAT('"', Term_Identifier, '": ', Term_Config, ',') 
		FROM #Terminology_By_Language;

		SET @Terminology = '{' + SUBSTRING(@Terminology, 0, LEN(@Terminology)) + '}';

		UPDATE Organization_Information
		SET Terminology_Information = @Terminology;

		PRINT 'Terminology added for "' + @TermIdentifier + '"!';
	END
	ELSE
	BEGIN
		PRINT 'Terminology for "' + @TermIdentifier + '" already added!';
	END

END

GO

-- Adding Terminology entry for "Journey"
EXEC UTIL_CheckAndAddNewTerminology 'term_journey', '{
      "itemIdentifier": "term_journey",
      "itemName": "Journey",
      "singularForm": "Journey",
      "pluralForm": "Journey",
      "examples": [
        "Learning Path",
        "Learning Journey"
      ]
    }'
GO 

-- Adding Terminology entry for "Team"
EXEC UTIL_CheckAndAddNewTerminology 'term_team', '{
      "itemIdentifier": "term_team",
      "itemName": "Team",
      "singularForm": "Team",
      "pluralForm": "Teams",
      "examples": [
        "Learning Tribes",
        "Groups"
      ]
    }'
GO

-- Adding Terminology entry for "Artefact"
EXEC UTIL_CheckAndAddNewTerminology 'term_artefact', '{
      "itemIdentifier": "term_artefact",
      "itemName": "Artefact",
      "singularForm": "Artefact",
      "pluralForm": "Artefacts",
      "examples": [
        "Web-crawled Content",
        "Web Artefacts"
      ]
    }'
GO

-- Update Journey term in Journey Email settings desc
UPDATE Constants_Email_Types 
SET Email_Type_Description = 'A {term_journey_1} has been assigned to {term_learner_n}'
WHERE Email_Type_Id = 52 AND Email_Type_Description NOT LIKE '%term_journey_1%'
GO

-- Update Journey term in Journey Email settings Subject
UPDATE Constants_Email_Types 
SET Email_Subject = 'A {{journeyTerminology}} has been assigned to you'
WHERE Email_Type_Id = 52 AND Email_Subject NOT LIKE '%{{journeyTerminology}}%'
GO

-- Update Journey term in Journey Email settings placeholders
UPDATE Constants_Email_Types 
SET Email_Placeholders = Email_Placeholders + ',journeyTerminology'
WHERE Email_Type_Id = 52 AND Email_Placeholders NOT LIKE '%journeyTerminology%'
GO

-- Update Artefact terminology in Leaderboard points
UPDATE Application_Settings 
SET Setting_Value = JSON_MODIFY(Setting_Value, '$.pointsTableDefinitions[25].description', 'Completion of an article {term_artefact_1} by a {term_learner_1}') 
where Setting_Id = 18 
AND JSON_VALUE(Setting_Value, '$.pointsTableDefinitions[25].description') = 'Completion of an article artifact by a {term_learner_1}'
GO
UPDATE Application_Settings 
SET Setting_Value = JSON_MODIFY(Setting_Value, '$.pointsTableDefinitions[26].description', 'Completion of a video {term_artefact_1} by a {term_learner_1}') 
where Setting_Id = 18 
AND JSON_VALUE(Setting_Value, '$.pointsTableDefinitions[26].description') = 'Completion of a video artifact by a {term_learner_1}'
GO

-- Added by Vasanth for DIS-3513 - END



IF COL_LENGTH('Learner_Journeys', 'Duration_Months') IS NOT NULL
BEGIN
	EXEC sp_RENAME 'Learner_Journeys.Duration_Months', 'Duration_Days', 'COLUMN'
END

IF COL_LENGTH('Learner_Journeys', 'Anticipated_start_date') IS NOT NULL
BEGIN
	ALTER TABLE Learner_Journeys DROP CONSTRAINT [DF_Learner_Journeys_Anticipated_Start_Date];
	ALTER TABLE Learner_Journeys DROP COLUMN  Anticipated_start_date
END	
GO


IF COL_LENGTH('Learner_Journeys_DELETED', 'Duration_Months') IS NOT NULL
BEGIN
	EXEC sp_RENAME 'Learner_Journeys_DELETED.Duration_Months', 'Duration_Days', 'COLUMN'
END

IF COL_LENGTH('Learner_Journeys_DELETED', 'Anticipated_start_date') IS NOT NULL
BEGIN
	ALTER TABLE Learner_Journeys_DELETED DROP CONSTRAINT [DF_Learner_Journeys_DELETED_Anticipated_Start_Date];
	ALTER TABLE Learner_Journeys_DELETED DROP COLUMN  Anticipated_start_date
END	
GO

UPDATE Learner_Journeys SET Duration_Days = (Duration_Days*30)



IF COL_LENGTH('Journey_Modules', 'Order_No') IS  NULL
BEGIN
	ALTER TABLE Journey_Modules ADD Order_No int;
	ALTER TABLE Journey_Modules_DELETED ADD Order_No int;
END	
GO
--Update statement below is for - Updating module sequence data for existing Journeys

DROP TABLE IF EXISTS #tmptt
create table #tmptt (
module_key  int,
jounrney_Id int,
order_No int
)

insert into #tmptt
select journey_module_key,Journey_Id,
row_number() over(partition by Journey_Id order by Module_start_date,
	case when ISJSON(MetaData) > 0 AND MetaData IS NOT NULL AND LEN(MetaData) > 0 THEN
		ISNULL(JSON_VALUE(MetaData, '$.order'), 99999 )
	ELSE
		99999 
	END asc
)
from Journey_User_Module_Sequencing  

update Journey_Modules set Journey_Modules.Order_No = tt.Order_No
from Journey_Modules
inner join #tmptt as tt on tt.jounrney_Id = Journey_Modules.Journey_Id and tt.module_key = Journey_Modules.Journey_Module_Key 

GO


UPDATE Application_Settings
SET Setting_Value = JSON_MODIFY(Setting_Value, '$.moduleRecommendationConfig', ISNULL(JSON_QUERY(Setting_Value, '$.moduleRecommendationConfig'), '{"isAIDriven":false,"additionalFilters":[],"scoringProfiles":[]}')) 
FROM Application_Settings WHERE Setting_Id = 44
GO


CREATE OR ALTER VIEW [dbo].[Classroom_Module_Session_Users]
AS

select ma.Module_Id,
ma.User_Id,
mb.Batch_Id,
CASE When ISJSON (ma.Audience_metadata) > 0
THEN CAST(JSON_VALUE(ISNULL(NULLIF(ma.Audience_metadata,''),'{}'),'$.participantMode') as int) ELSE 0 END as Batch_user_status,
attendance as Attendance_status,
comments as Comments,
SessionId,
bs.Session_Name,
bs.Session_Start_Date,
bs.Session_End_Date,
ma.Published_On as EnrolledOn,
CASE WHEN
ISJSON (MODULE.Module_Metadata) > 0 AND JSON_VALUE(ISNULL(NULLIF(MODULE.Module_Metadata,''),'{}'),'$.surveyId') IS NOT NULL AND JSON_VALUE(ISNULL(NULLIF(MODULE.Module_Metadata,''),'{}'),'$.surveyId') != ''
THEN
1 ELSE 0 END AS isSurveyAvailable,

CASE WHEN
ISJSON (ma.Audience_metadata) > 0  AND JSON_VALUE(ISNULL(NULLIF(ma.Audience_metadata,''),'{}'),'$.webhookResponse') IS NOT NULL AND JSON_VALUE(ISNULL(NULLIF(ma.Audience_metadata,''),'{}'),'$.webhookResponse') != ''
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
attendance,comments,sessionId,participation.batchId,
(
select enrollmentType,participantMode,audMeta.batchId,webhookResponse  for json path,WITHOUT_ARRAY_WRAPPER
) as Audience_Metadata,
Completion_Percentage,
Cumulative_Time_Spent,
Enrollment_Type
from module_audiences
cross apply
(
select
JSON_VALUE(Participation_Log,'$.attendance') as attendance,
JSON_VALUE(Participation_Log,'$.comments') as comments,
null as sessionId,
JSON_VALUE(Participation_Log,'$.batchId') as batchId
where JSON_Query(Participation_Log,'$.sessionParticipationLog') = '[]' or JSON_Query(Participation_Log,'$.sessionParticipationLog') is null
union
select
attendance,
comments,
sessionId,
JSON_VALUE(Participation_Log,'$.batchId') as batchId
from
OPENJSON(JSON_Query(Participation_Log,'$.sessionParticipationLog'))
WITH
(
attendance int '$.attendance',
comments NVARCHAR(MAX) '$.comments',
sessionId NVARCHAR(MAX) '$.sessionId'
)
where JSON_Query(Participation_Log,'$.sessionParticipationLog') is not null and JSON_Query(Participation_Log,'$.sessionParticipationLog') <> '' and JSON_Query(Participation_Log,'$.sessionParticipationLog') <> '[]'
union
select
attendance,comments,null as sessionId,batchId
from OPENJSON(Participation_Log,'$.additionalParticipationLogs')
with (
attendance int '$.attendance',
comments NVARCHAR(MAX) '$.comments',
sessionParticipationLog NVARCHAR(MAX)  '$.sessionParticipationLog'  AS JSON,
batchId int '$.batchId'
)
where sessionParticipationLog is null or sessionParticipationLog = '[]'
union
select
attendance,comments,sessionId,batchId
from OPENJSON(Participation_Log,'$.additionalParticipationLogs')
with (
sessionParticipationLog NVARCHAR(MAX)  '$.sessionParticipationLog'  AS JSON,
batchId int '$.batchId'
)
OUTER APPLY
(
select
attendance,
comments,
sessionId
from
OPENJSON(sessionParticipationLog)
WITH
(
attendance int '$.attendance',
comments NVARCHAR(MAX) '$.comments',
sessionId NVARCHAR(MAX) '$.sessionId'
)
) spl
where sessionParticipationLog is not null and sessionParticipationLog <> '' and  sessionParticipationLog <> '[]'
)as participation
cross apply
(
select JSON_VALUE(Audience_Metadata,'$.enrollmentType') as enrollmentType,JSON_VALUE(Audience_Metadata,'$.participantMode') as participantMode,JSON_VALUE(Audience_Metadata,'$.batchId') as batchId,JSON_VALUE(Audience_metadata,'$.webhookResponse') as webhookResponse
union
select
enrollmentType,participantMode,batchId,webhookResponse
from OPENJSON(Audience_Metadata,'$.additionalBatches')
with (
enrollmentType int '$.enrollmentType',
participantMode int '$.participantMode',
batchId int '$.batchId',
webhookResponse NVARCHAR(MAX) '$.webhookResponse'
)
)as audMeta
 where module_id in (select Module_ID from modules where Module_Type = 4) and audMeta.batchId = participation.batchId
) as ma

left join Module_Batches mb on ma.batchId = mb.batch_id

inner join Modules MODULE ON MODULE.Module_ID = ma.Module_ID

left join Batch_Sessions as bs on SessionId = bs.Module_SessionRecord_Id

GO





CREATE OR ALTER PROCEDURE [dbo].[GetHomePageAnalyticsSummaryForLearner]
	@userId INT,
	@enrolledModulesCount INT OUTPUT,
	@completedModulesCount INT OUTPUT,
	@missedModulesCount INT OUTPUT,
	@timeSpentMinutes INT OUTPUT,
	@enrolledSkillCount INT OUTPUT,
	@pushedSkillCount INT OUTPUT,
	@pulledSkillCount INT OUTPUT,
	@currentUserRank INT OUTPUT,
	@confirmedTeamsCount INT OUTPUT,
	@buzzPostsPosted INT OUTPUT,
	@certificatesEarnedCount INT OUTPUT
AS
BEGIN

DECLARE @timeZone VARCHAR(50) = (select Setting_Value from Application_Settings where Setting_Id = 13)

DECLARE @fullDayHours DECIMAL = 8;

SET @fullDayHours = (select cast(JSON_Value(Setting_Value,'$.classroomModuleConfig.fullDayHours') as DECIMAL) from Application_Settings where Setting_Id = 44 and Setting_Value is not null and Setting_Value <> '' and ISJSON(Setting_Value) > 0)

-- Module Related Analytics
select 
@enrolledModulesCount = COUNT(Module_Audiences.Module_Id),
@completedModulesCount = COUNT(case when Is_Complete = 1 then 1 else null end),
@missedModulesCount = COUNT
(
	case when Is_Complete <> 1 
	then
		case when Module_Type = 1
		then
			case when --SP Modules locked after due date, and due date is before current time, is considered Missed
				Module_Metadata is not null and Module_Metadata <> '' and ISJSON(Module_Metadata) > 0 and cast(JSON_VALUE(Module_Metadata,'$.isDueLockNeeded') as bit) = 1
				and Module_Due_Date is not null and DATEDIFF(day,Module_Due_Date,GETUTCDATE()) > 0
			then 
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
					or
					(Module_State = 1 and DATEDIFF(minute,GETUTCDATE(),cast(JSON_VALUE(Module_Metadata,'$.scheduledDate') as datetime)) < 60) -- when a trainer has forgot to start the session with-in an hour from scheduled time it should get rescheduled. From learner pperspective this will be a missed module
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
				when Modules.Module_Type = 1 then NULLIF(Estimated_Duration,0)
				when Modules.Module_Type = 2 and Is_Complete = 1 and Module_Metadata is not null and Module_Metadata <> '' and ISJSON(Module_Metadata) > 0 then NULLIF(cast(COALESCE(JSON_VALUE(Module_Metadata,'$.actualSessionDuration'),JSON_VALUE(Module_Metadata,'$.sessionDuration')) as decimal(18,2)),0)
				when Modules.Module_Type = 4 and Is_Complete = 1 and Audience_Metadata is not null and Audience_Metadata <> '' and ISJSON(Audience_Metadata) > 0 then NULLIF(dbo.GetEstimatedDurationForClassroom(Modules.Module_Id,cast(ISNULL(JSON_VALUE(Audience_Metadata,'$.batchId'),0) as int),@timeZone,@fullDayHours),0)
				when Modules.Module_Type = 3 and Cumulative_Time_Spent > 0 then Cumulative_Time_Spent 
				when Modules.Module_Type = 3 and Module_Est_Time > 0 and Completion_Percentage > 0 then cast((Completion_Percentage/Module_Est_Time) * 100 as int)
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
from Module_Audiences
inner join Modules on Modules.Module_Id = Module_Audiences.Module_Id
OUTER APPLY
(
	select
	SUM(Estimated_Duration/60) as Estimated_Duration
	from
	Module_Activities_Mapping 
	inner join Learner_Activity_Completion on Module_Activities_Mapping.Activity_Id = Learner_Activity_Completion.Activity_Id
	inner join Activities on Learner_Activity_Completion.Activity_Id = Activities.Activity_Id
	where 
	Module_Activities_Mapping.Module_Id = Module_Audiences.Module_Id 
	and Learner_Activity_Completion.User_Id = Module_Audiences.User_Id
	and Modules.Module_Type = 1
)selfPaceCompletedEstimatedDuration
OUTER APPLY
(
	select TOP 1 Batch_Status from Module_Batches where  Batch_Id = cast(JSON_VALUE(Audience_Metadata,'$.batchId') as int) 
)batchStatus
OUTER APPLY
(
	select TOP 1 1 as attendance from Classroom_Module_Session_Users where Module_Id = Module_Audiences.Module_Id and User_Id = Module_Audiences.User_Id and Batch_Id = cast(JSON_VALUE(Audience_Metadata,'$.batchId') as int) and Attendance_Status = 1
)moduleSessionAttendance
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

-- Skill Related Analytics
select 
@enrolledSkillCount = COUNT(Skill_ID),
@pulledSkillCount = COUNT(case when Is_User_Self_Enrolled = 1 then 1 else null end),
@pushedSkillCount = COUNT(case when ISNULL(Is_User_Self_Enrolled,0) = 0 then 1 else null end)
from
Skill_Users_Mapping
where User_Id = @userId and User_Context_Id = 2

-- Leaderboard Rank
select
@currentUserRank = User_Rank
from
Leaderboard_View
where User_Id = @userId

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




/****** Object:  StoredProcedure [dbo].[GetJourneyReportByUser]    Script Date: 1/30/2020 2:42:45 PM ******/
DROP PROCEDURE [dbo].[GetJourneyReportByUser]
GO
/****** Object:  StoredProcedure [dbo].[GetJourneyReportByUser]    Script Date: 1/30/2020 2:42:45 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER OFF
GO


CREATE  OR ALTER     PROCEDURE [dbo].[GetJourneyReportByUser]
	@journeyId INT,
	@takeCount INT = 0,
	@skipCount INT = 0,
	@totalUserCount INT OUTPUT  
AS
BEGIN

--set statistics time on
--set statistics io on

--IF OBJECT_ID('tempdb..#tblUserIds') IS NOT NULL DROP TABLE #tblUserIds
--IF OBJECT_ID('tempdb..#tblJourneyModuleIds') IS NOT NULL DROP TABLE #tblJourneyModuleIds
--IF OBJECT_ID('tempdb..#tblActivityScoresView') IS NOT NULL DROP TABLE #tblActivityScoresView
--IF OBJECT_ID('tempdb..#tblUdfDetails') IS NOT NULL DROP TABLE #tblUdfDetails
--DECLARE @journeyId INT = 21

--IF OBJECT_ID('tempdb..#tblUserIds') IS NOT NULL
--    DROP TABLE #tblUserIds

--IF OBJECT_ID('tempdb..#tblUdfDetails') IS NOT NULL
--    DROP TABLE #tblUdfDetails

--IF OBJECT_ID('tempdb..#tblActivityScoresView') IS NOT NULL
--    DROP TABLE #tblActivityScoresView

CREATE TABLE #tblUserDetail
(
User_Id INT,
User_Name NVARCHAR(MAX),
User_FullName NVARCHAR(MAX)
)

CREATE TABLE #tblJourneyModuleIds
(
 module_id INT
)

CREATE TABLE #tblActivityScoresView
(
ActivityId INT,
UserId INT,
UserScorePercentage DECIMAL,
Result NVARCHAR(10)
)

CREATE TABLE #tblTempResults
(
UserId INT,
userName NVARCHAR(MAX),
userFullName NVARCHAR(MAX),
journeyModuleCount INT,
SkillCount INT,
ModuleCount INT,
ParticipationCount INT,
CompletionCount INT,
AssesmentCount INT,
AssesmentUserCount INT,
PassCount INT,
AverageScore INT
)

IF @takeCount > 0
BEGIN
INSERT INTO #tblUserDetail
	SELECT Users.User_Id,Users.User_Name,Users.First_Name + " " + Users.Last_Name as User_FullName from Journey_Users 
	JOIN Users on Journey_Users.User_Id = Users.User_Id
	where Journey_Id = @journeyId
	order by User_FullName
OFFSET @skipCount ROWS FETCH NEXT @takeCount ROWS ONLY
END
ELSE
BEGIN
INSERT INTO #tblUserDetail
	SELECT Users.User_Id,Users.User_Name,Users.First_Name + " " + Users.Last_Name as User_FullName from Journey_Users 
	JOIN Users on Journey_Users.User_Id = Users.User_Id
	where Journey_Id = @journeyId
	order by User_FullName
END


INSERT INTO #tblJourneyModuleIds
   Select distinct Module_Id from Journey_Modules jm
   where jm.Journey_Id = @journeyId and Order_No != 0 and Order_No is not null 

SET @totalUserCount = (Select count(User_id) from Journey_Users 
						where Journey_Id = @journeyId);

insert into #tblActivityScoresView
select * from ActivityScores_View
where UserId in
(
	select User_Id from #tblUserDetail
)

INSERT INTO #tblTempResults
select #tblUserDetail.User_Id as UserId,
User_Name as userName,
User_FullName as userFullName,
 (select count(*) from #tblJourneyModuleIds) as journeyModuleCount,
(
	select count(distinct Skill_Id) from Skill_Users_Mapping 
	where 
	User_Id = User_Id AND 
	EXISTS
	(
		SELECT M.Module_ID from Modules M 
		WHERE M.Module_ID IN (select * from #tblJourneyModuleIds) AND
		M.Skill_Id = Skill_Users_Mapping.Skill_Id and 
		(M.Module_State in (2,4)  or (M.Module_Type = 4 and M.Module_State in (2,3)) 
		or (M.Module_Type =  2 and M.Module_State = 1)) 
	)
) as SkillCount,
(
	select count(distinct Module_Audiences.Module_ID) from Module_Audiences 
	INNER JOIN Modules on Module_Audiences.Module_ID = Modules.Module_ID
	where Module_Audiences.Module_ID IN (select * from #tblJourneyModuleIds)
	AND User_Id = #tblUserDetail.User_Id AND (Modules.Module_State in (2,4)  
	or (Modules.Module_Type = 4 and Modules.Module_State in (2,3)) or
	(Modules.Module_Type =  2 and Modules.Module_State = 1)) 
) as ModuleCount,
(
	select COUNT(Module_ID) from
	(
		SELECT distinct Module_Audiences.Module_ID FROM Module_Audiences
		INNER JOIN Modules On Module_Audiences.Module_ID = Modules.Module_ID
		INNER JOIN Module_Activities_Mapping ON Module_Audiences.Module_ID = Module_Activities_Mapping.Module_ID
		INNER JOIN Learner_Activity_Analytics  ON Module_Activities_Mapping.Activity_ID = Learner_Activity_Analytics.Activity_ID AND Module_Audiences.User_ID = Learner_Activity_Analytics.User_ID
		WHERE Module_Audiences.Module_ID IN (select * from #tblJourneyModuleIds) AND
		(Modules.Module_State in (2,4)  or (Modules.Module_Type = 4 and Modules.Module_State in (2,3)) or (Modules.Module_Type =  2 and Modules.Module_State = 1))
		AND Modules.Module_Type = 1 and Module_Audiences.User_Id =  #tblUserDetail.User_Id 
			
		UNION

		SELECT distinct Module_Audiences.Module_ID FROM Module_Audiences
		INNER JOIN Modules on Module_Audiences.Module_ID = Modules.Module_ID
		WHERE Module_Audiences.Module_ID IN (select * from #tblJourneyModuleIds) AND
		(Modules.Module_State in (2,4)  or (Modules.Module_Type = 4 and Modules.Module_State in (2,3)) or (Modules.Module_Type =  2 and Modules.Module_State = 1))
		AND Modules.Module_Type IN (2,3)
		AND Module_Audiences.Completion_Percentage > 0
		AND User_Id =  #tblUserDetail.User_Id 

		UNION

		SELECT distinct Module_Audiences.Module_ID FROM Module_Audiences
		INNER JOIN Modules on Module_Audiences.Module_ID = Modules.Module_ID
		WHERE Module_Audiences.Module_ID IN (select * from #tblJourneyModuleIds) AND 
		(Modules.Module_State in (2,4)  or (Modules.Module_Type = 4 and Modules.Module_State in (2,3)) or (Modules.Module_Type =  2 and Modules.Module_State = 1))
		AND Modules.Module_Type = 4
		AND Module_Audiences.Is_Complete = 1
		AND User_Id =  #tblUserDetail.User_Id 
	)a
) as ParticipationCount,
(
	SELECT COUNT(distinct Module_Audiences.Module_ID) FROM Module_Audiences
	INNER JOIN Modules on Module_Audiences.Module_ID = Modules.Module_ID and Is_Complete = 1
	WHERE Module_Audiences.Module_ID IN (select * from #tblJourneyModuleIds) AND 
	(Modules.Module_State in (2,4)  or (Modules.Module_Type = 4 and Modules.Module_State in (2,3)) or (Modules.Module_Type =  2 and Modules.Module_State = 1)) AND User_Id =  #tblUserDetail.User_Id 
) as CompletionCount,
(
	SELECT COUNT(DISTINCT Activities.Activity_ID) FROM Activities 
	INNER JOIN Module_Activities_Mapping on Activities.Activity_Id = Module_Activities_Mapping.Activity_Id
	INNER JOIN Module_Audiences on Module_Activities_Mapping.Module_ID = Module_Audiences.Module_ID
	INNER JOIN Modules on Module_Audiences.Module_ID = Modules.Module_ID AND Module_Audiences.User_Id =  #tblUserDetail.User_Id 
	where User_Id =  #tblUserDetail.User_Id 
	and Module_Audiences.Module_ID IN (select * from #tblJourneyModuleIds) AND 
	(Activity_Type_Id IN (3) or (Activity_Type_Id = 6 and Activity_Meta_Information like '%thetrainingarcade.com%'))
) as AssesmentCount,
1 as AssesmentUserCount,
ISNULL
(
(
	SELECT COUNT(distinct Module_Activities_Mapping.Activity_Id) FROM Module_Audiences
	INNER JOIN Modules On Module_Audiences.Module_ID = Modules.Module_ID
	INNER JOIN Module_Activities_Mapping ON Module_Audiences.Module_ID = Module_Activities_Mapping.Module_ID
	INNER JOIN #tblActivityScoresView  ON Module_Activities_Mapping.Activity_ID = #tblActivityScoresView.activityId AND Module_Audiences.User_ID = #tblActivityScoresView.UserId
	WHERE Module_Audiences.Module_ID IN (select * from #tblJourneyModuleIds) AND
	(Modules.Module_State in (2,4)  or (Modules.Module_Type = 4 and Modules.Module_State in (2,3)) or (Modules.Module_Type =  2 and Modules.Module_State = 1)) and #tblActivityScoresView.Result = 'Pass'
	AND Module_Audiences.User_Id =  #tblUserDetail.User_Id 
),0) as PassCount,
ISNULL
(
(
	SELECT AVG(UserScorePercentage) FROM Module_Audiences
	INNER JOIN Modules On Module_Audiences.Module_ID = Modules.Module_ID
	INNER JOIN Module_Activities_Mapping ON Module_Audiences.Module_ID = Module_Activities_Mapping.Module_ID
	INNER JOIN #tblActivityScoresView  ON Module_Activities_Mapping.Activity_ID = #tblActivityScoresView.activityId AND Module_Audiences.User_ID = #tblActivityScoresView.UserId
	WHERE Module_Audiences.Module_ID IN (select * from #tblJourneyModuleIds) AND
	(Modules.Module_State in (2,4)  or (Modules.Module_Type = 4 and Modules.Module_State in (2,3)) or (Modules.Module_Type =  2 and Modules.Module_State = 1)) 
	AND Module_Audiences.User_Id =  #tblUserDetail.User_Id 
),0) as AverageScore
from #tblUserDetail
order by User_FullName


Select UserId,
userName,
userFullName,
journeyModuleCount,
SkillCount,
ModuleCount,
CASE WHEN 
ModuleCount > 0 THEN CAST(((CAST(ParticipationCount AS FLOAT)/ CAST(ModuleCount AS FLOAT)) * 100) AS DECIMAL(18,2))
ELSE 0 END as ParticipationCount,
CASE WHEN 
ModuleCount > 0 THEN CAST(((CAST(CompletionCount AS FLOAT)/ CAST(ModuleCount AS FLOAT)) * 100) AS DECIMAL(18,2))
ELSE 0 END as CompletionCount,
AssesmentCount,
AssesmentUserCount  ,
case WHEN
AssesmentCount > 0 THEN CAST((CAST(PassCount AS FLOAT) / CAST(AssesmentCount AS FLOAT)) * 100 AS DECIMAL(18,2))
ELSE 0 END as PassCount,
AverageScore   from #tblTempResults
END

GO



/****** Object:  StoredProcedure [dbo].[GetJourneyUserModuleReport]    Script Date: 1/30/2020 2:42:45 PM ******/
DROP PROCEDURE [dbo].[GetJourneyUserModuleReport]
GO
/****** Object:  StoredProcedure [dbo].[GetJourneyUserModuleReport]    Script Date: 1/30/2020 2:42:45 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE or ALTER   PROCEDURE [dbo].[GetJourneyUserModuleReport]
(
    @journeyId INT,
	@offSet INT = 0,
	@rowCount INT,
	@totalUserCount INT OUTPUT
)
AS
BEGIN

CREATE TABLE #journeyUserModules
(
  user_Id INT,
  module_Id INT
)

CREATE TABLE #tblFilteredUserModules
(
  user_Id INT,
  module_Id INT
)

INSERT INTO #journeyUserModules
   Select ju.User_Id, ma.Module_ID
   from Journey_Users ju
   JOIN Journey_Modules jm on ju.Journey_Id = jm.Journey_Id
   JOIN Module_Audiences ma on jm.Module_Id = ma.Module_ID AND
   ju.User_Id = ma.User_Id
   where ju.Journey_Id = @journeyId and jm.Order_No != 0 and jm.Order_No is not null 
   group by ju.User_Id, ma.Module_ID

SET @totalUserCount = (Select count(user_id) from #journeyUserModules);

IF @rowCount > 0
INSERT INTO #tblFilteredUserModules
  Select * from #journeyUserModules 
  group by user_id,module_id 
  order by user_id,module_id 
  OFFSET @offset ROWS FETCH NEXT @rowCount ROWS ONLY 
ELSE
 INSERT INTO #tblFilteredUserModules
  Select * from #journeyUserModules 
   group by user_id,module_id 
  order by user_id,module_id 

   Select 
   jum.user_Id as userId,
   u.User_Name as userName,
   concat(u.First_Name,' ',u.Last_Name) as userFullName,
   m.Module_Name as moduleName,
   jum.module_Id as moduleId,
   ma.Published_On as enrolledOn,
   ma.Completed_On as completedOn,
   ma.Completion_Percentage as completionLevel,
   s.Skill_Name as skillName,
   m.Module_Type as moduleType,
   m.Module_Metadata as metaInformation,
   m.Module_LessonId as lessonId,
   m.Module_State as state
   from #tblFilteredUserModules jum
   JOIN Module_Audiences ma on jum.module_Id = ma.Module_ID AND jum.user_Id = ma.User_Id
   JOIN Modules m on jum.module_Id = m.Module_ID
   JOIN Skills s on m.Skill_ID = s.Skill_ID
   JOIN Users u on jum.user_Id = u.User_Id  

END

GO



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
  CASE
  WHEN  ISJSON(Module_Metadata) = 1 THEN
	CASE 
	WHEN JSON_VALUE(Module_Metadata, '$.targetAudienceFor') = 2 THEN
		null
	ELSE
		U.UDF_Associations
	END
  ELSE
	U.UDF_Associations
  END AS UDF_Associations,
  CASE
  WHEN  ISJSON(Module_Metadata) = 1 THEN
	CASE 
	WHEN JSON_VALUE(Module_Metadata, '$.targetAudienceFor') = 2 THEN
		null
	ELSE
		MF.UDF_Fields_With_Restriction
	END
  ELSE MF.UDF_Fields_With_Restriction
  END AS UDF_Fields_With_Restriction,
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
  END AS Is_Searchable,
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
  M.Strictly_Enforce_Discoverability_Targets,
  CASE
  WHEN B.Batch_Count is null AND M.Module_Type = 4 THEN
	datefromparts(1970, 1, 1)
  WHEN B.Batch_End_Date_Count != B.Batch_Count AND M.Module_Type = 4 THEN
	null
  ELSE
	B.Batch_End_Date
  END AS Batch_End_Date,
  M.Module_Author,
  M.Module_Metadata
FROM Modules M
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
		count(*) batch_count,
		count(batch_end_date) batch_end_date_count
	from module_batches, modules 
	where module_batches.module_id = modules.module_id
	and module_type = 4
	group by modules.Module_Id
) B on M.Module_Id = B.Module_Id,
Skills S,
Programs P,
(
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
) MT 
where S.Skill_ID = m.Skill_ID    
and S.Program_Id = P.Program_Id
and M.module_type = Mt.Type_Id

GO



