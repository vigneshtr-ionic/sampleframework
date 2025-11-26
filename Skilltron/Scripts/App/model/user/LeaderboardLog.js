Utils.namespace("Skilltron.model");

Skilltron.model.LeaderboardLog = (function () {
    var LeaderboardLogClass = function (leaderboardLog) {
        this.userId = leaderboardLog.userId || 0;
        this.eventIdentifier = leaderboardLog.eventIdentifier || "";
        this.eventDate = leaderboardLog.eventDate || null;
        this.eventEntityId = leaderboardLog.eventEntityId || null;
        this.pointsEarned = leaderboardLog.pointsEarned || 0;
        this.pointsMetaData = leaderboardLog.pointsMetaData || "";
        this.updatedOn = leaderboardLog.updatedOn || null;
        this.entityType = leaderboardLog.entityType || null;
        this.moduleName = leaderboardLog.moduleName || "";
        this.activityName = leaderboardLog.activityName || "";
        this.moduleImageUrl = leaderboardLog.moduleImageUrl || "";
        this.event = leaderboardLog.event || "";
        this.entityName = leaderboardLog.entityName || "";
    };
    Utils.extend(LeaderboardLogClass.prototype, {
        getEventDescriptionText: function () {
            var basicText = LeaderboardLogClass.getLeaderboardEventMessages()[this.eventIdentifier];
            if (!basicText) {
                basicText = this.event; //custome Events
            }
            var moduleNameTxt = this.moduleName;
            if (this.entityType !== LeaderboardLogClass.EventEntities.ACTIVITY) {
                moduleNameTxt = moduleNameTxt === "" ? "({0} {1})".format(S.getLocaleText("common.deleted"), this.getEventEntityTextByIdentifier()) : moduleNameTxt;
            } else {
                moduleNameTxt = moduleNameTxt === "" ? "({0} {1})".format(S.getLocaleText("common.deleted"), S.getLocaleText("common.module")) : moduleNameTxt;
            }
            if (this.entityType === LeaderboardLogClass.EventEntities.MODULE) {
                var moduleName = "<b>\"{0}\"</b>".format(moduleNameTxt);
                return basicText.format(moduleName);
            } else if (this.entityType === LeaderboardLogClass.EventEntities.ACTIVITY) {
                var activityName = "<b>\"{0}\"</b>".format(this.activityName === "" ? this.getEventEntityTextByIdentifier() : this.activityName);
                var moduleName = "<b>\"{0}\"</b>".format(moduleNameTxt);
                return basicText.format(activityName, moduleName);
            } else if (this.entityType === LeaderboardLogClass.EventEntities.ARTIFACT) {
                var artifactName = "<b>\"{0}\"</b>".format(moduleNameTxt);
                return basicText.format(artifactName);
            } else if (this.entityType === LeaderboardLogClass.EventEntities.JOURNEY) {
                var journeyName = !!this.entityName ? "<b>\"{0}\"</b>".format(this.entityName) : "<b>\"({0} {1})\"</b>".format(S.getLocaleText("common.deleted"), S.getLocaleText("common.journey"));
                return this.getEventEntityTextByIdentifier().format(journeyName);
            } else {
                return basicText;
            }
        },

        getEventEntityTextByIdentifier: function () {
            var events = Skilltron.model.LeaderboardEvents;
            var entityText = "";
            switch (this.eventIdentifier) {
                case events.externalClassroomModuleCompletion:
                case events.onClassroomModuleCompletion:
                case events.onClassroomSurveySubmitted:
                    entityText = S.getLocaleText("skillDetailedView.moduletypes.classroom");
                    break;
                case events.onArtifactArticleCompleted:
                case events.onArtifactPodcastCompleted:
                case events.onArtifactVideoCompleted:
                    entityText = S.getLocaleText("skillDetailedView.moduletypes.artifact");
                    break;
                case events.onAssignmentActivityCompleted:
                    entityText = S.getLocaleText("lessonPlanningView.lessonDetails.activityTypeSelector.categoryNameOpenEndedSubjective");
                    break;
                case events.onAttendLiveClass:
                case events.onAttendLiveClassAndWatchRecordingReplay:
                case events.onWatchRecordingReplay:
                    entityText = S.getLocaleText("skillDetailedView.moduletypes.live");
                    break;
                case events.onBuzzPostCommentCreated:
                case events.onBuzzPostCreated:
                    entityText = S.getLocaleText("common.buzz");
                    break;
                case events.onDocumentActivityCompleted:
                    entityText = S.getLocaleText("lessonPlanningView.lessonDetails.activityTypeSelector.categoryNameDocumentSlides");
                    break;
                case events.onFlashCardActivityCompleted:
                    entityText = S.getLocaleText("lessonPlanningView.lessonDetails.activityTypeSelector.categoryNameFlashCards");
                    break;
                case events.onInteractiveActivityCompleted:
                    entityText = S.getLocaleText("lessonPlanningView.lessonDetails.activityTypeSelector.categoryNameInteractiveGamesSimulations");
                    break;
                case events.onMaxScoreCredit:
                    entityText = S.getLocaleText("lessonPlanningView.lessonDetails.activityTypeSelector.categoryTypeDefinitions.Assessments");
                    break;
                case events.onMoocModuleCompleted:
                    entityText = S.getLocaleText("skillDetailedView.moduletypes.moocModule_n");
                    break;
                case events.onQuizActivityFailCompleted:
                case events.onQuizActivityPassCompleted:
                    entityText = S.getLocaleText("lessonPlanningView.lessonDetails.activityTypeSelector.categoryNameObjectiveTypeQuiz");
                    break;
                case events.onSelfPacedModuleCompleted:
                case events.onEarlySelfPacedModuleCompletion:
                case events.onSelfPacedModuleSurveySubmitted:
                    entityText = S.getLocaleText("skillDetailedView.moduletypes.selfpaced");
                    break;
                case events.onVideoActivityCompleted:
                    entityText = S.getLocaleText("lessonPlanningView.lessonDetails.activityTypeSelector.categoryNameVideos");
                    break;
                case events.onWebLinkActivityCompleted:
                    entityText = S.getLocaleText("lessonPlanningView.lessonDetails.activityTypeSelector.categoryNameWebLinks");
                    break;
                case events.onYouTubeActivityCompleted:
                    entityText = S.getLocaleText("lessonPlanningView.lessonDetails.activityTypeSelector.categoryNameYoutubeVideos");
                    break;
                case events.onJourneyCompleted:
                    entityText = S.getLocaleText("leaderboardEventMessage.journeyCompletionLearnerLog");
                    break;
            }
            return entityText;
        },

        getDateCompletedText: function () {
            var dateFormatted = moment(this.eventDate).format(Skilltron.app.StaticDataHelper.getReportDateFormat());
            return S.getLocaleText("leaderboardEventMessage.onDateCompletedText").format(dateFormatted);
        }
    });
    LeaderboardLogClass.EventEntities = {
        MODULE: 1,
        ACTIVITY: 2,
        BUZZ: 3,
        USER_ACTION: 4,
        ARTIFACT: 5,
        JOURNEY: 6
    };

    LeaderboardLogClass.getLeaderboardEventMessages = function () {
        var messages = {};
        var events = Skilltron.model.LeaderboardEvents;
        messages[events.externalClassroomModuleCompletion] = S.getLocaleText("leaderboardEventMessage.externalClassroomModuleCompletion");
        messages[events.onAssignmentActivityCompleted] = S.getLocaleText("leaderboardEventMessage.onAssignmentCompletion");
        messages[events.onAttendLiveClass] = S.getLocaleText("leaderboardEventMessage.onAttendLiveClass");
        messages[events.onAttendLiveClassAndWatchRecordingReplay] = S.getLocaleText("leaderboardEventMessage.onAttendLiveClassAndReplay");
        messages[events.onBuzzPostCommentCreated] = S.getLocaleText("leaderboardEventMessage.onBuzzPostComment");
        messages[events.onBuzzPostCreated] = S.getLocaleText("leaderboardEventMessage.onPostingBuzz");
        messages[events.onClassroomModuleCompletion] = S.getLocaleText("leaderboardEventMessage.onAttendingClassroomModule");
        messages[events.onClassroomSurveySubmitted] = S.getLocaleText("leaderboardEventMessage.onClassroomSurveySubmit");
        messages[events.onDocumentActivityCompleted] = S.getLocaleText("leaderboardEventMessage.onDocumentActivityCompletion");
        messages[events.onEarlySelfPacedModuleCompletion] = S.getLocaleText("leaderboardEventMessage.onEarlySPModuleCompletion");
        messages[events.onFlashCardActivityCompleted] = S.getLocaleText("leaderboardEventMessage.onFlashCardsCompletion");
        messages[events.onInteractiveActivityCompleted] = S.getLocaleText("leaderboardEventMessage.onSCORMCompletion");
        messages[events.onMaxScoreCredit] = S.getLocaleText("leaderboardEventMessage.onMaxingQuiz");
        messages[events.onMoocModuleCompleted] = S.getLocaleText("leaderboardEventMessage.onMoocModuleCompletion");
        messages[events.onQuizActivityFailCompleted] = S.getLocaleText("leaderboardEventMessage.onFailingQuiz");
        messages[events.onQuizActivityPassCompleted] = S.getLocaleText("leaderboardEventMessage.onPassingQuiz");
        messages[events.onSelfPacedModuleCompleted] = S.getLocaleText("leaderboardEventMessage.onSPModuleCompletion");
        messages[events.onSelfPacedModuleSurveySubmitted] = S.getLocaleText("leaderboardEventMessage.onSPSurveySubmission");
        messages[events.onUserFirstLogin] = S.getLocaleText("leaderboardEventMessage.onFirstLogin");
        messages[events.onUserLogin] = S.getLocaleText("leaderboardEventMessage.onUserLogin");
        messages[events.onVideoActivityCompleted] = S.getLocaleText("leaderboardEventMessage.onVideoActivityCompletion");
        messages[events.onWatchRecordingReplay] = S.getLocaleText("leaderboardEventMessage.onWatchRecordingReplay");
        messages[events.onWebLinkActivityCompleted] = S.getLocaleText("leaderboardEventMessage.weblinkActivityCompletion");
        messages[events.onYouTubeActivityCompleted] = S.getLocaleText("leaderboardEventMessage.onYoutubeActivityCompletion");
        messages[events.onArtifactArticleCompleted] = S.getLocaleText("leaderboardEventMessage.onArtifactArticleCompleted");
        messages[events.onArtifactVideoCompleted] = S.getLocaleText("leaderboardEventMessage.onArtifactVideoCompleted");
        messages[events.onArtifactPodcastCompleted] = S.getLocaleText("leaderboardEventMessage.onArtifactPodcastCompleted");
        messages[events.onJourneyCompleted] = S.getLocaleText("leaderboardEventMessage.onJourneyCompletion")
        return messages;
    };
    return LeaderboardLogClass;
})();

module.exports = Skilltron.model.LeaderboardLog;
