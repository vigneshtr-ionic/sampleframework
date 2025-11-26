

SET IDENTITY_INSERT Constants_Notification_Types ON 
GO

IF NOT EXISTS(SELECT * FROM Constants_Notification_Types where Notification_Type_Id = 54)
BEGIN
INSERT INTO Constants_Notification_Types
(Notification_Type_Id,Notification_Type_Name,Notification_Text,MetaData,Locale_Settings)
VALUES
(54,'ASSIGNMENT_GRADED','You have received a grade on your subjective assessment "{0}" under the {term_module_1} "{1}"',null,'');
END
GO

SET IDENTITY_INSERT Constants_Notification_Types OFF 
GO


IF NOT EXISTS(Select 1 from Constants_Artifact_Providers where Provider_Code = 'forbes' and Provider_Type = 'Article')
BEGIN
    insert into constants_artifact_providers (provider_id, provider_code, provider_name, Provider_type) values (60000,'forbes',N'Forbes','Article')
END
GO

IF NOT EXISTS(Select 1 from Constants_Artifact_Providers where Provider_Code = 'mckinsey' and Provider_Type = 'Article')
BEGIN
    insert into constants_artifact_providers (provider_id, provider_code, provider_name, Provider_type) values (60001,'mckinsey',N'Mckinsey','Article')
END
GO

IF NOT EXISTS(Select 1 from Constants_Artifact_Providers where Provider_Code = 'fb' and Provider_Type = 'Article')
BEGIN
    insert into constants_artifact_providers (provider_id, provider_code, provider_name, Provider_type) values (60002,'fb',N'Facebook','Article')
END
GO

IF NOT EXISTS(Select 1 from Constants_Artifact_Providers where Provider_Code = 'harvardbusiness' and Provider_Type = 'Article')
BEGIN
    insert into constants_artifact_providers (provider_id, provider_code, provider_name, Provider_type) values (60003,'harvardbusiness',N'Harvard Business','Article')
END
GO

IF NOT EXISTS(Select 1 from Constants_Artifact_Providers where Provider_Code = 'ey' and Provider_Type = 'Article')
BEGIN
    insert into constants_artifact_providers (provider_id, provider_code, provider_name, Provider_type) values (60004,'ey',N'Ernst & Young','Article')
END
GO

IF NOT EXISTS(Select 1 from Constants_Artifact_Providers where Provider_Code = 'google' and Provider_Type = 'Article')
BEGIN
    insert into constants_artifact_providers (provider_id, provider_code, provider_name, Provider_type) values (60005,'google',N'Google','Article')
END
GO

IF NOT EXISTS(Select 1 from Constants_Artifact_Providers where Provider_Code = 'scienceofpeople' and Provider_Type = 'Article')
BEGIN
    insert into constants_artifact_providers (provider_id, provider_code, provider_name, Provider_type) values (60006,'scienceofpeople',N'Science of People','Article')
END
GO

IF NOT EXISTS(Select 1 from Constants_Artifact_Providers where Provider_Code = 'ted' and Provider_Type = 'Video')
BEGIN
    insert into constants_artifact_providers (provider_id, provider_code, provider_name, Provider_type) values (60007,'ted',N'TED','Video')
END
GO

IF NOT EXISTS(Select 1 from Constants_Artifact_Providers where Provider_Code = 'goalcast' and Provider_Type = 'Video')
BEGIN
    insert into constants_artifact_providers (provider_id, provider_code, provider_name, Provider_type) values (60008,'goalcast',N'Goalcast','Video')
END
GO

IF NOT EXISTS(Select 1 from Constants_Artifact_Providers where Provider_Code = 'automationstepbystep' and Provider_Type = 'Video')
BEGIN
    insert into constants_artifact_providers (provider_id, provider_code, provider_name, Provider_type) values (60009,'automationstepbystep',N'Automation Step by Step','Video')
END
GO

IF NOT EXISTS(Select 1 from Constants_Artifact_Providers where Provider_Code = 'beinganengineer' and Provider_Type = 'Podcast')
BEGIN
    insert into constants_artifact_providers (provider_id, provider_code, provider_name, Provider_type) values (60010,'beinganengineer',N'Being an Engineer','Podcast')
END
GO

IF NOT EXISTS(Select 1 from Constants_Artifact_Providers where Provider_Code = 'besanttechnologies' and Provider_Type = 'Video')
BEGIN
    insert into constants_artifact_providers (provider_id, provider_code, provider_name, Provider_type) values (60011,'besanttechnologies',N'Besant Technologies','Video')
