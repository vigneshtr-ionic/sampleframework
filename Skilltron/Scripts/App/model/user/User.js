const { TEXT_TO_SPEECH_SERVICE_PROVIDER } = require("../../data/autoTranslate/LanguageOptions");

Utils.namespace("Skilltron.model");

Skilltron.model.User = (function () {

    var UserClass = function (config) {
        config = config || {};

        this.firstName = config.firstName || "";
        this.lastName = config.lastName || "";
        this.userName = config.userName || "";
        this.password = config.password || "";
        this.userId = config.userId || 0;
        this.email = config.email || "";
        this.mobileNumber = config.mobileNumber || "";
        this.roleName = config.roleName || "";
        this.defaultMetaValue = config.defaultMetaValue;
        this.userImage = config.userImage || "";
        this.profilePic = config.profilePic || "";
        this.userStatus = config.userStatus || UserClass.UserStatus.ACTIVE;
        this.userPreferredLanguage = config.userPreferredLanguage || "";
        this.allowedContexts = config.allowedContexts || []; // array of allowed user contexts per S.UserContexts
        this.productPermissions = config.productPermissions || [];
        this.applicationSettings = config.applicationSettings || [];
        this.metaInformation = config.metaInformation; // Organizational MetaData - Object in JSON format
        this.isUserOnboarded = config.isUserOnboarded;
        this.isFirstLoginAfterOnboarding = false;
        this.organizationalMetaDataFields = (config.organizationalMetaDataFields || []).map(function (metaField) {
            return new Skilltron.model.UserDefinedField(metaField);
        }); // List of user-defined fields with values
        this.clientSegment = config.clientSegment || UserClass.ClientSegments.CORPORATE;
        this.dbPointer = config.dbPointer || "";
        this.region = config.region;
        this.organizationName = config.organizationName || "";
        this.userProfileUrlInfo = config.userProfileUrlInfo || {};
        this.systemSettings = config.systemSettings || {};
        this.adminRestrictionsData = {udfValues: config.adminRestrictionsData} || {
            udfValues: [],
            key: new Date().valueOf()
        };
        this.restrictedAdminConfiguration = config.restrictedAdminConfiguration || [];
        this.restrictedUdfsOnUserCreation = config.restrictedUdfs || [];
        this.pendingSurveys = config.pendingSurveys || [];
        this.localUserPreference = (config.userId && config.dbPointer) /* Checking this to avoid exception on New user creation */ ? Skilltron.model.LocalUserPreference.getCurrentLocalUserPreference(config.userId, config.dbPointer)
            || Skilltron.model.LocalUserPreference.setCurrentLocalUserPreference(new Skilltron.model.LocalUserPreference({
                userId: config.userId,
                dbPointer: config.dbPointer
            })) : null;
        this.userLicenseValue = config.userLicenseValue || "";
        this.profileHeadline = config.profileHeadline || "";
        this.profileDescription = config.profileDescription || "";
        this.visualStyle = UserClass.VisualStyles.FLAT_FANTASY
        if (config.preference) {
            this.baseUserContext = this.determineUserContext(config.preference);
            this.visualStyle = (config.preference.onboardingData || {} ).visualStyle?.toLowerCase() || UserClass.VisualStyles.FLAT_FANTASY;
        }
    };

    Utils.extend(UserClass.prototype, {
        determineUserContext: function (preference) {
            /// sub-class will implement this method
        },

        getStartPageForUser: function (userContext) {
            /// sub-class will implement this method
        },

        getPermittedUserContexts: function () {
            /// sub-class will implement this method
        },

        getBaseUserContext: function () {
            return this.baseUserContext;
        },

        getFullName: function () {
            return "{0} {1}".format(this.firstName, this.lastName);
        },

        getThumbnailUrl: function () {
            return Skilltron.app.SimpleFileHelper.getThumbnailUrl(this.userImage);
        },

        setAllowedContexts: function (contextArray) {
            this.allowedContexts = [].concat(contextArray);
        },

        setPendingSurveys: function (pendingSurveys) {
            this.pendingSurveys = pendingSurveys;
        },

        setOrganizationalUserDefinedFields: function (userdefinedFields) {
            this.organizationalMetaDataFields = userdefinedFields;
        },

        hasContext: function (applicableContexts) {
            var result = false;
            for (var i = 0; i < applicableContexts.length; i++) {
                if (this.allowedContexts.contains(applicableContexts[i])) {
                    result = true;
                    break;
                }
            }
            return result;
        },

        checkForExclusiveContext : function () {
            if(this.allowedContexts.length > 1) return false
            return this.allowedContexts[0]
        },

        checkAndGetExclusiveContextBotWidgetId : function () {
            const chatSupportConfig = this.getChatSupportConfiguration();
            const exclusiveContext = this.checkForExclusiveContext();
            const exclusiveContextWidgetId = exclusiveContext && chatSupportConfig?.exclusiveContexts?.[exclusiveContext];
            return !!exclusiveContextWidgetId ? exclusiveContextWidgetId : false;
        },

        isK12Segment: function () {
            return this.clientSegment === UserClass.ClientSegments.K12;
        },

        toDisallowPasswordChange: function (currentUserContext) {
            if (Skilltron.model.User.isAdministrator(currentUserContext)) {
                return false;
            }

            var settingToCheck = Skilltron.model.User.isLearner(currentUserContext) ?
                Skilltron.model.ApplicationSettingTypes.DISALLOW_STUDENTS_CHANGING_PASSWORD :
                Skilltron.model.ApplicationSettingTypes.DISALLOW_TEACHERS_CHANGING_PASSWORD;

            var passwordSettingValue = this.getSettingValue(settingToCheck);
            return passwordSettingValue ? passwordSettingValue.toLowerCase() === "true" : false;
        },

        toDisallowProfileUpdate: function (currentUserContext) {
            if (Skilltron.model.User.isAdministrator(currentUserContext)) {
                return false;
            }

            var settingToCheck = Skilltron.model.User.isLearner(currentUserContext) ?
                Skilltron.model.ApplicationSettingTypes.DISALLOW_STUDENTS_CHANGING_PROFILE :
                Skilltron.model.ApplicationSettingTypes.DISALLOW_TEACHERS_CHANGING_PROFILE;

            var passwordSettingValue = this.getSettingValue(settingToCheck);
            return passwordSettingValue ? passwordSettingValue.toLowerCase() === "true" : false;
        },

        toShowContactUsSetting: function () {
            var contactUsDisplaySettingValue = this.getSettingValue(Skilltron.model.ApplicationSettingTypes.CONTACT_US_NEEDED);
            return contactUsDisplaySettingValue ? contactUsDisplaySettingValue.toLowerCase() === "true" : false;
        },

        toShowMoreOptionsSetting: function () {
            var moreOptionsSettingValue = this.getSettingValue(Skilltron.model.ApplicationSettingTypes.MORE_OPTIONS_MENU_NEEDED);
            return moreOptionsSettingValue ? moreOptionsSettingValue.toLowerCase() === "true" : false;
        },

        toAllowOfflineAccess: function () {
            var allowOfflineAccessSettingValue = this.getSettingValue(Skilltron.model.ApplicationSettingTypes.ALLOW_OFFLINE_ACCESS);
            return allowOfflineAccessSettingValue ? allowOfflineAccessSettingValue.toLowerCase() === "true" : false;
        },

        isSelfServiceEnabled: function () {
            var selfServiceEnabled = this.getSettingValue(Skilltron.model.ApplicationSettingTypes.SELF_SERVICE_ENABLED);
            return selfServiceEnabled ? selfServiceEnabled.toLowerCase() === "true" : false;
        },

        toOpenLiveClassInIframe: function () {
            var openLiveClassInIframe = this.getSettingValue(Skilltron.model.ApplicationSettingTypes.OPEN_LIVE_CLASS_IN_IFRAME);
            return openLiveClassInIframe ? (openLiveClassInIframe.toLowerCase() === "true" && this.isK12Segment()) : false;
        },

        newLiveModuleExperience: function () {
            var openLiveClassInIframe = this.getSettingValue(Skilltron.model.ApplicationSettingTypes.OPEN_LIVE_CLASS_IN_IFRAME);
            return openLiveClassInIframe ? (openLiveClassInIframe.toLowerCase() === "true" && !this.isK12Segment()) : false;
        },

        getDefaultSurveyTemplateId: function () {
            return this.getSettingValue(Skilltron.model.ApplicationSettingTypes.DEFAULT_CLASSROOM_SURVEY_TEMPLATE);
        },

        getPasswordComplexityRegex: function () {
            var passwordComplexityRegex = this.getSettingValue(Skilltron.model.ApplicationSettingTypes.PASSWORD_COMPLEXITY);
            return passwordComplexityRegex ? passwordComplexityRegex : "";
        },

        getLeaderboardConfiguration: function () {
            var leaderBoardConfig = this.getSettingValue(Skilltron.model.ApplicationSettingTypes.LEADERBOARD_CONFIGURATION);
            return leaderBoardConfig ? JSON.parse(leaderBoardConfig) : "";
        },

        getModuleCertificateConfiguration: function () {
            var certificationConfiguration = this.getSettingValue(Skilltron.model.ApplicationSettingTypes.MODULE_CERTIFICATE_PREFERENCES);
            return certificationConfiguration ? JSON.parse(certificationConfiguration) : "";
        },

        getModuleThemesConfiguration: function () {
            var clientEntitlementSettingValue = this.getSettingValue(Skilltron.model.ApplicationSettingTypes.CLIENT_ENTITLEMENTS);
            var settingValue = JSON.parse(clientEntitlementSettingValue);
            return settingValue.webEntitlements.selfpacedModuleThemes;
        },

        isNLPSearchEnabled: function () {
            var nlpSettings = this.getSettingValue(Skilltron.model.ApplicationSettingTypes.NLP_SEARCH_CONFIGURATION);
            return !!nlpSettings;
        },

        isCerebroSearchEnabled: function () {
            var nlpSettings = this.getSettingValue(Skilltron.model.ApplicationSettingTypes.NLP_SEARCH_CONFIGURATION);
            return nlpSettings && JSON.parse(nlpSettings)?.searchConfiguration?.provider == "cerebro";
        },

        isArtifactSearchV2Enabled: function () {
            var nlpSettings = this.getSettingValue(Skilltron.model.ApplicationSettingTypes.NLP_SEARCH_CONFIGURATION);
            return nlpSettings && JSON.parse(nlpSettings)?.searchConfiguration?.artifactConfiguration?.enabled == true;
        },

        isArtifactEnabled: function () {
            var settingValue = this.getSettingValue(Skilltron.model.ApplicationSettingTypes.MODULES_CONFIGURATION);
            var platformModulesConfig = settingValue ? JSON.parse(settingValue) : [];
            return platformModulesConfig?.artifactModuleConfig?.enabled || false
        },

        isLxpGrowthManagerAssessmentEnabled: function () {
            var skillScoringConfigStr = this.getSettingValue(Skilltron.model.ApplicationSettingTypes.SKILL_SCORING_CONFIGURATION);
            var skillScoringConfig = JSON.parse(skillScoringConfigStr || "{}");
            return skillScoringConfig?.managerAssesmentConfiguration?.isEnabled == true || false;
        },

        getConfiguredProgramCategoriesForLXP: function () {
            var skillScoringConfigStr = this.getSettingValue(Skilltron.model.ApplicationSettingTypes.SKILL_SCORING_CONFIGURATION);
            var skillScoringConfig = JSON.parse(skillScoringConfigStr || "{}");
            return skillScoringConfig.skillCategoryIds || {};
        },

        isAutoCreatePersonalizedJourneyEnabled : function () {
            var skillScoringConfigStr = this.getSettingValue(Skilltron.model.ApplicationSettingTypes.SKILL_SCORING_CONFIGURATION);
            var skillScoringConfig = JSON.parse(skillScoringConfigStr || "{}");
            return skillScoringConfig.autoCreatePersonalisedJourney;

        },

        getLearningProgressWidgetConfiguration() {
            const landingPageConfig = this.getLearnerLandingPageConfiguration();
            const widgetsConfig = landingPageConfig?.widgets || [];
            return widgetsConfig.find(widget => widget.componentId === Skilltron.model.CorporateWidgetKeys.LEARNING_PROGRESS);
        },

        getAllowedFilterFacets: function () {
            var pageConfig = this.getLearnerLandingPageConfiguration();
            var learnerPageWidgets = (pageConfig.default || pageConfig).widgets || [];
            var learnerSearchWidgetConfig = learnerPageWidgets.find(function (widget) {
                return widget.componentId === "learnerSearch";
            });
            return learnerSearchWidgetConfig && learnerSearchWidgetConfig.allowedFilterFacets ? learnerSearchWidgetConfig.allowedFilterFacets : [];
        },

        getCustomModulesConfig: function () {
            var pageConfig = this.getLearnerLandingPageConfiguration();
            var learnerPageWidgets = (pageConfig.default || pageConfig).widgets || [];
            var customModulesWidgets = learnerPageWidgets.find(function (widget) {
                return widget.componentId === "customModulesView";
            });
            return customModulesWidgets && customModulesWidgets.customModuleConfig ? customModulesWidgets.customModuleConfig : {};
        },

        getSkillsWidgetConfig: function () {
            var pageConfig = this.getLearnerLandingPageConfiguration();
            var learnerPageWidgets = (pageConfig.default || pageConfig).widgets || [];
            return learnerPageWidgets.find(function (widget) {
                return widget.componentId === "skillsView" || widget.componentId === "categorizedSkillsView";
            });
        },

        getPersonalisedSkillsWidgetConfig: function () {
            var pageConfig = this.getLearnerLandingPageConfiguration();
            var learnerPageWidgets = (pageConfig.default || pageConfig).widgets || [];
            return learnerPageWidgets.find(function (widget) {
                return widget.componentId === "personalizedSkillsView";
            });
        },

        getMyReporteesWidgetConfig: function () {
            var pageConfig = this.getLearnerLandingPageConfiguration();
            var learnerPageWidgets = (pageConfig.default || pageConfig).widgets || [];
            return learnerPageWidgets.find(function (widget) {
                return widget.componentId === "myReportees";
            });
        },

        canShowProgramScore: function () {
            var skillsWidgetConfig = this.getSkillsWidgetConfig();
            var showProgramScore = skillsWidgetConfig ? skillsWidgetConfig.showProgramScore : false;
            return showProgramScore;
        },

        getRecommendationsWidgetConfig: function () {
            var pageConfig = this.getLearnerLandingPageConfiguration();
            var learnerPageWidgets = (pageConfig.default || pageConfig).widgets || [];
            return learnerPageWidgets.find(function (widget) {
                return widget.componentId === "learningRecommendations";
            });
        },

        getSkillsWidgetComponentId: function () {
            var pageConfig = this.getLearnerLandingPageConfiguration();
            var learnerPageWidgets = (pageConfig.default || pageConfig).widgetsOrdering || [];
            return learnerPageWidgets.indexOf("personalizedSkillsView") > -1 ? "personalizedSkillsView" : "categorizedSkillsView";
        },

        canShowContentFolderTile: function () {
            var pageConfig = this.getLearnerLandingPageConfiguration();
            var learnerPageWidgets = (pageConfig.default || pageConfig).widgetsOrdering || [];
            return learnerPageWidgets.indexOf("categorizedSkillsView") > -1 && this.isTrainerSkillsViewV2Enabled();
        },

        isPersonalisedSkillEnabled: function () {
            return this.getSkillsWidgetComponentId() === "personalizedSkillsView";
        },

        getDefaultSearchSortType: function() {
            var nlpSettings = this.getSettingValue(Skilltron.model.ApplicationSettingTypes.NLP_SEARCH_CONFIGURATION);
            if(!nlpSettings){
                return;
            }
            var settingValue = JSON.parse(nlpSettings);
            return settingValue.defaultSortType;
        },

        isKPIMetricsEnabled: function () {
            var clientEntitlementSettingValue = this.getSettingValue(Skilltron.model.ApplicationSettingTypes.CLIENT_ENTITLEMENTS);
            var settingValue = JSON.parse(clientEntitlementSettingValue);
            return settingValue.appEntitlements.canShowMetrics === true;
        },

        isArtifactSearchEnabled: function () {
            return this.getPlatformModuleConfiguration().isArtifactModuleEnabled();
        },

        isArtifactCommentsEnabled: function () {
            return this.getPlatformModuleConfiguration().isArtifactCommentsEnabled();
        },

        isGo1Enabled: function () {
            var clientEntitlementSettingValue = this.getSettingValue(Skilltron.model.ApplicationSettingTypes.CLIENT_ENTITLEMENTS);
            var settingValue = JSON.parse(clientEntitlementSettingValue);
            return settingValue.webEntitlements.isGo1Enabled === true;
        },

        isContentPermissionsEnabled: function () {
            return this.getSettingConfig(Skilltron.model.ApplicationSettingTypes.CLIENT_ENTITLEMENTS)
            .webEntitlements.isContentPermissionsEnabled === true;
        },

        isNon5PLInstance: function () {
            var systemConfigStr = this.getSettingValue(Skilltron.model.ApplicationSettingTypes.SYSTEM_CONFIGURATION),
            systemConfig = JSON.parse(systemConfigStr || "{}")?.lxpConfigurations["defaults"];
            return !!systemConfig?.skillFrameworkCode     
        },

        isAutoResetAllowed: function () {
            return this.getPlatformModuleConfiguration().isAutoResetAllowed();
        },
        getLiveModuleCompletionThreshold:function () {
            var defaultThresholdValue =80;
            var liveModuleConfig = this.getPlatformModuleConfiguration().liveModuleConfig;
            if(liveModuleConfig){
                return liveModuleConfig.completionThreshold || defaultThresholdValue;
            }
            return defaultThresholdValue;
        },
        isAllSessionsAttendanceImportant: function () {
            return this.getPlatformModuleConfiguration().isAllSessionAttendanceTobeConsideredForCompletion();
        },

        isFlashcardTemplateAvailable: function () {
            var flashcardConfig = this.getFlashcardConfiguration();
            return flashcardConfig !== "" && flashcardConfig["enabled"] == true;
        },


        isFlashCardFeatureEnabled: function(){
            var flashcardConfig = this.getFlashcardConfiguration();
            return flashcardConfig !== "" && flashcardConfig["featureEnabled"] == true;
        },

        isTextToSpeechFeatureAvailable: function () {
            var textToSpeechConfig = this.getTextToSpeechConfig();
            //by default Text to Speech is enabled
            return textToSpeechConfig == "" || (typeof textToSpeechConfig["enabled"] === "undefined" || !!textToSpeechConfig["enabled"]);
        },

        getTextToSpeechConfig: function () {
            var textToSpeechConfig = this.getSettingValue(Skilltron.model.ApplicationSettingTypes.TEXT_TO_SPEECH_CONFIGURATION);
            return textToSpeechConfig ? JSON.parse(textToSpeechConfig) : {};
        },

        getTextToSpeechProvider: function () {
            var textToSpeechConfig = this.getTextToSpeechConfig();
            return textToSpeechConfig?.speechProvider || TEXT_TO_SPEECH_SERVICE_PROVIDER.AMAZON_POLLY;
        },

        getFlashcardConfiguration: function () {
            var flashcardConfiguration = this.getSettingValue(Skilltron.model.ApplicationSettingTypes.FLASHCARD_CONFIGURATION);
            return flashcardConfiguration ? JSON.parse(flashcardConfiguration) : "";
        },

        isEducationCertificateEnabled: function () {
            var clientEntitlementSettingValue = this.getSettingValue(Skilltron.model.ApplicationSettingTypes.CLIENT_ENTITLEMENTS);
            var settingValue = JSON.parse(clientEntitlementSettingValue);
            return (typeof settingValue.webEntitlements.isEducationCertificateEnabled !== "undefined" && settingValue.webEntitlements.isEducationCertificateEnabled === true);
        },

        getQuizV2Config: function () {
            var clientEntitlementSettingValue = this.getSettingValue(Skilltron.model.ApplicationSettingTypes.CLIENT_ENTITLEMENTS);
            var settingValue = JSON.parse(clientEntitlementSettingValue);
            return settingValue?.webEntitlements?.quizV2Config || {};
        },

        isQuizV2Enabled: function () {
            return this.getQuizV2Config()?.isEnabled === true;
        },

        isGenAiQuizAuthoringEnabled: function () {
            return this.getQuizV2Config()?.isGenAiQuizAuthoringEnabled === true;
        },

        isNewLearnerLandingPageEnabled: function () {
            var clientEntitlementSettingValue = this.getSettingValue(Skilltron.model.ApplicationSettingTypes.CLIENT_ENTITLEMENTS);
            var settingValue = JSON.parse(clientEntitlementSettingValue);
            return settingValue?.webEntitlements?.isNewLearnerLandingPageEnabled || false;
        },

        isLearnerDashboardEnabled: function () {
            var clientEntitlementSettingValue = this.getSettingValue(Skilltron.model.ApplicationSettingTypes.CLIENT_ENTITLEMENTS);
            var settingValue = JSON.parse(clientEntitlementSettingValue);
            return settingValue?.webEntitlements?.isLearnerDashboardEnabled || false;
        },

        getPreferredExportUDFLimit: function () {
            var clientEntitlementSettingValue = this.getSettingValue(Skilltron.model.ApplicationSettingTypes.CLIENT_ENTITLEMENTS);
            var settingValue = JSON.parse(clientEntitlementSettingValue);
            return settingValue?.webEntitlements?.preferredExportUDFLimit || 15;
        },

        isApiResponseCachingEnabled: function () {
            var systemConfigStr = this.getSettingValue(Skilltron.model.ApplicationSettingTypes.SYSTEM_CONFIGURATION),
                systemConfig = JSON.parse(systemConfigStr || "{}");
            return systemConfig?.apiResponseCachingConfiguration?.isEnabled || false;
        },

        isLearningWalletEnabled: function () {
            var clientEntitlementSettingValue = this.getSettingValue(Skilltron.model.ApplicationSettingTypes.LEARNING_WALLET_CONFIGURATION);
            var settingValue = JSON.parse(clientEntitlementSettingValue);
            return (typeof settingValue.enabled !== "undefined" && settingValue.enabled === true);
        },

        getLearningWalletConfig: function () {
            var clientEntitlementSettingValue = this.getSettingValue(Skilltron.model.ApplicationSettingTypes.LEARNING_WALLET_CONFIGURATION);
            return JSON.parse(clientEntitlementSettingValue);
        },

        getPeopleEvaluationConfig: function () {
            var systemConfigStr = this.getSettingValue(Skilltron.model.ApplicationSettingTypes.SYSTEM_CONFIGURATION),
                systemConfig = JSON.parse(systemConfigStr || "{}");
            var peopleEvaluationConfig = systemConfig && systemConfig.peopleEvaluationConfiguration ? systemConfig.peopleEvaluationConfiguration : {};
            peopleEvaluationConfig.evaluationsWebUrl = Skilltron.app.AppHelper.getEvaluationWebUrl();
            peopleEvaluationConfig.evaluationsApiUrl = Skilltron.app.AppHelper.getEvaluationMicroServiceAPIUrl("");
            return peopleEvaluationConfig;
        },

        getSkillBuilderConfig: function () {
            var systemConfigStr = this.getSettingValue(Skilltron.model.ApplicationSettingTypes.SYSTEM_CONFIGURATION),
                systemConfig = JSON.parse(systemConfigStr || "{}");
            var skillBuilderConfiguration = systemConfig && systemConfig.skillBuilderConfiguration ? systemConfig.skillBuilderConfiguration : {};
            return skillBuilderConfiguration;
        },

        getPostgreSQLConfig: function () {
            var systemConfigStr = this.getSettingValue(Skilltron.model.ApplicationSettingTypes.SYSTEM_CONFIGURATION),
                systemConfig = JSON.parse(systemConfigStr || "{}");
            var postgreSQLConfiguration = systemConfig && systemConfig.postgreSQLConfiguration ? systemConfig.postgreSQLConfiguration : {};
            return postgreSQLConfiguration;
        },

        getPerformanceVsPotentialConfig: function () {
            var systemConfig = this.getSettingConfig(Skilltron.model.ApplicationSettingTypes.SYSTEM_CONFIGURATION);
            return systemConfig?.performanceVsPotentialConfiguration || {};
        },

        getHackerearthConfiguration: function () {
            var systemConfig = this.getSettingConfig(Skilltron.model.ApplicationSettingTypes.SYSTEM_CONFIGURATION);
            return systemConfig?.hackerearthConfiguration || {};
        },

        canDownloadActivity: function()
        {
            var systemConfigStr = this.getSettingValue(Skilltron.model.ApplicationSettingTypes.SYSTEM_CONFIGURATION),
            systemConfig = JSON.parse(systemConfigStr || "{}");
            return (typeof systemConfig.clientDefaults.allowActivityDownload !== "undefined" && systemConfig.clientDefaults.allowActivityDownload === true);
        },

        isHackerearthAssessmentEnabled: function()
        {
            return this.getHackerearthConfiguration().isEnabled === true;
        },

        getMettlAssessmentConfiguration: function () {
            var systemConfig = this.getSettingConfig(Skilltron.model.ApplicationSettingTypes.SYSTEM_CONFIGURATION);
            return systemConfig?.mercermettlConfiguration || {};
        },

        isMettlAssessmentEnabled: function()
        {
            return this.getMettlAssessmentConfiguration().isEnabled === true;
        },

        getIMochaAssessmentConfiguration: function () {
            var systemConfig = this.getSettingConfig(Skilltron.model.ApplicationSettingTypes.SYSTEM_CONFIGURATION);
            return systemConfig?.imochaConfiguration || {};
        },

        isIMochaAssessmentEnabled: function()
        {
            return this.getIMochaAssessmentConfiguration().isEnabled === true;
        },

        isSkillBuilderEnabled: function () {
          var skillBuilderConfig =   this.getSkillBuilderConfig();
          return skillBuilderConfig ? !!skillBuilderConfig.enabled : false;
        },

        isPostgreSQLLeaderboardEnabled: function () {
            var postgreSQLConfiguration = this.getPostgreSQLConfig();
            return postgreSQLConfiguration ? !!postgreSQLConfiguration.enableLeaderboard : false;
          },
  
        isSkillAssessmentsEnabled : function () {
            var isSkillAssessmentEnabled =  !this.getPersonalisedSkillsWidgetConfig()?.disableSkillAssessments;
            return isSkillAssessmentEnabled
        },

        getSettingConfig: function(settingId) {
            return JSON.parse(this.getSettingValue(settingId) || '{}');
        },

        getUserRoleUdfId: function(){
            return this.getSettingConfig(Skilltron.model.ApplicationSettingTypes.SKILL_SCORING_CONFIGURATION)?.userRoleUDFId
        },

        getDepartmentUDFId: function(){
            return this.getSettingConfig(Skilltron.model.ApplicationSettingTypes.SKILL_SCORING_CONFIGURATION)?.departmentUDFId
        },
        getLxpOnboardingConfigurations: function(){
            return this.getSettingConfig(Skilltron.model.ApplicationSettingTypes.SYSTEM_CONFIGURATION)
            ?.lxpOnboardingConfiguration || {enabled: false, mode: 1}; // 1 represents the older style
        },
        getLxpConfigurations: function() {
            return this.getSettingConfig(Skilltron.model.ApplicationSettingTypes.SYSTEM_CONFIGURATION)
                ?.lxpConfigurations || {isEnabled: false}
        },
        isChatStyleLxpOnboarding:function(){
            return this.getLxpOnboardingConfigurations().mode == 2; // 2 represents chat based style for onboarding
        },
        canPickInterestSkillsInOnboarding: function(){
            return this.getLxpOnboardingConfigurations().canPickInterestSkills === true;  
        },
        shouldHidePrioritizationStep: function(){
            return this.getLxpOnboardingConfigurations().hidePrioritizationStep === true; 
        },
        isLegacyStyleLxpOnboarding:function (){
            return !this.getLxpOnboardingConfigurations().mode || this.getLxpOnboardingConfigurations().mode == 1; // 1 represents legacy style for onboarding used for lxp Pro
        },
        isLxpClient: function() {
            return this.isLxpProClient() || this.isLxpGrowthClient();
        },

        isLxpProClient: function () {
            return this.getSettingConfig(Skilltron.model.ApplicationSettingTypes.SYSTEM_CONFIGURATION)
            ?.clientProducts
            ?.some(productName => productName.trim().toLowerCase() === UserClass.ClientProducts.LXP_PRO)
            || false;
        },

        isLmsLiteClient(){
            return this.getSettingConfig(Skilltron.model.ApplicationSettingTypes.SYSTEM_CONFIGURATION)
            ?.clientProducts
            ?.some(productName => productName.trim().toLowerCase() === UserClass.ClientProducts.LMS_LITE)
            || false; 
        },
        
        isLmsPlusClient(){
            return this.getSettingConfig(Skilltron.model.ApplicationSettingTypes.SYSTEM_CONFIGURATION)
            ?.clientProducts
            ?.some(productName => productName.trim().toLowerCase() === UserClass.ClientProducts.LMS_PLUS)
            || false; 
        },

        isLmsGrowthClient(){
            return this.getSettingConfig(Skilltron.model.ApplicationSettingTypes.SYSTEM_CONFIGURATION)
            ?.clientProducts
            ?.some(productName => productName.trim().toLowerCase() === UserClass.ClientProducts.LMS_GROWTH)
            || false; 
        },

        isLmsProClient(){
            return this.getSettingConfig(Skilltron.model.ApplicationSettingTypes.SYSTEM_CONFIGURATION)
            ?.clientProducts
            ?.some(productName => productName.trim().toLowerCase() === UserClass.ClientProducts.LMS_PRO)
            || false; 
        },
        
        isUserHasOtherLicense(){
            return (this.isLmsPlusClient() || this.isLmsGrowthClient() || this.isLxpClient() || this.isLmsProClient())
        },

        isUserHasNoLicense(){
            return this.getSettingConfig(Skilltron.model.ApplicationSettingTypes.SYSTEM_CONFIGURATION)
            ?.clientProducts?.length === 0
        },

        isSkillAssessmentsConfigEnabled : function () {
            var systemConfig = this.getSettingConfig(Skilltron.model.ApplicationSettingTypes.SYSTEM_CONFIGURATION);
            return systemConfig?.skillAssessmentConfiguration?.isEnabled ?? false;
        },

        isLxpGrowthClient: function () {
            return this.getSettingConfig(Skilltron.model.ApplicationSettingTypes.SYSTEM_CONFIGURATION)
            ?.clientProducts
            ?.some(productName => productName.trim().toLowerCase() === UserClass.ClientProducts.LXP_GROWTH)
            || false;
        },
        
        isLxpEssentialsClient: function () {
            return this.getSettingConfig(Skilltron.model.ApplicationSettingTypes.SYSTEM_CONFIGURATION)
            ?.clientProducts
            ?.some(productName => productName.trim().toLowerCase() === UserClass.ClientProducts.LXP)
            || false;
        },

        isMultiTaggingEnabledLxpClient: function(){
            var systemConfig = this.getSettingConfig(Skilltron.model.ApplicationSettingTypes.SYSTEM_CONFIGURATION);
            return  systemConfig.lxpConfigurations.defaults.enableMultiSkilltagging == true;
        },

        getOjtConfig: function () {
            var systemConfig = this.getSettingConfig(Skilltron.model.ApplicationSettingTypes.SYSTEM_CONFIGURATION);
            let ojtConfig = systemConfig?.ojtConfiguration || {};
            ojtConfig.ojtWebUrl = Skilltron.app.AppHelper.getOjtWebUrl();
            return ojtConfig;
        },

        getApprovalWorkflowConfig: function() {
            var systemConfig = this.getSettingConfig(Skilltron.model.ApplicationSettingTypes.SYSTEM_CONFIGURATION);
            return systemConfig?.approvalWorkflowConfiguration || { isEnabled: false }
        },

        getCareerProgressionConfiguration: function() {
            return this.getSettingConfig(Skilltron.model.ApplicationSettingTypes.SYSTEM_CONFIGURATION)
            ?.careerProgressionConfiguration || {};
        },

        isNewDefaultSKillMappingEnabled: function () {
            var clientEntitlementSettingValueStr = this.getSettingValue(Skilltron.model.ApplicationSettingTypes.CLIENT_ENTITLEMENTS),
            clientEntitlementSettingValue = JSON.parse(clientEntitlementSettingValueStr || "{}");
            var isNewDefaultSKillMappingEnabled = clientEntitlementSettingValue && clientEntitlementSettingValue.webEntitlements
                ? clientEntitlementSettingValue.webEntitlements.toShowNewDefaultSkillMapping
                : false;
            return isNewDefaultSKillMappingEnabled;
        },

        isCustomOjtManagerDashboardEnabled: function () {
            var clientEntitlementSettingValueStr = this.getSettingValue(Skilltron.model.ApplicationSettingTypes.CLIENT_ENTITLEMENTS),
            clientEntitlementSettingValue = JSON.parse(clientEntitlementSettingValueStr || "{}");
            var isCustomOjtManagerDashboardEnabled = clientEntitlementSettingValue && clientEntitlementSettingValue.webEntitlements
                ? clientEntitlementSettingValue.webEntitlements.ojtManagerDashboardConfig?.enabled == true
                : false;
            return isCustomOjtManagerDashboardEnabled;
        },

        isAdoptionToolkitEnabled: function () {
            var clientEntitlementSettingValue = this.getSettingConfig(Skilltron.model.ApplicationSettingTypes.CLIENT_ENTITLEMENTS)
            return clientEntitlementSettingValue?.webEntitlements?.isAdoptionToolkitEnabled ?? false;
        },

        isNSFWContentManagementEnabled: function () {
            var nlpSearchConfigSettingValue = this.getSettingConfig(Skilltron.model.ApplicationSettingTypes.NLP_SEARCH_CONFIGURATION)
            return nlpSearchConfigSettingValue?.enableNSFWContentManagement ?? false;
        },

        isContentRetirementEnabled: function () {
            var clientEntitlementSettingValue = this.getSettingConfig(Skilltron.model.ApplicationSettingTypes.CLIENT_ENTITLEMENTS)
            return clientEntitlementSettingValue?.webEntitlements?.enableContentRetirementView ?? false;
        },

        includeAdoptionToolkitInAdminPanel: function () {
            var clientEntitlementSettingValue = this.getSettingConfig(Skilltron.model.ApplicationSettingTypes.CLIENT_ENTITLEMENTS)
            return (this.isAdoptionToolkitEnabled() && (clientEntitlementSettingValue?.webEntitlements?.includeAdoptionToolkitInAdminPanel ?? false))
        },

        isTrainerSkillsViewV2Enabled: function () {
            var clientEntitlementSetting = this.getSettingConfig(Skilltron.model.ApplicationSettingTypes.CLIENT_ENTITLEMENTS);
            return this.isLxpClient() && clientEntitlementSetting?.webEntitlements?.isTrainerSkillsViewV2Enabled === true;
        },

        isContentCollectionsV2Enabled: function () {
            var clientEntitlementSetting = this.getSettingConfig(Skilltron.model.ApplicationSettingTypes.CLIENT_ENTITLEMENTS);
            return clientEntitlementSetting?.webEntitlements?.isContentCollectionsV2Enabled === true;
        },

        isCreatorEconomyEnabled: function () {
            var clientEntitlementSetting = this.getSettingConfig(Skilltron.model.ApplicationSettingTypes.CLIENT_ENTITLEMENTS);
            return clientEntitlementSetting?.webEntitlements?.isCreatorEconomyEnabled === true;
        },

        getContentCollectionConfig: function () {
            var clientEntitlementSetting = this.getSettingConfig(Skilltron.model.ApplicationSettingTypes.CLIENT_ENTITLEMENTS);
            return clientEntitlementSetting?.webEntitlements?.ContentCollectionConfiguration || {};
        },

        toShowUserDetails: function () {
            var clientEntitlementSettingValueStr = this.getSettingValue(Skilltron.model.ApplicationSettingTypes.CLIENT_ENTITLEMENTS),
            clientEntitlementSettingValue = JSON.parse(clientEntitlementSettingValueStr);
            return (typeof clientEntitlementSettingValue.webEntitlements.toShowUserDetails!== "undefined" && clientEntitlementSettingValue.webEntitlements.toShowUserDetails=== true);
        },

        toShowUserDetailsForApprovalWorkflow: function() {
            var clientEntitlementSettingValueStr = this.getSettingValue(Skilltron.model.ApplicationSettingTypes.CLIENT_ENTITLEMENTS),
            clientEntitlementSettingValue = JSON.parse(clientEntitlementSettingValueStr);
            return (typeof clientEntitlementSettingValue.webEntitlements.toShowUserDetailsForApprovalWorkflow!== "undefined" && clientEntitlementSettingValue.webEntitlements.toShowUserDetailsForApprovalWorkflow === true);
        },

        canEnableLeaderboardRedeemWorkflow: function () {
            var clientEntitlementSettingValueStr = this.getSettingValue(Skilltron.model.ApplicationSettingTypes.CLIENT_ENTITLEMENTS),
            clientEntitlementSettingValue = JSON.parse(clientEntitlementSettingValueStr || "{}");
            return (typeof clientEntitlementSettingValue.webEntitlements.canEnableLeaderboardRedeemWorkflow!== "undefined" && clientEntitlementSettingValue.webEntitlements.canEnableLeaderboardRedeemWorkflow=== true);
        },

        enableShareUrl: function () {
            var clientEntitlementSettingValueStr = this.getSettingValue(Skilltron.model.ApplicationSettingTypes.CLIENT_ENTITLEMENTS),
            clientEntitlementSettingValue = JSON.parse(clientEntitlementSettingValueStr || "{}");
            return (typeof clientEntitlementSettingValue.appEntitlements.enableShareUrl=== "undefined" || clientEntitlementSettingValue.appEntitlements.enableShareUrl=== true);
        },

        getDefaultMyToDoSortOrder: function () {
            var clientEntitlementSettingValueStr = this.getSettingValue(Skilltron.model.ApplicationSettingTypes.CLIENT_ENTITLEMENTS),
            clientEntitlementSettingValue = JSON.parse(clientEntitlementSettingValueStr || "{}");
            return clientEntitlementSettingValue && clientEntitlementSettingValue.appEntitlements && clientEntitlementSettingValue.appEntitlements.defaultMyTodoSortOrder ? clientEntitlementSettingValue.appEntitlements.defaultMyTodoSortOrder : "Desc";
        },

        getDefaultMyToDoSortBy: function () {
            var clientEntitlementSettingValueStr = this.getSettingValue(Skilltron.model.ApplicationSettingTypes.CLIENT_ENTITLEMENTS),
            clientEntitlementSettingValue = JSON.parse(clientEntitlementSettingValueStr || "{}");
            return clientEntitlementSettingValue && clientEntitlementSettingValue.appEntitlements && clientEntitlementSettingValue.appEntitlements.defaultMyTodoSortBy ? clientEntitlementSettingValue.appEntitlements.defaultMyTodoSortBy : "enrollmentDate";
        },

        canAddGoogleApiToDom: function () {
            var script = document.getElementById("google-maps-api");
            if (script !== null) // Not loading the script tag again if it is already loaded.
                return false;
            return this.isGoogleApiEnabled();
        },

        isGoogleApiEnabled: function () {
            var systemConfigStr = this.getSettingValue(Skilltron.model.ApplicationSettingTypes.SYSTEM_CONFIGURATION),
                systemConfig = JSON.parse(systemConfigStr || "{}");
            return (typeof systemConfig.clientDefaults.canLoadGoogleApi!== "undefined" && systemConfig.clientDefaults.canLoadGoogleApi===true);
        },

        getProficiencyLevelFilterConfig: function () {
            var clientEntitlementSettingValueStr = this.getSettingValue(Skilltron.model.ApplicationSettingTypes.CLIENT_ENTITLEMENTS),
            clientEntitlementSettingValue = JSON.parse(clientEntitlementSettingValueStr || "{}");
            var proficiecyLevelFilterConfig = clientEntitlementSettingValue && clientEntitlementSettingValue.webEntitlements && clientEntitlementSettingValue.webEntitlements.nlpFilterConfig && clientEntitlementSettingValue.webEntitlements.nlpFilterConfig.proficiencyLevelFilter
                ? clientEntitlementSettingValue.webEntitlements.nlpFilterConfig.proficiencyLevelFilter
                : {};
            return proficiecyLevelFilterConfig;
        },

        toIncludeProficiecyLevelFilterForLearner: function () {
            var proficiecyLevelFilterConfig = this.getProficiencyLevelFilterConfig();
            return proficiecyLevelFilterConfig.showForLearner === true;
        },

        toIncludeProficiecyLevelFilterForTrainer: function () {
            var proficiecyLevelFilterConfig = this.getProficiencyLevelFilterConfig();
            return proficiecyLevelFilterConfig.showForTrainer === true;
        },

        toIncludeProficiecyLevelFilterForJourney: function () {
            var proficiecyLevelFilterConfig = this.getProficiencyLevelFilterConfig();
            return proficiecyLevelFilterConfig.showForJourney === true;
        },

        getKPIConfig: function () {
            var systemConfigStr = this.getSettingValue(Skilltron.model.ApplicationSettingTypes.SYSTEM_CONFIGURATION),
                systemConfig = JSON.parse(systemConfigStr || "{}");
            var kpiConfig = systemConfig && systemConfig.kpiConfiguration ? systemConfig.kpiConfiguration : {};
            kpiConfig.kpiWebUrl = Skilltron.app.AppHelper.getKPIWebUrl();
            return kpiConfig;
        },

        getFeturesWalkThroughConfig:function (userContext){
            var systemConfigStr = this.getSettingValue(Skilltron.model.ApplicationSettingTypes.SYSTEM_CONFIGURATION),
                systemConfig = JSON.parse(systemConfigStr || "{}");
            var walkThroughSlidesConfig= systemConfig && systemConfig.walkthroughSlidesConfig ? systemConfig.walkthroughSlidesConfig : {};
            var configToReturn = null;
            switch (userContext){
                case Skilltron.app.AppHelper.UserContexts.ADMINISTRATOR:
                    if(walkThroughSlidesConfig.admin){
                        configToReturn = walkThroughSlidesConfig.admin;
                    }
                    break;
                case Skilltron.app.AppHelper.UserContexts.LEARNER:
                    if(walkThroughSlidesConfig.learner){
                        configToReturn = walkThroughSlidesConfig.learner;
                    }
                    break;
                case Skilltron.app.AppHelper.UserContexts.SKILLMASTER:
                    if(walkThroughSlidesConfig.trainer){
                        configToReturn = walkThroughSlidesConfig.trainer;
                    }
                    break;
            }
            return configToReturn;
        },

        toCapturePreferredLanguage: function () {
            var systemConfigStr = this.getSettingValue(Skilltron.model.ApplicationSettingTypes.SYSTEM_CONFIGURATION),
                systemConfig = JSON.parse(systemConfigStr || "{}");
            return systemConfig && systemConfig.clientDefaults.capturePreferredLanguage===true;
        },

        canAddCertificate: function () {
            var canAddCertificate = true;
            var systemConfigStr = this.getSettingValue(Skilltron.model.ApplicationSettingTypes.SYSTEM_CONFIGURATION),
                systemConfig = JSON.parse(systemConfigStr || "{}");
            if (systemConfig && systemConfig.userCertificateConfiguration) {
                if (typeof systemConfig.userCertificateConfiguration.allowAddCertificateForLearner !== "undefined") {
                    canAddCertificate = systemConfig.userCertificateConfiguration.allowAddCertificateForLearner;
                }
            }
            return canAddCertificate;
        },

        isCertificateBuilderEnabled: function () {
            var isCertificateBuilderEnabled = false;
            var systemConfigStr = this.getSettingValue(Skilltron.model.ApplicationSettingTypes.SYSTEM_CONFIGURATION),
                systemConfig = JSON.parse(systemConfigStr || "{}");
            if (systemConfig && systemConfig.userCertificateConfiguration) {
                if (typeof systemConfig.userCertificateConfiguration.enableCertificateBuilder !== "undefined") {
                    isCertificateBuilderEnabled = systemConfig.userCertificateConfiguration.enableCertificateBuilder;
                }
            }
            return isCertificateBuilderEnabled;
        },

        getContestsConfig: function () {
            var systemConfigStr = this.getSettingValue(Skilltron.model.ApplicationSettingTypes.SYSTEM_CONFIGURATION),
                systemConfig = JSON.parse(systemConfigStr || "{}");
            var ContestsConfig = systemConfig && systemConfig.contestsConfiguration ? systemConfig.contestsConfiguration : {};
            ContestsConfig.contestsWebUrl = Skilltron.app.AppHelper.getContestWebUrl();
            return ContestsConfig;
        },

        getReportBuilderConfig: function () {
            var systemConfigStr = this.getSettingValue(Skilltron.model.ApplicationSettingTypes.SYSTEM_CONFIGURATION),
                systemConfig = JSON.parse(systemConfigStr || "{}");
            var reportBuilderConfig = systemConfig && systemConfig.reportBuilderConfiguration ? systemConfig.reportBuilderConfiguration : {};
            reportBuilderConfig.webUrl = Skilltron.app.AppHelper.getReportBuilderWebUrl();
            reportBuilderConfig.evaluationsApiUrl = Skilltron.app.AppHelper.getEvaluationMicroServiceAPIUrl("");
            return reportBuilderConfig;
        },

        isProctoringEnabled: function(){
            var systemConfigStr = this.getSettingValue(Skilltron.model.ApplicationSettingTypes.SYSTEM_CONFIGURATION),
                systemConfig = JSON.parse(systemConfigStr || "{}");
            return systemConfig && systemConfig.clientDefaults.toEnableProctoring === true;
        },

        isRemedialModulesEnabled: function () {
            var clientEntitlementSettingValue = this.getSettingValue(Skilltron.model.ApplicationSettingTypes.CLIENT_ENTITLEMENTS);
            var settingValue = JSON.parse(clientEntitlementSettingValue);
            return (typeof settingValue.webEntitlements.isRemedialModulesEnabled !== "undefined" && settingValue.webEntitlements.isRemedialModulesEnabled === true);
        },

        isQuizMultiSelectEnabled: function () {
            var clientEntitlementSettingValue = this.getSettingValue(Skilltron.model.ApplicationSettingTypes.CLIENT_ENTITLEMENTS);
            var settingValue = JSON.parse(clientEntitlementSettingValue);
            return (typeof settingValue.webEntitlements.isQuizMultiSelectEnabled !== "undefined" && settingValue.webEntitlements.isQuizMultiSelectEnabled === true);
        },

        isSMSNotificationsEnabled: function () {
            var clientEntitlementSettingValue = this.getSettingValue(Skilltron.model.ApplicationSettingTypes.CLIENT_ENTITLEMENTS);
            var settingValue = JSON.parse(clientEntitlementSettingValue);
            return (typeof settingValue.webEntitlements.isSMSNotificationsEnabled !== "undefined" && settingValue.webEntitlements.isSMSNotificationsEnabled === true);
        },

        isAdaptiveJourneyEnabled: function () {
            var clientEntitlementSettingValue = this.getSettingValue(Skilltron.model.ApplicationSettingTypes.CLIENT_ENTITLEMENTS);
            var settingValue = JSON.parse(clientEntitlementSettingValue);
            return (typeof settingValue.webEntitlements.isAdaptiveJourneyEnabled !== "undefined" && settingValue.webEntitlements.isAdaptiveJourneyEnabled === true);
        },

        isDripJourneyEnabled: function () {
            var config = this.getJourneyFeatureConfiguration();
            return (typeof config.isDripJourneyEnabled !== "undefined" && config.isDripJourneyEnabled === true);
        },

        isJourneyScoreCardEnabled: function(){
            var config = this.getJourneyFeatureConfiguration();
            return (typeof config.isJourneyScoreCardEnabled !== "undefined" && config.isJourneyScoreCardEnabled === true);
        },

        isRecommendationServiceAvailable: function () {
            var nlpSettings = this.getSettingValue(Skilltron.model.ApplicationSettingTypes.NLP_SEARCH_CONFIGURATION);
            return !!JSON.parse(nlpSettings || "{}").recommendationService;
        },

        isPasswordSalted: function () {
            var securitySettings = this.getSettingValue(Skilltron.model.ApplicationSettingTypes.SECURITY_SETTINGS);
            return !!JSON.parse(securitySettings || "{}").isPasswordSalted;
        },

        canEditUserName: function (editedUser) {
            var securitySettings = this.getSettingValue(Skilltron.model.ApplicationSettingTypes.SECURITY_SETTINGS);
            var allowUserNameModification = JSON.parse(securitySettings || "{}").allowUserNameModification;
            var isCurrentUserAndAdminUserAreSame = this.userName === editedUser.userName
            return allowUserNameModification && !isCurrentUserAndAdminUserAreSame
        },

        getSecuritySetting: function () {
            var securitySettings = this.getSettingValue(Skilltron.model.ApplicationSettingTypes.SECURITY_SETTINGS);
            return JSON.parse(securitySettings || "{}");
        },

        getUserCertificateIssuingAuthority: function () {
            var systemConfigStr = this.getSettingValue(Skilltron.model.ApplicationSettingTypes.SYSTEM_CONFIGURATION),
                systemConfig = JSON.parse(systemConfigStr || "{}");
            var defaultCertificateIssuingAuthority = systemConfig && systemConfig.userCertificateConfiguration ?
                systemConfig.userCertificateConfiguration.defaultIssuingAuthority : null;
            defaultCertificateIssuingAuthority = defaultCertificateIssuingAuthority || Skilltron.model.UserCertificate.getDefaultIssuingAuthority();
            return defaultCertificateIssuingAuthority;
        },

        getUserLicenseUdfId: function () {
            var systemConfigStr = this.getSettingValue(Skilltron.model.ApplicationSettingTypes.SYSTEM_CONFIGURATION),
                systemConfig = JSON.parse(systemConfigStr || "{}");
            var userLicenseUdfId = systemConfig?.clientDefaults?.userLicenseConfig?.userLicenceUdfId || null;
            return userLicenseUdfId;
        },

        getLicenseTypes: function () {
            var systemConfig = this.getSettingConfig(Skilltron.model.ApplicationSettingTypes.SYSTEM_CONFIGURATION);
            var userLicenseUdfValues = systemConfig?.clientDefaults?.userLicenseConfig?.userLicenceUdfValues || {};
            return userLicenseUdfValues;
        },

        getUserLicenseType: function () {
            var licenseTypes = this.getLicenseTypes();
            var userLicenseType = Object.keys(licenseTypes).find(license => licenseTypes[license] === this.metaInformation?.user_Licence);
            return userLicenseType;
        },

        getWorkflowConfig: function () {
            var systemConfigStr = this.getSettingValue(Skilltron.model.ApplicationSettingTypes.SYSTEM_CONFIGURATION),
                systemConfig = JSON.parse(systemConfigStr || "{}");
            var disprzWorkflows = systemConfig && systemConfig.disprzWorkflows ?
                systemConfig.disprzWorkflows : {};
            return disprzWorkflows;
        },

        getJourneyFeatureConfiguration: function () {
            var systemConfigStr = this.getSettingValue(Skilltron.model.ApplicationSettingTypes.SYSTEM_CONFIGURATION),
                systemConfig = JSON.parse(systemConfigStr || "{}");
            var journeyAnalytics = systemConfig && systemConfig.journeyFeatureConfiguration ?
                systemConfig.journeyFeatureConfiguration : {};
            return journeyAnalytics;
        },

        isFasterPlayBackIsAllowed: function () {
            var systemConfigStr = this.getSettingValue(Skilltron.model.ApplicationSettingTypes.SYSTEM_CONFIGURATION),
                systemConfig = JSON.parse(systemConfigStr || "{}");
            return systemConfig && systemConfig.clientDefaults.allowFasterVideoPlaybackSpeedsAfterCompletion === true;
        },
        isGameinarWidgetEnabled:function () {
            var systemConfigStr = this.getSettingValue(Skilltron.model.ApplicationSettingTypes.SYSTEM_CONFIGURATION),
                systemConfig = JSON.parse(systemConfigStr || "{}");
            return systemConfig && systemConfig.clientDefaults.enableGameinarWidget === true;
        },

        isHybridClassroomEnabled: function()
        {
            var systemConfigStr = this.getSettingValue(Skilltron.model.ApplicationSettingTypes.SYSTEM_CONFIGURATION),
                systemConfig = JSON.parse(systemConfigStr || "{}");
            return systemConfig && systemConfig.clientDefaults.enableHybridClassroom === true;
        },

        getClassroomGeoLocationRadius(){
            var systemConfigStr = this.getSettingValue(Skilltron.model.ApplicationSettingTypes.SYSTEM_CONFIGURATION),
                systemConfig = JSON.parse(systemConfigStr || "{}");
            return systemConfig && systemConfig.clientDefaults && systemConfig.clientDefaults.classroomGeoLocationRadius || 250;
        },

        isAutoTranslateForContentEnabled(){
            var systemConfigStr = this.getSettingValue(Skilltron.model.ApplicationSettingTypes.SYSTEM_CONFIGURATION),
                systemConfig = JSON.parse(systemConfigStr || "{}");
            return systemConfig && systemConfig.clientDefaults && systemConfig.clientDefaults.autoTranslateForContent === true;
        },

        toIncludeSkillScoreInUserSearch: function() {
            var systemConfigStr = this.getSettingValue(Skilltron.model.ApplicationSettingTypes.SYSTEM_CONFIGURATION),
            systemConfig = JSON.parse(systemConfigStr || "{}");
            return systemConfig
                && systemConfig.clientDefaults
                && systemConfig.clientDefaults.userSearchConfig
                && systemConfig.clientDefaults.userSearchConfig.includeSkillScore === true;
        },

        getAllowedContentLanguages: function () {
            var systemConfigStr = this.getSettingValue(Skilltron.model.ApplicationSettingTypes.SYSTEM_CONFIGURATION),
                systemConfig = JSON.parse(systemConfigStr || "{}");
            return systemConfig && systemConfig.clientDefaults.contentLanguages
        },

        isWhatsAppNotificationEnabled: function() {
            var systemConfigStr = this.getSettingValue(Skilltron.model.ApplicationSettingTypes.SYSTEM_CONFIGURATION),
                systemConfig = JSON.parse(systemConfigStr || "{}");
            return systemConfig && systemConfig.whatsappProviderConfiguration.enabled === true;
        },

        toExcludePastDueModules: function () {
            var systemConfigStr = this.getSettingValue(Skilltron.model.ApplicationSettingTypes.SYSTEM_CONFIGURATION),
                systemConfig = JSON.parse(systemConfigStr || "{}");
            return systemConfig && systemConfig.clientDefaults.excludePastDueModulesInTodo === true;
        },

        getWebhookSetting: function () {
            var webhookConfigStr = this.getSettingValue(Skilltron.model.ApplicationSettingTypes.WEBHOOKS_SETTING),
                webhookConfig = JSON.parse(webhookConfigStr || "{}");
            return webhookConfig;
        },

        getAnalyticsDashboardConfig: function () {
            var systemConfigStr = this.getSettingValue(Skilltron.model.ApplicationSettingTypes.SYSTEM_CONFIGURATION),
                systemConfig = JSON.parse(systemConfigStr || "{}");
            var powerBIReportConfig = systemConfig && systemConfig.powerbidashboard ? systemConfig.powerbidashboard : {};
            return powerBIReportConfig;
        },

        toDisplayModuleImages: function () {
            var contactUsDisplaySettingValue = this.getSettingValue(Skilltron.model.ApplicationSettingTypes.DISPLAY_MODULE_IMAGES);
            return contactUsDisplaySettingValue ? contactUsDisplaySettingValue.toLowerCase() === "true" : false;
        },

        toDisplayExploreTab: function () {
            var clientEntitlementSettingValue = this.getSettingValue(Skilltron.model.ApplicationSettingTypes.CLIENT_ENTITLEMENTS);
            var settingValue = JSON.parse(clientEntitlementSettingValue);
            return (settingValue.webEntitlements.enableExploration === true);
        },

        toDisplayJourneyTab: function () {
            var clientEntitlementSettingValue = this.getSettingValue(Skilltron.model.ApplicationSettingTypes.CLIENT_ENTITLEMENTS);
            var settingValue = JSON.parse(clientEntitlementSettingValue);
            return (settingValue.webEntitlements.enableJourney === true);
        },

        isLearningTeamsEnabled: function () {
            var clientEntitlementSettingValue = this.getSettingValue(Skilltron.model.ApplicationSettingTypes.CLIENT_ENTITLEMENTS);
            var settingValue = JSON.parse(clientEntitlementSettingValue);
            return (settingValue.webEntitlements.isLearningTeamsEnabled === true);
        },

        getTeamsConfig: function () {
            var systemConfig = this.getSettingConfig(Skilltron.model.ApplicationSettingTypes.SYSTEM_CONFIGURATION);
            return systemConfig?.teamsConfiguration || {}
        },

        // This method is being added for override convennience
        canUserAddTeam: function () {
            return true;
        },

        isBuzzEnabled: function () {
            var clientEntitlementSettingValue = this.getSettingValue(Skilltron.model.ApplicationSettingTypes.CLIENT_ENTITLEMENTS);
            var settingValue = JSON.parse(clientEntitlementSettingValue);
            return settingValue.webEntitlements.isBuzzEnabled === true;
        },

        canShowCoachingOnlyWhenKpiExists: function(){
            var clientEntitlementSettingValue = this.getSettingValue(Skilltron.model.ApplicationSettingTypes.CLIENT_ENTITLEMENTS);
            var settingValue = JSON.parse(clientEntitlementSettingValue);
            return settingValue.appEntitlements.canShowCoachingOnlyWhenKpiExists === true;
        },

        canShowCoachingModule: function(){
            var clientEntitlementSettingValue = this.getSettingValue(Skilltron.model.ApplicationSettingTypes.CLIENT_ENTITLEMENTS);
            var settingValue = JSON.parse(clientEntitlementSettingValue);
            return settingValue.appEntitlements.canShowCoachingModule === true;
        },

        canShowRecommendedModuleSection: function(){
            var clientEntitlementSettingValue = this.getSettingValue(Skilltron.model.ApplicationSettingTypes.CLIENT_ENTITLEMENTS);
            var settingValue = JSON.parse(clientEntitlementSettingValue);
            return settingValue.appEntitlements.canShowRecommendedModuleSection === true;
        },

        isPeerCoachingEnabled: function(){
            var clientEntitlementSettingValue = this.getSettingValue(Skilltron.model.ApplicationSettingTypes.CLIENT_ENTITLEMENTS);
            var settingValue = JSON.parse(clientEntitlementSettingValue);
            return settingValue.appEntitlements.peerCoachingEnabled === true;
        },

        getMetricsApiVersion: function(){
            var clientEntitlementSettingValue = this.getSettingValue(Skilltron.model.ApplicationSettingTypes.CLIENT_ENTITLEMENTS);
            var settingValue = JSON.parse(clientEntitlementSettingValue);
            return settingValue.appEntitlements.metricsApiVersion || "v1";
        },

        isAdditionalEvaluatorsAllowedOnAssignment: function () {
            var systemConfigStr = this.getSettingValue(Skilltron.model.ApplicationSettingTypes.SYSTEM_CONFIGURATION),
                systemConfig = JSON.parse(systemConfigStr || "{}");
            return (typeof systemConfig.clientDefaults.isAdditionalEvaluatorsAllowedOnAssignment!== "undefined" && systemConfig.clientDefaults.isAdditionalEvaluatorsAllowedOnAssignment===true);
        },

        isWidgetIncludedOnLearnerLandingPage: function (widgetId) {
            var pageConfig = this.getLearnerLandingPageConfiguration();
            var learnerPageWidgets = (pageConfig.default || pageConfig).widgets || [];
            var widgetToCheck = learnerPageWidgets.find(function (widget) {
                return widget.componentId === widgetId;
            });
            return Boolean(widgetToCheck);
        },

        getLearnerLandingPageConfiguration: function () {
            var pageConfig = this.getSettingValue(Skilltron.model.ApplicationSettingTypes.LANDING_PAGE_WIDGET_CONFIGURATION);
            var settingValue = JSON.parse(pageConfig);
            var learnerLandingPageConfigData = settingValue.learnerLandingPage.default;
            var translatedCategoryData = {
                [Skilltron.model.RecommendationCategories.BASED_ON_YOUR_SEARCH]: S.getLocaleText('recommendationCategories.yourRecentSearch'),
                [Skilltron.model.RecommendationCategories.BASED_ON_YOUR_LIKES]: S.getLocaleText('recommendationCategories.topicsYouLike'),
                [Skilltron.model.RecommendationCategories.BASED_ON_UDF]: S.getLocaleText('recommendationCategories.whatOthersInYourUDFLike'),
                [Skilltron.model.RecommendationCategories.BASED_ON_SKILLS]: S.getLocaleText('recommendationCategories.WhatIsTrendingOnYourSkill'),
                [Skilltron.model.RecommendationCategories.BASED_ON_NEWLY_ADDED_TO_SKILLS]: S.getLocaleText('recommendationCategories.newlyAddedOnYourSkill'),
                [Skilltron.model.RecommendationCategories.BASED_ON_MANAGER_LIKES]: S.getLocaleText('recommendationCategories.whatYourManagerLikes'),
                [Skilltron.model.RecommendationCategories.BASED_ON_SKILL_GAP] : S.getLocaleText('recommendationCategories.skillGap')
            }
            if(learnerLandingPageConfigData?.recommendationCategories) {
                learnerLandingPageConfigData.recommendationCategories = JSON.stringify(
                    JSON.parse(learnerLandingPageConfigData.recommendationCategories).map(category => {
                        if(translatedCategoryData?.[category?.id]) {
                            if(category?.id === Skilltron.model.RecommendationCategories.BASED_ON_UDF) {
                                category.udfId = category?.udfId ?? category?.value?.match(/(\budf_\S+\b)/ig)?.[0]?.split("_")?.[1] ?? 0;
                            }
                            category.value = translatedCategoryData[category.id]
                        }
                        return category
                    })
                )
            }

            return learnerLandingPageConfigData;
        },
        setBannerHeight: function(bannerHeight) {
            const learnerLandingPageDefaultConfiguration = this.getLearnerLandingPageConfiguration()
            learnerLandingPageDefaultConfiguration.bannerHeight=bannerHeight 
            var learnerLandingPageConfig = this.getSettingValue(Skilltron.model.ApplicationSettingTypes.LANDING_PAGE_WIDGET_CONFIGURATION);
            var parsedLearnerLandingPageConfig = JSON.parse(learnerLandingPageConfig);
            parsedLearnerLandingPageConfig.learnerLandingPage.default  = learnerLandingPageDefaultConfiguration;
            this.setSettingValue(Skilltron.model.ApplicationSettingTypes.LANDING_PAGE_WIDGET_CONFIGURATION,JSON.stringify(parsedLearnerLandingPageConfig))
        },
        getBannerHeight: function() {
            const defaultHeight = 45 //height is used in terms of vh
            const learnerLandingPageConfiguration = this.getLearnerLandingPageConfiguration()
            return learnerLandingPageConfiguration?.bannerHeight ? learnerLandingPageConfiguration.bannerHeight:`${defaultHeight}` 
        },
        getApplicableBannersForCurrentUser: function () {
            var banners = this.getLearnerLandingPageConfiguration().banners?.sort((x, y) => x.bannerOrder - y.bannerOrder) || [];
            var filteredBanners = banners.filter(function (b) {
                if (!b.bannerId) {
                    return true;
                }

                var targetAudienceForBanner = this.getTargetAudienceForBanner(b.bannerId);
                if (!targetAudienceForBanner || targetAudienceForBanner.udfAssociations.length === 0) {
                    return true;
                }

                var toInclude = true;
                this.organizationalMetaDataFields.forEach(function (userField) {
                    var associatedFields = targetAudienceForBanner.udfAssociations.filter(function (associatedField) {
                        return userField.fieldId === associatedField.fieldId;
                    });
                    if (associatedFields.length === 0) {
                        toInclude = toInclude && true;
                    } else {
                        var valueMatched = associatedFields.some(function (af) {
                            return af.listItemId === parseInt(userField.fieldValue)
                        });
                        toInclude = toInclude && valueMatched;
                    }
                }, this);
                return toInclude;
            }, this);
            return filteredBanners;
        },

        updateBannersUnderLearnerLandingPageConfiguration: function (banners, updatedBannerId, targetAudienceCriteria) {
            if (updatedBannerId && targetAudienceCriteria) {
                this.setTargetAudienceForBanner(updatedBannerId, targetAudienceCriteria);
            }

            var pageConfig = this.getSettingValue(Skilltron.model.ApplicationSettingTypes.LANDING_PAGE_WIDGET_CONFIGURATION);
            var learnerLandingPageConfig = JSON.parse(pageConfig);
            if (learnerLandingPageConfig.learnerLandingPage.default) {
                learnerLandingPageConfig.learnerLandingPage.default.banners = banners;
            }
            this.setSettingValue(Skilltron.model.ApplicationSettingTypes.LANDING_PAGE_WIDGET_CONFIGURATION, JSON.stringify(learnerLandingPageConfig));
        },

        isLoggingEnabled: function () {
            return this.dbPointer.toLowerCase() === "myacademy";
        },
        getAdminReportsConfiguration:function () {
            var reportDataFromSettings = this.getSettingValue(Skilltron.model.ApplicationSettingTypes.ADMIN_REPORTS_CONFIGURATION);
            if(reportDataFromSettings){
                return JSON.parse(reportDataFromSettings);
            }
            return null;
        },
        getSettingValue: function (settingIdToGet) {
            var setting = this.applicationSettings.find(function (setting) {
                return setting.settingId === settingIdToGet;
            });
            return setting ? setting.settingValue : "";
        },
        
        getDefaultLanguage: function () {
            var systemconfiguration = this.getSettingValue(Skilltron.model.ApplicationSettingTypes.SYSTEM_CONFIGURATION)
            const jsonObject = JSON.parse(systemconfiguration);
            const defaultLang = jsonObject.clientDefaults.defaultUserLanguage;
            return defaultLang ? defaultLang: ""
        },

        setLeaderBoardSettings: function (leaderBoardSettings) {
            this.setSettingValue(Skilltron.model.ApplicationSettingTypes.LEADERBOARD_CONFIGURATION, leaderBoardSettings);
        },

        canEnableBackgroundPlayOfVideoActivity: function () {
            var clientEntitlementSettingValueStr = this.getSettingValue(Skilltron.model.ApplicationSettingTypes.CLIENT_ENTITLEMENTS),
            clientEntitlementSettingValue = JSON.parse(clientEntitlementSettingValueStr || "{}");
            return clientEntitlementSettingValue?.appEntitlements?.enableBackgroundPlayOfNativeVideoActivity ?? true;
        },

        setSettingValue: function (settingIdToUpdate, updatedSettingValue) {
            var applicationSettings = this.applicationSettings;
            var setting = applicationSettings.find(function (setting) {
                return setting.settingId === settingIdToUpdate;
            });
            if (setting) {
                setting.settingValue = updatedSettingValue;
            }
            this.applicationSettings = applicationSettings;
        },

        toIncludeOthersContent: function () {
            var clientEntitlementSettingValue = this.getSettingValue(Skilltron.model.ApplicationSettingTypes.CLIENT_ENTITLEMENTS);
            var settingValue = JSON.parse(clientEntitlementSettingValue);
            return !(typeof settingValue.webEntitlements.isOthersContentAccessRestricted !== "undefined" && settingValue.webEntitlements.isOthersContentAccessRestricted === true);
        },

        isModuleSurveyMandatory: function () {
            var clientEntitlementSettingValue = this.getSettingValue(Skilltron.model.ApplicationSettingTypes.CLIENT_ENTITLEMENTS);
            var settingValue = JSON.parse(clientEntitlementSettingValue);
            return settingValue.webEntitlements.isModuleSurveyMandatory || false;
        },

        getPlatformModuleConfiguration: function () {
            var settingValue = this.getSettingValue(Skilltron.model.ApplicationSettingTypes.MODULES_CONFIGURATION);
            var platformModulesConfig = settingValue ? JSON.parse(settingValue) : null;
            return new Skilltron.model.PlatformModuleConfiguration(platformModulesConfig);
        },

        isMultiContentLanguageEnabled: function () {
            return this.getAllowedContentLanguages().length > 1;
        },

        getChatSupportConfiguration: function () {
            var systemConfigStr = this.getSettingValue(Skilltron.model.ApplicationSettingTypes.SYSTEM_CONFIGURATION),
                systemConfig = JSON.parse(systemConfigStr || "{}");
            var chatSupportProviderConfiguration = systemConfig && systemConfig.chatSupportProviderConfiguration ? systemConfig.chatSupportProviderConfiguration : {};
            return chatSupportProviderConfiguration;
        },

        getBuzzEmailConfiguration: function () {
            var systemConfigStr = this.getSettingValue(Skilltron.model.ApplicationSettingTypes.SYSTEM_CONFIGURATION),
                systemConfig = JSON.parse(systemConfigStr || "{}");
            var buzzConfiguration = systemConfig && systemConfig.buzzConfiguration ? systemConfig.buzzConfiguration : {};
            var buzzEmailConfiguration = buzzConfiguration && buzzConfiguration.emailConfiguration ? buzzConfiguration.emailConfiguration : {};
            return buzzEmailConfiguration;
        },

        isPIIDataEncrypted: function() {
            var securitySettings = this.getSettingValue(Skilltron.model.ApplicationSettingTypes.SECURITY_SETTINGS);
            return !!JSON.parse(securitySettings || "{}").piiDataEncyrpted;
        },

        isPrivacyControlEnabled: function() {
            var securitySettings = this.getSettingValue(Skilltron.model.ApplicationSettingTypes.SECURITY_SETTINGS);
            return !!JSON.parse(securitySettings || "{}").enablePrivacyControl;
        },

        getSkillImpactDashboard() {
            var systemConfigStr = this.getSettingValue(Skilltron.model.ApplicationSettingTypes.SYSTEM_CONFIGURATION),
                systemConfig = JSON.parse(systemConfigStr || "{}");
            var skillImpactDashboardConfig = systemConfig && systemConfig.skillimpactdashboard ? systemConfig.skillimpactdashboard : {};
            return skillImpactDashboardConfig;
        },

        IsMyPeopleOverallDashBoardEnabled(){
            var systemConfigStr = this.getSettingValue(Skilltron.model.ApplicationSettingTypes.SYSTEM_CONFIGURATION),
            systemConfig = JSON.parse(systemConfigStr || "{}");
            return systemConfig && systemConfig.myPeopleAnalytics ?
                !!systemConfig.myPeopleAnalytics.isOverallDashboardEnabled :
                false;
        },

        getSkillIntelligenceDashboard() {
            var systemConfigStr = this.getSettingValue(Skilltron.model.ApplicationSettingTypes.SYSTEM_CONFIGURATION),
                systemConfig = JSON.parse(systemConfigStr || "{}");
            var skillIntelligenceDashboard = systemConfig && systemConfig.skillintelligencedashboard ? systemConfig.skillintelligencedashboard : {};
            return skillIntelligenceDashboard;
        },

        canAddPrograms: function () {
            throw "Client-segment Sub-class has to implement canAddPrograms()";
        },

        canAddSubjects: function () {
            throw "Client-segment Sub-class has to implement canAddSubjects()";
        },

        canEditActivity: function (activityObject) {
            throw "Client-segment Sub-class has to implement canEditActivity()";
        },

        canEditActivitySettings: function () {
            throw "Client-segment Sub-class has to implement canEditActivitySettings()";
        },

        // Sub-class may implement this method to return a custom CSS
        getClientSegmentCls: function () {
            return "";
        },

        setFirstName: function (firstName) {
            this.firstName = firstName;
        },
        setLastName: function (lastName) {
            this.lastName = lastName;
        },
        setPassword: function (password) {
            this.password = password;
        },
        setUserName: function (userName) {
            this.userName = userName;
        },
        setEmail: function (email) {
            this.email = email;
        },
        setUserImage: function (userImage) {
            this.userImage = userImage;
        },
        setUserStatus: function (userStatus) {
            this.userStatus = userStatus;
        },
        setUserApplicationSettings: function (applicationSettings) {
            this.applicationSettings = applicationSettings;
        },
        setIsUserOnboarded : function (isUserOnboarded) {
            this.isUserOnboarded = isUserOnboarded
        },
        setIsFirstLoginAfterOnboarding : function (isFirstLoginAfterOnboarding){
            this.isFirstLoginAfterOnboarding = isFirstLoginAfterOnboarding
        },
        setVisualStyle : function ( visualStyle ){
            this.visualStyle = visualStyle;
        },
        isGuest: function () {
            return this.userStatus === UserClass.UserStatus.GUEST;
        },
        isRestrictedAdminUser: function () {
            return this.restrictedAdminConfiguration && this.restrictedAdminConfiguration.length > 0;
        },

        isSuperAdmin: function () {
            return (this.allowedContexts.contains(Skilltron.app.AppHelper.UserContexts.ADMINISTRATOR) && !this.isRestrictedAdminUser());
        },
        isGameinarAVDisabled:function () {
            return this.getPlatformModuleConfiguration().isGameinarAVDisabled();
        },

        isLiveFeatureEnabled: function () {
            return this.getPlatformModuleConfiguration().isLiveEnabled();
        },

        isValidEmail: function () {
            // TLDs can have 63 characters, since we are validating upto three TLDs allowing 20/TLD  https://developer.mozilla.org/en-US/docs/Learn/Common_questions/What_is_a_domain_name
            return this.email && (/([\w-\.]+)@((\[[0-9]{1,20}\.[0-9]{1,20}\.[0-9]{1,20}\.)|(([\w-]+\.)+))([a-zA-Z]{2,20}|[0-9]{1,20})(\]?)$/.test(this.email))
        },

        isOnHomePage: function (userContext) {
            return Skilltron.app.AppHelper.getCurrentHashPath() === this.getStartPageForUser(userContext, true);
        },

        canAddAudioInVideoActivity(){
            let systemConfig = this.getSettingValue(Skilltron.model.ApplicationSettingTypes.SYSTEM_CONFIGURATION);
            systemConfig = JSON.parse(systemConfig || "{}");
            return ( systemConfig.clientDefaults?.canAddAudioInVideoActivity );
        },

        getSupportButtonConfig: function () {
            var systemConfig = this.getSettingConfig(Skilltron.model.ApplicationSettingTypes.SYSTEM_CONFIGURATION);
            return systemConfig?.showSupportIcon || {}
        },

        getUniversalFeedbackConfig: function () {
            var systemConfig = this.getSettingConfig(Skilltron.model.ApplicationSettingTypes.SYSTEM_CONFIGURATION);
            return systemConfig?.universalFeedbackConfiguration || {}
        },

        isUniversalFeedbackEnabled: function (currContext = '') {
            const config = this.getUniversalFeedbackConfig();
            const canShow = config?.enabled && config?.applicableContext?.[currContext]
            return  canShow ?? false;
        },

        getSupportButtonVisibility: function (userContext) {
            var canShowSupportButton;
            if(Skilltron.model.User.isLearner(userContext)){
                canShowSupportButton = this.getSupportButtonConfig()?.learner || false;
            }
            if(Skilltron.model.User.isTeacher(userContext)){
                canShowSupportButton = this.getSupportButtonConfig()?.trainer || false;
            }
            if(Skilltron.model.User.isAdministrator(userContext)){
                canShowSupportButton = this.getSupportButtonConfig()?.admin || false;
            }
            return canShowSupportButton;
        },

        getAllowedCertificateFormats: function() {
            let systemConfig = this.getSettingValue(Skilltron.model.ApplicationSettingTypes.SECURITY_SETTINGS);
            systemConfig = JSON.parse(systemConfig || "{}");
            return ( systemConfig?.allowedFileTypes?.certificate || [] );
        },
        
        hasViewUserAccess: function(){
            const permissions = Skilltron.model.User.ProductPermissions;
            return this.productPermissions.contains(permissions.VIEW_USERS);
        },

        hasAddUserAccess: function(){
            const permissions = Skilltron.model.User.ProductPermissions;
            return this.productPermissions.contains(permissions.ADD_NEW_USERS);
        },
        
        hasEditUserAccess: function(){
            const permissions = Skilltron.model.User.ProductPermissions;
            return this.productPermissions.contains(permissions.EDIT_USERS);
        },

        hasDeleteUserAccess: function(){
            const permissions = Skilltron.model.User.ProductPermissions;
            return this.productPermissions.contains(permissions.DELETE_USERS);
        },

        hasAddOrEditOrViewAccess: function(){
            const permissions = Skilltron.model.User.ProductPermissions;
            return this.hasViewUserAccess() || this.hasAddUserAccess() || this.hasEditUserAccess();
        },

        hasManageUserDefinedFieldsAccess: function(){
            const permissions = Skilltron.model.User.ProductPermissions;
            return this.productPermissions.contains(permissions.MANAGE_USER_DEFINED_FIELDS);
        },

        hasManageUserDevicesAccess: function(){
            const permissions = Skilltron.model.User.ProductPermissions;
            return this.productPermissions.contains(permissions.MANAGE_USER_DEVICES);
        },

        hasProvidingAccessforAdminContext: function(){
            const permissions = Skilltron.model.User.ProductPermissions;
            return this.productPermissions.contains(permissions.ADMIN_ACCESS);
        },
        hasProvidingAccessforTrainerContext: function(){
            const permissions = Skilltron.model.User.ProductPermissions;
            return this.productPermissions.contains(permissions.TRAINER_ACCESS);
        },
        hasProvidingAccessforLearnerContext: function(){
            const permissions = Skilltron.model.User.ProductPermissions;
            return this.productPermissions.contains(permissions.LEARNER_ACCESS);
        },
        getVisualStyle : function () {
            switch(this.visualStyle){
                case UserClass.VisualStyles.FLAT_FANTASY:
                    return S.getLocaleText("admin.userAdministration.userManipulationScreen.visualStyles.flatFantasy");
                case UserClass.VisualStyles.MYSTIC_BRUSH:
                    return S.getLocaleText("admin.userAdministration.userManipulationScreen.visualStyles.mysticBrush");
            }
        },

        isTrainerLevelReportEnabled: function () {
            const clientEntitlementSettingValue = this.getSettingValue(Skilltron.model.ApplicationSettingTypes.CLIENT_ENTITLEMENTS);
            const settingValue = JSON.parse(clientEntitlementSettingValue);
            return Boolean(settingValue?.webEntitlements?.isTrainerLevelReportEnabled);
        },

    });

    var _userSearchWidgetConfig = null;

    UserClass.setUserSearchWidgetConfig = function (configString) {
        _userSearchWidgetConfig = configString ? JSON.parse(configString) : [];
    };

    UserClass.getUserSearchWidgetConfig = function () {
        return _userSearchWidgetConfig;
    };

    UserClass.isLearner = function (userContext) {
        return (userContext === Skilltron.app.AppHelper.UserContexts.LEARNER ||
            userContext === Skilltron.app.AppHelper.UserContexts.STUDENT);
    };

    UserClass.isTeacher = function (userContext) {
        return (userContext === Skilltron.app.AppHelper.UserContexts.SKILLMASTER ||
            userContext === Skilltron.app.AppHelper.UserContexts.TEACHER);
    };

    UserClass.isAdministrator = function (userContext) {
        return (userContext === Skilltron.app.AppHelper.UserContexts.ADMINISTRATOR ||
            userContext === Skilltron.app.AppHelper.UserContexts.K12ADMINISTRATOR);
    };

    UserClass.getProfileAlias = function (userFullName) {
        var nameParts = userFullName.trim().split(" ");
        return nameParts.map(function (part, index) {
            return part.length >= 1 && (index === 0 || index === nameParts.length - 1) ? part[0] : "";
        }).join('');
    };

    UserClass.getUserStatus = function (userStatus) {
        var currentUserStatus;
        switch (userStatus) {
            case Skilltron.model.User.UserStatus.ACTIVE:
            default:
                currentUserStatus = "Active";
                break;
            case Skilltron.model.User.UserStatus.INACTIVE:
                currentUserStatus = "Inactive";
                break;
            case Skilltron.model.User.UserStatus.LOCKED:
                currentUserStatus = "Locked";
                break;
            case Skilltron.model.User.UserStatus.GUEST:
                currentUserStatus = "Guest";
                break;
        }
        return currentUserStatus;
    };

    UserClass.goToExplore = function (hasUserEnabledSearchV2 = true) {
        if(hasUserEnabledSearchV2) {
            Skilltron.app.AppHelper.navigateToUrl("/l/searchV2/*", false);
        } else {
            Skilltron.app.AppHelper.showLoadingMask({
                text: S.getLocaleText("corpLandPageView.exploreAllModules")
            });
            Skilltron.app.AppHelper.fire('corporateflow:clicklearningpartner', "");
        }
    };

    //// CONSTANTS
    UserClass.GENERIC_USER_IMAGE = "https://learntronapac.blob.core.windows.net/skilltronassetspublic/genericuserlogo.png";

    //// ENUMs

    // The Permissions ENUM mirrors values in the Constants_Role_Permissions table. MANIPULATE WITH CARE!
    UserClass.ProductPermissions = {
        // Corporate
        ADDING_SKILLS: 1,
        APP_ADMINISTRATION: 5,
        ADDING_PROGRAMS: 18,
        CREATE_JOURNEY: 33,
        CONFIG_AND_SEQUENCE_OTHER_JOURNEYS: 34,
        MANAGE_LEARNERS_IN_OTHER_JOURNEYS: 35,
        ANALYTICS_OF_OTHER_JOURNEYS: 36,
        DELETE_OTHER_JOURNEYS: 37,
        PERFORM_SYSTEM_ADMINISTRATION: 100,
        ADDING_K12_PROGRAMS: 101,
        ADDING_COURSES_AND_BATCHES: 102,
        VIEW_BILLING: 141,
        ADD_NEW_USERS: 142,
        EDIT_USERS: 143,
        DELETE_USERS: 144,
        VIEW_USERS: 145,
        MANAGE_USER_DEFINED_FIELDS: 146,
        MANAGE_USER_DEVICES: 147,
        MANAGE_TEAMS: 148,
        ADMIN_ACCESS: 149,
        TRAINER_ACCESS: 150,
        LEARNER_ACCESS: 151,
        MANAGE_SENSITIVE_FIELDS: 152,
        CREATE_AI_CONTENT: 153,
        VIEW_EDIT_AI_CONTENT_CREATED_BY_OTHERS: 154
    };

    UserClass.UserStatus = {
        ACTIVE: 1,
        INACTIVE: 2,
        LOCKED: 3,
        GUEST: 4
    };

    /*UserClass.SkillLevelPermissions = {
     // Corporate
     /!*ADD_SELFPACED_MODULES: 2,
     LEARNING_SKILLS: 3,
     SELF_ENROLLING_SKILLS: 4,
     SCHEDULE_LIVE_MODULES: 13,
     DELIVER_LIVE_MODULES: 14,
     MODERATE_LIVE_MODULES: 15,
     ADD_MOOC_MODULES: 16,
     VIEW_SKILL_ANALYTICS: 17,*!/

     // K12
     CREATING_COURSES_AND_ENROLLING: 6,
     CREATING_LESSON_PLANS: 7,
     CONDUCTING_LIVE_SESSIONS: 8,
     GRADING_ASSESSMENTS: 9,
     PARTICIPATING_IN_COURSES: 10,
     VIEW_STUDENT_REPORTING: 11,
     CREATING_USERS_K12: 12,
     VIEW_AGGREGATE_REPORTING: 13
     };*/

    UserClass.ClientSegments = {
        CORPORATE: "Corporate",
        K12: "K12",
        ONLINE: "Online"
    };

    UserClass.getUserStatusDisplayName = function (statusName) {
        statusName = statusName.toLowerCase();
        var status = Object.keys(UserClass.UserStatus).filter(function(k){
            return statusName === k.toLowerCase();
        }).pop();
        var statusId = UserClass.UserStatus[status];
        var allUserStatuses = UserClass.getUserStatusOptions(true);
        return (allUserStatuses.filter(function(status){
            return status.value === statusId
        }).pop() || {}).label;
    };

    UserClass.getUserStatusOptions = function (toIncludeGuestUsers) {
        var userStatusOptions = Object.keys(UserClass.UserStatus);
        if (!toIncludeGuestUsers) {
            userStatusOptions = userStatusOptions.filter(function (status) {
                return status !== 'GUEST';
            });
        }
        return userStatusOptions
            .map(function (status) {
                var userStatusLabel;
                switch (UserClass.UserStatus[status]) {
                    case UserClass.UserStatus.ACTIVE:
                    default:
                        userStatusLabel = S.getLocaleText("admin.userAdministration.userManipulationScreen.active");
                        break;
                    case UserClass.UserStatus.INACTIVE:
                        userStatusLabel = S.getLocaleText("admin.userAdministration.userManipulationScreen.inactive");
                        break;
                    case UserClass.UserStatus.LOCKED:
                        userStatusLabel = S.getLocaleText("admin.userAdministration.userManipulationScreen.locked");
                        break;
                    case UserClass.UserStatus.GUEST:
                        userStatusLabel = S.getLocaleText("common.guest");
                        break;
                }
                return {
                    label: userStatusLabel,
                    value: UserClass.UserStatus[status]
                }
            });
    };

    UserClass.ClientProducts = {
        LMS_LITE : "lmslite",
        LMS_PLUS: "lmsplus",
        FLE: "fle",
        LXP_PRO: "lxppro",
        LXP_GROWTH : "lxpgrowth",
        LXP : "lxp",
        LMS_GROWTH : "lmsgrowth",
        LMS_PRO : "lmspro"
    };

    UserClass.VisualStyles = {
        FLAT_FANTASY : 'flat',
        MYSTIC_BRUSH : 'mysticbrush'
    }

    return UserClass;
})();

module.exports = Skilltron.model.User;
