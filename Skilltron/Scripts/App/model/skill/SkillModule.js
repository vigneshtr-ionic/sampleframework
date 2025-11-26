Utils.namespace("Skilltron.model.skill");

Skilltron.model.skill.SkillModule = (function () {
    var SkillModuleClass = function (moduleData) {
        moduleData = moduleData || {};
        this.moduleLeaderboardPoints = moduleData.moduleLeaderboardPoints || {};

        this.moduleId = moduleData.moduleId || 0;
        this.moduleType = moduleData.moduleType || SkillModuleClass.ModuleTypes.SELFPACED;
        this.lessonId = moduleData.lessonId || 0;
        this.estimatedTime = moduleData.estimatedTime || 0;
        this.authorUserId = moduleData.authorUserId || 0;
        this.authorName = moduleData.authorName || "";

        this.name = moduleData.name || "";
        this.description = moduleData.description || "";
        this.state = moduleData.state || SkillModuleClass.States.DRAFT;
        this.publishDate = typeof moduleData.publishDate === "string" ? new Date(moduleData.publishDate) :
            (moduleData.publishDate || null);
        this.moduleDueDate = typeof moduleData.moduleDueDate === "string" ? new Date(moduleData.moduleDueDate) :
            (moduleData.moduleDueDate || null);
        this.completionDueDate = typeof moduleData.completionDueDate === "string" ? new Date(moduleData.completionDueDate) :
            (moduleData.completionDueDate || null);
        this.moduleCompletionDays = moduleData.moduleCompletionDays || 5;
        this.moduleImageUrl = moduleData.moduleImageUrl || "";
        this.moduleTypeImageUrl = moduleData.moduleTypeImageUrl || null;
        this.autoPublish = moduleData.autoPublish !== false;
        this.activityCount = moduleData.activityCount || 0;
        this.metaInformation = moduleData.metaInformation || "";
        this.providerMeta = moduleData.providerMeta || "";
        this.preRequisiteModules = moduleData.preRequisiteModules || [];
        this.moduleRemedials = moduleData.moduleRemedials || [];
        this.skillId = moduleData.skillId || 0;
        this.skillName = moduleData.skillName || "";
        this.skillUserDetails = moduleData.skillUserDetails || [];
        this.allSkills = moduleData.allSkills || [];
        this.skillsList = moduleData.skills || [];
        this.programId = moduleData.programId || 0;
        this.programName = moduleData.programName || "";
        this.isCertificateAvailable = (typeof moduleData.isCertificateAvailable !== "undefined" && moduleData.isCertificateAvailable !== false);
        this.selectedCertificateDesign = moduleData.selectedCertificateDesign || 0;
        this.selectedTheme = moduleData.selectedTheme || 0;
        this.isDueLockNeeded = (typeof moduleData.isDueLockNeeded !== "undefined" && moduleData.isDueLockNeeded !== false);
        this.maintainSequence = (typeof moduleData.maintainSequence !== "undefined" && moduleData.maintainSequence !== false);
        this.isPrivate = (typeof moduleData.isPrivate !== "undefined" && moduleData.isPrivate !== false);
        this.isBuzzEnabled = true
        this.isQuizMandatoryForCompletion = (typeof moduleData.isQuizMandatoryForCompletion !== "undefined" && moduleData.isQuizMandatoryForCompletion !== false);
        this.fromSkillId = moduleData.fromSkillId || 0;
        this.copiedFromModuleId = moduleData.copiedFromModuleId || 0;
        this.isComplete = moduleData.isComplete || false;

        //retirement-related properties
        this.isRetired = moduleData.isRetired || false;
        this.removedOn = moduleData.removedOn;

        // Enrollment-related properties
        this.isEnrolledAlready = moduleData.isEnrolledAlready || false;
        this.isEnrolledInSkill = moduleData.isEnrolledInSkill || false;
        this.programType = moduleData.programType || Skilltron.model.ProgramTypes.WORKSPACE;
        this.isJourneyModule = moduleData.isJourneyModule || false;
        this.enrollmentType = moduleData.enrollmentType || 0;
        this.skillCompetencyLevel = moduleData.skillCompetencyLevel || moduleData.targetCompetencyLevel || 0;
        this.allCompetencyLevels = moduleData.allCompetencyLevels || [];
        this.moduleCost = moduleData.moduleCost || 0;
        this.enrolledUsers = moduleData.enrolledUsers || 0;

        // Search related
        this.matchedActivityName = moduleData.matchedActivityName || "";
        this.matchedActivities = moduleData.matchedActivities || [];

        // Self-paced module properties
        this.activities = (moduleData.activities || []).map(function (a) {
            return new Skilltron.model.Activity(a);
        });
        this.completedLearnersCount = moduleData.completedLearnersCount || 0;
        this.allLearnersCount = moduleData.allLearnersCount || 0;
        this.moduleCourseType = moduleData.moduleCourseType || 0;
        this.isAccessible = moduleData.isAccessible || false;
        this.isFixedDueDate = moduleData.isFixedDueDate || false;
        this.launchDate = moduleData.launchDate || "";
        this.skillLearnerCount = moduleData.skillLearnerCount || 0;
        this.isAutoResetEnabled = moduleData.isAutoResetEnabled || false;
        this.resetDelayInDays = moduleData.resetDelayInDays || 5;

        //Module Versioning
        this.isVersionEnabled = moduleData.isVersionEnabled == true;
        this.versionAssignmentType = moduleData.versionAssignmentType || 1; //Default it should be ASSIGN_CURRENT_ONLY - 1
        this.versionSetting = moduleData.versionSetting || {};
        this.versionList = moduleData.versionList || []; // List of versions under a module
        this.versionDetail = moduleData.versionDetail || {}; // Current Module Version Data
        this.versionNumber = moduleData.versionNumber || 1; // Default Version Number
        this.versionName = moduleData.versionName || "1.0"; // Default Version Name
        this.latestVersionId = moduleData.latestVersionId || 0;
        this.parentModuleId = moduleData.versionDetail?.parentModuleId || 0

        // Remedial/Pre-req to Other modules
        this.remedialToModules = moduleData.remedialToModules || [];
        this.prerequisiteToModules = moduleData.prerequisiteToModules || [];

        // Live module properties
        this.actualSessionDuration = null;
        this.attendeesCount = moduleData.completedLearnersCount || 0;
        this.liveClassConfig = moduleData.liveClassConfig || {};
        this.participantStatus = SkillModuleClass.ParticipantMode.NOTENROLLED; // Can be REMOVED
        this.isLiveNow = false;
        this.liveSessionEndTime = moduleData.liveSessionEndTime || null;
        this.guestUsersCount = moduleData.guestUsersCount || 0;

        // MOOC module properties
        this.moocPartnerId = moduleData.moocPartnerId || 0;
        this.moocCourseProviderName = moduleData.moocCourseProviderName || "";
        this.enrollmentUrl = moduleData.enrollmentUrl || "";
        this.partnerRedirectUrl = moduleData.partnerRedirectUrl || "";
        this.discoverabilityData = (moduleData.discoverabilityData) ? new Skilltron.model.skill.DiscoverabilityData(moduleData.discoverabilityData) : {};

        // Target audience
        this.targetAudienceFor = this.targetAudienceFor || 0;
        this.isReopened = (typeof this.isReopened !== "undefined" && this.isReopened);

        //Classroom module properties
        this.batchInfo = moduleData.batchInfo || null;
        this.moduleBatches = moduleData.moduleBatches || [];
        this.classRoomBatches = moduleData.classRoomBatches || [];
        this.confirmedUsersCount = moduleData.confirmedUsersCount || 0;
        this.waitlistedUsersCount = moduleData.waitlistedUsersCount || 0;
        this.nominatedUsersCount = moduleData.nominatedUsersCount || 0;
        this.attachments = moduleData.attachments || [];

        // Pending MOdule list Prop
        this.isMandatory = moduleData.isMandatory;

        // Search related properties
        this.highlights = moduleData.highlights || {};

        this.surveyId = "";
        this.rating = moduleData.rating;
        this.preRequisiteCount = moduleData.preRequisiteCount || 0;
        this.authorProfileImage = moduleData.authorProfileImage || "";
        this.modulePrice = moduleData.modulePrice;
        this.rewardPoint = moduleData.rewardPoint;
        this.isOptedPublishLater = moduleData.isOptedPublishLater === true;
        this.scheduleJobId = moduleData.scheduleJobId || "";
        this.scheduledPublishParticipants = moduleData.scheduledPublishParticipants || [];
        this.providerMeetingId = moduleData.providerMeetingId;
        this.presentUrl = "";
        this.recordingUrl = moduleData.recordingUrl;
        this.isSurveyEnabled = moduleData.isSurveyEnabled;
        this.audienceCompleted = moduleData?.audienceCompleted || 0;

        // Evaluation Integrations
        this.evaluationId = moduleData.evaluationId || 0;
        this.evaluationRunId = moduleData.evaluationRunId || 0;
        this.evaluationStatus = moduleData.evaluationStatus || 0;
        this.syncedToEvaluations = moduleData.syncedToEvaluations;
        this.isCertificateTrack = moduleData.isCertificateTrack || false;
        this.isSurveyMandatory = moduleData.isSurveyMandatory;
        this.isDeleted = moduleData.isDeleted || false;
        this.isHostedModule = moduleData.isHostedModule || false;
        this.hostedModuleInfo = null;

        // Approval workflow
        this.approvalWorkflowId = null;
        this.approvalWorkflowRequestType = "";
        this.approvalWorkflowStatus = "";

        //ESignature
        this.eSignatureTemplate = null
        this.eSignatureState =  SkillModuleClass.eSignatureState.NOT_STARTED

        // Certificate expiry
        this.certificateExpiry = 0;

        this.initialize();
    };

    Utils.extend(SkillModuleClass.prototype, {

        initialize: function () {
            var metaInfo = this.metaInformation;
            if (metaInfo !== "") {
                var metaDataInfo = JSON.parse(metaInfo);
                if (typeof metaDataInfo.surveyId !== "undefined") {
                    this.surveyId = metaDataInfo.surveyId;
                }
                if (typeof metaDataInfo.moduleCourseType !== "undefined") {
                    this.moduleCourseType = metaDataInfo.moduleCourseType;
                }
                if (typeof metaDataInfo.fromSkillId !== "undefined") {
                    this.fromSkillId = metaDataInfo.fromSkillId;
                }
                if (typeof metaDataInfo.isCertificateAvailable !== "undefined") {
                    this.isCertificateAvailable = metaDataInfo.isCertificateAvailable;
                }
                if (typeof metaDataInfo.isPrivate !== "undefined") {
                    this.isPrivate = metaDataInfo.isPrivate;
                }
                if (typeof metaDataInfo.copiedFromModuleId !== "undefined") {
                    this.copiedFromModuleId = metaDataInfo.copiedFromModuleId;
                }
                if (typeof metaDataInfo.maintainSequence !== "undefined") {
                    this.maintainSequence = metaDataInfo.maintainSequence;
                }
                if (typeof metaDataInfo.isDueLockNeeded !== "undefined") {
                    this.isDueLockNeeded = metaDataInfo.isDueLockNeeded;
                }
                if (typeof metaDataInfo.isQuizMandatoryForCompletion !== "undefined") {
                    this.isQuizMandatoryForCompletion = metaDataInfo.isQuizMandatoryForCompletion;
                }
                if (typeof metaDataInfo.selectedCertificateDesign !== "undefined") {
                    this.selectedCertificateDesign = metaDataInfo.selectedCertificateDesign;
                }
                if (typeof metaDataInfo.selectedTheme !== "undefined") {
                    this.selectedTheme = metaDataInfo.selectedTheme;
                }
                if (typeof metaDataInfo.isFixedDueDate !== "undefined") {
                    this.isFixedDueDate = metaDataInfo.isFixedDueDate;
                }
                if (typeof metaDataInfo.launchDate !== "undefined") {
                    this.launchDate = metaDataInfo.launchDate;
                }
                if (typeof metaDataInfo.isAutoResetEnabled !== "undefined") {
                    this.isAutoResetEnabled = metaDataInfo.isAutoResetEnabled;
                }
                if (typeof metaDataInfo.resetDelayInDays !== "undefined") {
                    this.resetDelayInDays = metaDataInfo.resetDelayInDays;
                }
                if (typeof metaDataInfo.targetAudienceFor !== "undefined") {
                    this.targetAudienceFor = metaDataInfo.targetAudienceFor;
                }
                if (typeof metaDataInfo.targetAudienceFor === "undefined") {

                    // this.targetAudienceFor = SkillModuleClass.TargetAudienceOptions.BOTH; // For old modules, where
                    // this property is not available

                    if ((this.discoverabilityData.udfValues && this.discoverabilityData.udfValues.length > 0) && this.discoverabilityData.isSelfEnrollmentAllowed) {
                        this.targetAudienceFor = SkillModuleClass.TargetAudienceOptions.SELF_ONLY;
                    } else {
                        this.targetAudienceFor = 0;
                    }
                }
                if (typeof metaDataInfo.isReopened !== "undefined") {
                    this.isReopened = metaDataInfo.isReopened;
                }
                if (typeof metaDataInfo.isOptedPublishLater !== "undefined") {
                    this.isOptedPublishLater = metaDataInfo.isOptedPublishLater;
                }
                if (typeof metaDataInfo.scheduleJobId !== "undefined") {
                    this.scheduleJobId = metaDataInfo.scheduleJobId;
                }
                if (typeof metaDataInfo.presentUrl !== "undefined") {
                    this.presentUrl = metaDataInfo.presentUrl;
                }
                if (typeof metaDataInfo.syncedToEvaluations !== "undefined") {
                    this.syncedToEvaluations = metaDataInfo.syncedToEvaluations;
                }
                if (typeof metaDataInfo.isCertificateTrack !== "undefined") {
                    this.isCertificateTrack = metaDataInfo.isCertificateTrack;
                }
                if (typeof metaDataInfo.isSurveyEnabled !== "undefined") {
                    this.isSurveyEnabled = metaDataInfo.isSurveyEnabled;
                }
                if (typeof metaDataInfo.isBuzzEnabled !== "undefined") {
                    this.isBuzzEnabled = metaDataInfo.isBuzzEnabled;
                }
                if (typeof metaDataInfo.versionSetting !== "undefined") {
                    this.versionSetting = metaDataInfo.versionSetting;
                    this.isVersionEnabled = this.versionSetting?.isVersionEnabled || false;
                    this.versionAssignmentType = this.versionSetting?.versionAssignmentType || 1; //Default it should be ASSIGN_CURRENT_ONLY - 1
                }
                // Certificate Expiry
                this.certificateExpiry = (typeof metaDataInfo.certificateExpiry !== "undefined") 
                    ? metaDataInfo.certificateExpiry 
                    : 0;
            }
            if(this.moduleId > 0 && typeof this.moduleId == "number") {
                this.setHostedModuleInfo();
            }
        },

        enableOrDisableVersionSetting: function(isVersionEnabled) {
            this.isVersionEnabled = isVersionEnabled;
            this.versionSetting.isVersionEnabled = isVersionEnabled;
            if(typeof this.versionSetting.versionAssignmentType === "undefined") {
                this.versionSetting.versionAssignmentType = this.versionAssignmentType;
            }
        },

        updateVersionAssignmentSetting: function(versionAssignmentType) {
            this.versionAssignmentType = versionAssignmentType;
            this.versionSetting.versionAssignmentType = versionAssignmentType;
        },

        setHostedModuleInfo: function() {
            const modulePartnerId = this.moocPartnerId;
            Skilltron.app.StaticDataHelper.getAllProviders()
                .then((moocPartners) => {
                    const modulePartnerDetails = moocPartners.find((p)=> p.partnerId === modulePartnerId);
                    if (modulePartnerDetails && modulePartnerDetails.partnerMeta) {
                        const meta = JSON.parse(modulePartnerDetails.partnerMeta);
                        const isHostedModule = (meta && meta.isHostedModule === true);
                        this.isHostedModule = isHostedModule;
                        if (isHostedModule) {
                            this.hostedModuleInfo = meta;
                        }
                    }
                });
        },

        isNew: function () {
            return !this.moduleId;
        },

        isNameValid: function () {
            return this.name.length > 0 && this.name.trim() !== "";
        },

        isDescriptionValid: function () {
            return this.description.length > 0 && this.description.trim() !== "";
        },

        isImportedModule: function() {
            return this.lessonId > 0;
        },

        setApprovalWorkflowId: function(approvalWorkflowId) {
            this.approvalWorkflowId = approvalWorkflowId;
        },

        setApprovalWorkflowRequestType: function (approvalWorkflowRequestType) {
            this.approvalWorkflowRequestType = approvalWorkflowRequestType;
        },

        setApprovalWorkflowStatus: function (approvalWorkflowStatus) {
            this.approvalWorkflowStatus = approvalWorkflowStatus;
        },

        setModuleCost: function(moduleCost) {
            this.moduleCost = moduleCost;
        },

        setModuleLeaderboardPoints: function (moduleLearnerData) {
            this.moduleLeaderboardPoints = moduleLearnerData;
        },

        setModuleId: function (moduleId) {
            this.moduleId = moduleId;
        },

        setLessonId: function (lessonId) {
            this.lessonId = lessonId;
        },

        setName: function (name) {
            this.name = name;
        },

        setLiveNow: function (isLiveNow) {
            this.isLiveNow = isLiveNow;
        },

        setModuleDueDate: function (dueDate) {
            this.moduleDueDate = dueDate;
        },

        setDescription: function (description) {
            this.description = description;
        },

        setModuleImageUrl: function (imageUrl) {
            this.moduleImageUrl = imageUrl;
        },

        setSequenceSetting: function (state) {
            this.maintainSequence = state;
        },

        setSelectedTheme: function (state) {
            this.selectedTheme = state;
        },

        setIsCertificateAvailable: function (state) {
            this.isCertificateAvailable = state;
        },

        setIsSurveyIsMandatory: function (state) {
            this.isSurveyMandatory = state;
        },

        setAudienceCompleted: function (state) {
            this.audienceCompleted = state;
        },

        setSurveyEnabled: function (state) {
            this.isSurveyEnabled = state;
        },

        setSelectedCertificate: function (state) {
            this.selectedCertificateDesign = state;
        },

        setPrerequisiteModules: function (moduleIds) {
            this.preRequisiteModules = moduleIds;
        },

        setRemedialModules: function (moduleIds) {
            this.moduleRemedials = moduleIds;
        },

        setAllSkills: function(allSkills){
            this.allSkills = allSkills;
        },

        setIsPrivate: function (isPrivate) {
            this.isPrivate = isPrivate;
        },

        setLaunchDate: function (date) {
            this.launchDate = date;
        },

        setTargetAudienceFor: function (option) {
            this.targetAudienceFor = option;
        },

        setModuleBuzzConfiguration: function (isBuzzEnabled) {
            this.isBuzzEnabled = isBuzzEnabled;
        },

        setEsignatureState: function (state) {
            this.eSignatureState =  state;
        },

        setEsignatureTemplate: function (template) {
            this.eSignatureTemplate = template;
        },

        setCertificateExpiry: function (certificateExpiryValue) {
            this.certificateExpiry = certificateExpiryValue;
        },

        isDraft: function () {
            if (this.moduleType === SkillModuleClass.ModuleTypes.CLASSROOM) {
                return this.state === SkillModuleClass.States.DRAFT;
            }
            return this.state === SkillModuleClass.States.DRAFT || this.state === SkillModuleClass.States.REOPENED;
        },

        isEsignatureUpated : function () {
            return this.eSignatureState === SkillModuleClass.eSignatureState.NO_CHANGE
        },

        isModulePublished : function () {
            return !!this.publishDate;
        },

        getModuleTypeName: function () {
            var moduleTypeInfo = SkillModuleClass.getModuleTypesAndNames().find(function (m) {
                return m.moduleType === this.moduleType;
            }, this);
            return moduleTypeInfo ? "{0} {1}".format(this.moocCourseProviderName, moduleTypeInfo.typeName) : "";
        },

        getEntityModuleType: function () {
            switch(this.moduleType) {
                case SkillModuleClass.ModuleTypes.SELFPACED:
                    return SkillModuleClass.ApprovalEntityTypeForModule.SELFPACED;
                case SkillModuleClass.ModuleTypes.MOOC:
                    return SkillModuleClass.ApprovalEntityTypeForModule.MOOC;
                case SkillModuleClass.ModuleTypes.CLASSROOM:
                    return SkillModuleClass.ApprovalEntityTypeForModule.CLASSROOM;
                case SkillModuleClass.ModuleTypes.LIVE:
                    return SkillModuleClass.ApprovalEntityTypeForModule.LIVE;
            }
        },

        isInReOpenedState: function () {
            return this.state === SkillModuleClass.States.REOPENED;
        },
        isSelfPaced: function () {
            return this.moduleType === SkillModuleClass.ModuleTypes.SELFPACED;
        },

        isLiveModule: function () {
            return this.moduleType === SkillModuleClass.ModuleTypes.LIVE;
        },

        isExternalProvider: function () {
            if (!this.metaInformation) {
                return false;
            }
            var meta = JSON.parse(this.metaInformation);
            return meta && meta.moduleCourseType !== Skilltron.model.MOOCPartners.Partners.DISPRZ && meta.moduleCourseType !== Skilltron.model.MOOCPartners.Partners.DISPRZ_LIVE_V2 && meta.moduleCourseType > 0;
        },
        isModuleTrainer: function (userId) {
            if (!this.metaInformation) {
                return false;
            }
            var meta = JSON.parse(this.metaInformation);
            return meta && meta.sessionPresenterId && meta.sessionPresenterId === userId;
        },
        isModuleModerator: function (userId) {
            if (!this.metaInformation) {
                return false;
            }
            var meta = JSON.parse(this.metaInformation);
            return meta && meta.moderators && meta.moderators.includes(userId);
        },
        isZoomModule: function () {
            if (!this.metaInformation) {
                return false;
            }
            var meta = JSON.parse(this.metaInformation);
            return meta && meta.moduleCourseType === Skilltron.model.MOOCPartners.Partners.ZOOM;
        },
        isMSTeams: function () {
            if (!this.metaInformation) {
                return false;
            }
            var meta = JSON.parse(this.metaInformation);
            return meta && meta.moduleCourseType === Skilltron.model.MOOCPartners.Partners.MS_TEAMS;
        },

        isLiveV2: function () {
            if (!this.metaInformation) {
                return false;
            }
            var meta = JSON.parse(this.metaInformation);
            return meta && meta.moduleCourseType === Skilltron.model.MOOCPartners.Partners.DISPRZ_LIVE_V2;
        },

        isNotAllowedToOpenModule: function () {
            return this.isLiveModule() && (!this.isSessionWithInScheduledDuration() && ((!this.isSessionRecorded() && this.state === SkillModuleClass.States.PUBLISHED && this.isExternalProvider) || this.isSyncingInProgress())) && !this.isLiveV2();
        },

        isCompletedLiveModule: function () {
            return this.moduleType === SkillModuleClass.ModuleTypes.LIVE && this.state === SkillModuleClass.States.PUBLISHED
        },

        isSessionRecorded: function () {
            if (!this.metaInformation) {
                return false;
            }
            var meta = JSON.parse(this.metaInformation);
            return meta && meta.recordSession === true && !this.isMSTeams();
        },

        isPartnerApplicableForModule: function (partnerId) {
            if (this.isSelfPaced()) {
                return partnerId >= 100 && partnerId < 200; // SP module will have in 100 series
            } else if (this.isLiveModule()) {
                return partnerId >= 50000 && partnerId < 50004; // Live module will have in 50000 series and Upto 50003 only since the MS teams(D) and Google meet is not implmented in Live
            } else if (this.isClassRoomModule()) {
                return partnerId > 50000 && partnerId < 51000; // Live providers for ILT will have in 50000 < series
            }
            return false;
        },

        isSyncingInProgress: function () {
            if (!this.metaInformation) {
                return false;
            }
            var meta = JSON.parse(this.metaInformation);
            return this.isExternalProvider() && !meta.meetingEndTime && this.state === SkillModuleClass.States.PUBLISHED;
        },

        isSyncingNeeded: function () {
            if (!this.metaInformation) {
                return false;
            }
            var meta = JSON.parse(this.metaInformation);
            var scheduledDate = moment(meta.scheduledDate);
            var isSyncNeeded = false;
            if (this.isMSTeams()) {
                isSyncNeeded = !meta.meetingEndTime && scheduledDate > moment().subtract(30, 'days');
            }
            if (this.isZoomModule()) {
                isSyncNeeded = !meta.meetingEndTime;
            }
            return isSyncNeeded;
        },

        isSessionRecordingAvailable: function () {
            if (!this.metaInformation) {
                return false;
            }
            var meta = JSON.parse(this.metaInformation);
            return this.isLiveModule() &&
                this.state === SkillModuleClass.States.PUBLISHED &&
                !this.isComplete &&
                meta.recordSession &&
                meta.isRecordingAvailable &&
                !this.isMSTeams();
        },

        isSessionWithInScheduledDuration: function () {
            if (!this.metaInformation) {
                return false;
            }
            var meta = JSON.parse(this.metaInformation);
            var sessionStart = moment(meta.scheduledDate);
            var now = moment();
            return this.isExternalProvider() && now.diff(sessionStart, "minutes") < meta.sessionDuration
        },

        isUnSyncedTypeFormSurvey: function () {
            return (typeof this.surveyId !== "undefined" && this.surveyId !== null && this.surveyId !== "") && !this.syncedToEvaluations;
        },

        isEsignatureCompleted : function() {
            return this.eSignatureState === SkillModuleClass.eSignatureState.COMPLETED
        },

        isEsignatureInProgress : function() {
            return this.eSignatureState === SkillModuleClass.eSignatureState.IN_PROGRESS
        },

        setState: function (newState) {
            this.state = newState;
        },

        setIsReopened: function (state) {
            this.isReopened = state;
        },

        getModuleImageUrl: function () {
            if (this.moduleImageUrl) {
                return this.moduleImageUrl;
            } else {
                var moduleTypesAndNames = SkillModuleClass.getModuleTypesAndNames();
                var currentModule = moduleTypesAndNames.find(function (module) {
                    return module.moduleType === this.moduleType;
                }, this);
                return currentModule.defaultImagePlaceHolder;
            }
        },
        getPosterImage: function () {
            if (this.moduleImageUrl && !this.isMOOCMOdule()) {
                return Skilltron.app.SimpleFileHelper.getPosterImageUrl(this.moduleImageUrl);
            } else {
                return this.getModuleImageUrl();
            }
        },

        setMetaInfo: function (metaInfo) {
            this.metaInformation = metaInfo;
        },

        setPublishDate: function (publishDate) {
            this.publishDate = publishDate;
        },

        setPublishLater: function (isOptedPublishLater) {
            this.isOptedPublishLater = isOptedPublishLater;
        },

        setScheduledJobId: function (jobId) {
            this.scheduleJobId = jobId;
        },

        setScheduledParticipants: function (participants) {
            this.scheduledPublishParticipants = participants;
        },

        setMetaInformation: function (config) {
            this.metaInformation = JSON.stringify({
                scheduledDate: new Date(config.scheduledDate),
                sessionDuration: config.sessionDuration,
                learnerCount: config.learnerCount,
                isPrivate: config.isPrivate,
                sessionPresenterId: config.sessionPresenterId,
                sessionPresenterUserName: config.sessionPresenterUserName,
                sessionPresenterName: config.sessionPresenterName
            });
        },

        setEnrollmentState: function (state) {
            this.isEnrolledAlready = state;
        },

        markPublished: function (publishConfiguration) {
            this.setState(SkillModuleClass.States.PUBLISHED);
            this.moduleDueDate = publishConfiguration.moduleDueDate;
            this.autoPublish = publishConfiguration.autoPublish;
            this.preRequisiteModules = [].concat(publishConfiguration.preRequisiteModules);
            this.moduleRemedials = [].concat(publishConfiguration.moduleRemedials);
        },

        isModuleHasCompletableActivities: function () {
            const allowedActivityTypes = [Skilltron.model.Activity.ActivityTypes.YOUTUBE_VIDEO,
                                            Skilltron.model.Activity.ActivityTypes.WEBLINK,
                                            Skilltron.model.Activity.ActivityTypes.INTERACTIVE,
                                            Skilltron.model.Activity.ActivityTypes.DIGITAL_WHITEBOARD,
                                            Skilltron.model.Activity.ActivityTypes.VIDEO
                                        ];
            return !this.activities.some((activity)=> !allowedActivityTypes.includes(activity.activityType) || activity.hasInteractiveQuestion);
        },

        getMetaInformationObject: function () {
            return {
                surveyId: this.surveyId,
                moduleCourseType: (this.moduleCourseType) ? this.moduleCourseType : 0,
                maintainSequence: this.maintainSequence,
                isCertificateAvailable: this.isCertificateAvailable,
                selectedCertificateDesign: this.selectedCertificateDesign,
                selectedTheme: this.selectedTheme,
                isPrivate: this.isPrivate,
                isDueLockNeeded: this.isDueLockNeeded,
                fromSkillId: this.fromSkillId,
                copiedFromModuleId: this.copiedFromModuleId,
                isQuizMandatoryForCompletion: this.isQuizMandatoryForCompletion,
                isFixedDueDate: this.isFixedDueDate,
                launchDate: this.launchDate,
                targetAudienceFor: this.targetAudienceFor,
                isReopened: this.isReopened,
                scheduleJobId: this.scheduleJobId,
                isOptedPublishLater: this.isOptedPublishLater,
                isAutoResetEnabled: this.isAutoResetEnabled,
                resetDelayInDays: this.resetDelayInDays,
                syncedToEvaluations: this.syncedToEvaluations,
                isSurveyEnabled: this.isSurveyEnabled,
                isBuzzEnabled: this.isBuzzEnabled,
                versionSetting: this.versionSetting,
                certificateExpiry: this.certificateExpiry
            };
        },

        getMetaInformationObjectBasedOnType: function () {
            var metaInfo = {};
            switch (this.moduleType) {
                case Skilltron.model.skill.SkillModule.ModuleTypes.SELFPACED:
                case  Skilltron.model.skill.SkillModule.ModuleTypes.CLASSROOM:
                    metaInfo = this.getMetaInformationObject();
                    break;
                case Skilltron.model.skill.SkillModule.ModuleTypes.LIVE:
                    metaInfo = this.metaInformation ? JSON.parse(this.metaInformation) : null;
                    metaInfo = {
                        scheduledDate: metaInfo ? metaInfo.scheduledDate : null,
                        sessionDuration: metaInfo ? metaInfo.sessionDuration : 0,
                        learnerCount: metaInfo ? metaInfo.learnerCount : 0,
                        sessionPresenterId: metaInfo ? metaInfo.sessionPresenterId : null,
                        sessionPresenterUserName: metaInfo ? metaInfo.sessionPresenterUserName : null,
                        sessionPresenterName: metaInfo ? metaInfo.sessionPresenterName : null,
                        moderators: metaInfo ? metaInfo.moderators : [],
                        guestUrl: metaInfo ? metaInfo.guestUrl : "",
                        moderatorCount: metaInfo ? metaInfo.moderatorCount : 0,
                        recordSession: metaInfo ? this.isMSTeams() ? false : metaInfo.recordSession : true,
                        terminateSessionAt: metaInfo ? metaInfo.terminateSessionAt : null,
                        allowGuest: metaInfo ? metaInfo.allowGuest : true,
                        targetAudienceFor: this.targetAudienceFor,
                        surveyId: metaInfo ? metaInfo.surveyId : "",
                        previewUrl: metaInfo ? metaInfo.previewUrl : "",
                        isReplayAccessible: metaInfo ? metaInfo.isReplayAccessible : true,
                        isRecordingAvailable: metaInfo ? metaInfo.isRecordingAvailable : false,
                        isCertificateAvailable: this.isCertificateAvailable,
                        selectedCertificateDesign: this.selectedCertificateDesign,
                        presentUrl: metaInfo ? metaInfo.presentUrl : "",
                        meetingPassword: metaInfo ? metaInfo.meetingPassword : "",
                        avEnabled: metaInfo ? metaInfo.avEnabled : true,
                        gameinarDetails: metaInfo ? metaInfo.gameinarDetails : {},
                        moduleCourseType: (this.moduleCourseType) ? this.moduleCourseType : 0,
                        jobId: metaInfo ? metaInfo.jobId : 0,
                        teamsGroupId: metaInfo ? metaInfo.teamsGroupId : "",
                        teamsJoinUrl: metaInfo ? metaInfo.teamsJoinUrl : "",
                        isSurveyEnabled: this.isSurveyEnabled,
                        certificateExpiry: this.certificateExpiry ?? 0,
                    };
                    break;
            }
            return metaInfo;
        },

        hasAsPreRequisite: function (anotherModule, ignoreSubLevel) {
            var me = this;
            var isModuleInPreRequisites = function (preRequisiteModules) {
                var result = false, preReq;
                for (var i = 0; i < preRequisiteModules.length; i++) {
                    preReq = preRequisiteModules[i];
                    if (preReq.moduleId === anotherModule.moduleId) {
                        result = true;
                        break;
                    } else if (!ignoreSubLevel) {
                        var subPreReqs = me.getPreRequisitesOfModule(preReq);
                        result = result || isModuleInPreRequisites(subPreReqs);
                        if (result) {
                            break;
                        }
                    }
                }
                return result;
            };

            var r = isModuleInPreRequisites(this.preRequisiteModules);
            return r;
        },

        getCreateMethodName: function () {
            var methodName;
            switch (this.moduleType) {
                case SkillModuleClass.ModuleTypes.SELFPACED:
                    methodName = "api/module/create";
                    break;
                case SkillModuleClass.ModuleTypes.LIVE:
                    methodName = "api/module/createLiveModule";
                    break;
                case SkillModuleClass.ModuleTypes.CLASSROOM:
                    methodName = "api/module/createClassRoomModule";
                    break;
                default:
                    methodName = "";
                    break;
            }
            return methodName;
        },

        consumeCreateMethodResult: function (result) {
            var moduleId;
            switch (this.moduleType) {
                case SkillModuleClass.ModuleTypes.SELFPACED:
                    moduleId = result;
                    this.setModuleId(moduleId);
                    break;
                case SkillModuleClass.ModuleTypes.LIVE:
                    moduleId = result.moduleId, lessonId = result.lessonId;
                    this.setMetaInfo(result.metaInformation);
                    this.setModuleId(moduleId);
                    this.setLessonId(lessonId);
                    break;
                case SkillModuleClass.ModuleTypes.CLASSROOM:
                    moduleId = result;
                    this.setModuleId(moduleId);
                    break;
                default:
                    // Do nothing;
                    break;
            }
        },

        canLearnerAccessActivity: function (activityPosition, activityToCheck, allActivities) {
            var moduleMeta = (this.metaInformation) ? JSON.parse(this.metaInformation) : {};
            if (moduleMeta.maintainSequence) {

                var previousMandatoryActivity,
                    previousActivityIndex,
                    activityIndex = activityPosition - 1;
                var previousUnCompletedMandatoryActivities = [];
                for (var i = activityIndex - 1; i >= 0; i--) {
                    if (allActivities[i].isMandatory && !allActivities[i].isCompleted) {
                        previousMandatoryActivity = allActivities[i];
                        previousActivityIndex = i;
                        previousUnCompletedMandatoryActivities.push(allActivities[i]);
                        break;
                    }
                }
                // show first mandatory activity as active.
                if (previousActivityIndex == undefined)
                    return true;

                // Else previous activity has to be completed for this one to be accessible
                return (previousUnCompletedMandatoryActivities.length === 0);
            } else {
                return true;
            }
        },

        getPreRequisiteModuleIds: function () {
            var preRequisiteModuleIds = this.preRequisiteModules.map(function (module) {
                return module.moduleId;
            });
            return preRequisiteModuleIds;
        },

        getPreRequisiteModuleNames: function () {
            var preRequisiteModuleNames = this.preRequisiteModules.map(function (module) {
                return module.name;
            });
            return preRequisiteModuleNames;
        },

        getEstimatedDurationForAllActivities: function () {
            var duration = 0;
            this.activities.forEach(function (a) {
                duration += a.getAssessedDuration();
            });
            return duration;
        },

        setSurveyId: function (surveyId) {
            this.surveyId = surveyId;
        },

        setEvaluationId: function (evaluationId) {
            this.evaluationId = evaluationId;
        },

        setEvaluationRunId: function (evaluationRunId) {
            this.evaluationRunId = evaluationRunId;
        },

        setEvaluationStatus: function(status) {
            this.evaluationStatus = status;
        },

        setActualSessionDuration: function (actualSessionDuration) {
            this.actualSessionDuration = parseInt(actualSessionDuration);
        },

        canUserEditThisModule: function (userId) {
            var canEdit = true;
            if (this.authorUserId !== 0 && this.authorUserId !== userId && this.isPrivate) {
                canEdit = false;
            }
            return canEdit;
        },

        isCurrentUserIsModuleAuthor: function (userId) {
            return this.authorUserId === userId;
        },

        getDateMomentForOrdering: function () {
            var date = null;
            if (this.moduleType === SkillModuleClass.ModuleTypes.SELFPACED) {
                if (!this.isDraft()) {
                    date = moment(this.moduleDueDate);
                }
            } else if (this.moduleType === SkillModuleClass.ModuleTypes.LIVE) {
                if (!this.isDraft()) {
                    date = moment(this.publishDate);
                } else {
                    if (this.metaInformation) {
                        var meta = JSON.parse(this.metaInformation);
                        if (meta.scheduledDate) {
                            date = moment(meta.scheduledDate);
                        }
                    }
                }
            } else if (this.moduleType === SkillModuleClass.ModuleTypes.CLASSROOM) {
                if (!this.isDraft()) {
                    date = moment(this.publishDate);
                }
            }
            return date;
        },

        isMOOCMOdule: function () {
            return this.moduleType === Skilltron.model.skill.SkillModule.ModuleTypes.MOOC;
        },

        isClassRoomModule: function () {
            return this.moduleType === Skilltron.model.skill.SkillModule.ModuleTypes.CLASSROOM;
        },

        isClassRoomModulePublished: function () {
            return (this.state === Skilltron.model.skill.SkillModule.States.PUBLISHED || this.isClassRoomModuleCompleted());
        },

        isClassRoomModuleCompleted: function () {
            return this.state === Skilltron.model.skill.SkillModule.States.COMPLETED;
        },
        isUserSelfEnrolledToModule: function () {
            return this.enrollmentType === Skilltron.model.skill.SkillModule.ModuleEnrollmentTypes.SELF;
        },
        getLaunchingActivityId: function () {
            return 0;
        },

        getCompetencyLevels: function () {
            return this.allCompetencyLevels;
        },

        getAllUserDefinedFieldsForFilteration: function () { // Implemented as this will be called from Exploration
            return this.discoverabilityData.udfValues || [];
        },

        getAllModuleTagsForFilteration: function () { // Implemented as this will be called from Exploration
            return this.discoverabilityData.moduleTags || [];
        },

        getAssignmentEvaluatorsToExclude: function () {
            var usersToExclude = [];
            var assignmentActivities = this.activities.filter(function (activity) {
                return activity.activityType === Skilltron.model.Activity.ActivityTypes.ASSIGNMENT;
            });
            if (assignmentActivities.length > 0) {
                assignmentActivities.forEach(function (assignment) {
                    assignment.assignmentMetaData = assignment.metaInformation;
                    assignment = new Skilltron.model.assignment.AssignmentActivity(assignment);
                    usersToExclude = usersToExclude.concat(assignment.getAssignmentEvaluators().map(function (evaluatorUserId) {
                        return evaluatorUserId;
                    }));
                }, this);
            }

            usersToExclude = usersToExclude.filter(function (userId, index, array) {
                return array.indexOf(userId) === index;
            });
            return usersToExclude;
        },

        getModuleDatesForFilteration: function () {
            switch (this.moduleType) {
                case SkillModuleClass.ModuleTypes.SELFPACED:
                case SkillModuleClass.ModuleTypes.MOOC:
                    return []; // No date consideration for SP and MOOC
                case SkillModuleClass.ModuleTypes.LIVE:
                    var metaInfo = this.metaInformation;
                    if (metaInfo !== "") {
                        var metaDataInfo = JSON.parse(metaInfo);
                        if (typeof metaDataInfo.scheduledDate !== "undefined") {
                            return metaDataInfo.scheduledDate ? [new Date(metaDataInfo.scheduledDate)] : [];
                        }
                    }
                    return [];
                    break;
                case SkillModuleClass.ModuleTypes.CLASSROOM:
                    var classroomBatchDates = [];
                    this.classRoomBatches.map(function (batch) {
                        if (batch.batchStartDate) { // Since ILT can be date-less
                            classroomBatchDates.push(new Date(batch.batchStartDate));
                        }
                        if (batch.batchEndDate) { // Since ILT can be date-less
                            classroomBatchDates.push(new Date(batch.batchEndDate));
                        }
                    });
                    return classroomBatchDates;
                default:
                    return [];
            }
        },
        getScheduledDate: function () {
            if (!this.metaInformation) {
                return null;
            }
            var moduleMeta = JSON.parse(this.metaInformation);
            return moduleMeta.scheduledDate;
        },
        getSessionDuration: function () {
            if (!this.metaInformation) {
                return null;
            }
            var moduleMeta = JSON.parse(this.metaInformation);
            return moduleMeta.sessionDuration;
        },
        getLiveSessionEndTime: function () {
            if (!this.metaInformation) {
                return null;
            }
            var moduleMeta = JSON.parse(this.metaInformation);
            return moduleMeta.liveSessionEndTime;
        },
        getLearnersCount: function () {
            if (!this.metaInformation) {
                return 0;
            }
            var moduleMeta = JSON.parse(this.metaInformation);
            return moduleMeta.learnerCount;
        },
        isScheduledDateChanged: function (newDataFrom, newDateTo) {
            if (!this.metaInformation) {
                return true;
            }
            var moduleMeta = JSON.parse(this.metaInformation);
            var scheduleDateFrom = moment(moduleMeta.scheduledDate);
            var scheduledDateTo = moment(moduleMeta.scheduledDate).add(moduleMeta.sessionDuration, "minutes");
            return !(moment(newDataFrom).isSame(scheduleDateFrom) && moment(newDateTo).isSame(scheduledDateTo))
        },
        isScheduled: function () {
            if (!this.metaInformation) {
                return false;
            }
            var moduleMeta = JSON.parse(this.metaInformation);
            return moduleMeta.scheduledDate != null;
        },
        isSettingsChanged: function (recordSession, forcefullyTerminateAt, allowGuest, isCertificateAvailable) {
            var isChanged = false;
            if (!this.metaInformation) {
                return true;
            }
            if (this.isMetaDataPropertyChanged("recordSession", recordSession) ||
                this.isMetaDataPropertyChanged("terminateSessionAt", forcefullyTerminateAt) ||
                this.isMetaDataPropertyChanged("allowGuest", allowGuest) ||
                this.isMetaDataPropertyChanged("isCertificateAvailable", isCertificateAvailable)) {
                isChanged = true;
            }

            return isChanged;
        },
        isMetaDataPropertyChanged: function (key, oldValue, isDateTime) {
            var moduleMeta = JSON.parse(this.metaInformation);
            if (isDateTime) {
                var datetimeValueChanged = false;
                if (moduleMeta[key] && oldValue) {
                    datetimeValueChanged = !moment(moduleMeta[key]).isSame(oldValue);
                } else if (moduleMeta[key] != oldValue) {
                    datetimeValueChanged = true;
                }
                return datetimeValueChanged;
            } else if (moduleMeta[key] != oldValue) {
                return true;
            }
            return false;
        },
        isModeratorChanged: function (newModerators) {
            if (!this.metaInformation) {
                return true;
            }
            var isChanged = false;
            var moduleMeta = JSON.parse(this.metaInformation);
            if (moduleMeta.moderators.length !== newModerators.length) {
                isChanged = true;
            } else {
                var newModeratorsSorted = newModerators.sort();
                moduleMeta.moderators.sort().forEach(function (moderator, index) {
                    if (newModeratorsSorted[index] !== moderator) {
                        isChanged = true;
                    }
                });
            }
            return isChanged;
        },
        isPresenterChanged: function (newPresenterId) {
            if (!this.metaInformation) {
                return true;
            }
            var moduleMeta = JSON.parse(this.metaInformation);
            return moduleMeta.sessionPresenterId !== newPresenterId;
        },
        isAVRequiredChanged: function (newValue) {
            if (!this.metaInformation) {
                return true;
            }
            var moduleMeta = JSON.parse(this.metaInformation);
            return moduleMeta.avEnabled !== newValue;
        },
        isDateMonthCovered: function (dateMonthOptions) {
            var moduleDates = this.getModuleDatesForFilteration() || [];
            var isCovered = false;
            for (var i = 0; i < dateMonthOptions.length; i++) {
                var dateMonthOption = dateMonthOptions[i];
                for (var j = 0; j < moduleDates.length; j++) {
                    var moduleDateMonth = moment(moduleDates[j]).format("MMM YYYY");
                    if (dateMonthOption === moduleDateMonth) {
                        isCovered = true;
                    }
                }
                if (isCovered) {
                    break;
                }
            }
            return isCovered;
        },

        getProgramCategories: function () { // Implemented as this will be called from Exploration
            return [];
        },

        isSurveyTaken: function (currentBatchId) {
            var isSurveyTaken = false;
            if (this.audienceMeta !== null && this.audienceMeta !== "") {
                var audienceMeta = JSON.parse(this.audienceMeta);
                if (this.isSelfPaced()) {
                    isSurveyTaken = (typeof audienceMeta.webhookResponse !== "undefined" && audienceMeta.webhookResponse !== null && audienceMeta.webhookResponse !== "");
                } else {
                    if (audienceMeta.batchId === currentBatchId) {
                        isSurveyTaken = (typeof audienceMeta.webhookResponse !== "undefined" && audienceMeta.webhookResponse !== null && audienceMeta.webhookResponse !== "");
                    } else if (audienceMeta.additionalBatches) {
                        var additionalBatchMeta = audienceMeta.additionalBatches.find(function (batch) {
                            return batch.batchId === currentBatchId;
                        });
                        if (additionalBatchMeta) {
                            isSurveyTaken = (typeof additionalBatchMeta.webhookResponse !== "undefined" && additionalBatchMeta.webhookResponse !== null && additionalBatchMeta.webhookResponse !== "");
                        }
                    }
                }
            }
            return isSurveyTaken;
        },
        isSurveyAvailable: function () {
            var metaDataInfo=JSON.parse(this.metaInformation);
             return ((metaDataInfo.isSurveyEnabled === null || metaDataInfo.isSurveyEnabled === true)  && this.evaluationId !==0)
        },
        isCertificateDownloadAllowed: function (certificatePreference) {
            var certificatePreferences = certificatePreference.find(function (certificate) {
                return certificate.moduleType === this.moduleType
            }, this);
            var isTemplatesConfigured = certificatePreferences && certificatePreferences.preferredCertificateDesignIds.length > 0;
            return (this.isCertificateAvailable && (!this.isSurveyAvailable() || this.isSurveyTaken()) && isTemplatesConfigured)
        },
        toRenderCertificateOption: function (certificatePreference) {
            var certificate = certificatePreference.find(function (certificate) {
                return certificate.moduleType === this.moduleType;
            }, this);
            if (certificate && certificate.preferredCertificateDesignIds.length > 0) {
                return true;
            }
            return false;
        },
        isGoOneModule: function () {
            var isGoOneModule = false;
            if (this.providerMeta !== null && this.providerMeta !== "") {
                var providerMetaObject = JSON.parse(this.providerMeta);
                isGoOneModule = providerMetaObject.isGoOneModule === true;
            }
            return isGoOneModule;
        },
        isCreatorEconomyModule: function () {
            return this.moduleCourseType === Skilltron.model.MOOCPartners.Partners.CREATORECONOMY;
        },
        getGoOneProviderImage: function () {
            var imageUrl = null;
            if (this.providerMeta !== null && this.providerMeta !== "") {
                var providerMetaObject = JSON.parse(this.providerMeta);
                imageUrl = providerMetaObject.imageUrl;
            }
            return imageUrl;
        },

        isArtifact: function () {
            return this.moduleType === SkillModuleClass.ModuleTypes.ARTIFACT;
        },

        isOJT: function() {
            return this.moduleType === SkillModuleClass.ModuleTypes.OJT;
        },

        isNominationModule: function () {
            if (this.batchInfo) {
                var batchMetaString = this.batchInfo.batchMetaData.toString();
                if (batchMetaString) {
                    var batchMeta = JSON.parse(batchMetaString);
                    return batchMeta.isNominationBatch;
                }
            }
            return false
        },

        isNotValidModuleProviderId: function () {
            return this.lessonId === 0 && !this.providerMeetingId
        },

        isLiveModulePrepareApplicable: function () {
            return this.lessonId > 0
        },

        isMobileCompatible: function () {
            if (!this.metaInformation) {
                return true;
            }
            var meta = JSON.parse(this.metaInformation);
            if (typeof meta.isMobileCompatible === "undefined") {
                return true;
            } else {
                return meta.isMobileCompatible === true;
            }
        },

        /*Check whether any learner has started consuming the module->activity*/
        isAnyModuleActivityConsumed: function() {
            if(this.activities.length > 0)
                return this.activities.some((activity)=>activity.isConsumed);
            return false;
        },

        // Versioning helper methods
        setVersionList (versionList) {
            this.versionList = versionList;
        },

        isVersionedModule: function() {
            return this.isSelfPaced() && this.isVersionEnabled;
        },

        getVersionListCount() {
            return this.versionList?.length || 0;
        },

        getSortedVersionList() {
            return this.versionList
                ?.slice()
                ?.sort((a, b) => {
                    return a.versionNumber - b.versionNumber
                }) || [];
        },

        getLatestVersion() {
            return this.getSortedVersionList()?.pop() || {};
        },

        isLatestVersionModule() {
            return this.versionDetail?.moduleId === this.getLatestVersion()?.moduleId || false;
        },

        getSecondLatestVersion() {
            const sortedList = this.getSortedVersionList();
            return sortedList?.slice(0, sortedList.length - 1)?.pop() || {};
        },

        isSecondLatestVersionModule() {
            return this.moduleId === this.getSecondLatestVersion()?.moduleId || false;
        },

        updateModuleStateForVersion(moduleStateToUpdate) {
            this.versionDetail.versionModuleState = moduleStateToUpdate;
            const versionToUpdate = this.versionList?.find((version) => version?.moduleId === this.versionDetail?.moduleId);
            if(typeof versionToUpdate !== "undefined") {
                versionToUpdate.versionModuleState = moduleStateToUpdate
            }
            this.updateLatestVersionId(this.versionDetail.moduleId);
        },

        updateLatestVersionId(moduleId=0) {
            this.latestVersionId = moduleId;
        },

        getNewVersionNumber() {
            return this.getVersionListCount() + 1;
        },

        isVersionLimitReached(user = {}) {
            const allowedCount = user.getPlatformModuleConfiguration().getAllowedVersionCount();
            const versionCreatedCount = this.getVersionListCount();
            return versionCreatedCount >= allowedCount;
        },

        getCurrentVersionNumber() {
            return this.versionDetail?.versionNumber || 1.0;
        }

    });


    //// STATIC METHODS

    SkillModuleClass.getModuleTypesAndNames = function () {
        return [
            {
                moduleType: SkillModuleClass.ModuleTypes.SELFPACED,
                pluralTypeName: S.getLocaleText("skillDetailedView.moduletypes.selfpaced_n"),
                typeName: S.getLocaleText("skillDetailedView.moduletypes.selfpaced"),
                typeIcon: "icon-self-paced",
                corpModuleTypeIcon: "corp-sp-module-icon",
                defaultImagePlaceHolder:
                    "https://disprzblobindia.blob.core.windows.net/skilltronassetspublic/Images/SelfpacedModulePoster.jpg",
                corpModuleTypeIcon18: "corp-sp-module-icon-18",
                tagCls: "selfpaced-tag-color"
            },
            {
                moduleType: SkillModuleClass.ModuleTypes.LIVE,
                pluralTypeName: S.getLocaleText("skillDetailedView.moduletypes.live_n"),
                typeName: S.getLocaleText("skillDetailedView.moduletypes.live"),
                typeIcon: "icon-live-interaction",
                corpModuleTypeIcon: "corp-live-module-icon",
                defaultImagePlaceHolder:
                    "https://disprzblobindia.blob.core.windows.net/skilltronassetspublic/Images/LiveModulePoster.jpg",
                corpModuleTypeIcon18: "corp-live-module-icon-18",
                tagCls: "live-tag-color"
            },
            {
                moduleType: SkillModuleClass.ModuleTypes.MOOC,
                pluralTypeName: S.getLocaleText("skillDetailedView.moduletypes.moocModule_n"),
                typeName: S.getLocaleText("skillDetailedView.moduletypes.moocModule"),
                typeIcon: "icon-mooc",
                corpModuleTypeIcon: "corp-mooc-module-icon",
                defaultImagePlaceHolder:
                    "https://disprzblobindia.blob.core.windows.net/skilltronassetspublic/Images/MoocModulePoster.png",
                corpModuleTypeIcon18: "corp-mooc-module-icon-18",
                tagCls: "mooc-tag-color",
            },
            {
                moduleType: SkillModuleClass.ModuleTypes.CLASSROOM,
                pluralTypeName: S.getLocaleText("skillDetailedView.moduletypes.classroom_n"),
                typeName: S.getLocaleText("skillDetailedView.moduletypes.classroom"),
                typeIcon: "icon-whiteboard",
                corpModuleTypeIcon: "corp-cr-module-icon",
                defaultImagePlaceHolder:
                    "https://disprzblobindia.blob.core.windows.net/skilltronassetspublic/Images/ClassroomModulePoster.jpg",
                corpModuleTypeIcon18: "corp-cr-module-icon-18",
                tagCls: "class-tag-color"
            },
            {
                moduleType: SkillModuleClass.ModuleTypes.ARTIFACT,
                pluralTypeName: S.getLocaleText("skillDetailedView.moduletypes.artifact_n"),
                typeName: S.getLocaleText("skillDetailedView.moduletypes.artifact"),
                typeIcon: "icon-mooc",
                corpModuleTypeIcon: "corp-mooc-module-icon",
                defaultImagePlaceHolder:
                    "https://disprzblobindia.blob.core.windows.net/skilltronassetspublic/Images/MoocModulePoster.png",
                corpModuleTypeIcon18: "corp-mooc-module-icon-18",
                tagCls: "artifact-tag-color"
            },
            {
                moduleType: SkillModuleClass.ModuleTypes.OJT,
                pluralTypeName: S.getLocaleText("microExperiences.supervisedOjt_n"),
                typeName: S.getLocaleText("microExperiences.supervisedOjt"),
                typeIcon: "",
                corpModuleTypeIcon: "corp-ojt-icon",
                defaultImagePlaceHolder:
                    "https://disprzblobindia.blob.core.windows.net/skilltronassetspublic/Images/MoocModulePoster.png",
                corpModuleTypeIcon18: "corp-mooc-module-icon-18",
                tagCls: "ojt-tag-color"
            }
        ];
    };

    SkillModuleClass.getModuleTypeName = function (moduleTypeId) {
        var moduleTypesInfo = SkillModuleClass.getModuleTypesAndNames();
        return (moduleTypesInfo
            .filter(function (moduleInfo) {
                return moduleInfo.moduleType === moduleTypeId
            }).pop() || {})["typeName"];
    };

    SkillModuleClass.getCertificateContextAndNames = function () {
        return [
            {
                moduleType: SkillModuleClass.CertificateContextTypes.SELFPACED,
                pluralTypeName: S.getLocaleText("skillDetailedView.moduletypes.selfpaced_n"),
                typeName: S.getLocaleText("skillDetailedView.moduletypes.selfpaced")
            },
            {
                moduleType: SkillModuleClass.CertificateContextTypes.LIVE,
                pluralTypeName: S.getLocaleText("skillDetailedView.moduletypes.live_n"),
                typeName: S.getLocaleText("skillDetailedView.moduletypes.live")
            },
            {
                moduleType: SkillModuleClass.CertificateContextTypes.MOOC,
                pluralTypeName: S.getLocaleText("skillDetailedView.moduletypes.moocModule_n"),
                typeName: S.getLocaleText("skillDetailedView.moduletypes.moocModule")
            },
            {
                moduleType: SkillModuleClass.CertificateContextTypes.CLASSROOM,
                pluralTypeName: S.getLocaleText("skillDetailedView.moduletypes.classroom_n"),
                typeName: S.getLocaleText("skillDetailedView.moduletypes.classroom")
            },
            {
                moduleType: SkillModuleClass.CertificateContextTypes.ARTIFACT,
                pluralTypeName: S.getLocaleText("skillDetailedView.moduletypes.artifact_n"),
                typeName: S.getLocaleText("skillDetailedView.moduletypes.artifact")
            },
            {
                moduleType: SkillModuleClass.CertificateContextTypes.JOURNEY,
                pluralTypeName: S.getLocaleText("common.journeys"),
                typeName: S.getLocaleText("common.journey")
            }
        ];
    };

    SkillModuleClass.getEnrollmentTypeDescription = function (enrollmentType) {
        switch (enrollmentType) {
            case Skilltron.model.skill.SkillModule.ModuleEnrollmentTypes.PUSH:
                return S.getLocaleText("skillDetailedView.moduleEnrollmentTypes.pushEnrollment");
            case Skilltron.model.skill.SkillModule.ModuleEnrollmentTypes.SELF:
                return S.getLocaleText("skillDetailedView.moduleEnrollmentTypes.selfEnrollment");
            case Skilltron.model.skill.SkillModule.ModuleEnrollmentTypes.Manager:
                return S.getLocaleText("skillDetailedView.moduleEnrollmentTypes.managerEnrolled");
        }
        return;
    };

    SkillModuleClass.getLoadingStateMockData = function () {

        var moduleItems = [];
        for (var i = 0; i < 6; i++) {
            moduleItems.push(new SkillModuleClass({
                "moduleId": S.generateRandomNumber(5, true),
                "lessonId": S.generateRandomNumber(3, true),
                "estimatedTime": S.generateRandomNumber(3),
                "authorUserId": S.generateRandomNumber(3, true),
                "authorName": S.generateRandomNumber(10),
                "name": S.generateRandomNumber(9),
                "description": S.generateRandomNumber(6),
                "activityCount": 0,
                "skillId": S.generateRandomNumber(3, true),
                "skillName": S.generateRandomNumber(10),
                "completedLearnersCount": 0,
                "allLearnersCount": 0,
                "attendeesCount": 0,
                "moocPartnerId": S.generateRandomNumber(2, true)
            }));
        }

        return {recommendedModules: moduleItems};
    };

    SkillModuleClass.getEncodedMetaForModuleUrl = function (metaObject) {
        var stringified = JSON.stringify(metaObject);
        return btoa(encodeURIComponent(stringified));
    };

    SkillModuleClass.getDecodedMetaForModuleUrl = function (metaString) {
        var decoded = decodeURIComponent(atob(metaString));
        return JSON.parse(decoded);
    };

    SkillModuleClass.getDefaultSelfPacedModuleAudiencePublishOption = function () {
        return 0;
    };

    SkillModuleClass.getDefaultSortForToDoList = function (user) {
        const sortBy = user.getDefaultMyToDoSortBy();
        const orderBy = user.getDefaultMyToDoSortOrder();
        let label = '';
        let value = sortBy;
        switch (sortBy) {
            case "enrollmentDate":
                const enrollmentDateLabel = S.getLocaleText("todoList.sortOptions.enrollmentDateSort")
                if (orderBy === 'Desc') {
                    label = `${enrollmentDateLabel} - ${S.getLocaleText("todoList.sortOptions.descending")}`;
                    value = `${sortBy}${orderBy}`
                } else {
                    label = `${enrollmentDateLabel} - ${S.getLocaleText("todoList.sortOptions.ascending")}`;
                }
                break;
            case "dueDate":
                const dueDateLabel = S.getLocaleText("todoList.sortOptions.dueDateSort")
                if (orderBy === "Desc") {
                    label = `${dueDateLabel} - ${S.getLocaleText("todoList.sortOptions.descending")}`;
                    value = `${sortBy}${orderBy}`
                } else {
                    label = `${dueDateLabel} - ${S.getLocaleText("todoList.sortOptions.ascending")}`;
                }
                break;
            case "recentlyAccessed":
                label = S.getLocaleText("todoList.sortOptions.recentlyAccessed");
                break;
        }
        return {
            label,
            value
        };
    };

    //// ENUMs

    SkillModuleClass.ModuleTypes = {
        SELFPACED: 1,
        LIVE: 2,
        MOOC: 3,
        CLASSROOM: 4,
        ARTIFACT: 5,
        OJT: 8
    };

    SkillModuleClass.ApprovalEntityTypeForModule = {
        SELFPACED: "SELF_PACED_MODULE",
        MOOC: "MOOC_MODULE",
        LIVE: "LIVE_MODULE",
        CLASSROOM: "ILT"
    }

    SkillModuleClass.UserEventLoggerItemType = {
        MODULE: "module",
        ARTIFACT: "artifact"
    };

    SkillModuleClass.CertificateContextTypes = {
        SELFPACED: 1,
        LIVE: 2,
        MOOC: 3,
        CLASSROOM: 4,
        ARTIFACT: 5,
        JOURNEY: 100 // For Certificate purpose
    };

    SkillModuleClass.States = {
        DRAFT: 1,
        PUBLISHED: 2,
        REOPENED: 3,
        REPUBLISHED: 4,
        COMPLETED: 3, // This state is applicable for only Classroom module
        CANCELLED: 4  // This state is applicable for only Classroom module
    };

    SkillModuleClass.ModuleEnrollmentTypes = {
        PUSH: 1,
        SELF: 2,
        Manager: 3
    };

    SkillModuleClass.LiveEntityType = {
        GAMEINAR: 2,
        ILT: 1
    };

    SkillModuleClass.ParticipantMode = {
        CONFIRMED: 1,
        WAITING: 2,
        NOTENROLLED: 3
    };

    SkillModuleClass.TargetAudienceOptions = {
        SELF_ONLY: 1,
        PUSH_ONLY: 2,
        BOTH: 3
    };

    SkillModuleClass.venueList = [];

    SkillModuleClass.getModuleTypeOptionsForReporting = function (canIncludeArtifact) {
        var moduleTypeOptions = [];
        SkillModuleClass.getModuleTypesAndNames().forEach(function (module) {
            if (module.moduleType !== SkillModuleClass.ModuleTypes.ARTIFACT) {
                moduleTypeOptions.push({
                    label: module.typeName,
                    value: module.moduleType
                });
            } else if (module.moduleType === SkillModuleClass.ModuleTypes.ARTIFACT && canIncludeArtifact === true) {
                moduleTypeOptions.push({
                    label: module.typeName,
                    value: module.moduleType
                });
            }
        });
        return moduleTypeOptions;
    };


    SkillModuleClass.getCategoryNameForLogging = function (categoryId) {
        var categoryName = "";
        switch (categoryId) {
            case Skilltron.model.RecommendationCategories.BASED_ON_YOUR_SEARCH:
                categoryName = "search";
                break
            case Skilltron.model.RecommendationCategories.BASED_ON_YOUR_LIKES:
                categoryName = "likes";
                break
            case Skilltron.model.RecommendationCategories.BASED_ON_UDF:
                categoryName = "udf";
                break
            case Skilltron.model.RecommendationCategories.BASED_ON_SKILLS:
                categoryName = "skills";
                break
            case Skilltron.model.RecommendationCategories.BASED_ON_MANAGER_LIKES:
                categoryName = "managerlikes";
                break
            case Skilltron.model.RecommendationCategories.BASED_ON_NEWLY_ADDED_TO_SKILLS:
                categoryName = "newlyadded";
                break
            case Skilltron.model.RecommendationCategories.BASED_ON_SKILL_GAP:
                categoryName = "skillGap";
                break
        }
        return categoryName;
    }

    SkillModuleClass.getModuleState = function (module, user) {
        var moduleState = SkillModuleClass.moduleStatesFilterTypes.NOT_STARTED;
        if (module.isSelfPaced()) {
            if (!module.isComplete) {
                moduleState = SkillModuleClass.moduleStatesFilterTypes.NOT_STARTED;
                if (module.completionPercentage > 0) {
                    moduleState = SkillModuleClass.moduleStatesFilterTypes.IN_PROGRESS;
                } else if ((module.activityCount > 0) && module.completionPercentage === 100) {
                    moduleState = SkillModuleClass.moduleStatesFilterTypes.COMPLETED;
                }
            } else {
                moduleState = SkillModuleClass.moduleStatesFilterTypes.COMPLETED;
            }
        } else if (module.isClassRoomModule()) {
            if (module.isInWaitlist) {
                moduleState = SkillModuleClass.moduleStatesFilterTypes.NOT_STARTED;
            } else {
                var isPresent = SkillModuleClass.isUserPresentInModule(module, user);
                metaInformation = JSON.parse(module.metaInformation);
                if (module.batchInfo && module.batchInfo.batchStatus === SkillModuleClass.States.COMPLETED) {
                    var audienceMeta = (module.audienceMeta) ? JSON.parse(module.audienceMeta) : "";
                    if ((typeof audienceMeta.webhookResponse === "undefined" || audienceMeta.webhookResponse === null || audienceMeta.webhookResponse === "") && isPresent && metaInformation.surveyId !== "") {
                        moduleState = SkillModuleClass.moduleStatesFilterTypes.COMPLETED;
                    } else {
                        if (!isPresent && module.batchInfo.batchStatus === SkillModuleClass.States.COMPLETED) {
                            moduleState = SkillModuleClass.moduleStatesFilterTypes.NOT_STARTED;
                        } else if (module.batchInfo.batchStatus === SkillModuleClass.States.COMPLETED) {
                            moduleState = SkillModuleClass.moduleStatesFilterTypes.COMPLETED;
                        }
                    }
                }
            }
        } else if (module.isMOOCMOdule()) {
            if (module.isComplete) {
                moduleState = SkillModuleClass.moduleStatesFilterTypes.COMPLETED;
            } else if (module.completionPercentage > 0) {
                moduleState = SkillModuleClass.moduleStatesFilterTypes.IN_PROGRESS;
            } else {
                moduleState = SkillModuleClass.moduleStatesFilterTypes.NOT_STARTED;
            }
        } else if (module.isArtifact()) {
            if (module.isComplete) {
                moduleState = SkillModuleClass.moduleStatesFilterTypes.COMPLETED;
            } else {
                moduleState = SkillModuleClass.moduleStatesFilterTypes.NOT_STARTED;
            }
        }
        return moduleState;
    };

    SkillModuleClass.isUserPresentInModule = function (moduleData, user) {
        var isPresent = false;
        var isSessionAttendanceImportant = user.isAllSessionsAttendanceImportant();
        if (moduleData.participationLog) {
            var participationLog = JSON.parse(moduleData.participationLog);
            if (participationLog && participationLog.sessionParticipationLog && participationLog.sessionParticipationLog.length > 0) {
                var presentSessions = participationLog.sessionParticipationLog.filter(function (log) {
                    return log.attendance === Skilltron.model.skill.ClassRoomParticipant.AttendanceStatus.PRESENT;
                });
                if (isSessionAttendanceImportant) {
                    isPresent = presentSessions.length === participationLog.sessionParticipationLog.length;
                } else {
                    isPresent = (presentSessions.length > 0);
                }
            } else {
                isPresent = (participationLog && participationLog.attendance === Skilltron.model.skill.ClassRoomParticipant.AttendanceStatus.PRESENT);
            }
        }
        return isPresent;
    };

    SkillModuleClass.getRemainingDaysTextForRetirement = function (moduleData) {
        const removedOnDate = new Date(moduleData.removedOn);
        const currentDate = new Date();
        const timeDifference = removedOnDate.getTime() - currentDate.getTime();
        const daysDifference = Math.floor(timeDifference / (1000 * 60 * 60 * 24));
        if( timeDifference > 0 ) {
            return S.getLocaleText("moduleExploration.itemView.retiringInNDays").format(daysDifference + 1)
        }
        return S.getLocaleText("moduleExploration.itemView.retired")
    };

    SkillModuleClass.moduleStatesFilterTypes = {
        NOT_STARTED: 1,
        IN_PROGRESS: 2,
        COMPLETED: 3
    };

    SkillModuleClass.eSignatureState = {
        NOT_STARTED : 1,
        IN_PROGRESS :2,
        COMPLETED:3,
        NO_CHANGE:4
    }


    return SkillModuleClass;
})();

module.exports = Skilltron.model.skill.SkillModule;