END
GO

IF NOT EXISTS(Select 1 from Constants_Artifact_Providers where Provider_Code = 'bestdotnettraining' and Provider_Type = 'Video')
BEGIN
    insert into constants_artifact_providers (provider_id, provider_code, provider_name, Provider_type) values (60012,'bestdotnettraining',N'BestDotNetTraining','Video')
END
GO

IF NOT EXISTS(Select 1 from Constants_Artifact_Providers where Provider_Code = 'chrishawkes' and Provider_Type = 'Video')
BEGIN
    insert into constants_artifact_providers (provider_id, provider_code, provider_name, Provider_type) values (60013,'chrishawkes',N'Chris Hawkes','Video')
END
GO

IF NOT EXISTS(Select 1 from Constants_Artifact_Providers where Provider_Code = 'codebasics' and Provider_Type = 'Video')
BEGIN
    insert into constants_artifact_providers (provider_id, provider_code, provider_name, Provider_type) values (60014,'codebasics',N'codebasics','Video')
END
GO

IF NOT EXISTS(Select 1 from Constants_Artifact_Providers where Provider_Code = 'codingentrepreneurs' and Provider_Type = 'Video')
BEGIN
    insert into constants_artifact_providers (provider_id, provider_code, provider_name, Provider_type) values (60015,'codingentrepreneurs',N'CodingEntrepreneurs','Video')
END
GO

IF NOT EXISTS(Select 1 from Constants_Artifact_Providers where Provider_Code = 'coreyschafer' and Provider_Type = 'Video')
BEGIN
    insert into constants_artifact_providers (provider_id, provider_code, provider_name, Provider_type) values (60016,'coreyschafer',N'Corey Schafer','Video')
END
GO

IF NOT EXISTS(Select 1 from Constants_Artifact_Providers where Provider_Code = 'dailytuition' and Provider_Type = 'Video')
BEGIN
    insert into constants_artifact_providers (provider_id, provider_code, provider_name, Provider_type) values (60017,'dailytuition',N'Daily Tuition','Video')
END
GO

IF NOT EXISTS(Select 1 from Constants_Artifact_Providers where Provider_Code = 'dangitschooldude' and Provider_Type = 'Video')
BEGIN
    insert into constants_artifact_providers (provider_id, provider_code, provider_name, Provider_type) values (60018,'dangitschooldude',N'Dan Gitschooldude','Video')
END
GO

IF NOT EXISTS(Select 1 from Constants_Artifact_Providers where Provider_Code = 'danikrossing' and Provider_Type = 'Video')
BEGIN
    insert into constants_artifact_providers (provider_id, provider_code, provider_name, Provider_type) values (60019,'danikrossing',N'Dani Krossing','Video')
END
GO

IF NOT EXISTS(Select 1 from Constants_Artifact_Providers where Provider_Code = 'derekbanas' and Provider_Type = 'Video')
BEGIN
    insert into constants_artifact_providers (provider_id, provider_code, provider_name, Provider_type) values (60020,'derekbanas',N'Derek Banas','Video')
END
GO

IF NOT EXISTS(Select 1 from Constants_Artifact_Providers where Provider_Code = 'easytutorials' and Provider_Type = 'Video')
BEGIN
    insert into constants_artifact_providers (provider_id, provider_code, provider_name, Provider_type) values (60021,'easytutorials',N'Easy Tutorials','Video')
END
GO

IF NOT EXISTS(Select 1 from Constants_Artifact_Providers where Provider_Code = 'edraak' and Provider_Type = 'Video')
BEGIN
    insert into constants_artifact_providers (provider_id, provider_code, provider_name, Provider_type) values (60022,'edraak',N'إدراك للتعليم الإلكتروني','Video')
END
GO

IF NOT EXISTS(Select 1 from Constants_Artifact_Providers where Provider_Code = 'eduonixlearningsolutions' and Provider_Type = 'Video')
BEGIN
    insert into constants_artifact_providers (provider_id, provider_code, provider_name, Provider_type) values (60023,'eduonixlearningsolutions',N'Eduonix Learning Solutions','Video')
END
GO

IF NOT EXISTS(Select 1 from Constants_Artifact_Providers where Provider_Code = 'edureka' and Provider_Type = 'Video')
BEGIN
    insert into constants_artifact_providers (provider_id, provider_code, provider_name, Provider_type) values (60024,'edureka',N'edureka!','Video')
