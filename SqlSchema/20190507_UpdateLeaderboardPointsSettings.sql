CREATE OR ALTER PROCEDURE [dbo].[UpdateLeaderboardPointsFromSettings]
AS
BEGIN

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
	END
	= Event_Identifier
)
,Points_Earned)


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