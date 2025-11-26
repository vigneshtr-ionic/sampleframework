CREATE OR REPLACE PROCEDURE public.updateleaderboardpointsfromsettings()
 LANGUAGE plpgsql
AS $procedure$
begin
    /* disabling trigger since trigger update is taking long time. */
    alter table public.leaderboard_log
    disable trigger trgafterupdate_leaderboard_log;
    /* updating leaderboard_log with the latest configured points. */
    
    update leaderboard_log set
    points_earned =
    coalesce
    (
    (
    	SELECT 
	CASE
WHEN pt.key =  'login' THEN 'onUserLogin'
WHEN pt.key =  'selfPacedModuleCompletion' THEN 'onSelfPacedModuleCompleted'
WHEN pt.key =  'earlySelfPacedModuleCompletion' THEN 'onearlySelfPacedModuleCompletion'
WHEN pt.key =  'maxScoreCredit' THEN 'onMaxScoreCredit'
WHEN pt.key =  'selfPacedModuleActivityCompletion' THEN 'onSelfPacedModuleActivityCompleted'
WHEN pt.key =  'classroomModuleCompletion' THEN 'onClassroomModuleCompletion'
WHEN pt.key =  'buzzPostCreation' THEN 'onBuzzPostCreated'
WHEN pt.key =  'firstLogin' THEN 'onUserFirstLogin'
WHEN pt.key =  'buzzPostCommentCreation' THEN 'onBuzzPostCommentCreated'
WHEN pt.key =  'documentActivityCompletion' THEN 'onDocumentActivityCompleted'
WHEN pt.key =  'assignmentActivityCompletion' THEN 'onAssignmentActivityCompleted'
WHEN pt.key =  'quizActivityPassCompletion' THEN 'onQuizActivityPassCompleted'
WHEN pt.key =  'quizActivityFailCompletion' THEN 'onQuizActivityFailCompleted'
WHEN pt.key =  'webLinkActivityCompletion' THEN 'onWebLinkActivityCompleted'
WHEN pt.key =  'videoActivityCompletion' THEN 'onVideoActivityCompleted'
WHEN pt.key =  'interactiveActivityCompletion' THEN 'onInteractiveActivityCompleted'
WHEN pt.key =  'youTubeActivityCompletion' THEN 'onYouTubeActivityCompleted'
WHEN pt.key =  'flashCardActivityCompletion' THEN 'onFlashCardActivityCompleted'
WHEN pt.key =  'attendLiveClass' THEN 'onAttendLiveClass'
WHEN pt.key =  'watchRecordingReplay' THEN 'onWatchRecordingReplay'
WHEN pt.key =  'attendLiveClassAndWatchRecordingReplay' THEN 'onAttendLiveClassAndWatchRecordingReplay'
WHEN pt.key =  'selfPacedModuleSurveySubmission' THEN 'onSelfPacedModuleSurveySubmitted'
WHEN pt.key =  'classroomModuleSurveySubmission' THEN 'onClassroomSurveySubmitted'
WHEN pt.key =  'artifactArticleCompletion' THEN 'onArtifactArticleCompleted'
WHEN pt.key =  'artifactVideoCompletion' THEN 'onArtifactVideoCompleted'
WHEN pt.key =  'artifactPodcastCompletion' THEN 'onArtifactPodcastCompleted'
WHEN pt.key =  'journeyCompletion' THEN 'onJourneyCompleted'
END

from application_settings
	
cross join lateral jsonb_each(((setting_value)::jsonb)->'pointsTable') pt(key,value)
	
where setting_value is json and setting_id = 18 and pt.key='login'
    )
    ,points_earned);
    
    /* enabling the trigger back */
    alter table public.leaderboard_log
    enable trigger trgafterupdate_leaderboard_log;
    /* updating leaderboard_monthly_summary table with the latest leaderboard log values */
    update public.leaderboard_monthly_summary
    set points_earned = (select
        sum(points_earned)
        from public.leaderboard_log
        where datepart(year, event_date) = year and datepart(month, event_date) = month and user_id = leaderboard_monthly_summary.user_id), skill_aggregates = (select
        json_agg(temp_1)
        from (select
            skill_id, sum(points_earned)
            from public.leaderboard_log
            where date_part('year', event_date::timestamp) = year and date_part('month', event_date::timestamp) = month and user_id = leaderboard_monthly_summary.user_id and skill_id is not null
            group by skill_id) as temp_1);
    /* updating leaderboard table with the latest leaderboard log values */
    update public.leaderboard
    set score = coalesce((select
        sum(points_earned)
        from public.leaderboard_log
        where user_id = leaderboard.user_id), 0);
end;
$procedure$
;