END
GO

IF NOT EXISTS(Select 1 from Constants_Artifact_Providers where Provider_Code = 'edutechional' and Provider_Type = 'Video')
BEGIN
    insert into constants_artifact_providers (provider_id, provider_code, provider_name, Provider_type) values (60025,'edutechional',N'edutechional','Video')
END
GO

IF NOT EXISTS(Select 1 from Constants_Artifact_Providers where Provider_Code = 'ehabmesallum' and Provider_Type = 'Video')
BEGIN
    insert into constants_artifact_providers (provider_id, provider_code, provider_name, Provider_type) values (60026,'ehabmesallum',N'Ehab Mesallum','Video')
END
GO

IF NOT EXISTS(Select 1 from Constants_Artifact_Providers where Provider_Code = 'freecodecamporg' and Provider_Type = 'Video')
BEGIN
    insert into constants_artifact_providers (provider_id, provider_code, provider_name, Provider_type) values (60027,'freecodecamporg',N'freeCodeCamp.org','Video')
END
GO

IF NOT EXISTS(Select 1 from Constants_Artifact_Providers where Provider_Code = 'intellipaat' and Provider_Type = 'Video')
BEGIN
    insert into constants_artifact_providers (provider_id, provider_code, provider_name, Provider_type) values (60028,'intellipaat',N'Intellipaat','Video')
END
GO

IF NOT EXISTS(Select 1 from Constants_Artifact_Providers where Provider_Code = 'jakedaywilliams' and Provider_Type = 'Video')
BEGIN
    insert into constants_artifact_providers (provider_id, provider_code, provider_name, Provider_type) values (60029,'jakedaywilliams',N'Jake Day Williams','Video')
END
GO

IF NOT EXISTS(Select 1 from Constants_Artifact_Providers where Provider_Code = 'keepittechie' and Provider_Type = 'Video')
BEGIN
    insert into constants_artifact_providers (provider_id, provider_code, provider_name, Provider_type) values (60030,'keepittechie',N'KeepItTechie','Video')
END
GO

IF NOT EXISTS(Select 1 from Constants_Artifact_Providers where Provider_Code = 'krishnaik' and Provider_Type = 'Video')
BEGIN
    insert into constants_artifact_providers (provider_id, provider_code, provider_name, Provider_type) values (60031,'krishnaik',N'Krish Naik','Video')
END
GO

IF NOT EXISTS(Select 1 from Constants_Artifact_Providers where Provider_Code = 'kudvenkat' and Provider_Type = 'Video')
BEGIN
    insert into constants_artifact_providers (provider_id, provider_code, provider_name, Provider_type) values (60032,'kudvenkat',N'kudvenkat','Video')
END
GO

IF NOT EXISTS(Select 1 from Constants_Artifact_Providers where Provider_Code = 'learncodeacademy' and Provider_Type = 'Video')
BEGIN
    insert into constants_artifact_providers (provider_id, provider_code, provider_name, Provider_type) values (60033,'learncodeacademy',N'LearnCode.academy','Video')
END
GO

IF NOT EXISTS(Select 1 from Constants_Artifact_Providers where Provider_Code = 'leveluptuts' and Provider_Type = 'Video')
BEGIN
    insert into constants_artifact_providers (provider_id, provider_code, provider_name, Provider_type) values (60034,'leveluptuts',N'LevelUpTuts','Video')
END
GO

IF NOT EXISTS(Select 1 from Constants_Artifact_Providers where Provider_Code = 'mckinsey' and Provider_Type = 'Podcast')
BEGIN
    insert into constants_artifact_providers (provider_id, provider_code, provider_name, Provider_type) values (60035,'mckinsey',N'Mckinsey','Podcast')
END
GO

IF NOT EXISTS(Select 1 from Constants_Artifact_Providers where Provider_Code = 'michaelhyatt' and Provider_Type = 'Podcast')
BEGIN
    insert into constants_artifact_providers (provider_id, provider_code, provider_name, Provider_type) values (60036,'michaelhyatt',N'Lead to Win - Michael Hyatt','Podcast')
END
GO

IF NOT EXISTS(Select 1 from Constants_Artifact_Providers where Provider_Code = 'mikedane' and Provider_Type = 'Video')
BEGIN
    insert into constants_artifact_providers (provider_id, provider_code, provider_name, Provider_type) values (60037,'mikedane',N'Mike Dane','Video')
