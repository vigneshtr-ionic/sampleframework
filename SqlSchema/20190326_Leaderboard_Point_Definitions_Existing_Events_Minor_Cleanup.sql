
-- Create local temporary SP
CREATE OR ALTER PROCEDURE #CheckAndCreateLBProperty
	@eventName NVARCHAR(200)
AS
    IF (select JSON_Value(Setting_Value, @eventName) from Application_Settings where setting_Id = 18) IS NULL
		update Application_Settings
		set Setting_Value = JSON_MODIFY(Setting_Value, @eventName, 0)
		where setting_Id = 18;
	ELSE
		PRINT @eventName + ' ALREADY SET';
GO

-- INSERT CORRECT EVENTS FOR LIVE MODULE
EXEC #CheckAndCreateLBProperty '$.pointsTable.attendLiveClass';
EXEC #CheckAndCreateLBProperty '$.pointsTable.watchRecordingReplay';
EXEC #CheckAndCreateLBProperty '$.pointsTable.attendLiveClassAndWatchRecordingReplay';
EXEC #CheckAndCreateLBProperty '$.pointsTable.liveClassParticipationPercentage';
EXEC #CheckAndCreateLBProperty '$.pointsTable.replayParticipationPercentage';


-- REMOVE WRONG EVENTS FOR LIVE MODULE
PRINT 'Removing liveModuleAttendance leaderboard event..';
update Application_Settings
set Setting_Value = JSON_MODIFY(Setting_Value, '$.pointsTable.liveModuleAttendance', NULL)
where setting_Id = 18;

PRINT 'Removing liveModuleReplayOnAbsence leaderboard event..';
update Application_Settings
set Setting_Value = JSON_MODIFY(Setting_Value, '$.pointsTable.liveModuleReplayOnAbsence', NULL)
where setting_Id = 18;


-- ADD LEADERBOARD EVENT DEFINITIONS DATA STRUCTURE
update Application_Settings
set Setting_Value = JSON_MODIFY(Setting_Value, '$.pointsTableDefinitions', JSON_QUERY('[{"eventName":"login","description":"Every user login","category":"Login"},{"eventName":"selfPacedModuleCompletion","description":"Completion of a {term_selfpaced_module_1} by a {term_learner_1}","category":"Learning"},{"eventName":"earlySelfPacedModuleCompletion","description":"Bonus points for a {term_learner_1} when he/she completes a {term_selfpaced_module_1} before its due date","category":"Learning"},{"eventName":"maxScoreCredit","description":"Bonus points for a {term_learner_1} when he/she scores maximum points in an Assessment","category":"Learning"},{"eventName":"classroomModuleCompletion","description":"Points awarded to {term_learner_n} for attending a {term_classroom_module_1}","category":"Learning"},{"eventName":"moocModuleCompletion","description":"Bonus points for a {term_learner_1} when he/she completes a {term_mooc_module_1} before its due date","category":"Learning"},{"eventName":"attendLiveClass","description":"Points awarded to {term_learner_n} for attending a {term_live_module_1}","category":"{term_live_module_1}"},{"eventName":"watchRecordingReplay","description":"Points awarded to {term_learner_n} for watching the replay of a {term_live_module_1}","category":"{term_live_module_1}"},{"eventName":"attendLiveClassAndWatchRecordingReplay","description":"Points awarded to {term_learner_n} for attending a {term_live_module_1} and watching its replay","category":"{term_live_module_1}"},{"eventName":"liveClassParticipationPercentage","description":"The percentage of session duration of a {term_live_module_1}, based on which attendance points should be awarded to {term_learner_n}","category":"{term_live_module_1}"},{"eventName":"replayParticipationPercentage","description":"The percentage of replay duration of a {term_live_module_1}, based on which points should be awarded to {term_learner_n} for watching the replay","category":"{term_live_module_1}"},{"eventName":"buzzPostCreation","description":"Every {term_buzz_1} post creation","category":"{term_buzz_1}"},{"eventName":"documentActivityCompletion","description":"Completion of a Document activty (within a {term_module_1}) by a {term_learner_1}","category":"Learning"},{"eventName":"assignmentActivityCompletion","description":"Submission of a subjective-type Assessment (within a {term_module_1}) by a {term_learner_1}","category":"Learning"},{"eventName":"quizActivityPassCompletion","description":"Points to a {term_learner_1} for passing an objective-type Assessment (within a {term_module_1})","category":"Learning"},{"eventName":"quizActivityFailCompletion","description":"Points to a {term_learner_1} for failing an objective-type Assessment (within a {term_module_1})","category":"Learning"},{"eventName":"webLinkActivityCompletion","description":"Completion of a Weblink activty (within a {term_module_1}) by a {term_learner_1}","category":"Learning"},{"eventName":"videoActivityCompletion","description":"Completion of a Video (within a {term_module_1}) by a {term_learner_1}","category":"Learning"},{"eventName":"interactiveActivityCompletion","description":"Completion of a SCORM/HTML package (within a {term_module_1}) by a {term_learner_1}","category":"Learning"},{"eventName":"youTubeActivityCompletion","description":"Completion of a YouTube video (within a {term_module_1}) by a {term_learner_1}","category":"Learning"},{"eventName":"flashCardActivityCompletion","description":"Completion of a Flashcard activty (within a {term_module_1}) by a {term_learner_1}","category":"Learning"},{"eventName":"firstLogin","description":"Only on a user''s first login","category":"Login"},{"eventName":"selfPacedModuleSurveySubmission","description":"Submission of a survey associated with a {term_selfpaced_module_1} by a {term_learner_1}","category":"Learning"},{"eventName":"classroomModuleSurveySubmission","description":"Submission of a survey associated with a {term_classroom_module_1} by a {term_learner_1}","category":"Learning"}]'))
where setting_Id = 18;


GO