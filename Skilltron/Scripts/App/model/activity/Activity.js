Utils.namespace("Skilltron.model");

Skilltron.model.Activity = (function () {
    var ActivityClass = function (activityData) {
        activityData = activityData || {};
        this.activityId = activityData.activityId || 0;
        this.activityType = activityData.activityType || ActivityClass.ActivityTypes.DIGITAL_WHITEBOARD;
        this.activityOrder = activityData.activityOrder || 0;
        this.name = activityData.name || "";
        this.metaInformation = activityData.metaInformation || "";
        this.volume = activityData.volume || 0;
        this.estimatedDuration = activityData.estimatedDuration || 0; // Will be set in seconds
        this.isMandatory = activityData.isMandatory !== false;
        this.isPersonalized = activityData.isPersonalized || false; // Default is false
        this.isConsumed = activityData.isConsumed !== false;
        this.mappingType = activityData.mappingType || Skilltron.model.Activity.ActivityMappingTypes.NORMAL;
        this.activityTypeName = this.getActivityName(this.activityType);
        this.documentFileExtension = activityData.documentFileExtension || ""; // Will get a value only for ActivityType 1
        this.isValid = (activityData.isValid === true || activityData.isValid === false) ? activityData.isValid : this.volume > 0;
        this.mappingMetadata = activityData.mappingMetadata || null;
        this.isDownloadable = activityData.isDownloadable === true;
        this.hasInteractiveQuestion = activityData.hasInteractiveQuestion || false;
        this.conversionStatus = activityData.conversionStatus || 1;
        this.isRevealed =  false;

        // Multi-language
        this.groupId = activityData.groupId || 0;
        this.contentLanguage = activityData.contentLanguage || "en";
        this.initContentLanguage();
    };

    Utils.extend(ActivityClass.prototype, {
        setActivityId: function (activityId) {
            this.activityId = activityId;
        },

        setName: function (name) {
            this.name = name;
        },

        setVolume: function (volume) {
            this.volume = volume;
        },

        setEstimatedDuration: function (duration) {
            this.estimatedDuration = duration;
        },

        setMetaInformation: function (metaInformation) {
            this.metaInformation = metaInformation;
        },

        setIsMandatory: function (isMandatory) {
            this.isMandatory = isMandatory;
        },

        setIsRevealed: function (isRevealed) {
            this.isRevealed = Boolean(isRevealed);
        },
        
        setIsDownloadable: function (isDownloadable) {
            this.isDownloadable = isDownloadable;
        },

        getAssessedDuration: function (userContext) {
            var meta = this.getActivityTypeDisplayMeta(userContext);
            return meta.estimatedTime === -1 ? 0 : meta.estimatedTime;
        },

        isAnalyticsAvailable: function () {
            return (this.activityType === ActivityClass.ActivityTypes.QUIZ || this.activityType === ActivityClass.ActivityTypes.DIGITAL_WHITEBOARD || this.activityType === ActivityClass.ActivityTypes.VIDEO || this.activityType === ActivityClass.ActivityTypes.FLASHCARD || this.activityType === ActivityClass.ActivityTypes.INTERACTIVE);
        },

        isActivityValid: function () {
            return this.isValid;
        },

        setValid: function (isValid) {
            this.isValid = isValid;
        },

        setIsConsumed: function(){
            this.isConsumed = true;
        },

        getActivityTypeDisplayMeta: function (userContext) {
            var isSkillMaster = !Skilltron.model.User.isLearner(userContext);

            var typeName, iconCls = "", volumeIconCls = "", unit = "", volume = this.volume,
                volumeDisplay = this.volume, primaryActionName, status, etcValue = 0, contentLanguages = [];
            switch (this.activityType) {
                case ActivityClass.ActivityTypes.DIGITAL_WHITEBOARD:
                    typeName = S.getLocaleText("moduleDetailedView.activitytypes.document");
                    iconCls = Skilltron.app.SimpleFileHelper.getFileIconFromExtension(
                        this.documentFileExtension, "white-paper");
                    unit = this.volume > 1 ? S.getLocaleText("common.pages"):S.getLocaleText("common.page");
                    primaryActionName = this.metaInformation ? S.getLocaleText("model.activity.activity.uploadInProgressActionName") : (this.volume === 0 ? S.getLocaleText("model.activity.activity.uploadActionName") : S.getLocaleText("model.activity.activity.viewActionName"));
                    status = this.metaInformation 
                                ? !JSON.parse(this.metaInformation)?.activityParsingStatus
                                    ? S.getLocaleText("model.activity.activity.draftStatus") 
                                    : null
                                : null; 
                    etcValue = (this.estimatedDuration === 0) ? this.volume * 2 : Math.ceil(this.estimatedDuration / 60); // 2 minutes per page of document
                    break;
                case ActivityClass.ActivityTypes.QUIZ:
                    if (this.metaInformation && this.metaInformation.length > 0) {
                        var activityMetaInfo = JSON.parse(this.metaInformation);
                        volume = this.volume; // volume is number of questions for the quiz
                        volumeDisplay = this.volume; // volume is number of questions for the quiz
                        etcValue  = (this.estimatedDuration === 0) ? this.volume : Math.round(this.estimatedDuration / 60); // Taking round off value in minutes
                    }
                    typeName = S.getLocaleText("moduleDetailedView.activitytypes.quiz");
                    volumeIconCls = "icon-questions";
                    iconCls = "icon-quiz";
                    unit = volumeDisplay > 1 ? S.getLocaleText("common.questions"):S.getLocaleText("common.question");
                    primaryActionName = this.volume === 0 ? S.getLocaleText("model.activity.activity.designActionName") : S.getLocaleText("model.activity.activity.reDesignActionName");
                    status = null;
                    break;
                case ActivityClass.ActivityTypes.VIDEO:
                case ActivityClass.ActivityTypes.YOUTUBE_VIDEO:
                    if (this.activityType === ActivityClass.ActivityTypes.VIDEO) {
                        typeName = S.getLocaleText("moduleDetailedView.activitytypes.video");
                        iconCls = "icon-video";
                        primaryActionName = this.volume === 0 ? S.getLocaleText("model.activity.activity.uploadActionName") : S.getLocaleText("model.activity.activity.viewActionName");
                        status = null;
                    } else if (this.activityType === ActivityClass.ActivityTypes.YOUTUBE_VIDEO) {
                        typeName = S.getLocaleText("moduleDetailedView.activitytypes.youtubeVideo");
                        iconCls = "icon-youtube";
                        primaryActionName = !this.metaInformation ? S.getLocaleText("model.activity.activity.defineActionName") : S.getLocaleText("model.activity.activity.reDefineActionName");
                        status = !this.metaInformation ? S.getLocaleText("model.activity.activity.draftStatus") : null;
                    }
                    volumeIconCls = "icon-play-video";
                    unit = S.getLocaleText("moduleDetailedView.listing.runtime");
                    volumeDisplay = Date.formatToTimeString(this.volume * 1000); // this.volume is seconds for video
                    etcValue = (this.estimatedDuration === 0) ? Math.round(this.volume / 60) : Math.round(this.estimatedDuration / 60); // Taking round off value in minutes
                    break;
                case ActivityClass.ActivityTypes.ASSIGNMENT:
                    typeName = S.getLocaleText("moduleDetailedView.activitytypes.assignment");
                    volumeIconCls = "icon-questions";
                    iconCls = "icon-assignment";
                    unit = this.volume > 1 ? S.getLocaleText("common.questions"):S.getLocaleText("common.question");
                    primaryActionName = this.volume === 0 ? S.getLocaleText("model.activity.activity.designActionName") : S.getLocaleText("model.activity.activity.reDesignActionName");
                    status = null;
                    etcValue = this.metaInformation && typeof this.metaInformation === "string" ?
                        JSON.parse(this.metaInformation).approxTimeToComplete : 0;
                    break;
                case ActivityClass.ActivityTypes.WEBLINK:
                    typeName = S.getLocaleText("moduleDetailedView.activitytypes.weblink");
                    iconCls = "icon-weblink";
                    unit = this.volume > 1 ? S.getLocaleText("common.pages"):S.getLocaleText("common.page");
                    primaryActionName = !this.metaInformation ? S.getLocaleText("model.activity.activity.defineActionName") : S.getLocaleText("model.activity.activity.reDefineActionName");
                    status = !this.metaInformation ? S.getLocaleText("model.activity.activity.draftStatus") : null;
                    etcValue = !this.metaInformation ? 0 : (this.estimatedDuration === 0) ? 10 : Math.round(this.estimatedDuration / 60); //Converting to minutes to display in Activity List
                    break;
                case ActivityClass.ActivityTypes.INTERACTIVE:
                    typeName = S.getLocaleText("moduleDetailedView.activitytypes.interactive");
                    iconCls = "icon-interactivefile";
                    unit = this.volume > 1 ? S.getLocaleText("common.pages"):S.getLocaleText("common.page");
                    primaryActionName = this.metaInformation ? S.getLocaleText("model.activity.activity.uploadInProgressActionName") : (this.volume === 0 ? S.getLocaleText("model.activity.activity.uploadActionName") : S.getLocaleText("model.activity.activity.viewActionName"));
                    status = this.getActivityStatus(this.metaInformation);
                    etcValue = (this.estimatedDuration === 0) ? this.volume * 10 : Math.round(this.estimatedDuration / 60); // TODO: HARDCODED VALUE
                    break;
                case ActivityClass.ActivityTypes.FLASHCARD:
                    typeName = S.getLocaleText("moduleDetailedView.activitytypes.flashcards");
                    iconCls = "icon-flashcards";
                    unit = this.volume > 1 ? S.getLocaleText("flashCardView.unit.plural"):S.getLocaleText("flashCardView.unit.singular");
                    primaryActionName = !this.metaInformation ? S.getLocaleText("model.activity.activity.defineActionName") : S.getLocaleText("model.activity.activity.reDefineActionName");
                    status = null;
                    etcValue = (this.estimatedDuration === 0) ? this.volume * 2 : Math.round(this.estimatedDuration / 60); // 2 minutes per card
                    break;
                case ActivityClass.ActivityTypes.QUIZ_V2:
                    if (this.metaInformation && this.metaInformation.length > 0) {
                        var activityMetaInfo = JSON.parse(this.metaInformation);
                        etcValue = (this.estimatedDuration === 0) ? this.volume : Math.round(this.estimatedDuration / 60); // Taking round off value in minutes
                        contentLanguages = activityMetaInfo?.contentLanguages || [];
                    }
                    typeName = S.getLocaleText("moduleDetailedView.activitytypes.newQuiz");
                    volumeIconCls = "icon-questions";
                    iconCls = "icon-quiz";
                    unit = volumeDisplay > 1 ? S.getLocaleText("common.questions"):S.getLocaleText("common.question");
                    primaryActionName = this.volume === 0 ? S.getLocaleText("model.activity.activity.designActionName") : S.getLocaleText("model.activity.activity.reDesignActionName");
                    status = null;
                    break;
                default:
                    typeName = "Unknown";
                    primaryActionName = "";
                    status = "";
                    etcValue = 0;
                    break;
            }

            return {
                typeName: typeName,
                primaryActionName: primaryActionName,
                iconCls: iconCls,
                volumeIconCls: volumeIconCls,
                volumeDisplay: volumeDisplay,
                volume: volume,
                unit: unit,
                status: status,
                estimatedTime: etcValue,
                contentLanguages: contentLanguages
            };
        },

        getActivityStatus: function (metaInformation) {
            var status = null;
            if (metaInformation) {
                var parsedMetaInforation = JSON.parse(metaInformation);
                if (parsedMetaInforation.convertedPagesInfo && parsedMetaInforation.convertedPagesInfo.length === 0) {
                    // do nothing
                }
                else {
                    status = S.getLocaleText("model.activity.activity.draftStatus");
                }
            }
            return status;
        },

        isNew: function () {
            var isNew;
            switch (this.activityType) {
                case ActivityClass.ActivityTypes.DIGITAL_WHITEBOARD:
                case ActivityClass.ActivityTypes.INTERACTIVE:
                    isNew = !this.metaInformation && this.volume === 0;
                    break;
                case ActivityClass.ActivityTypes.YOUTUBE_VIDEO:
                    isNew = !this.metaInformation;
                    break;
                case ActivityClass.ActivityTypes.WEBLINK:
                    if (this.metaInformation) {
                        var parsedMetaInformation = JSON.parse(this.metaInformation);
                        isNew = parsedMetaInformation.url === null || parsedMetaInformation.url === "";
                    } else {
                        isNew = !this.metaInformation;
                    }
                    break;
                default:
                    isNew = this.volume === 0;
                    break;
            }
            return isNew;
        },

        // TODO: Implement this method for SkillMaster and then move this to LearnerActivity.js
        getApiMethodByActivityType: function (forceActivityTracking, isLearner) {
            forceActivityTracking = forceActivityTracking === true;
            switch (this.activityType) {
                case Skilltron.model.Activity.ActivityTypes.QUIZ:
                    return "api/quiz/getQuizForParticipant?quizId={0}&isLearner={1}".format(this.activityId, isLearner);
                case Skilltron.model.Activity.ActivityTypes.DIGITAL_WHITEBOARD:
                    return "api/activity/getDocumentActivityDetails/{0}/{1}/{2}".format(this.activityId, forceActivityTracking, isLearner);
                case Skilltron.model.Activity.ActivityTypes.VIDEO:
                    return "api/activity/getVideoActivityDetails/{0}/{1}/{2}?secure=true".format(this.activityId, forceActivityTracking, isLearner);
                case Skilltron.model.Activity.ActivityTypes.WEBLINK:
                case Skilltron.model.Activity.ActivityTypes.YOUTUBE_VIDEO:
                    return "api/activity/getActivityById/{0}/{1}/{2}".format(this.activityId, forceActivityTracking, isLearner);
                default:
                    return "api/activity/getActivityById/{0}/{1}/{2}".format(this.activityId, forceActivityTracking, isLearner);
            }
        },

        isQuiz: function () {
            return this.activityType === ActivityClass.ActivityTypes.QUIZ;
        },
        isAssignment: function () {
            return this.activityType === ActivityClass.ActivityTypes.ASSIGNMENT;
        },

        isAssignmentGraded: function () {
            if (this.metaInformation !== "") {
                return JSON.parse(this.metaInformation).allowGrading;
            }
            return false;
        },

        getMetaData: function () {
            return this.metaInformation;
        },
        getActivityName: function (enumvalue) {
            for (var enumName in ActivityClass.ActivityTypes) {
                if (ActivityClass.ActivityTypes[enumName] == enumvalue) {
                    return enumName;
                }
            }
        },

        getMaxGradevalue: function () {

        },

        getInitialValueForEstimatedDuration: function () {
            var secondsRoundedUpToNearestMinute = 0;
            switch (this.activityType) {
                case Skilltron.model.Activity.ActivityTypes.VIDEO:
                case Skilltron.model.Activity.ActivityTypes.YOUTUBE_VIDEO:
                    secondsRoundedUpToNearestMinute = Math.ceil(this.volume / 60) * 60;  // 25s = 1 min, 65s - 2 mins
                    break;
            }
            return secondsRoundedUpToNearestMinute;
        },

        initContentLanguage: function () {
            if (this.mappingMetadata) {
                var mappingMetaObject = JSON.parse(this.mappingMetadata);
                this.groupId = mappingMetaObject.groupId;
                this.contentLanguage = mappingMetaObject.contentLanguage;
            }
        }
    });


    //// ENUMs

    ActivityClass.ActivityTypes = {
        DIGITAL_WHITEBOARD: 1,
        ASSIGNMENT: 2,
        QUIZ: 3,
        GROUPWORK: 4,
        DISCUSSION: 5,
        WEBLINK: 6,
        FLIPPED_CLASS: 7,
        VIDEO: 8,
        INTERACTIVE: 9,
        APP: 10,
        YOUTUBE_VIDEO: 11,
        FLASHCARD: 12,
        QUIZ_V2: 13
    };

    ActivityClass.ActivityMappingTypes = {
        NORMAL: 0,
        PRE_MODULE: 1,
        TRAINING_MATERIAL: 2,
        POST_MODULE: 3,
        LIVE_MODULE: 4
    };

    ActivityClass.CategoryTypes = {
        READING_MATERIALS: 1,
        RICH_MEDIA: 2,
        ASSESSMENTS: 3
    };

    ActivityClass.ErrorCodes = {
        ACTIVITY_MAPPED_IN_JOURNEY: "ACTIVITY_MAPPED_IN_JOURNEY"
    };

    ActivityClass.GenAiSupportedActivities = [
        ActivityClass.ActivityTypes.DIGITAL_WHITEBOARD,
        ActivityClass.ActivityTypes.VIDEO
    ]


    ActivityClass.ActivityTypeDefinitions = [
        {
            activityType: ActivityClass.ActivityTypes.DIGITAL_WHITEBOARD,
            iconCls: "icon-white-paper-activity",
            createComboIconCls: "icon-white-paper-combo",
            ctrCls: "document-activity",
            get title() { return S.getLocaleText("lessonPlanningView.lessonDetails.activityTypeSelector.categoryNameDocumentSlides") },
            enabled: true,
            category: ActivityClass.CategoryTypes.READING_MATERIALS,
            get description() { return S.getLocaleText("activityTemplatesView.activityTypeDescriptions.categoryDescDocSlides") },
            isNewIcon: false
        },
        {
            activityType: ActivityClass.ActivityTypes.VIDEO,
            iconCls: "icon-video-activity",
            createComboIconCls: "icon-video-combo",
            ctrCls: "video-activity",
            get title() { return S.getLocaleText("lessonPlanningView.lessonDetails.activityTypeSelector.categoryNameVideos") },
            enabled: true,
            category: ActivityClass.CategoryTypes.RICH_MEDIA,
            get description() { return S.getLocaleText("activityTemplatesView.activityTypeDescriptions.categoryDescVideo") },
            isNewIcon: false
        },
        {
            activityType: ActivityClass.ActivityTypes.YOUTUBE_VIDEO,
            iconCls: "icon-youtube-activity",
            createComboIconCls: "icon-youtube-combo",
            ctrCls: "youtube-activity",
            get title() { return S.getLocaleText("lessonPlanningView.lessonDetails.activityTypeSelector.categoryNameYoutubeVideos") },
            enabled: true,
            category: ActivityClass.CategoryTypes.RICH_MEDIA,
            get description() { return S.getLocaleText("activityTemplatesView.activityTypeDescriptions.categoryDescYoutubeVideos") },
            isNewIcon: false
        },
        {
            activityType: ActivityClass.ActivityTypes.WEBLINK,
            iconCls: "icon-weblink-activity",
            createComboIconCls: "icon-weblink-combo",
            ctrCls: "weblink-activity",
            get title() { return S.getLocaleText("lessonPlanningView.lessonDetails.activityTypeSelector.categoryNameWebLinks") },
            enabled: true,
            category: ActivityClass.CategoryTypes.READING_MATERIALS,
            get description() { return S.getLocaleText("activityTemplatesView.activityTypeDescriptions.categoryDescWeblink") },
            isNewIcon: false
        },
        {
            activityType: ActivityClass.ActivityTypes.QUIZ,
            iconCls: "icon-quiz-activity",
            createComboIconCls: "icon-quiz-combo",
            ctrCls: "quiz-activity",
            get title() { return S.getLocaleText("lessonPlanningView.lessonDetails.activityTypeSelector.categoryNameObjectiveTypeQuiz") },
            enabled: true,
            category: ActivityClass.CategoryTypes.ASSESSMENTS,
            get description() { return S.getLocaleText("activityTemplatesView.activityTypeDescriptions.categoryDescQuiz") },
            isNewIcon: false
        },
        {
            activityType: ActivityClass.ActivityTypes.INTERACTIVE,
            iconCls: "corp-games-icon-18-activity",
            createComboIconCls: "corp-games-icon-18-combo",
            ctrCls: "interactive-activity",
            get title() { return S.getLocaleText("lessonPlanningView.lessonDetails.activityTypeSelector.categoryNameInteractiveGamesSimulations") },
            enabled: true,
            category: ActivityClass.CategoryTypes.RICH_MEDIA,
            get description() { return S.getLocaleText("activityTemplatesView.activityTypeDescriptions.categoryDescInteractive") },
            isNewIcon: true
        },
        {
            activityType: ActivityClass.ActivityTypes.ASSIGNMENT,
            iconCls: "corp-open-ended-icon-18-activity",
            createComboIconCls: "corp-open-ended-icon-18-combo",
            ctrCls: "assignment-activity",
            get title() { return S.getLocaleText("lessonPlanningView.lessonDetails.activityTypeSelector.categoryNameOpenEndedSubjective") },
            enabled: true,
            category: ActivityClass.CategoryTypes.ASSESSMENTS,
            get description() { return S.getLocaleText("activityTemplatesView.activityTypeDescriptions.categoryDescDocAssignment") },
            isNewIcon: true
        },
        {
            activityType: ActivityClass.ActivityTypes.FLASHCARD,
            iconCls: "icon-flashcards-activity",
            createComboIconCls: "icon-flashcards-combo",
            ctrCls: "assignment-activity",
            get title() { return S.getLocaleText("lessonPlanningView.lessonDetails.activityTypeSelector.categoryNameFlashCards") },
            enabled: true,
            category: ActivityClass.CategoryTypes.RICH_MEDIA,
            get description() { return S.getLocaleText("activityTemplatesView.activityTypeDescriptions.categoryDescFlashCards") },
            isNewIcon: false
        },
        {
            activityType: ActivityClass.ActivityTypes.QUIZ_V2,
            iconCls: "icon-quiz-activity",
            createComboIconCls: "icon-quiz-combo",
            ctrCls: "quiz-activity",
            get title() { return S.getLocaleText("lessonPlanningView.lessonDetails.activityTypeSelector.categoryNameObjectiveTypeNewQuiz") },
            enabled: true,
            category: ActivityClass.CategoryTypes.ASSESSMENTS,
            get description() { return S.getLocaleText("activityTemplatesView.activityTypeDescriptions.categoryDescNewQuiz") },
            isNewIcon: false
        }
    ];

    ActivityClass.ActivityParsingStatus = {
        NOT_PARSED: 'NOT_PARSED',
        IN_PARSING_QUEUE: 'IN_PARSING_QUEUE',
        PARSING_IN_PROGRESS: 'PARSING_IN_PROGRESS',
        PARSING_COMPLETED: 'PARSING_COMPLETED',
        PARSING_FAILED: 'PARSING_FAILED'
    }

    ActivityClass.getPreDefinedActivityTemplatesForCorp = function (isFlashCardFeatureEnabled) {
        var combos = [];
        var onBoardingContentCombo = {
            activities: [
                {
                    activityType: Skilltron.model.Activity.ActivityTypes.VIDEO,
                    iconCls: "icon-video-activity",
                    ctrCls: "video-activity",
                    get title() { return S.getLocaleText("lessonPlanningView.lessonDetails.activityTypeSelector.categoryNameVideos") },
                    enabled: true,
                    category: Skilltron.model.Activity.CategoryTypes.RICH_MEDIA,
                    get description() { return S.getLocaleText("activityTemplatesView.activityTypeDescriptions.categoryDescVideo") },
                    isNewIcon: false
                },
                {
                    activityType: Skilltron.model.Activity.ActivityTypes.FLASHCARD,
                    iconCls: "icon-flashcards-activity",
                    ctrCls: "assignment-activity",
                    get title() { return S.getLocaleText("lessonPlanningView.lessonDetails.activityTypeSelector.categoryNameFlashCards") },
                    enabled: true,
                    category: Skilltron.model.Activity.CategoryTypes.RICH_MEDIA,
                    get description() { return S.getLocaleText("activityTemplatesView.activityTypeDescriptions.categoryDescFlashCards") },
                    isNewIcon: false
                },
                {
                    activityType: Skilltron.model.Activity.ActivityTypes.QUIZ,
                    iconCls: "icon-quiz-activity",
                    ctrCls: "quiz-activity",
                    get title() { return S.getLocaleText("lessonPlanningView.lessonDetails.activityTypeSelector.comboActivityTypeSelector.categoryNameObjectiveTypeQuiz") },
                    enabled: true,
                    category: Skilltron.model.Activity.CategoryTypes.ASSESSMENTS,
                    get description() { return S.getLocaleText("activityTemplatesView.activityTypeDescriptions.categoryDescQuiz") },
                    isNewIcon: false
                }
            ],
            get description() { return S.getLocaleText("activityTemplatesView.activityCombos.frontline") }
        };
        var industryTrainingCombo = {
            activities: [
                {
                    activityType: Skilltron.model.Activity.ActivityTypes.YOUTUBE_VIDEO,
                    iconCls: "icon-youtube-activity",
                    ctrCls: "youtube-activity",
                    get title() { return S.getLocaleText("lessonPlanningView.lessonDetails.activityTypeSelector.categoryNameYoutubeVideos") },
                    enabled: true,
                    category: Skilltron.model.Activity.CategoryTypes.RICH_MEDIA,
                    get description() { return S.getLocaleText("activityTemplatesView.activityTypeDescriptions.categoryDescYoutubeVideos") },
                    isNewIcon: false
                },
                {
                    activityType: Skilltron.model.Activity.ActivityTypes.WEBLINK,
                    iconCls: "icon-weblink-activity",
                    ctrCls: "weblink-activity",
                    get title() { return S.getLocaleText("lessonPlanningView.lessonDetails.activityTypeSelector.categoryNameWebLinks") },
                    enabled: true,
                    category: Skilltron.model.Activity.CategoryTypes.READING_MATERIALS,
                    get description() { return S.getLocaleText("activityTemplatesView.activityTypeDescriptions.categoryDescWeblink") },
                    isNewIcon: false
                },
                {
                    activityType: Skilltron.model.Activity.ActivityTypes.QUIZ,
                    iconCls: "icon-quiz-activity",
                    ctrCls: "quiz-activity",
                    get title() { return S.getLocaleText("lessonPlanningView.lessonDetails.activityTypeSelector.comboActivityTypeSelector.categoryNameObjectiveTypeQuiz") },
                    enabled: true,
                    category: Skilltron.model.Activity.CategoryTypes.ASSESSMENTS,
                    get description() { return S.getLocaleText("activityTemplatesView.activityTypeDescriptions.categoryDescQuiz") },
                    isNewIcon: false
                }
            ],
            get description() { return S.getLocaleText("activityTemplatesView.activityCombos.industry") }
        };
        var manualsAndPolicies = {
            activities: [
                {
                    activityType: Skilltron.model.Activity.ActivityTypes.DIGITAL_WHITEBOARD,
                    iconCls: "icon-white-paper-activity",
                    ctrCls: "document-activity",
                    get title() { return S.getLocaleText("lessonPlanningView.lessonDetails.activityTypeSelector.comboActivityTypeSelector.categoryNameDocumentSlides") },
                    enabled: true,
                    category: Skilltron.model.Activity.CategoryTypes.READING_MATERIALS,
                    get description() { return S.getLocaleText("activityTemplatesView.activityTypeDescriptions.categoryDescDocSlides") },
                    isNewIcon: false
                },
                {
                    activityType: Skilltron.model.Activity.ActivityTypes.QUIZ,
                    iconCls: "icon-quiz-activity",
                    ctrCls: "quiz-activity",
                    get title() { return S.getLocaleText("lessonPlanningView.lessonDetails.activityTypeSelector.comboActivityTypeSelector.categoryNameObjectiveTypeQuiz") },
                    enabled: true,
                    category: Skilltron.model.Activity.CategoryTypes.ASSESSMENTS,
                    get description() { return S.getLocaleText("activityTemplatesView.activityTypeDescriptions.categoryDescQuiz") },
                    isNewIcon: false
                }
            ],
            get description() { return S.getLocaleText("activityTemplatesView.activityCombos.manuals") }
        };

        var practicePitches = {
            activities: [
                {
                    activityType: Skilltron.model.Activity.ActivityTypes.VIDEO,
                    iconCls: "icon-video-activity",
                    ctrCls: "video-activity",
                    get title() { return S.getLocaleText("lessonPlanningView.lessonDetails.activityTypeSelector.categoryNameVideos") },
                    enabled: true,
                    category: Skilltron.model.Activity.CategoryTypes.RICH_MEDIA,
                    get description() { return S.getLocaleText("activityTemplatesView.activityTypeDescriptions.categoryDescVideo") },
                    isNewIcon: false
                },
                {
                    activityType: Skilltron.model.Activity.ActivityTypes.ASSIGNMENT,
                    iconCls: "corp-open-ended-icon-18-activity",
                    ctrCls: "assignment-activity",
                    get title() { return S.getLocaleText("lessonPlanningView.lessonDetails.activityTypeSelector.comboActivityTypeSelector.categoryNameOpenEndedSubjective") },
                    enabled: true,
                    category: Skilltron.model.Activity.CategoryTypes.ASSESSMENTS,
                    get description() { return S.getLocaleText("activityTemplatesView.activityTypeDescriptions.categoryDescDocAssignment") },
                    isNewIcon: true
                }
            ],
            get description() { return S.getLocaleText("activityTemplatesView.activityCombos.practicePitches") }
        };

        var compliance = {
            activities: [
                {
                    activityType: Skilltron.model.Activity.ActivityTypes.INTERACTIVE,
                    iconCls: "corp-games-icon-18-activity",
                    ctrCls: "interactive-activity",
                    get title() { return S.getLocaleText("lessonPlanningView.lessonDetails.activityTypeSelector.comboActivityTypeSelector.categoryNameInteractiveGamesSimulations") },
                    enabled: true,
                    category: Skilltron.model.Activity.CategoryTypes.RICH_MEDIA,
                    get description() { return S.getLocaleText("activityTemplatesView.activityTypeDescriptions.categoryDescInteractive") },
                    isNewIcon: true
                },
                {
                    activityType: Skilltron.model.Activity.ActivityTypes.QUIZ,
                    iconCls: "icon-quiz-activity",
                    ctrCls: "quiz-activity",
                    get title() { return S.getLocaleText("lessonPlanningView.lessonDetails.activityTypeSelector.comboActivityTypeSelector.categoryNameObjectiveTypeQuiz") },
                    enabled: true,
                    category: Skilltron.model.Activity.CategoryTypes.ASSESSMENTS,
                    get description() { return S.getLocaleText("activityTemplatesView.activityTypeDescriptions.categoryDescQuiz") },
                    isNewIcon: false
                }

            ],
            get description() { return S.getLocaleText("activityTemplatesView.activityCombos.compliance") }
        };

        var knowledgeSnippets = {
            activities: [
                {
                    activityType: Skilltron.model.Activity.ActivityTypes.FLASHCARD,
                    iconCls: "icon-flashcards-activity",
                    ctrCls: "assignment-activity",
                    get title() { return S.getLocaleText("lessonPlanningView.lessonDetails.activityTypeSelector.categoryNameFlashCards") },
                    enabled: true,
                    category: Skilltron.model.Activity.CategoryTypes.RICH_MEDIA,
                    get description() { return S.getLocaleText("activityTemplatesView.activityTypeDescriptions.categoryDescFlashCards") },
                    isNewIcon: false
                },
                {
                    activityType: Skilltron.model.Activity.ActivityTypes.QUIZ,
                    iconCls: "icon-quiz-activity",
                    ctrCls: "quiz-activity",
                    get title() { return S.getLocaleText("lessonPlanningView.lessonDetails.activityTypeSelector.comboActivityTypeSelector.categoryNameObjectiveTypeQuiz") },
                    enabled: true,
                    category: Skilltron.model.Activity.CategoryTypes.ASSESSMENTS,
                    get description() { return S.getLocaleText("activityTemplatesView.activityTypeDescriptions.categoryDescQuiz") },
                    isNewIcon: false
                }
            ],
            get description() { return S.getLocaleText("activityTemplatesView.activityCombos.knowledgeSnippets") }
        };

        var productTutorials = {
            activities: [
                {
                    activityType: Skilltron.model.Activity.ActivityTypes.VIDEO,
                    iconCls: "icon-video-activity",
                    ctrCls: "video-activity",
                    get title() { return S.getLocaleText("lessonPlanningView.lessonDetails.activityTypeSelector.categoryNameVideos") },
                    enabled: true,
                    category: Skilltron.model.Activity.CategoryTypes.RICH_MEDIA,
                    get description() { return S.getLocaleText("activityTemplatesView.activityTypeDescriptions.categoryDescVideo") },
                    isNewIcon: false
                },
                {
                    activityType: Skilltron.model.Activity.ActivityTypes.QUIZ,
                    iconCls: "icon-quiz-activity",
                    ctrCls: "quiz-activity",
                    get title() { return S.getLocaleText("lessonPlanningView.lessonDetails.activityTypeSelector.comboActivityTypeSelector.categoryNameObjectiveTypeQuiz") },
                    enabled: true,
                    category: Skilltron.model.Activity.CategoryTypes.ASSESSMENTS,
                    get description() { return S.getLocaleText("activityTemplatesView.activityTypeDescriptions.categoryDescQuiz") },
                    isNewIcon: false
                }
            ],
            get description() { return S.getLocaleText("activityTemplatesView.activityCombos.productTutorials") }
        };

        if(!isFlashCardFeatureEnabled){
            combos = [industryTrainingCombo, manualsAndPolicies, practicePitches, compliance, productTutorials];
        }
        else{
            combos = [onBoardingContentCombo, industryTrainingCombo, manualsAndPolicies, practicePitches, compliance, knowledgeSnippets, productTutorials];
        }

        return combos;
    };

    ActivityClass.getActivityTypeOptionsForReporting = function (isGo1Enabled) {
        var activityTypeOptions = [];
        ActivityClass.ActivityTypeDefinitions.forEach(function(activity){
            activityTypeOptions.push({
                label: activity.title,
                value: activity.activityType
            })
        });
        if (isGo1Enabled === true) {
            activityTypeOptions = activityTypeOptions.concat({
                label: "Go1",
                value: 100
            });
        }
        activityTypeOptions = activityTypeOptions.concat({
            label: S.getLocaleText("timeSpentAnalytics.activityTypes.batch"),
            value: 101
        });
        return activityTypeOptions;
    };

    return ActivityClass;
})();

module.exports = Skilltron.model.Activity;