END
GO

IF NOT EXISTS(Select 1 from Constants_Artifact_Providers where Provider_Code = 'nesoacademy' and Provider_Type = 'Video')
BEGIN
    insert into constants_artifact_providers (provider_id, provider_code, provider_name, Provider_type) values (60038,'nesoacademy',N'Neso Academy','Video')
END
GO

IF NOT EXISTS(Select 1 from Constants_Artifact_Providers where Provider_Code = 'okayjava' and Provider_Type = 'Video')
BEGIN
    insert into constants_artifact_providers (provider_id, provider_code, provider_name, Provider_type) values (60039,'okayjava',N'okay java','Video')
END
GO

IF NOT EXISTS(Select 1 from Constants_Artifact_Providers where Provider_Code = 'programmingknowledge' and Provider_Type = 'Video')
BEGIN
    insert into constants_artifact_providers (provider_id, provider_code, provider_name, Provider_type) values (60040,'programmingknowledge',N'ProgrammingKnowledge','Video')
END
GO

IF NOT EXISTS(Select 1 from Constants_Artifact_Providers where Provider_Code = 'programmingtutorials' and Provider_Type = 'Video')
BEGIN
    insert into constants_artifact_providers (provider_id, provider_code, provider_name, Provider_type) values (60041,'programmingtutorials',N'Programming Tutorials','Video')
END
GO

IF NOT EXISTS(Select 1 from Constants_Artifact_Providers where Provider_Code = 'programmingwithmosh' and Provider_Type = 'Video')
BEGIN
    insert into constants_artifact_providers (provider_id, provider_code, provider_name, Provider_type) values (60042,'programmingwithmosh',N'Programming with Mosh','Video')
END
GO

IF NOT EXISTS(Select 1 from Constants_Artifact_Providers where Provider_Code = 'simplilearn' and Provider_Type = 'Video')
BEGIN
    insert into constants_artifact_providers (provider_id, provider_code, provider_name, Provider_type) values (60043,'simplilearn',N'Simplilearn','Video')
END
GO

IF NOT EXISTS(Select 1 from Constants_Artifact_Providers where Provider_Code = 'smartherd' and Provider_Type = 'Video')
BEGIN
    insert into constants_artifact_providers (provider_id, provider_code, provider_name, Provider_type) values (60044,'smartherd',N'Smartherd','Video')
END
GO

IF NOT EXISTS(Select 1 from Constants_Artifact_Providers where Provider_Code = 'techmakertv' and Provider_Type = 'Video')
BEGIN
    insert into constants_artifact_providers (provider_id, provider_code, provider_name, Provider_type) values (60045,'techmakertv',N'TechmakerTV','Video')
END
GO

IF NOT EXISTS(Select 1 from Constants_Artifact_Providers where Provider_Code = 'techsith' and Provider_Type = 'Video')
BEGIN
    insert into constants_artifact_providers (provider_id, provider_code, provider_name, Provider_type) values (60046,'techsith',N'techsith','Video')
END
GO

IF NOT EXISTS(Select 1 from Constants_Artifact_Providers where Provider_Code = 'telusko' and Provider_Type = 'Video')
BEGIN
    insert into constants_artifact_providers (provider_id, provider_code, provider_name, Provider_type) values (60047,'telusko',N'Telusko','Video')
END
GO

IF NOT EXISTS(Select 1 from Constants_Artifact_Providers where Provider_Code = 'thenetninja' and Provider_Type = 'Video')
BEGIN
    insert into constants_artifact_providers (provider_id, provider_code, provider_name, Provider_type) values (60048,'thenetninja',N'The Net Ninja','Video')
END
GO

IF NOT EXISTS(Select 1 from Constants_Artifact_Providers where Provider_Code = 'thenewboston' and Provider_Type = 'Video')
BEGIN
    insert into constants_artifact_providers (provider_id, provider_code, provider_name, Provider_type) values (60049,'thenewboston',N'thenewboston','Video')
END
GO

IF NOT EXISTS(Select 1 from Constants_Artifact_Providers where Provider_Code = 'traversymedia' and Provider_Type = 'Video')
BEGIN
    insert into constants_artifact_providers (provider_id, provider_code, provider_name, Provider_type) values (60050,'traversymedia',N'Traversy Media','Video')
