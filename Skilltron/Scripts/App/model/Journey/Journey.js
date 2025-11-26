Utils.namespace("Skilltron.model");

Skilltron.model.Journey = (function () {
    var JourneyClass = function (journeyData) {
        journeyData = journeyData || {};
        this.journeyId = journeyData.journeyId || 0;
        this.name = journeyData.journeyName || "";
        this.description = journeyData.journeyDescription || "";
        this.journeyType = journeyData.journeyType || JourneyClass.JourneyType.NORMAL;
        this.status = journeyData.status || JourneyClass.Status.DRAFT;
        this.journeyStatus = journeyData.journeyStatus || JourneyClass.JourneyStatus.NOT_STARTED;
        this.createdBy = journeyData.createdBy || '';
        this.durationDays = journeyData.journeyDays || 1;
        this.managerComments = [];
        this.initManagerComments(journeyData.managerComments);
        this.journeyElements = this.initModules(journeyData.moduleCollection || []);
        this.elementsCount = journeyData.elementsCount || 0;
        this.moduleCount = journeyData.moduleCount || 0; // only used in journey listing
        this.learnerName = journeyData.learnerName || "";
        this.journeyMetaData = journeyData.journeyMetaData || "";
        this.isIdap = journeyData.isIdap || false;
        this.isReadOnly = journeyData.isReadOnly || false;
        this.isPushedJourney = journeyData.isPushedJourney || false;
        this.assignmentType = journeyData.assignmentType || JourneyClass.AssignmentTypes.AS_I_LEARN;
        this.assignmentFlow = journeyData.assignmentFlow || JourneyClass.AssignmentFlows.FLEXIBLE;
        this.usersCount = journeyData.usersCount || 0;
        this.completedUserCount = journeyData.completedUserCount || 0;
        this.currentUserCompletion = journeyData.currentUserCompletion || 0;
        this.averageJourneyCompletion = journeyData.averageJourneyCompletion || 0;
        this.journeyModuleImages = journeyData.journeyModuleImages || []; // 4 Module images for the journey - { moduleType, moduleImageUrl}
        this.personalizedLearningItems = journeyData.personalizedLearningItems || {};
        this.isSelfEnrollmentAllowed = journeyData.isSelfEnrollmentAllowed || false;
        this.targetAudienceFor = journeyData.targetAudienceFor || 0;
        this.surveyId = journeyData.surveyId || "";
        this.evaluationId =  0;
        this.evaluationRunId = 0;

        this.isAllUsersSelected = journeyData.isAllUsersSelected || true;
        this.defaultSkillMappingId = journeyData.defaultSkillMappingId || null;
        this.isPublished = journeyData.isPublished || false;
        this.includeClientModules = journeyData.includeClientModules || true;
        this.publishedOn = journeyData.publishedOn || null;
        this.completedOn = journeyData.completedOn || null;

        // Learner metadata
        this.journeyUserMetaData = journeyData.journeyUserMetaData || "";
        this.userSurveyUrl = journeyData.userSurveyUrl || "";
        this.syncedToEvaluations = journeyData.syncedToEvaluations;
        this.selectedCertificateDesign = journeyData.selectedCertificateDesign || 0;
        this.isSurveyDisabled = journeyData.isSurveyDisabled || true;
        this.isCertificateAvailable = (typeof journeyData.isCertificateAvailable !== "undefined" && journeyData.isCertificateAvailable !== false);
        this.init();

        this.scorecardId = journeyData.scorecardId || 0;
        this.scorecardMetaData = journeyData.scorecardMetaData || null;
        this.points = journeyData.points || null;
        this.canUpdatePoints = journeyData.canUpdatePoints || false;
        this.isCompletedUserExists = journeyData.isCompletedUserExists || false;
    };

    Utils.extend(JourneyClass.prototype, {

        init: function () {
            var metaInfo = this.journeyMetaData;
            if (metaInfo !== "") {
                try {
                    var metaDataInfo = JSON.parse(metaInfo);
                    if (typeof metaDataInfo.isIdap !== "undefined") {
                        this.isIdap = metaDataInfo.isIdap;
                    }
                    if (typeof metaDataInfo.isPushedJourney !== "undefined") {
                        this.isPushedJourney = metaDataInfo.isPushedJourney;
                    }
                    if (typeof metaDataInfo.assignmentType !== "undefined") {
                        this.assignmentType = metaDataInfo.assignmentType;
                    } else if(this.journeyType === JourneyClass.JourneyType.PERSONALIZED) {
                        this.assignmentType = JourneyClass.AssignmentTypes.AS_I_LEARN
                    }
                    if (typeof metaDataInfo.assignmentFlow !== "undefined") {
                        this.assignmentFlow = metaDataInfo.assignmentFlow;
                    }
                    if (typeof metaDataInfo.isAllUsersSelected !== "undefined") {
                        this.isAllUsersSelected = metaDataInfo.isAllUsersSelected;
                    }
                    if (typeof metaDataInfo.isPublished!== "undefined") {
                        this.isPublished = metaDataInfo.isPublished;
                    }
                    if (typeof metaDataInfo.surveyId !== "undefined") {
                        this.surveyId = metaDataInfo.surveyId;
                    }
                    if (typeof  metaDataInfo.syncedToEvaluations !== "undefined") {
                        this.syncedToEvaluations = metaDataInfo.syncedToEvaluations;
                    }
                    if (typeof metaDataInfo.isCertificateAvailable !== "undefined") {
                        this.isCertificateAvailable = metaDataInfo.isCertificateAvailable;
                    }
                    if (typeof  metaDataInfo.selectedCertificateDesign !== "undefined") {
                        this.selectedCertificateDesign = metaDataInfo.selectedCertificateDesign;
                    }
                    if(typeof metaDataInfo.includeClientModules !== "undefined") {
                        this.includeClientModules = metaDataInfo.includeClientModules;
                    }
                    if(typeof metaDataInfo.publishedOn !== "undefined") {
                        this.publishedOn = metaDataInfo.publishedOn;
                    }
                    if(typeof metaDataInfo.targetAudienceFor !== "undefined") {
                        this.targetAudienceFor = metaDataInfo.targetAudienceFor;
                    }
                    if(typeof metaDataInfo.isSurveyDisabled !== "undefined"){
                        this.isSurveyDisabled = metaDataInfo.isSurveyDisabled;
                    }
                    this.certificateExpiry = (typeof metaDataInfo.certificateExpiry !== "undefined") 
                    ? metaDataInfo.certificateExpiry 
                    : 0;
                } catch (error) {
                    this.isIdap = true;
                }
            }
        },

        setScoreCardId: function(scorecardId){
            this.scorecardId = scorecardId;
        },

        setScoreCardMeta: function(scorecardMetaData){
            this.scorecardMetaData = scorecardMetaData
        },

        setSurveyId: function (surveyId) {
            this.surveyId = surveyId;
        },

        getJourneyMetaData: function () {
            return {
                isPushedJourney: true,
                assignmentType: this.assignmentType,
                assignmentFlow: this.assignmentFlow,
                isCertificateAvailable: this.isCertificateAvailable,
                selectedCertificateDesign: this.selectedCertificateDesign,
                surveyId: this.surveyId,
                syncedToEvaluations: this.syncedToEvaluations,
                includeClientModules: this.includeClientModules,
                isPublished: this.isPublished,
                isAllUsersSelected: this.isAllUsersSelected,
                publishedOn: this.publishedOn,
                targetAudienceFor: this.targetAudienceFor,
                isSurveyDisabled: this.isSurveyDisabled,
                certificateExpiry: this.certificateExpiry
            };
        },

        setJourneyMetaData: function () {
            this.journeyMetaData = JSON.stringify(this.getJourneyMetaData());
        },

        isNew: function () {
            return this.journeyId === 0;
        },

        setJourneyId: function (journeyId) {
            this.journeyId = journeyId;
        },

        setCreatedBy: function (createdBy) {
            this.createdBy = createdBy
        },

        setName: function (name) {
            this.name = name;
        },

        getName: function () {
            return this.name;
        },

        setDescription: function (description) {
            this.description = description;
        },

        getDescription: function () {
            return this.description;
        },

        getDurationDays: function () {
            return this.durationDays;
        },

        setDurationDays: function (value) {
            this.durationDays = value;
        },

        setUserJourneyMetaData: function (value) {
            this.journeyUserMetaData = value;
        },

        initModules: function (moduleCollection) {
            return moduleCollection.map(function (item) {
                return new Skilltron.model.JourneyModule(item);
            });
        },

        initManagerComments: function (managerComments) {
            if (managerComments) {
                this.managerComments = managerComments.reverse();
            }
        },
        getLearnerMessageForResubmission: function () {
            var learnerMessage = this.managerComments.find(function (commentItem) {
                return (commentItem.isLearner);
            });
            if (learnerMessage) {
                return learnerMessage.comments;
            }
            return "";
        },

        canRenderSurvey: function () {
            const submittedSurveys = JSON.parse(sessionStorage.getItem('submittedSurveys') || '[]');
            const alreadySubmitted = submittedSurveys.includes(this.surveyId);
            const isAvailable = this.evaluationId > 0 && !this.isSurveyDisabled;

            return isAvailable && !alreadySubmitted;
        },

        onSubmittingApproval: function () {
            this.status = JourneyClass.Status.SUBMITTED;
        },

        canEditJourney: function () {
            return (this.status === JourneyClass.Status.DRAFT || this.status === JourneyClass.Status.REOPENED ||
                this.status === JourneyClass.Status.REJECTED);
        },

        isJourneyApproved: function () {
            return (this.status === JourneyClass.Status.APPROVED);
        },

        reopenApprovedJourney: function () {
            this.status = JourneyClass.Status.REOPENED;
        },

        isJourneyReopened: function () {
            return (this.status === JourneyClass.Status.REOPENED);
        },

        isJourneySubmittedForApproval: function () {
            return (this.status === JourneyClass.Status.SUBMITTED || this.status === JourneyClass.Status.RESUBMITTED);
        },

        isJourneyReSubmitted: function () {
            return (this.status === JourneyClass.Status.RESUBMITTED);
        },

        isJourneyRejected: function () {
            return (this.status === JourneyClass.Status.REJECTED);
        },

        setJourneyStatus: function (value) {
            this.status = value;
        },

        setIsCertificateAvailable: function (state) {
            this.isCertificateAvailable = state;
        },

        setSelectedCertificate: function (state) {
            this.selectedCertificateDesign = state;
        },

        getJourneyStatus: function () {
            return this.status;
        },

        setEvaluationId:  function(evaluationId){
            this.evaluationId =  evaluationId ?? 0;
        },

        setEvaluationRunId:  function(evaluationRunId){
            this.evaluationRunId =  evaluationRunId ?? 0;
        },

        setCertificateExpiry: function(certificateExpiry) {
            this.certificateExpiry = certificateExpiry ?? 0;
        },

        isUnSyncedTypeFormSurvey: function () {
            return (typeof this.surveyId !== "undefined" && this.surveyId !== null && this.surveyId !== "") && !this.syncedToEvaluations;
        },

        getStatusText: function () {
            var toReturn = "";
            switch (this.status) {
                case JourneyClass.Status.DRAFT:
                    toReturn = "DRAFT";
                    break;
                case JourneyClass.Status.SUBMITTED:
                    toReturn = "AWAITING APPROVAL";
                    break;
                case JourneyClass.Status.APPROVED:
                    toReturn = "APPROVED";
                    break;
                case JourneyClass.Status.REJECTED:
                    toReturn = "NOT APPROVED";
                    break;
                case JourneyClass.Status.STARTED:
                    toReturn = "STARTED";
                    break;
                case JourneyClass.Status.COMPLETED:
                    toReturn = "COMPLETED";
                    break;
                case JourneyClass.Status.RESUBMITTED:
                    toReturn = "RESUBMITTED";
                    break;
                case JourneyClass.Status.REOPENED:
                    toReturn = "REOPENED";
                    break;
            }
            return toReturn;
        },


        isAdaptiveJourney: function () {
            return this.journeyType === JourneyClass.JourneyType.PERSONALIZED
        },

        isRigidJourney: function () {
            return this.assignmentFlow === JourneyClass.AssignmentFlows.RIGID;
        },

        isFlexibleJourney: function () {
            return this.assignmentFlow === JourneyClass.AssignmentFlows.FLEXIBLE;
        },

        isDripJourney: function () {
            return this.assignmentFlow === JourneyClass.AssignmentFlows.DRIP;
        },

        getTagForJourneyType: function () {
    
            if(this.journeyType === JourneyClass.JourneyType.PERSONALIZED) 
                return S.getLocaleText("skillDetailedView.journey.journeyTypes.personalized");
            if(this.assignmentFlow === JourneyClass.AssignmentFlows.FLEXIBLE)
                return `${S.getLocaleText("skillDetailedView.journey.journeyTypes.standard")} -> ${S.getLocaleText("skillDetailedView.journey.journeyTypes.flexible")}`;
            if(this.assignmentFlow === JourneyClass.AssignmentFlows.RIGID)
                return `${S.getLocaleText("skillDetailedView.journey.journeyTypes.standard")} -> ${S.getLocaleText("skillDetailedView.journey.journeyTypes.rigid")}`;
            if(this.assignmentFlow === JourneyClass.AssignmentFlows.DRIP)
                return `${S.getLocaleText("skillDetailedView.journey.journeyTypes.standard")} -> ${S.getLocaleText("skillDetailedView.journey.journeyTypes.drip")}`;
        },

        toAssignModulesAsNeeded: function () {
            return this.assignmentType === JourneyClass.AssignmentTypes.AS_I_LEARN;
        },

        toRenderCertificateOption: function (certificatePreference) {
            var certificate = certificatePreference.find(function (certificate) {
                return certificate.moduleType === Skilltron.model.skill.SkillModule.CertificateContextTypes.JOURNEY;
            }, this);
            if (certificate && certificate.preferredCertificateDesignIds.length > 0) {
                return true;
            }
            return false;
        },

        isDraft: function(){
            return !this.isPublished;
        },

        toAssignModulesAtOnce: function () {
            return this.assignmentType === JourneyClass.AssignmentTypes.ALL_AT_ONCE;
        },

        getCycleForJourney: function (duration) {
            var bikes = [{
                svg : <g id="cycle" transform={"scale(0.7,0.7) translate(-117,-100)"} ><defs><style></style></defs><path fill="#bd2e7a" d="M52.553,37.96,35.822,29.851s-5.256-1.241-5.584-.913c-.184.186,1.789,3.972,1.789,3.972l20.551,6.844Z"/><path fill="#b3b3b3" d="M21.361,75.757,16.888,84l9.828,4.1L17.8,96.013l-3.734-9.3s-3.135,7.68-3.241,7.68-7.292-6.3-7.292-6.3l10.6-4.659-1.9-9.617Z"/><path d="M1,84.423A14.607,14.607,0,0,0,15.373,99.254a14.838,14.838,0,0,0,0-29.662A14.607,14.607,0,0,0,1,84.423Zm4.72-.211a9.336,9.336,0,1,1,9.336,9.335A9.335,9.335,0,0,1,5.72,84.212Z"/><circle fill="#6a6d70" cx="15.056" cy="84.212" r="3.884"/><polygon fill="#661d17" points="76.478 65.211 78.732 69.264 71.663 74.571 69.338 72.739 76.478 65.211"/><polygon fill="#bd2e7a" points="33.923 76.685 16.45 84.858 14.853 82.509 25.093 66.211 33.923 76.685"/><polygon fill="#423e3d" points="15.373 82.791 12.387 82.885 12.387 83.754 15.253 84.212 15.373 82.791"/><path fill="#423e3d" d="M44.163,83.5s-6.717,3.9-7.328,4.039-22.31-1.174-22.31-1.174V79.785L31.95,78.8Z"/><path fill="#99908d" d="M14.525,80.569s11.871-.091,12.787.3a17.39,17.39,0,0,1,3.03,2.537l-15.817.563Z"/><path d="M33.641,84.858A38.035,38.035,0,0,0,5.929,63.345c2.818-2.724,11.93-2.469,18.037,1.866S33.641,84.858,33.641,84.858Z"/><polygon fill="#8f1d5c" points="33.923 76.685 16.45 84.858 14.853 82.509 25.093 66.211 33.923 76.685"/><polygon fill="#d375a7" points="24.156 72.133 27.3 77.558 18.023 81.896 24.156 72.133"/><path fill="#bd2e7a" d="M82.631,63.94S68.587,70.015,63.045,85.609c0,0-28.558.564-29.4-.751S14.853,51.133,14.853,50.711s11.79,0,11.79,0l13.01,16.768,28.113-4.334,5.706-8.066Z"/><path fill="#8f1d5c" d="M74.552,58.848a26.146,26.146,0,0,1-1.374,4.861c-.6.952-20.079,3.735-20.537,2.537s3.663-4.9,3.663-4.9S71.417,54.621,74.552,58.848Z"/><path d="M55.529,62.406s-5.213,9.864-8.5,10.521-10.24-.141-11.555-1.691-8.83-20.525-8.83-20.525,2.16.078,2.724.72,3.993,7.875,4.932,8.251,21.465.61,21.465.61Z"/><path fill="#bd2e7a" d="M72.72,57.947a3.127,3.127,0,0,1-.563,3.332c-1.409,1.6-17.567,5.793-18.178,2.991S59.663,53.2,65.346,53.106A7.623,7.623,0,0,1,72.72,57.947Z"/><path d="M71.663,38.592c11.132,4.439,14.3,24.941,12.471,25.646S64.266,53.67,64.266,53.67C63.391,52.775,68.845,42.256,71.663,38.592Z"/><path fill="#ce639b" d="M71,39.509s7.843,9.761,7.97,16.274-14.61-3.758-14.61-3.758S67.442,44,71,39.509Z"/><path fill="#8f1d5c" d="M62.223,65.576s-3.406,9.935-6.459,12.894-24.652,1.924-24.652,1.924l-1.366-2.45s20.5.033,23.458-2.856,3.171-9.018,3.171-9.018Z"/><path fill="#b3b3b3" d="M90.616,75.757,86.142,84l9.828,4.1-8.912,7.917-3.734-9.3s-3.135,7.68-3.241,7.68-7.292-6.3-7.292-6.3l10.6-4.659-1.9-9.617Z"/><path d="M70.254,84.423A14.38,14.38,0,1,0,84.627,69.592,14.607,14.607,0,0,0,70.254,84.423Zm4.721-.211a9.335,9.335,0,1,1,9.335,9.335A9.334,9.334,0,0,1,74.975,84.212Z"/><circle fill="#6a6d70" cx="84.31" cy="84.212" r="3.884"/><polygon fill="#bd2e7a" points="78.85 69.98 85.825 84.036 83.887 85.903 72.474 74.524 78.85 69.98"/><path d="M65.463,88.968S68.775,69.617,92.589,66.54C84.62,63.956,66.027,66.845,65.463,88.968Z"/><path fill="#d375a7" d="M24.391,50.945s-8.082-.328-8.316,0S27.3,69.592,27.3,69.592,21.9,56.206,21.686,55.126,24.391,50.945,24.391,50.945Z"/><path fill="#d375a7" d="M56.3,61.935c-.126-.017,4.545-7.138,8.42-6.152S63.843,62.943,56.3,61.935Z"/><path fill="#d375a7" d="M45.478,75.534c-.376-.164-7.422.446-9.911-.657a13.768,13.768,0,0,1-4.556-3.969s.943,5.5,3.1,6.2S45.478,75.534,45.478,75.534Z"/><path fill="#d375a7" d="M62.81,67.761s-3.429,12.024-5.872,13.433-14.466,3.018-14.466,3.018S57.916,85.8,61.2,83.965s7.572-13.95,6.82-14.936S62.81,67.761,62.81,67.761Z"/><path fill="#d375a7" d="M78.321,73.82l5.672,10.392-.634.211-7.644-8.117A3.61,3.61,0,0,1,78.321,73.82Z"/><path fill="#fff" d="M69.9,42.749s7.471,7.915,10.524,16.98C80.964,48.728,74.2,37.606,69.9,42.749Z"/><path fill="#c28d63" d="M57.273,37.211s2.219-.451,2.167-.451-3.03-2.236-3.03-2.236Z"/><path fill="#364964" d="M43.926,55.565s13.234,5.914,14.145,9.583S42.918,78.564,42,78.8s-2.473-1.149-2.473-1.149,10.488-11.862,10.32-12.074S33.477,62.354,32.913,60.2s2.214-6.733,2.214-6.733Z"/><path fill="#3787f6" d="M53.157,31.148s4.932,5.965,4.627,6.481S55.477,38.9,55.477,38.9a28.066,28.066,0,0,1-.441,4.039c-.3,1.057-.81,1.186-.81,1.186s.364,4.8.74,4.991,9.391,3.231,9.391,3.231l-.182.89-4.121,1.948s-9.21-.879-9.738-1.513-2.431-3.8-2.431-3.8-.317,2.463-1.022,3.24a36.06,36.06,0,0,1-3.1,2.585l-8.595-.964a39.855,39.855,0,0,1,0-4.134c.141-.656,7.891-12.738,9.723-14.342s7.045-3.224,7.045-3.224Z"/><path fill="#215194" d="M55.67,33.426c.472.21,2.678,4.274,2.631,4.532a12.273,12.273,0,0,1-2.537,1.2s-.329,3.734-.47,4.263S54.085,44.8,54.085,44.8L53.3,37.817s1.715,1.081,1.715,1.01-3.194-5.4-3.194-5.4,3.029,2.254,3.029,2.184-2.056-4.249-2.056-4.249Z"/><path fill="#2e2b2a" d="M66.9,30.279a48.66,48.66,0,0,1-.792,5.589c-.5,2.09-10.481-4.908-8.672-8.384S66.9,30.279,66.9,30.279Z"/><path fill="#ffeee9" d="M64.172,27.249l1.5,1.456s.446,5.214,0,7.28c-.846,1.456-1.949-.469-1.949-.469s.094-3.265,0-3.993-.259.587-1.151-.375-.846-4.58-.846-4.58Z"/><path fill="#8f1d5c" d="M66.1,35.868s-1.6,4.979-2.214,4.885S51.631,31.594,51.4,29.151s2.939-8.595,9.807-7A7.037,7.037,0,0,1,66.9,30.279s-5.824-3.523-6.576-2.4S63.151,34.13,66.1,35.868Z"/><path fill="#bd2e7a" d="M52.887,26.577c1.057-4.65,6.291-4.471,6.291-4.471s4.778-.308,5.18,3.9a7.927,7.927,0,0,1-.308,2.733c-1.595-.774-3.341-1.435-3.73-.852-.445.668.636,2.737,2.2,4.675A36.2,36.2,0,0,1,59.9,36.9S51.831,31.227,52.887,26.577Z"/><path fill="#fff" d="M54.261,26.826s3-4.556,10.12-2.442C59.9,22.1,55.764,21.448,54.261,26.826Z"/><path fill="#2e2b2a" d="M46.934,76.306s-3.922-3.12-4.227-2.956-3.382,4.439-3.594,4.767S38.1,79.926,38.244,80s5.5,1.022,5.919.752S42.581,78.8,42.581,78.8Z"/><path fill="#215194" d="M47.885,49.865l-1.057-8.41s-.7,3.946-.634,4.2-.667-.973-.721-.445a38.02,38.02,0,0,0,1.426,4.65s-2.924,3.311-3.347,3.981-6.588.105-6.588.105L35.1,51.7l.063,3.029s8.88,1.234,9.018,1.128,2.983-.869,2.983-.869L48.4,50.711Z"/><path fill="#344b5e" d="M43.587,56.417l-5.343,1.3S44.045,59.165,43.587,56.417Z"/><path fill="#bd2e7a" d="M53.822,41.656a4.1,4.1,0,0,0,1.509-1.134,1.539,1.539,0,0,0,.352-1.565"/><path fill="#6a1ca6" d="M43.96,37.234c-.041.223-3.712,2.059-3.747,2.267-.812,4.805,1.245,6.421,1.665,6.661a20.071,20.071,0,0,0,5.488-.414l.131,1.026a32.324,32.324,0,0,1-6.175.36c-3.754,4.127-6.755,6.78-7.864,7.216-.381.151-2.986-5.27-3.134-9.743,1.146-1.772,7.576-5.814,9.287-6.031C39.915,38.537,44,37,43.96,37.234Z"/><path fill="#162c4c" d="M44.761,55.95c-5.282,1.05-8.038.326-9.656-1.2"/><animateMotion dur={duration+"s"} repeatCount="1" fill="freeze" rotate="auto">
                    <mpath xlinkHref="#theMotionPath"/>
                </animateMotion></g>
            },{
                svg : <g id="cycle" transform={"scale(0.7,0.7) translate(-108,-100)"}><defs><style></style></defs><g class="cls-1" style={{transform:"scaleX(-1) translate(-90px, 0px)"}}><g id="Layer_1" data-name="Layer 1"><path fill="#1b1c20" opacity="0.2" d="M98.119,97.809c0-.8-20.33-1.445-45.408-1.445s-45.4.647-45.4,1.445,20.329,1.445,45.405,1.445S98.119,98.607,98.119,97.809Z"/><path d="M68.316,62.015v-.726a1.686,1.686,0,0,0,1.446-1.663V56.958a1.681,1.681,0,1,0-3.361,0v2.668A1.686,1.686,0,0,0,67.945,61.3v.707c-1.4.093-2.533,1.6-2.533,3.433v8.441c0,1.893,1.2,3.441,2.669,3.441s2.669-1.548,2.669-3.441V65.441C70.75,63.65,69.675,62.17,68.316,62.015Z"/><path fill="#d99b5d" d="M48.754,63.931c-1.632-.626-4.534-1.8-4.581-1.812-.643-.313-.564-.843-1.03-1.154a2.788,2.788,0,0,0-1.326-.066c-.047.011-.412.4.4.3.21-.026.395.262.412.428.05.478-.123.033-.469.033-.7,0,.65,1.088,1.112,1.088a9.866,9.866,0,0,1,1.565.873c.591.374,2.013,1.3,3.23,2.093Z"/><path fill="#215194" d="M63.857,67.716c.544-.148,1.183-2.01.4-2.712-1.443-1.293-4.573-.8-11.221.4-.476-.171-2.725-1.348-3.538-1.717-.174-.08-.176-.614-.357-.69-.376-.159-.942.147-1.33.026l-1.037,2.551c.2.133.727.863,1.128,1.026.114.047.279-.416.393-.372,1.321.518,3.93,2,4.333,2.056A61.566,61.566,0,0,0,63.857,67.716Z"/><polygon fill="#1b1c20" opacity="0.2" points="49.347 63.766 48.259 66.139 48.424 66.156 49.495 63.915 49.347 63.766"/><polygon points="43.094 63.689 38.291 65.071 38.686 65.927 43.365 64.214 43.094 63.689"/><path d="M44.356,65.51c.346.914.394,1.751.106,1.861s-.807-.549-1.154-1.463L41.826,62c-.346-.914-.394-1.751-.106-1.86s.807.548,1.154,1.462Z"/><path fill="#0f121f" d="M44.018,65.455c.782,2.06.351,2.166-.407.1-1.008-2.745-2.166-5.084-1.778-5.231C42,60.263,44.018,65.455,44.018,65.455Z"/><path fill="#fff" d="M59.114,59.079l-.224-.031c0,.137.013.483.17.487a11.272,11.272,0,0,0,1.313-.355C59.945,59.112,59.094,59.092,59.114,59.079Z"/><path fill="#f5b77a" d="M58.209,57.69c.02.329.78.7.78.7.075.149-.1.366-.214.49a.241.241,0,0,0-.059.08c-.2.359,1.325.233,1.325.233-.42.353-1.644-.045-1.338.553.028.067.065.126.087.173.259.3-1.075,2.159,2.04,1.154a21.009,21.009,0,0,1,.347,3.662c-.072.445,5.225-1.508,4.779-2.115a19.08,19.08,0,0,1-1.277-1.885c.075-.848,2.632-2.148,2.485-4.169-.116-1.517-.473-2.667-2.233-3.3-2.271-.822-4.043-.388-4.594.317a3.878,3.878,0,0,0-.277.422,4.84,4.84,0,0,0-.7,2.546C59.2,57.08,58.194,57.422,58.209,57.69Z"/><path fill="#333" d="M59.555,56.332c-.222-.556.558-.621.731-.476a.99.99,0,0,1,.326.667A1.421,1.421,0,0,0,59.555,56.332Z"/><path fill="#d99b5d" d="M63.84,56.852c.382-.085.675.3.728.637.137.914-.5,1.644-1.024,1.571a.367.367,0,0,1-.3-.387,1.168,1.168,0,0,0,.729.009c.957-.578.14-2.172-.4-1.21-.021.038-.085.19-.145.177C63.271,57.613,63.5,56.925,63.84,56.852Z"/><path fill="#d99b5d" d="M63.726,57.932c.133.03.283.248.123.338-.088.049-.2-.023-.3.008s-.116.126-.186.18c-.031.023-.013.062-.072.041s-.044-.118-.025-.174c.037-.1.131-.132.176-.215.057-.1-.054-.433.215-.352A.274.274,0,0,1,63.726,57.932Z"/><path fill="#333" d="M67.943,55.2a7.762,7.762,0,0,0-.837-1,4.13,4.13,0,0,0-2.43-1.592,3.845,3.845,0,0,0-.8-.071,5.344,5.344,0,0,0-1.784.1,1.19,1.19,0,0,1,.353-.35,1.244,1.244,0,0,0-1.478.525c-.063-.008-.125-.02-.187-.034a1.185,1.185,0,0,1,.6-.892,1.734,1.734,0,0,0-1.527.554c-.774.11-1.253,1.982-.3,1.8.184.59,1.938.509,2.364.706a1.109,1.109,0,0,1,.571.684,1.838,1.838,0,0,0-.179.465,8.328,8.328,0,0,1,.111,1.048,2.725,2.725,0,0,1-.717,1.273,3.751,3.751,0,0,1-2.55.068c-.111-.068-.406.211-.254.319s1.425.292,1.291.6-1.466.23-1.39.546c.14.462-1.125,2.744.13,2.674a8.835,8.835,0,0,0,3.669-1.7c.689-.766.479-1.682.566-2.685.329-.735,1.146-1.287,1.545-.514l0,.008a2.61,2.61,0,0,1-.347,1.118,2.02,2.02,0,0,0-.315.4c-.214.419.653,1.6.7,1.636.5-1.123,1.889-1.411,2.449-2.165C67.2,58.719,68.627,56.871,67.943,55.2Z"/><path d="M60.1,56.765a17,17,0,0,1,3.887-.2,1.316,1.316,0,0,1,.954,1.208l-.184,0a1.109,1.109,0,0,0-.816-1.034,17.189,17.189,0,0,0-3.817.209c.016.513-.32,1.111-.558,1.084-.213-.023-.344-.417-.292-.879C59.381,56.19,59.966,56.166,60.1,56.765Z"/><path fill="#f5b77a" d="M45.261,78.494l1.071,3.095a5.409,5.409,0,0,1-1.411,2.5c-.669.576-4.395,2.355-6.31,3.791a3.693,3.693,0,0,0-1.284,1.489s-2.413-.179-1.914-1.78C35.469,87.415,45.261,78.494,45.261,78.494Z"/><path fill="#69a6ff" d="M36.285,91.05c.319-.057.346-.253.518-.473a16.816,16.816,0,0,0,.941-1.8,1.324,1.324,0,0,1-1.628-.451c-.481-.647-.691-1.171-.566-1.183.556-.056.483-.524.306-.692-.3-.277-.505-.011-.575-.042-.345-.149-1.09-.48-2.555-1.171-.691-.326-1.274-1.61-1.789-1.6C28.942,83.672,35.251,91.235,36.285,91.05Z"/><path fill="#fff" d="M35.156,86.359c-.11.444-.364.107-.237-.1Z"/><path fill="#fff" d="M34.679,86.147c-.021.375-.416.1-.259-.117Z"/><path fill="#fff" d="M34.188,85.93c-.138.339-.37.084-.261-.126Z"/><path fill="#fff" d="M33.742,85.719c-.077.164-.238.193-.316.034-.035-.069-.018-.167.012-.176Z"/><path fill="#fff" d="M30.731,83.866c.292,1.343,4.018,6.084,5.6,6.8.034.024.153-.143.077-.2-1.1-.6-1.827-1.619-3.3-3.278A15.667,15.667,0,0,1,30.927,83.8C30.911,83.812,30.762,83.822,30.731,83.866Z"/><path fill="#223654" d="M57.511,81.448c.793.069,4.119.786,5.386-1.463,1.939-3.441-2.076-4.033-3.041-5.376-.014-.026.047,1.306-1.966,1.468-1.535.123-9.7-.064-11.169.47a25.974,25.974,0,0,0-2.99,2.515L46.3,82.938a8.477,8.477,0,0,1,2.092-1.7A74.2,74.2,0,0,1,57.511,81.448Z"/><path fill="#2a4369" d="M44.589,78.249c-.653.3-.955.73-.887.974.314,1.125,2.139,3.083,2.68,3.726.512-.2,1.032-.763.748-1.057S44.589,78.249,44.589,78.249Z"/><polygon fill="#1b1c20" opacity="0.2" points="60.87 79.235 60.562 78.775 47.653 78.486 45.962 79.766 46.163 79.908 47.884 78.801 60.87 79.235"/><polygon fill="#1b1c20" opacity="0.2" points="60.505 80.306 57.94 80.302 57.821 81.366 58.142 81.381 58.268 80.564 60.441 80.652 60.487 81.441 60.785 81.532 60.505 80.306"/><path fill="#3787f6" d="M62.438,81.072c-1.222-.131-.871-1.106-2.2-2.227-.743-.616-2.794-.839-3.29-1.735-.13-.234-.767-1.78-.4-1.966.406-.2,1.341.182,1.477-.137.5-1.168-.6-4.551-.191-5.975a16.477,16.477,0,0,1,1.538-3.784c.048-.024,1.971-2.221,1.971-2.221.408-.464,4.238-1.345,4.406-1.345.027.352.735,2.131.707,2.354-.046-.009-.291.043-.336.034,1.162,3.385,0,6.126-1.379,10.4-.151.466-1.133,4.13-1.479,5.211A4.34,4.34,0,0,1,62.438,81.072Z"/><path fill="#1b1c20" opacity="0.2" d="M60.452,79.035c-.9-.876-2.974-.974-3.5-1.925-.13-.234-.767-1.78-.4-1.966.406-.2,1.341.182,1.477-.137.5-1.168-.6-4.551-.191-5.975.149-.519.3-.977.444-1.376,2.1-1.146,5.014-2.8,6.729-1.76,1.328.8.99,2.014-.026,3.1-1.522,1.624-7.961,1.632-4.877,5.412-1.442,0-1.759,1.45-1.378,2.506C59.123,78,60.234,78.266,60.452,79.035Z"/><polygon fill="#215194" points="66.057 63.935 61.954 64.137 61.424 63.497 59.528 65.498 61.387 63.863 61.819 64.339 66.024 64.204 66.057 63.935"/><path fill="#f5b77a" d="M50.279,64.54c-2.3-.613-4.58-.907-5.183-1.057-.49-.123-1.177-1.44-1.533-1.662a2.912,2.912,0,0,0-1.548-.121.635.635,0,0,0-.257.626c.081.415.232.924.459.95s-.11-.269.152-.4c.146-.071.656.167.933.243s.166.849.681,1.06c.62.253,4.267,2.01,5.505,2.53Z"/><path fill="#3787f6" d="M66.1,64.669c-.341-.3-1.308-.164-2.225-.1a47.287,47.287,0,0,0-9.517,1.351c-.744-.343-1.6-.741-2.423-1.1-.238-.1-.128-.52-.357-.614a12.4,12.4,0,0,0-2.037-.287l-1.8,2.844c.407.171.785,1.03,1.223,1.212.216.09.486-.5.7-.406a34.29,34.29,0,0,0,4.466,1.595c1.393.26,8.61-.477,9.952-.84C65.87,67.846,67.093,65.525,66.1,64.669Z"/><path fill="#1b1c20" opacity="0.2" d="M51.662,64.481c-.085.094-2.03,2.959-2.03,2.959l.287.011,1.97-2.543Z"/><path opacity="0.9" d="M84,53.7c-.377-1.744-8.474-5.788-17.4-4.844L69.63,66.43c6.851-.015,15.928-.453,20.1-.476C90.84,65.948,84,53.7,84,53.7Z"/><path fill="#4a4a4a" d="M70.305,57.7l13.2.1s-1.585-4.27-2.867-4.894c-3.658-1.779-11.666-1.911-11.666-1.911Z"/><path d="M23.1,66.35l11.4-7.374.963,2.381s1.8-1.993,2.371-.514c.251.652.474,1.258.595,1.651.395,1.285.889,3.658.889,3.658Z"/><path fill="#4a4a4a" d="M35.012,63.334l-.841-2.372s-4.6,2.57-4.893,2.768C29.186,63.791,35.012,63.334,35.012,63.334Z"/><path fill="#4f1a00" d="M82.614,53c-6.327-5.437-21.948-3.855-28.571-2.274C41.032,53.837,30.15,61.226,25.571,63.68c-1.4.752-.275,3.619,1.349,3.619,5.741,0,49.942-.684,63.01-.752C90.233,66.546,82.746,53.367,82.614,53ZM27.894,64.57c.7-.534,6.179-3.806,6.376-3.806l1.54,4.4C35.383,65.166,26.2,65.863,27.894,64.57Zm8.929.6-1.512-5.012c2.774-1.534,5.722-3.072,7.659-3.9A63.976,63.976,0,0,1,66.8,50.927L69.5,65.1C57.779,65.289,43.188,65.207,36.823,65.173Zm34.85-.207-2.7-13.973A40.9,40.9,0,0,1,80.637,52.9c1.285.4,5.536,10.7,5.536,11.534C86.173,64.7,79.933,64.82,71.673,64.966Z"/><path d="M3.524,88.692,4,90.656a3.876,3.876,0,0,0,3.779,2.972l79.919-.182A7.7,7.7,0,0,0,93.817,90.4l2.638-3.482L95.862,75.84l-85.417.989Z"/><path fill="#bd2e7a" d="M94.147,67.668c-1.951-1.3-6.063-13.841-9.622-16.345C82.087,49.18,69.6,45.457,51.11,49.411c-8.661,1.853-18.988,7.22-28.67,15.225C20.726,66.053,9.6,69.386,6.1,72.281c-4.548,3.757-6.327,9.886-4.2,16.754.152.491,2.1,3.283,2.5,3.218a17.749,17.749,0,0,1,3.25-.13,10.943,10.943,0,1,1,21.034-.429c.1-.036,41.356.1,41.225-.036a20.836,20.836,0,0,1-.33-4.02A10.942,10.942,0,1,1,91.213,89.9c1.083.014,5.631.073,6.757-.349C100.079,88.758,99.019,70.918,94.147,67.668ZM28.086,65.855c-.895-.125-1.748-.444-1.329-.988a53.2,53.2,0,0,1,7.552-4.958l1.984,5.952C31.326,65.862,28.086,65.855,28.086,65.855Zm8.772.006-1.927-6.3c7.448-4.129,19.251-9.176,32.326-9.293L70.421,65.69C59.435,65.827,45.655,65.857,36.858,65.861Zm34.387-.2L68.213,50.169a45.322,45.322,0,0,1,12.819,2.043c1.644.5,6.492,11.829,6.657,12.819C87.735,65.308,80.708,65.536,71.245,65.658Z"/><path fill="#d375a7" d="M94.181,86.715a13.217,13.217,0,0,1-.228,2.462,8.918,8.918,0,0,1-2.74.721,11.056,11.056,0,0,0,.233-2.26,10.941,10.941,0,1,0-21.882,0,20.836,20.836,0,0,0,.33,4.02c.131.133-41.126,0-41.225.036a10.942,10.942,0,1,0-21.52-2.8,10.924,10.924,0,0,0,.486,3.233c-.241.02-1.843.026-2.831.059A13.443,13.443,0,1,1,31.2,88.214a1.792,1.792,0,0,0,.4.083l35.76-.2a13.446,13.446,0,1,1,26.82-1.386Z"/><path fill="#d375a7" d="M20.981,67.835a7.215,7.215,0,0,1,2.768-.574l65.71-.506a4.278,4.278,0,0,1,2.327.665l2.888,1.829-76.716-.132Z"/><path fill="#d375a7" d="M25.406,62.922s10.36-7.075,13.445-8.568a59.376,59.376,0,0,1,31.207-5.8s-13.148-.923-30.152,6.328C38.64,55.421,25.406,62.922,25.406,62.922Z"/><path fill="#363636" d="M27.317,88.508a9.359,9.359,0,1,1-9.359-9.359A9.359,9.359,0,0,1,27.317,88.508Z"/><path d="M23.89,88.508a5.932,5.932,0,1,1-5.932-5.931A5.932,5.932,0,0,1,23.89,88.508Z"/><path fill="#bd2e7a" d="M19.787,88.508a1.829,1.829,0,1,1-1.829-1.829A1.829,1.829,0,0,1,19.787,88.508Z"/><path d="M19.046,88.508a1.088,1.088,0,1,1-1.088-1.088A1.088,1.088,0,0,1,19.046,88.508Z"/><path d="M17.934,82.217a6.3,6.3,0,1,0,6.327,6.3A6.315,6.315,0,0,0,17.934,82.217Zm0,12.21a5.908,5.908,0,1,1,5.932-5.908A5.927,5.927,0,0,1,17.934,94.427Z"/><path fill="#bd2e7a" d="M17.958,82.365a6.13,6.13,0,1,0,6.13,6.129A6.137,6.137,0,0,0,17.958,82.365Zm-.033,6.109-3.454-4.526A5.694,5.694,0,0,1,17.2,82.812l.759,5.664.759-5.664a5.71,5.71,0,0,1,2.729,1.135L17.962,88.5h0l0-.027,0,.022-.03-.024.025.033-5.676-.756A5.7,5.7,0,0,1,13.4,85.022Zm.026.035,0,0-4.54,3.472a5.706,5.706,0,0,1-1.136-2.718Zm0,.006L17.2,94.177a5.705,5.705,0,0,1-2.718-1.125Zm.012.012,3.468,4.525a5.713,5.713,0,0,1-2.719,1.125Zm.006-.017,5.668.756A5.708,5.708,0,0,1,22.5,91.984Zm0,0,0,0,4.554-3.482a5.7,5.7,0,0,1,1.125,2.729Z"/><path fill="#4a4a4a" d="M10.115,88.561c-.6-8.479,10.674-11.863,14.973-4.305a7.17,7.17,0,0,1,.845,4.305c-.8-4.6-3.8-7.022-7.357-7.29C14.386,81.071,10.974,83.607,10.115,88.561Z"/><path fill="#363636" d="M89.894,88.508a9.359,9.359,0,1,1-9.359-9.359A9.359,9.359,0,0,1,89.894,88.508Z"/><path d="M86.466,88.508a5.932,5.932,0,1,1-5.931-5.931A5.931,5.931,0,0,1,86.466,88.508Z"/><path fill="#bd2e7a" d="M82.364,88.508a1.83,1.83,0,1,1-1.829-1.829A1.829,1.829,0,0,1,82.364,88.508Z"/><path d="M81.622,88.508a1.088,1.088,0,1,1-1.087-1.088A1.088,1.088,0,0,1,81.622,88.508Z"/><path d="M80.51,82.217a6.3,6.3,0,1,0,6.327,6.3A6.314,6.314,0,0,0,80.51,82.217Zm0,12.21a5.908,5.908,0,1,1,5.932-5.908A5.927,5.927,0,0,1,80.51,94.427Z"/><path fill="#bd2e7a" d="M80.535,82.365a6.13,6.13,0,1,0,6.129,6.129A6.137,6.137,0,0,0,80.535,82.365ZM80.5,88.474l-3.454-4.526a5.7,5.7,0,0,1,2.728-1.136l.759,5.664.76-5.664a5.706,5.706,0,0,1,2.728,1.135L80.538,88.5h0l0-.027,0,.022-.031-.024.025.033-5.676-.756a5.712,5.712,0,0,1,1.126-2.729Zm.027.035,0,0-4.541,3.472a5.7,5.7,0,0,1-1.135-2.718Zm0,.006-.751,5.662a5.709,5.709,0,0,1-2.718-1.125Zm.012.012,3.468,4.525a5.709,5.709,0,0,1-2.719,1.125Zm.006-.017,5.668.756a5.708,5.708,0,0,1-1.135,2.718Zm0,0,0,0,4.553-3.482a5.712,5.712,0,0,1,1.126,2.729Z"/><path fill="#4a4a4a" d="M72.692,88.561c-.353-5.08,3.844-9.28,9.612-8.323,4.185,1.1,6.493,4.29,6.2,8.323a8.553,8.553,0,0,0-1.478-3.918,7.794,7.794,0,0,0-13.1.351A8.5,8.5,0,0,0,72.692,88.561Z"/><path fill="#4f1a00" d="M3.854,76.105c.395-.133,8.04-1.847,8.04-1.847s4.482-4.481,3.428-5.272-6.591,1.846-8.7,3.559A9.085,9.085,0,0,0,3.854,76.105Z"/><path fill="#eaeaea" d="M4.908,75.709c.324-.108,6.294-1.643,6.294-1.643s3.667-3.667,2.8-4.314-5.395,1.919-7.121,3.321A5.262,5.262,0,0,0,4.908,75.709Z"/><path fill="#4f1a00" d="M96.125,70.238c-.2-.066-5.207.132-5.207.132s1.879,4.383,2.225,4.383c1.137,0,4.5-.1,4.5-.1S96.482,70.357,96.125,70.238Z"/><path fill="#e32c00" d="M96.059,70.5c-.395-.05-4.548.1-4.548.1s1.829,3.905,2.076,3.905c.445,0,3.856-.116,3.856-.116S96.206,70.52,96.059,70.5Z"/><path fill="#e3917d" d="M92.3,70.831c1.483-.033,3.682-.008,3.757.017a5.152,5.152,0,0,1,.527,1.236l-3.163-.067Z"/><path fill="#4f1a00" d="M31.106,90.044l-.008-.09c-.008-.075-.716-7.595-.716-14.246a78.644,78.644,0,0,1,.924-9.769l.2.03a78.717,78.717,0,0,0-.921,9.739c0,6.248.626,13.266.706,14.137l33.905-.131c.1-.926,1.048-8.806,4.426-13.274C75.7,68.4,87.478,65.035,87.6,65l.053.19c-.117.033-11.836,3.381-17.874,11.367a23.871,23.871,0,0,0-3.541,8.405,39.53,39.53,0,0,0-.855,4.858l-.009.089h-.089Z"/><path fill="#4f1a00" d="M74.309,68.327c0,.543-.889.989-1.977.989H68.576c-1.088,0-1.978-.446-1.978-.989s.89-.989,1.978-.989h3.756C73.42,67.338,74.309,67.783,74.309,68.327Z"/><path fill="#d375a7" d="M73.716,68.343c0,.469-6.525.469-6.525,0s.753-.853,1.674-.853h3.178C72.963,67.49,73.716,67.874,73.716,68.343Z"/><path fill="#4f1a00" d="M27.7,69.019c.7.313,6.426.791,6.738-.693A27.475,27.475,0,0,0,34.476,65a1.261,1.261,0,0,0-1.481-1.212,8.954,8.954,0,0,0-3.964,1.477C27.581,66.58,27.251,68.821,27.7,69.019Z"/><path fill="#d375a7" d="M33.455,64.274A11.276,11.276,0,0,0,29.2,65.707,5.942,5.942,0,0,0,27.77,68.6s1.075-.151,1.112-.346c.148-.781.542-1.807.89-1.953a10.805,10.805,0,0,1,4.276-1.186A1.166,1.166,0,0,0,33.455,64.274Z"/></g></g><animateMotion dur={duration+"s"} repeatCount="1" fill="freeze" rotate="auto">
                    <mpath xlinkHref="#theMotionPath"/>
                </animateMotion></g>
            },{
                svg : <g id="cycle" transform={"scale(0.7,0.7) translate(-117,-100)"}><defs><style></style></defs><g><path fill="#ccc" d="M41.685,71.223l-2.729-1.267-1.229,1.8s1.964,1.865,3.687,1.564A10.244,10.244,0,0,0,41.685,71.223Z"/><path fill="#666" d="M46.607,77.258c-.731.177-6.9-1.61-7.309-2.566-.04-.1-.2.441-.309.425-1.274-.181-2.828-1.453-2.662-1.7a12.1,12.1,0,0,1,1.892-2.362s0,.963,1.29,1.349c1.832.548,1.987.2,2.126.193.065.058.444,1.075,2.861,2.48.7.41,2.36,1.38,2.38,1.428A.755.755,0,0,1,46.607,77.258Z"/><path fill="#333" d="M39.235,74.741c-.065.123-.167.387-.246.376-1.274-.181-2.828-1.453-2.662-1.7.014-.019.147-.222.322-.5a11.9,11.9,0,0,0,1.376,1.052A12.057,12.057,0,0,1,39.235,74.741Zm.087,0a2.747,2.747,0,0,0,.359.65c.626.4,6.2,2.046,6.926,1.869a.783.783,0,0,0,.219-.293C46.017,77.073,39.586,74.957,39.322,74.739Z"/><path fill="#6b4512" d="M42.1,73.253c-.186.226-.627.086-.176-.212Zm.212.226c-.41.173.041.475.224.215Zm.484.436c-.041.035-.22.2-.13.267a.314.314,0,0,0,.387-.06Zm.443.35c-.152.15-.1.3.105.326.091.011.2-.071.2-.106Z"/><path fill="#162c4c" d="M50.631,55.777c.194.641-13.423,12.979-13.025,13.924.575.285,3.337,2.63,5.069,2.822.678-.506,17.091-15.014,16.3-18.607S36.362,38.88,33.815,42.4c-.658.909-2.359,4.255.262,6C39.684,52.124,49.93,53.452,50.631,55.777Z"/><g id="right_wheel" data-name="right wheel"><path d="M83.8,63.282A17.924,17.924,0,1,0,99.359,83.293,17.921,17.921,0,0,0,83.8,63.282Zm-4.111,32.84a15.175,15.175,0,1,1,16.94-13.171A15.163,15.163,0,0,1,79.691,96.122Z"/><path fill="#bd2e7a" d="M83.473,65.9A15.284,15.284,0,1,0,96.742,82.964,15.284,15.284,0,0,0,83.473,65.9Zm-3.66,29.242A14.178,14.178,0,0,1,67.5,79.305c1.578-12.6,17.591-16.823,25.274-6.946C100.563,82.38,92.233,96.693,79.813,95.142Z"/><path d="M85.212,81.521a3.666,3.666,0,1,1-3.181-4.091A3.662,3.662,0,0,1,85.212,81.521Z"/></g><path d="M22.346,81.116a3.709,3.709,0,1,1-3.709-3.71A3.71,3.71,0,0,1,22.346,81.116Z"/><path d="M18.637,62.98A18.137,18.137,0,1,0,36.774,81.116,18.137,18.137,0,0,0,18.637,62.98Zm0,33.492A15.355,15.355,0,1,1,29.494,70.259C39.211,79.973,32.181,96.472,18.637,96.472Z"/><path fill="#bd2e7a" d="M18.637,65.65A15.467,15.467,0,1,0,34.1,81.116,15.466,15.466,0,0,0,18.637,65.65Zm0,29.82A14.354,14.354,0,1,1,32.991,81.116,14.344,14.344,0,0,1,18.637,95.47Z"/><polygon points="39.391 76.697 39.787 75.399 47.129 77.616 46.707 78.986 39.391 76.697"/><path fill="#bd2e7a" d="M40.668,58.31l15.363-.185,13.036-.157L46.96,83.161C44.932,75.153,46.207,80.188,40.668,58.31Zm-20.2,22.165c.066-.072,18.6-20.843,18.6-20.843,5.36,21.171,4.183,16.523,6.354,25.1Zm61.962.2c-3.768-8.6-2.281-3.919-13.493-32.294.994-.393,3.476-1.44,3.975-1.589,1.387-.414,2.536.546,2.037,2.334-.318,1.14-3.253,2.663-3.28,2.684-.387.32.149,1.542,1.243,1.095.167-.069,4.076-2.036,3.529-5.167-.287-1.645-1.641-3.183-4.423-2.238a53.805,53.805,0,0,0-5.569,2.335c-.429.177-.324.812-.148,1.245.169.411.626.434,1.044.3.128.326,2.4,6.19,2.541,6.514-13.565.16-7.087.082-29.735.357l-1.714-6.771a.94.94,0,0,0-1.823.46l1.9,7.495L17.937,80.491a.939.939,0,0,0,.543,1.55c.109.019,27.884,4.763,28,4.763a.938.938,0,0,0,.9-.7c1.2-1.371,22.745-25.915,23.758-27.072,4.022,9.918,4.2,10.742,9.588,22.429A.937.937,0,0,0,82.428,80.676Z"/><path d="M40.337,85.6a5.856,5.856,0,1,0,5.855-5.856A5.856,5.856,0,0,0,40.337,85.6Zm1.33,0a4.525,4.525,0,1,1,4.525,4.525A4.526,4.526,0,0,1,41.667,85.6Z"/><path d="M30.248,46.126c-.67.474,3.171,5.7,4.251,5.8,3.044.281,1.563-2.031,3.479-1.848,2.914.277,4.642-1.131,4.441-2.036-.14-.636-3.978-.231-7.679-1.295C32.865,46.21,30.832,45.715,30.248,46.126Z"/><path d="M46.686,85.282,49.3,94.24l1.751-.009.007,1.357-6.709.034-.007-1.356,4.148-.021-2.77-8.824C45.634,85.228,46.609,85.09,46.686,85.282Z"/><path fill="#1673f4" d="M50.543,30.466c5.576,8.5,1.971,7.612,18.336,19.034,0,0,1.308-3.348,2.425-3.645-.313-.485-6.047-5.967-7.873-8.173-4.473-5.4-6.25-10.935-6.863-11.823C54.318,22.6,47.636,26.034,50.543,30.466Z"/><path fill="#f5b77a" d="M66.5,21.41c-.251.432-1.535.425-1.535.425-.33.143-.014.938-.017.957.2.447-1.11.146-1.353-.005.263.872,1.415.528.439,1.354-.33.326-.241,1.616-1.005,1.652-.437.019-1.151-.368-2.379-1.575a21.21,21.21,0,0,1-2.62,3.665c-.551.4-5.137-5.338-4.121-5.859a9.767,9.767,0,0,0,1.756-.874c.474-1.2-2.109-4.7-.537-7.333,1.186-1.977,2.449-3.292,5.264-2.958,3.636.426,5.9,2.4,6.1,4.306.284,2.7-.674,3.162-.781,3.922C65.57,19.911,66.7,21.056,66.5,21.41Z"/><path fill="#333" d="M55.51,11.315c8.187-4.07,12.478,3.843,11.935,4.719s-3.007-.645-3.748-.694c-2.266-.093-2.682,3.886-2.22,4.764a5.663,5.663,0,0,0,3.337,1.932c.2-.011.388.573.107.607s-2.1-.642-2.148-.133,1.781,1.365,1.451,1.729c-.519.513-.487,4.456-2.1,3.457a13.374,13.374,0,0,1-3.643-4.911c-.363-1.516.578-2.581,1.186-3.976.095-1.213-.592-2.537-1.68-1.8-.97.658-.211,1.743-.227,2.506-.02.711-2.026,1.657-2.11,1.668.147-1.851-1.49-3.238-1.689-4.643C53.955,16.519,53.4,13.037,55.51,11.315Z"/><path d="M64.564,18.873c-3.9-2.686-6.025-3.978-7.239-1.925l.246.13a1.685,1.685,0,0,1,1.808-.848c1.155.244,4.361,2.415,5.029,2.874-.255.469-.409,1.69.021,1.848.3.112.991-.233,1.235-.894C66.171,18.684,65.152,18.154,64.564,18.873Z"/><path d="M61.7,16.075c0,.017-1.935,4.677-3.74,4.538a7.914,7.914,0,0,1-2.013-5.284l-.686-.084a9.907,9.907,0,0,0,2.383,6.019c-.155,1.729.674,4.89,1.89,6.1,0,0,1.1.138.528-.648a11.751,11.751,0,0,1-1.639-5.273c.611-.064,1.1-.572,2.017-1.748,2.1-2.7,1.936-3.462,1.945-3.535Z"/><path fill="#bd2e7a" d="M53.147,16.633c.523.348.527-.7,3.905-.914A14.1,14.1,0,0,1,63.377,17.1c1.471.71,4.2,1.311,4.758.926a3.06,3.06,0,0,0,.35-1.085c.2-1.177-.665-3.669-2.662-5.412-4.695-4.095-13.011-2.9-13.894-1.273C50.985,11.883,52.819,16.415,53.147,16.633Z"/><path fill="#ccc" d="M44.556,88.874l-3.109-.933L40.41,90.049s2.385,1.694,4.182,1.106A11.232,11.232,0,0,0,44.556,88.874Z"/><path fill="#666" d="M50.933,94.221a.889.889,0,0,1-.188.347c-.755.3-6.958-.605-7.687-.934-.16-.071-.427-.531-.517-.687-.06-.1-.142.5-.265.5-1.389,0-3.246-1.116-3.106-1.4a12.878,12.878,0,0,1,1.658-2.816s.147,1.03,1.586,1.244c2.042.3,2.154-.1,2.3-.121.077.053.641,1.08,3.439,2.211.812.329,2.734,1.11,2.763,1.157A.606.606,0,0,1,50.933,94.221Z"/><path fill="#333" d="M42.48,93.012c-.051.14-.119.437-.2.437-1.389,0-3.246-1.116-3.106-1.4.012-.024.121-.262.266-.586a13.4,13.4,0,0,0,1.633.915A12.285,12.285,0,0,1,42.48,93.012Zm1.284.52A4.1,4.1,0,0,1,42.573,93a2.86,2.86,0,0,0,.485.639c.729.329,6.932,1.235,7.687.934a.889.889,0,0,0,.188-.347C49.777,94.722,44.337,93.63,43.764,93.532Z"/><path fill="#6b4512" d="M45.316,90.982c-.163.268-.655.186-.22-.2Zm.262.206c-.412.247.116.5.272.195Zm.583.393c-.037.043-.2.245-.095.307a.343.343,0,0,0,.4-.125Zm.528.3c-.139.184-.065.341.161.334.1,0,.209-.108.2-.147Z"/><path fill="#364964" d="M49.8,64.251c.445,6.22-3.606,25.5-3.827,25.585-2.337.832-7.108-1.143-6.86-1.989,1.1-3.724,5.466-16.4,4.577-21.955s-5.92-9.133-9.174-14.464c-5.06-8.292-.914-13.668,2.111-13.271C36.683,38.157,49.355,58.03,49.8,64.251Z"/><path fill="#bd2e7a" d="M55.4,26.909,38.667,18.8s-5.256-1.241-5.584-.913c-.184.187,1.789,3.972,1.789,3.972L55.423,28.7Z"/><path fill="#162c4c" d="M42.71,47.764c1.32.242-1.146.865-1.632.789-5.32-.832-7.611-2.591-8.605-4.58C32.417,43.861,38.672,47.027,42.71,47.764Z"/><polygon fill="#f2f2f2" points="55.603 20.752 58.602 28.093 56.955 29.841 54.477 21.335 55.603 20.752"/><path fill="#3787f6" d="M30.418,41.672c.994,1.989,7.689,6.7,12.927,6.742.5,0,14.089-13.113,14.016-20.032-.021-2.061-1.966-5.757-2.418-7.7-.038-.17-1.256.643-1.873.832-1.847.565-7.171,2.677-9.448,4.6C37.053,31.67,30.314,41.467,30.418,41.672Z"/><path fill="#bd2e7a" d="M58.528,27.906c-.07.059-1.408.379-1.445.641s-.416,2.058-.416,2.058a4.107,4.107,0,0,0,1.509-1.133A1.54,1.54,0,0,0,58.528,27.906Z"/><path opacity="0.4" d="M53.729,21.932l-.905.2c.489.938,3.168,5.689,3.264,5.7A27.3,27.3,0,0,0,53.729,21.932Z"/><path opacity="0.4" d="M51.615,39.7c.985-1.24,1.933-2.534,2.767-3.82-1.864-3.491-4.607-8.212-4.816-7.912A53.957,53.957,0,0,0,51.615,39.7Z"/><path fill="#6a1ca6" d="M41.864,27.691c-.04.222-3.712,2.059-3.747,2.267-.811,4.805,1.246,6.421,1.666,6.661.072.01,3.376.462,11.376-1.766a8.921,8.921,0,0,0,5.9-4.618c.548,2.374-3.38,4.728-5.564,5.476A33.286,33.286,0,0,1,39.227,37.59c-3.755,4.128-6.755,6.78-7.864,7.216-.382.151-2.986-5.269-3.135-9.742,1.146-1.773,7.577-5.814,9.287-6.032C37.82,28.994,41.907,27.453,41.864,27.691Z"/><path fill="#f5b77a" d="M73,47.582c-.409-.068-2-1.319-2.453-1.064a9.967,9.967,0,0,0-2.451,1.665l1.961,1.3a8.351,8.351,0,0,0,2.235,2.234c.453.4,1.408.909,1.824.782,1.445-.439,2.605-2.622,2.683-2.852.206-.6-.114-.9-.655-1.182A12.777,12.777,0,0,0,73,47.582Z"/><path fill="#f2f2f2" d="M67.907,49.154s1.336,1.417,1.66,1.417,3.243-3.1,3.052-3.371a8.141,8.141,0,0,0-1.335-.965Z"/><path fill="#3787f6" d="M49.543,30.466c5.576,8.5,2.678,8.435,19.043,19.856,0,0,3.556-3.157,3.531-3.619s-8.86-6.815-10.686-9.021c-4.473-5.4-6.25-10.935-6.863-11.823C52.318,22.6,46.636,26.034,49.543,30.466Z"/></g><animateMotion dur={duration+"s"} repeatCount="1" fill="freeze" rotate="auto">
                    <mpath xlinkHref="#theMotionPath"/>
                </animateMotion></g>
            },{
                svg : <g id="cycle" transform={"scale(0.7,0.7) translate(-113,-100)"}><defs><style></style></defs><g class="cls-1"><g id="Layer_1" data-name="Layer 1"><path fill="#bd2e7a" d="M32.828,27.186,17.412,19.714s-4.844-1.144-5.146-.841c-.169.172,1.648,3.66,1.648,3.66L32.852,28.84Z"/><path d="M56.5,43.913a1.107,1.107,0,1,0,1.106-1.107A1.106,1.106,0,0,0,56.5,43.913Z"/><path fill="#d99b5d" d="M34.22,24.548c3.487,0,3.511,3.829,9.959,14.083,1.189.633,10.724,3.349,10.77,3.4,1.771.185,1.843-.353,3.012.124.392.161,1.765,1.7,1.609,1.861-.356.375-2.278-1.138-2.749.005-.206.5,1.554.953,1.227,1.491-.378.627-2.136-.417-2.33-.516-.6-.307-.892-1.182-1.962-1.353-.286-.046-11.082-1.284-11.388-1.588C40.557,40.239,31.135,33.1,30.6,27.868,30.541,27.309,32.342,24.548,34.22,24.548Z"/><path d="M61.423,38.46c.073.04-1.008-5.2-1.008-5.2s1.6-.423,1.473-1.388c-.247-1.949-.246-2.478-.954-3.081a3.219,3.219,0,0,0-2.856-.478c-.62.419-.027,3.331.169,3.79.625,1.46,1.58,1.262,1.58,1.262s.927,4.917.943,4.974C60.889,38.751,61.1,38.286,61.423,38.46Z"/><path fill="#f0d0e1" d="M72.695,87.112a9.189,9.189,0,1,0,9.187-9.055A9.122,9.122,0,0,0,72.695,87.112Z"/><path d="M69.568,87.114A12.317,12.317,0,1,0,81.883,74.975,12.229,12.229,0,0,0,69.568,87.114Zm3.831,0a8.485,8.485,0,1,1,8.484,8.364A8.424,8.424,0,0,1,73.4,87.114Z"/><path fill="#bd2e7a" d="M78.463,87.113a3.421,3.421,0,1,0,3.42-3.371A3.4,3.4,0,0,0,78.463,87.113Z"/><path d="M81.5,88.2a.883.883,0,0,0,.786-1.285L74.842,72.332a.883.883,0,0,0-1.573.8l7.444,14.586A.884.884,0,0,0,81.5,88.2Z"/><path d="M5.8,86.047a12.317,12.317,0,1,0,12.315-12.14A12.228,12.228,0,0,0,5.8,86.047Zm3.831,0a8.485,8.485,0,1,1,8.484,8.364A8.424,8.424,0,0,1,9.632,86.047Z"/><path fill="#f0d0e1" d="M9.062,86.046a9.056,9.056,0,1,0,9.054-8.923A8.989,8.989,0,0,0,9.062,86.046Z"/><path fill="#bd2e7a" d="M14.7,86.047a3.422,3.422,0,1,0,3.421-3.372A3.4,3.4,0,0,0,14.7,86.047Z"/><path d="M18.013,87.127a.882.882,0,0,0,.843-.624L23.6,71.127a.883.883,0,0,0-1.687-.521L17.169,85.983a.884.884,0,0,0,.584,1.1A.9.9,0,0,0,18.013,87.127Z"/><path d="M66.819,83.276l-3.056,4.555a3.543,3.543,0,0,1-3,1.569L36.2,88.982A3.97,3.97,0,0,1,32.4,85.929l-.7-2.935Z"/><path fill="#6e0c46" d="M8.9,60.93c-1.206,3.488-.281,11.008,2.079,11.4.6.1,7.512-5.9,16.632.135,3.793,2.51,3.191,8.108,5.231,8.852C34.2,81.811,60.6,81,62.354,80.647c3.991-.8,14.519-8.719,10.5-22.859-1.327-4.666-8.76-8.493-8.76-8.493s5.577-1.485,4.756-6.539c-.356-2.233-6.792-8.006-8.052-6.148-.41.6-4.627,6.743-3.395,9.17,1.345,2.652,7.749,6.082,8.413,16.973.332,6.385-1.538,11.766-3.227,14.059-.182,0-16.363-.144-16.546-.145a39.745,39.745,0,0,1-2.872-4.584c-2.921-5.173,2.586-8.088,2.586-8.088,2.088-.782,5.685-5.078-1.122-6.67-4.31-1.016-24.682-.935-28.65-.8a11.67,11.67,0,0,0-4.695,1.2C9.349,58.71,9.424,59.426,8.9,60.93Z"/><path fill="#4d4d4d" d="M65.815,62.751a24.278,24.278,0,0,1-2.8,13.379c-.262.45-.431.68-.431.68h-.116s4.308-.79,4.71-15.544c.141-5.154-4.445-11.847-6.771-14s-1.915-1.349.274-5.4a20.873,20.873,0,0,0,2.024-5.324c-.865-.386-1.574-.434-1.912.065-.41.6-4.627,6.743-3.395,9.17s7.524,6.2,8.345,15.919c.02.22.036.442.048.663C65.8,62.493,65.807,62.622,65.815,62.751Z"/><path fill="#1a1a1a" d="M47.224,58.321c1.583,1.939-9.495,2.342-16.927,2.342-9.475,0-17.467-1.958-19.008-2.933a11.691,11.691,0,0,1,4.7-1.207c3.968-.133,24.338-.216,28.648.8A8.569,8.569,0,0,1,47.224,58.321Z"/><polygon fill="#1a1a1a" points="45.856 77.026 41.497 78.299 63.762 78.433 62.487 77.226 45.856 77.026"/><path d="M62.685,40.653c.053.082,1.771-5.837,1.771-5.837s1.858.4,2.253-.647c.8-2.12,1.084-2.661.687-3.647a3.66,3.66,0,0,0-2.661-1.983c-.859.1-1.823,3.388-1.87,3.959-.148,1.819.934,2.117.934,2.117s-1.7,5.507-1.716,5.574C61.982,40.67,62.452,40.308,62.685,40.653Z"/><path d="M58.384,51.122a.881.881,0,0,0,.62-.254l4.926-4.855a.883.883,0,1,0-1.24-1.258L57.764,49.61a.883.883,0,0,0,.62,1.512Z"/><path fill="#8f1d5c" d="M72.278,76.623c8.417-6.606,19.553-1.164,18.175.838-.227.33-2.213,1.61-2.816,1.308-3.06-1.53-6.352-2.712-9.758-1.609-6.841,2.213-6.843,6.874-7.344,6.941-2.053.268-38.327.5-38.628,0-.177-.294-2.188.814-4.829-3.588-5.231-8.718-16.364-4.158-16.364-4.158S2.533,69.916,8.3,61.2c.131-.2.087,7.992,1.794,7.512,2.846-.8,7.981-1.073,15.777,2.28,6.371,2.74,8.737,9.919,9.12,9.792,1.152-.385,20.526.133,28.167.133C64.634,80.915,65.43,82,72.278,76.623Z"/><path fill="#bd2e7a" d="M9.124,59.343s5.953-1.417,16.625,1.416c8.1,2.148,12.943,16.608,13.62,18.749,7.436.105,17.571.134,23.326-.339,5.3-.434,9.048-14.752,6.5-22.2-1.436-4.194-6.468-7.951-6.468-7.951s7.255.824,10.425,5.4c5.432,7.847,2.46,14.305,7.578,17.5.044.028.049.081.028.152,6.439.174,9.474,4.107,9.474,4.107S88.461,78,88.039,77.662a11.847,11.847,0,0,0-11.971-1.509c-4.929,2.314-6.14,5.526-7.142,5.734-.008,0-26.264.071-35.251.094A4.057,4.057,0,0,1,29.927,79.5a10.784,10.784,0,0,0-6.258-6.225c-8.8-3.089-12.087.5-13.089-.138C3.874,68.843,9.124,59.343,9.124,59.343Z"/><path fill="#d375a7" d="M68.523,80.178C72.649,72.155,76,57.47,67.618,52.111l-.8-1.308C76.973,55.028,76.354,71.74,68.523,80.178Z"/><path fill="#d375a7" d="M37.272,78.635s-3.936-9.717-10.194-13.681c-5.836-3.7-15.071-2.235-17.168-2.146-1.67.072,1.341-2.548,1.341-2.548s9.121-.8,14.62,2.146C33.844,66.684,37.272,78.635,37.272,78.635Z"/><path fill="#d375a7" d="M81.668,72.532a13.53,13.53,0,0,1,7.645,3.286,25.146,25.146,0,0,0-9.791-1.542C79.331,74.292,80.665,72.422,81.668,72.532Z"/><path d="M56.538,49.835a1.642,1.642,0,1,0,1.64-1.62A1.629,1.629,0,0,0,56.538,49.835Z"/><path fill="#f5b77a" d="M30.373,21.8c-1.028.921,8.876,8.87,8.642,8.084-.2-.683.2-2.238-.6-3.152a7.033,7.033,0,0,1-1.584-2.645,10.008,10.008,0,0,1,.981-4.052,20.836,20.836,0,0,0,2.542.949,2.533,2.533,0,0,0,1.611.1c.706-.332-.19-1.065.687-2.563-.079-.253-2.709-.723-3.069-1.318.634.359,3.557.673,3.339-.043-.009-.057-.243-.791-.053-1.027,0,0,1.223-.2,1.385-.781.131-.477-1.266-1.648-1.358-2.651-.1-.922.741-1.713-.29-4.819a6.927,6.927,0,0,0-.333-.861c-.719-1.467-3.725-2.911-8.1-2.294-3.386.472-4.456,2.394-5.236,5.064-1.028,3.557,3.061,6.844,2.872,8.391A22.372,22.372,0,0,1,30.373,21.8Z"/><path fill="#d99b5d" d="M38.277,26.727c-.531-1.113-1.445-2.373-1.449-2.645a10.008,10.008,0,0,1,.981-4.052,20.264,20.264,0,0,0,2.516.943,14.584,14.584,0,0,1-2.6-1.327c-1.648-1.092-1.184-2.05-1.843-3.965.2,2.166-.395,3.913-.881,6C34.419,24.148,36.426,25.607,38.277,26.727Z"/><path fill="#d99b5d" d="M34.165,11.839c-.649-.294-1.318.277-1.539.866-.592,1.583.267,3.127,1.238,3.2a.667.667,0,0,0,.687-.577,2.118,2.118,0,0,1-1.308-.26c-1.5-1.393.57-3.936,1.177-2.011.023.076.081.373.193.37C34.9,13.415,34.74,12.1,34.165,11.839Z"/><path fill="#d99b5d" d="M33.963,13.816c-.249,0-.6.335-.347.556.137.123.371.039.529.129s.161.268.266.39c.045.054,0,.116.112.1.135-.021.124-.193.11-.3-.027-.2-.183-.287-.234-.451-.063-.206.261-.756-.25-.714C34.141,13.509,34.015,13.642,33.963,13.816Z"/><path fill="#333" d="M47.673,77.639c.135.3,3.172.889,3.613.881,3.563-.057,6.722.851,8.13-.9a1.328,1.328,0,0,0,.293-1.148c-.113-.244-1.487-.351-3.006-.737a6.9,6.9,0,0,1-3.3-1.648.2.2,0,0,0-.155-.078c-.377.006-.737,1.462-2.678,1.345-.975-.06-2.059-.407-1.964-1.346C48.284,75.121,47.016,76.032,47.673,77.639Z"/><path d="M47.673,77.639c.135.3,3.172.889,3.613.881,1.991-.031,4.158.286,6.018.143a3.457,3.457,0,0,0,2.112-1.043c-.777.416-2.306.793-5.276.414a24.365,24.365,0,0,1-6.634-1.565A2.21,2.21,0,0,0,47.673,77.639Z"/><path fill="#fff" d="M55.952,76.28c.024.18.345.23.444.188s.216-.477.307-.733c-.164-.042-.33-.089-.5-.136C56.16,75.827,55.93,76.1,55.952,76.28Z"/><path fill="#fff" d="M54.879,75.944a.368.368,0,0,0,.475.234,3.023,3.023,0,0,0,.394-.727c-.168-.054-.337-.118-.5-.187C55.148,75.551,54.877,75.8,54.879,75.944Z"/><path fill="#fff" d="M54.084,75.741c.112-.016.447-.683.51-.78a4.451,4.451,0,0,1-.57-.346c-.049.058-.345.61-.374.669C53.549,75.487,53.972,75.756,54.084,75.741Z"/><path fill="#fff" d="M53.327,74.12a3.326,3.326,0,0,1-4.883.625c-.081.846,3.408,1.945,5.032-.45Z"/><path fill="#41527a" d="M28.554,47.182c2.723,0,27.791,1.411,28.238,4.084.4,2.37-2.695,20.239-2.489,25.333,0,0-6.346-.781-7.42-1.171-.153-.056-.268-.057-.293-.537-.018-.35.739-1.724.733-2.245-.05-3.71,1.166-10.548,1.561-13.033.216-1.352.533-3.147.523-3.176,0,0-17.232.1-22.061-.906S24.529,47.182,28.554,47.182Z"/><path fill="#666" d="M48.239,78.467c.149.315,3.4.9,3.874.88,3.807-.123,7.2.794,8.671-1.1a1.411,1.411,0,0,0,.293-1.232c-.123-.258-1.594-.348-3.224-.735a7.383,7.383,0,0,1-3.555-1.7c-.064-.062-.116-.088-.166-.08-.4.01-.762,1.574-2.838,1.482-1.043-.048-2.207-.4-2.121-1.4C48.848,75.767,47.508,76.761,48.239,78.467Z"/><path fill="#333" d="M48.239,78.467c.149.315,3.4.9,3.874.88,2.128-.068,4.448.234,6.433.049a3.683,3.683,0,0,0,2.238-1.151c-.823.458-2.45.887-5.63.534a26.129,26.129,0,0,1-7.114-1.558A2.339,2.339,0,0,0,48.239,78.467Z"/><path fill="#fff" d="M57.06,76.874c.028.191.373.238.478.192s.223-.512.315-.788c-.175-.042-.353-.09-.532-.137C57.275,76.385,57.034,76.685,57.06,76.874Z"/><path fill="#fff" d="M55.908,76.533a.392.392,0,0,0,.512.241,3.206,3.206,0,0,0,.409-.784c-.182-.055-.363-.119-.54-.189C56.188,76.108,55.9,76.382,55.908,76.533Z"/><path fill="#fff" d="M55.056,76.329c.118-.018.465-.737.53-.842a4.857,4.857,0,0,1-.615-.359c-.05.063-.357.657-.388.721C54.479,76.067,54.935,76.348,55.056,76.329Z"/><path fill="#fff" d="M54.219,74.611a3.555,3.555,0,0,1-5.207.75c-.072.907,3.674,2.021,5.369-.566Z"/><path fill="#516799" d="M27.95,47.182c1.676-.269,28.973,3.094,30.27,5.475,1.5,2.757-2.019,10.27-2.806,17.063-.059.513-.093,1.7-.135,2.193-.036.418.488,2.73.439,3.124-.2,1.562-1.513,1.318-2.245,1.416s-4.1-.684-5.321-.439.147-2.636.147-2.636c.829-6.639,1.058-11.131,1.513-13.472a12.173,12.173,0,0,1,1.22-3.222s-20.165,1.161-24.591-.851S26.446,47.423,27.95,47.182Z"/><path fill="#1b1c20" opacity="0.2" d="M29.653,51.559s24.7,1.464,25.284,2.538S52.3,75.379,52.3,75.379l-.585.293S54.937,54.39,54.546,54.1s-26.357-2.44-26.357-2.44Z"/><polygon fill="#1b1c20" opacity="0.2" points="26.822 53.902 34.046 54.976 33.07 56.733 32.289 56.636 33.07 55.464 26.724 54.39 26.822 53.902"/><path fill="#3787f6" d="M24.975,56.027c.806.2,6.662-.731,9.344-7.435.653-1.625,3.374-.06,3.269-1.121-.071-.749-2.316-2.565-1.016-6.537,0-.008,0-.012.008-.016.792-2.448,1.828-1.9,2.605-6.2.483-2.774-.047-7.6-.437-7.787-3.218-1.542-4.358-3.284-8.181-6.771-8.345,11.8-6.307,17.034-8.185,24.812C21.749,47.608,23.893,54.1,24.975,56.027Z"/><path opacity="0.4" d="M27.63,55.508a11.812,11.812,0,0,0,6.689-6.916c.653-1.625,3.374-.06,3.269-1.121-.071-.749-2.316-2.565-1.016-6.537,0-.008,0-.012.008-.016.792-2.448,1.828-1.9,2.605-6.2.055-.313-2.488-6.069-5.241-7.084-2.932-1.082-5.529-1.267-5.56,2.11-.031,3.585,4.221,7.625,4.662,11.19.578,4.674-3.051,6.577-2.954,7.115s2.929-2.726,3.71-2.3-4.247,5.4-6.882,7.957c3.953-1.66,3.27-4.051,7.321-5.955C32.24,52.047,27.482,55.491,27.63,55.508Z"/><path opacity="0.4" d="M38.829,27.446a14.4,14.4,0,0,1-4.393-2.879c-1.806-1.856-3.953-3.906-3.953-3.906l-.391.489s1.806,1.659,4.93,4.49a10.954,10.954,0,0,0,3.905,2.49Z"/><path fill="#f5b77a" d="M33.851,25.252c3.957,2.348,5.7,12.067,7.512,15.626.881.566,14.571,5.63,14.586,5.634.818.131,3.037-.4,3.655-.1a4.147,4.147,0,0,1,1.632,2.168,5.267,5.267,0,0,1-.995,2.024c-1.032-.019-.1-1.62-1.5-2.123-2.124-.516-1.828,1.371-2.493,1.352a3.214,3.214,0,0,1-2.582-1.208c-.1-.167-13.765-2.872-14.754-3.655-1.038-.822-5.332-7.041-8.685-12.944C26.83,26.041,31.577,23.9,33.851,25.252Z"/><path fill="#3787f6" d="M34.436,24.567c1.411.813,3.2,4.421,4.393,7.419,0,0-6.2,5.027-6.931,4.393s-3.545-5.694-3.545-7.841C28.353,25.653,30.948,22.555,34.436,24.567Z"/><path opacity="0.4" d="M38.1,31.888a19.965,19.965,0,0,1-6,4.241,4.44,4.44,0,0,1-.5-.809c1.993.476,5.4-2.755,6.257-4.261Z"/><path fill="#333" d="M27.23,7.429c8.061-8.144,16.355-.5,16.065.761s-3.827.453-4.725.7c-2.726.808-1.608,5.7-.7,6.549s4.182,1.163,4.97.847c.23-.092.462.614.142.769s-3.212-.073-3.06.549,2.959,1.275,2.715,1.841c-.408.818,1.393,5.267-.928,4.737-2.08-.474-5.792-3.529-6.31-4.348-1.044-1.651-.36-3.3-.2-5.2-.379-1.476-1.729-2.769-2.721-1.452-.884,1.174.456,2.153.746,3.065.265.85-1.731,2.785-1.826,2.832-.576-2.255-3.079-3.236-3.885-4.822C27.493,14.23,25.423,10.326,27.23,7.429Z"/><path fill="#0f0a00" d="M41.091,11.655a31.418,31.418,0,0,0-7.117-1.31c-1.9.093-2.532,2.366-2.536,2.384l.406.314c.015-.066.514-2.049,2.139-2.13,1.552-.076,5.981,1.272,6.985,1.633-.242,1,.19,2.1.667,2.144,1.012.1,1.228-.79,1.317-1.713C43.139,11.056,41.836,11.682,41.091,11.655Z"/><path fill="#240c00" d="M27.346,10.441l.859-.113a11.3,11.3,0,0,0,2.846,5.378A15.478,15.478,0,0,0,34.632,18.7a16.116,16.116,0,0,0,1.9-4.457,26.047,26.047,0,0,0,.911-5.924l.868-.012a26.33,26.33,0,0,1-.937,6.109,16.507,16.507,0,0,1-2.14,4.907c.729,1.1,2.068,3.051,2.827,3.347,0,0-.628,1.058-1.014,1.144s-1.855-2.794-2.662-4.252c-1.392-1.165-1.7-.849-4-3.337A11.876,11.876,0,0,1,27.346,10.441Z"/><path fill="#6a1ca6" d="M29.586,14.572c1.417-1.008.737-3.11,2.076-4.273,1.785-1.551,4.107-.471,6.144-.476,1.777,0,2.9-.881,4.507-1.506l1.067-.431c.238,2.011.182,1.9-2.884,3.176-1.154.481-4.012,2.052-5.216,1.632-1.042-.363-.9-1.242-2.4-.638-2.171.872-.715,2.641-1.584,3.269-1.437,1.038-3.907.611-5.261-.272C27.179,14.86,28.626,15.256,29.586,14.572Z"/><path fill="#bd2e7a" d="M40.417,3.433C33.97-1.8,24.936,3.342,24.259,8.856c-.517,4.2,1.292,6.289,1.682,6.539.313.205,5.663,1.338,4.882-2.292-.522-2.426,2.846-3.8,4.483-1.762,1.156,1.443,7.83-2.171,8.249-2.814A9.356,9.356,0,0,0,40.417,3.433Z"/><path fill="#6a1ca6" d="M35.1,8.47a1.119,1.119,0,0,0,1.381.67,1.009,1.009,0,0,0,.74-1.27A1.121,1.121,0,0,0,35.839,7.2,1.008,1.008,0,0,0,35.1,8.47Z"/><path fill="#6a1ca6" d="M39.525,7.043a1.123,1.123,0,0,0,1.382.668,1.009,1.009,0,0,0,.741-1.269,1.123,1.123,0,0,0-1.382-.67A1.011,1.011,0,0,0,39.525,7.043Z"/><path fill="#6a1ca6" d="M23.257,38.69c0,.208-3,2.507-3,2.7.1,4.489,2.24,5.595,2.662,5.739.067,0,3.136-.167,9.99-3.57a9.21,9.21,0,0,0,3.056-2.388l.4.612a12.221,12.221,0,0,1-3,2.494,30.686,30.686,0,0,1-10.777,3.828C19.9,52.493,17.648,55.413,16.721,56c-.319.2-3.617-4.251-4.527-8.273.73-1.8,5.849-6.576,7.36-7.069C19.822,40.57,23.255,38.467,23.257,38.69Z"/></g></g><animateMotion dur={duration+"s"} repeatCount="1" fill="freeze" rotate="auto">
                    <mpath xlinkHref="#theMotionPath"/>
                </animateMotion></g>
            }];

            var index = this.journeyId%bikes.length;
            return bikes[index];
        },


    });

    //// ENUMs
    JourneyClass.Status = {
        DRAFT: 1,
        SUBMITTED: 2,
        APPROVED: 3,
        REJECTED: 4,
        STARTED: 5,
        COMPLETED: 6,
        RESUBMITTED: 7,
        REOPENED: 8
    };

    JourneyClass.JourneyStatus = {
        NOT_STARTED: 1,
        IN_PROGRESS: 2,
        COMPLETED: 3
    }

    JourneyClass.AssignmentTypes = {
        ALL_AT_ONCE: 1,
        AS_I_LEARN: 2
    };

    JourneyClass.AssignmentFlows = {
        FLEXIBLE: 1,
        RIGID: 2,
        DRIP: 3
    };

    JourneyClass.JourneyType = {
        NORMAL: 1,
        PERSONALIZED: 2
    };

    JourneyClass.IDAPCriteria = [{
        fieldId: 6,
        listItemIds: [6347, 6349, 6350, 6351, 6353, 6356, 6358, 6434, 6363, 6419, 6422, 6397, 6426, 6360, 6414, 6388, 6411, 6415, 6396, 6386, 6394, 6430, 6431, 6435]
    }];

    JourneyClass.LearningItemType =
    {
        MODULE : 1,
        ARTIFACTS : 2,
        COACHING : 3,
        EVALUATION : 4,
        OJT: 5
    }

    JourneyClass.JourneyModulesType = 
    {
        SELFPACED: 1,
        LIVE: 2,
        MOOC: 3,
        CLASSROOM: 4,
        ARTIFACT: 5,
        EVALUATION: 6,
        EVALUATION_360: 7,
        OJT: 8
    }

    JourneyClass.EnrollmentType = {
        PUSH: 1,
        SELF: 2
    }

    JourneyClass.Tabs = {
        STANDARD_CONFIG: "standardConfig",
        STANDARD_SEQUENCE: "standardSequence",
        STANDARD_AUDIENCE: "standardAudience",
        STANDARD_ANALYTICS: "standardAnalytics",
        STANDARD_SURVEY_ANALYTICS: "standardSurveyAnalytics",
        STANDARD_SCORECARD: "standardScorecard",

        ADAPTIVE_CREATE: "adaptiveCreate",
        ADAPTIVE_CONFIG: "adaptiveConfig",
        ADAPTIVE_PLAN: "adaptivePlan",
        ADAPTIVE_ANALYTICS: "adaptiveAnalytics"

    }

    return JourneyClass;
})();

module.exports = Skilltron.model.Journey;
