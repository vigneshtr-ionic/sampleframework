using System;
using System.Collections.Generic;

namespace WebApiService.AppClasses.Constants
{
    public static class LeaderboardEvents
    {
        public const string externalClassroomModuleCompletion = "externalClassroomModuleCompletion";
        public const string onAssignmentActivityCompleted = "onAssignmentActivityCompleted";
        public const string onAttendLiveClass = "onAttendLiveClass";
        public const string onAttendLiveClassAndWatchRecordingReplay = "onAttendLiveClassAndWatchRecordingReplay";
        public const string onBuzzPostCommentCreated = "onBuzzPostCommentCreated";
        public const string onBuzzPostCreated = "onBuzzPostCreated";
        public const string onClassroomModuleCompletion = "onClassroomModuleCompletion";
        public const string onClassroomSurveySubmitted = "onClassroomSurveySubmitted";
        public const string onDocumentActivityCompleted = "onDocumentActivityCompleted";
        public const string onEarlySelfPacedModuleCompletion = "onearlySelfPacedModuleCompletion";
        public const string onFlashCardActivityCompleted = "onFlashCardActivityCompleted";
        public const string onInteractiveActivityCompleted = "onInteractiveActivityCompleted";
        public const string onMaxScoreCredit = "onMaxScoreCredit";
        public const string onMoocModuleCompleted = "onMoocModuleCompleted";
        public const string onQuizActivityFailCompleted = "onQuizActivityFailCompleted";
        public const string onQuizActivityPassCompleted = "onQuizActivityPassCompleted";
        public const string onSelfPacedModuleCompleted = "onSelfPacedModuleCompleted";
        public const string onSelfPacedModuleSurveySubmitted = "onSelfPacedModuleSurveySubmitted";
        public const string onUserFirstLogin = "onUserFirstLogin";
        public const string onUserLogin = "onUserLogin";
        public const string onVideoActivityCompleted = "onVideoActivityCompleted";
        public const string onWatchRecordingReplay = "onWatchRecordingReplay";
        public const string onWebLinkActivityCompleted = "onWebLinkActivityCompleted";
        public const string onYouTubeActivityCompleted = "onYouTubeActivityCompleted";
        public const string onArtifactArticleCompleted = "onArtifactArticleCompleted";
        public const string onArtifactVideoCompleted = "onArtifactVideoCompleted";
        public const string onArtifactPodcastCompleted = "onArtifactPodcastCompleted";

        public const int StartingCustomLeaderboardEventId = 1000;

        public static HashSet<string> getModuleEntities()
        {
            HashSet<string> moduleEntities = new HashSet<string>()
            {
                externalClassroomModuleCompletion,
                onAttendLiveClass,
                onAttendLiveClassAndWatchRecordingReplay,
                onClassroomModuleCompletion,
                onClassroomSurveySubmitted,
                onEarlySelfPacedModuleCompletion,
                onMoocModuleCompleted,
                onSelfPacedModuleCompleted,
                onSelfPacedModuleSurveySubmitted,
                onWatchRecordingReplay               
            };
            return moduleEntities;
        }

        public static HashSet<string> getActivityEntities()
        {
            HashSet<string> activityEntities = new HashSet<string>()
            {
                onAssignmentActivityCompleted,
                onDocumentActivityCompleted,
                onFlashCardActivityCompleted,
                onInteractiveActivityCompleted,
                onQuizActivityFailCompleted,
                onQuizActivityPassCompleted,
                onVideoActivityCompleted,
                onWebLinkActivityCompleted,
                onYouTubeActivityCompleted,
                onMaxScoreCredit
            };
            return activityEntities;
        }
        public static HashSet<string> getUserEntities()
        {
            HashSet<string> userEntities = new HashSet<string>()
            {
                onUserFirstLogin,
                onUserLogin
            };
            return userEntities;
        }

        public static HashSet<string> getBuzzEntities()
        {
            HashSet<string> buzzEntities = new HashSet<string>()
            {
                onBuzzPostCommentCreated,
                onBuzzPostCreated
            };
            return buzzEntities;
        }

        public static HashSet<string> getArtifactEntities()
        {
            HashSet<string> artifactEntities = new HashSet<string>()
            {
                onArtifactArticleCompleted,
                onArtifactVideoCompleted,
                onArtifactPodcastCompleted
            };
            return artifactEntities;
        }
    }
}