END
GO

IF NOT EXISTS(Select 1 from Constants_Artifact_Providers where Provider_Code = 'webpwnized' and Provider_Type = 'Video')
BEGIN
    insert into constants_artifact_providers (provider_id, provider_code, provider_name, Provider_type) values (60051,'webpwnized',N'webpwnized','Video')
END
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

-- Updating average score from ActivityScores_View for Quiz and TGA activity
IF EXISTS(Select TOP 1 * from Activities Where Activity_ID = @activityId AND (Activity_Type_ID = 3 OR (Activity_Type_ID = 6 AND Activity_Meta_Information like '%thetrainingarcade.com%')))
BEGIN 
			Update Module_Audiences set Average_Score = 
			(select AVG(case when UserScorePercentage < - 100 then -100 
					when UserScorePercentage > 100 then 100 
					else UserScorePercentage end) as UserScorePercentage
					from ActivityScores_View inner join Module_Activities_Mapping 
					on ActivityScores_View.ActivityId = Module_Activities_Mapping.Activity_Id
					Where ActivityScores_View.UserId = @userId AND
					Module_Activities_Mapping.Module_ID = @moduleId 
					group by UserId) Where Module_ID = @moduleId and User_Id = @userId
END

IF(@moduleType = 1)
	BEGIN
	-- # Learner_Skill_Analytics Update OR Insert --
		UPDATE Learner_Skill_Analytics SET Completed_Activities_Count = Completed_Activities_Count + 1,
		Completed_Activities_Percentage = (CAST(Completed_Activities_Count + 1  AS DECIMAL(18,2))/ @activityCount)*100,
		Updated_On = GETUTCDATE() 
		WHERE Skill_Id = @skillId AND User_Id = @userId

		SELECT @skillAnalyticsRowsAffectedCount = @@ROWCOUNT;
		IF @skillAnalyticsRowsAffectedCount = 0
			BEGIN
				INSERT INTO Learner_Skill_Analytics 
				(Skill_Id,User_Id,Completed_Activities_Count,Cumulative_Time_Spent,Completed_Activities_Percentage,Updated_On) values
				(@skillId,@userId,1,0,(CAST(1  AS DECIMAL(18,2))/@activityCount) * 100,GETUTCDATE())
			END
	-- #End Learner_Skill_Analytics check and Insert --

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


IF NOT EXISTS(Select 1 from Constants_Leaderboard_Point_Definitions where Event_Name = 'artifactPodcastCompletion')
BEGIN 
	insert into Constants_Leaderboard_Point_Definitions (Event_Name, Description, Category)
	values ('artifactPodcastCompletion','Completion of a podcast {term_artefact_1} by a {term_learner_1}','Learning')
END
GO

IF NOT EXISTS(Select 1 from Application_Settings where JSON_VALUE(Setting_Value, '$.pointsTable.artifactPodcastCompletion') is not null and setting_id = 18)
BEGIN
	update Application_Settings  set Setting_Value = JSON_MODIFY(Setting_Value, '$.pointsTable.artifactPodcastCompletion', 0) where setting_id = 18
END
GO


CREATE OR ALTER  PROCEDURE [dbo].[UpdateLeaderboardPointsFromSettings]
AS
BEGIN

-- Disabling trigger since trigger update is taking long time.
ALTER TABLE Leaderboard_Log DISABLE TRIGGER TrgAfterUpdate_Leaderboard_Log

-- updating Leaderboard_Log with the latest configured points.
UPDATE Leaderboard_Log SET
Points_Earned = 
ISNULL
(
(
	select 
	cast(value as DECIMAL(18,2))
	from Application_Settings 
	CROSS APPLY
	OPENJSON(Setting_Value,'$.pointsTable')
	where Setting_Id = 18 and
	CASE
	WHEN [key] =  'login' THEN 'onUserLogin'
	WHEN [key] =  'selfPacedModuleCompletion' THEN 'onSelfPacedModuleCompleted'
	WHEN [key] =  'earlySelfPacedModuleCompletion' THEN 'onearlySelfPacedModuleCompletion'
	WHEN [key] =  'maxScoreCredit' THEN 'onMaxScoreCredit'
	WHEN [key] =  'selfPacedModuleActivityCompletion' THEN 'onSelfPacedModuleActivityCompleted'
	WHEN [key] =  'classroomModuleCompletion' THEN 'onClassroomModuleCompletion'
	WHEN [key] =  'buzzPostCreation' THEN 'onBuzzPostCreated'
	WHEN [key] =  'firstLogin' THEN 'onUserFirstLogin'
	WHEN [key] =  'buzzPostCommentCreation' THEN 'onBuzzPostCommentCreated'
	WHEN [key] =  'documentActivityCompletion' THEN 'onDocumentActivityCompleted'
	WHEN [key] =  'assignmentActivityCompletion' THEN 'onAssignmentActivityCompleted'
	WHEN [key] =  'quizActivityPassCompletion' THEN 'onQuizActivityPassCompleted'
	WHEN [key] =  'quizActivityFailCompletion' THEN 'onQuizActivityFailCompleted'
	WHEN [key] =  'webLinkActivityCompletion' THEN 'onWebLinkActivityCompleted'
	WHEN [key] =  'videoActivityCompletion' THEN 'onVideoActivityCompleted'
	WHEN [key] =  'interactiveActivityCompletion' THEN 'onInteractiveActivityCompleted'
	WHEN [key] =  'youTubeActivityCompletion' THEN 'onYouTubeActivityCompleted'
	WHEN [key] =  'flashCardActivityCompletion' THEN 'onFlashCardActivityCompleted'
	WHEN [key] =  'attendLiveClass' THEN 'onAttendLiveClass'
	WHEN [key] =  'watchRecordingReplay' THEN 'onWatchRecordingReplay'
	WHEN [key] =  'attendLiveClassAndWatchRecordingReplay' THEN 'onAttendLiveClassAndWatchRecordingReplay'
	WHEN [key] =  'selfPacedModuleSurveySubmission' THEN 'onSelfPacedModuleSurveySubmitted'
	WHEN [key] =  'classroomModuleSurveySubmission' THEN 'onClassroomSurveySubmitted'
	WHEN [key] =  'artifactArticleCompletion' THEN 'onArtifactArticleCompleted'
	WHEN [key] =  'artifactVideoCompletion' THEN 'onArtifactVideoCompleted'
	WHEN [key] =  'artifactPodcastCompletion' THEN 'onArtifactPodcastCompleted'
	END
	= Event_Identifier
)
,Points_Earned)

-- Enabling the trigger back
ALTER TABLE Leaderboard_Log ENABLE TRIGGER TrgAfterUpdate_Leaderboard_Log


-- Updating Leaderboard_Monthly_Summary table with the latest leaderboard log values
UPDATE Leaderboard_Monthly_Summary SET
Points_Earned = 
(
	select 
	SUM(Points_Earned) 
	from 
	Leaderboard_Log 
	where
	DATEPART(YEAR, Event_Date) = Year
	and DATEPART(MONTH, Event_Date) = Month
	and User_Id = Leaderboard_Monthly_Summary.User_Id
),
Skill_Aggregates = 
(
	select 
	Skill_Id as skillId,
	SUM(Points_Earned) as pointsEarned
	from 
	Leaderboard_Log 
	where
	DATEPART(YEAR, Event_Date) = Year
	and DATEPART(MONTH, Event_Date) = Month
	and User_Id = Leaderboard_Monthly_Summary.User_Id
	and Skill_Id is not null
	group by Skill_Id
	FOR JSON PATH
)

-- Updating Leaderboard table with the latest leaderboard log values
UPDATE Leaderboard SET 
Score = 
ISNULL
(
(
	select SUM(Points_Earned) from Leaderboard_Log
	where User_Id = Leaderboard.User_Id
)
,0)

END

GO
 

Update Application_Settings 
set Setting_Value = 
JSON_MODIFY(Setting_Value,'$.learnerLandingPage.default.recommendationCategories','[{"id":1,"value":"Your Recent Search","iconCls":"icon-search-v2","headerLbl":"Recommendations from your search","subHeaderLbl":"TOP RECOMMENDATIONS BASED ON YOUR SEARCH"},{"id":2,"value":"Topics you like","iconCls":"icon-thumbs-up","headerLbl":"Enhance your knowledge about your favourite topic","subHeaderLbl":"TOP RECOMMENDATIONS BASED ON TOPICS YOU LIKE"},{"id":4,"value":"What is trending on your {term_skill_short_n}","iconCls":"icon-doc-add","headerLbl":"Trending modules on your {term_skill_short_n}","subHeaderLbl":"TOP RECOMMENDATIONS BASED ON WHAT IS TRENDING ON YOUR { term_skill_short_n}"},{"id":6,"value":"What your manager likes","iconCls":"icon-laptop-computer","headerLbl":"Learn with your manager","subHeaderLbl":"TOP RECOMMENDATIONS BASED ON WHAT YOUR MANAGER LIKES"},{"id":5,"value":"Newly added on your {term_skill_short_n}","iconCls":"icon-brain","headerLbl":"Explore the latest learning content","subHeaderLbl":"TOP RECOMMENDATIONS BASED ON NEWLY ADDED ON YOUR {term_skill_short_n}"}]') 
where Setting_Id = 34
GO

UPDATE Constants_Email_Types SET Template_File_Path = 'https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/CorpLearnerRecommendationEmail.html' WHERE Email_Type_Id = 57
GO



IF OBJECT_ID ('Module_Attribute_Definitions', 'U') IS NULL
BEGIN
CREATE TABLE Module_Attribute_Definitions
(
	Attribute_Id INT IDENTITY(1,1) NOT NULL PRIMARY KEY,
	Attribute_Name NVARCHAR(150),
	Attribute_Description NVARCHAR(MAX),
	Attribute_Type NVARCHAR(50),
	Attribute_MetaData NVARCHAR(MAX),
	Updated_On DATETIME
)

ALTER TABLE [dbo].[Module_Attribute_Definitions] ADD  CONSTRAINT [DF_SKI_Module_Attribute_Definitions_Updated_On]  DEFAULT (getutcdate()) FOR [Updated_On]

END
GO

IF OBJECT_ID ('Module_Attribute_Definitions_DELETED', 'U') IS NULL
BEGIN
CREATE TABLE Module_Attribute_Definitions_DELETED
(
	Attribute_Id INT NOT NULL PRIMARY KEY,
	Attribute_Name NVARCHAR(150),
	Attribute_Description NVARCHAR(MAX),
	Attribute_Type NVARCHAR(50),
	Attribute_MetaData NVARCHAR(MAX),
	Updated_On DATETIME
)

ALTER TABLE [dbo].[Module_Attribute_Definitions_DELETED] ADD  CONSTRAINT [DF_SKI_Module_Attribute_Definitions_DELETED_Updated_On]  DEFAULT (getutcdate()) FOR [Updated_On]

END
GO

IF OBJECT_ID ('Module_Attribute_Values', 'U') IS NULL
BEGIN
CREATE TABLE Module_Attribute_Values
(
	Global_Row_Id TIMESTAMP NOT NULL PRIMARY KEY,
	Module_Id INT NOT NULL FOREIGN KEY REFERENCES Modules(Module_Id),
	Attribute_Id INT NOT NULL  FOREIGN KEY REFERENCES Module_Attribute_Definitions(Attribute_Id),
	Attribute_Value NVARCHAR(MAX),
	Updated_On DATETIME
)

ALTER TABLE [dbo].[Module_Attribute_Values] ADD  CONSTRAINT [DF_SKI_Module_Attribute_Values_Updated_On]  DEFAULT (getutcdate()) FOR [Updated_On]

END
GO

IF OBJECT_ID ('Module_Attribute_Values_DELETED', 'U') IS NULL
BEGIN
CREATE TABLE Module_Attribute_Values_DELETED
(
	Global_Row_Id TIMESTAMP NOT NULL PRIMARY KEY,
	Module_Id INT NOT NULL,
	Attribute_Id INT NOT NULL,
	Attribute_Value NVARCHAR(MAX),
	Updated_On DATETIME
)

ALTER TABLE [dbo].[Module_Attribute_Values_DELETED] ADD  CONSTRAINT [DF_SKI_Module_Attribute_Values_DELETED_Updated_On]  DEFAULT (getutcdate()) FOR [Updated_On]

END
GO


IF OBJECT_ID ('Leaderboard_Points_Overrides', 'U') IS NULL
BEGIN
CREATE TABLE Leaderboard_Points_Overrides
(
	Event_Name nvarchar(100),
	Event_Entity_Id INT NOT NULL,
	Points DECIMAL(18,2) NOT NULL,
	Updated_On DATETIME
)

ALTER TABLE [dbo].[Leaderboard_Points_Overrides] ADD  CONSTRAINT [DF_SKI_Leaderboard_Points_Overrides_Updated_On]  DEFAULT (getutcdate()) FOR [Updated_On]
END
GO
