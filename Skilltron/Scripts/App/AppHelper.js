const { setupPageVisibility } = require("./helpers/PageVisibilityHelper");

Utils.namespace("Skilltron.app");

Skilltron.app.AppHelper = (function () {
    var UserContexts = {
        SKILLMASTER: 1,
        LEARNER: 2,
        ADMINISTRATOR: 3,
        TEACHER: 4,
        STUDENT: 5,
        PARENT: 6,
        K12ADMINISTRATOR: 7
    };

    var AppViews = {
        CORPWELCOME: 1,
        SKILLAREA: 2,
        MODULE: 3,
        ACTIVITY: 4,
        USERPROFILE: 5,
        TRAININGCALENDAR: 6,
        BUZZ: 7,
        PROGRAMS: 8,
        REPORTHUB: 9,
        ///Corporate views end here

        ///K-12 views begin here
        COURSES: 101,
        ADDCOURSE: 102,

        ADMINISTRATION: 900
    };

    var AuthManager = {
        LOGIN_WITH_ENCRYPTION: 5
    }

    var TrainerTabs = {
        PROGRAMS: "programs",
        SKILLS: "skillsListing",
        BUZZ: "buzz",
        SKILL_BUILDER: "skillbuilder",
        JOURNEYS: "journeys",
        MICRO_EXPERIENCES: "microExperiences",
        CONTENT_COLLECTION: "contentCollection",
        CONTENT_AUTHORING: "contentAuthoring",
        REPORT: "report"
    }

    var BrowserStorageItems = {
        SESSION_IDENTIFIER: "Access-Token",
        USER_REQUESTED_PATH: "User-Requested-Path",
        USER_LANGUAGE: "User-Language",
        USER_CHOSEN_LANGUAGE: "User-Chosen-Language",
        OAUTH_REDIRECT_URI: "OAuth-Redirect-Uri",
        OAUTH_PRVOVIDER: "OAuth_Provider",
        LOCAL_STORAGE: "App-Local-Storage",
        SESSION_UI_STATE: "Session-Ui-State",
        SESSION_NAV_STATE: "Session-Nav-State",
        FILE_SYNC_DATA: "File-Sync",
        BUZZ_TYPE: "Buzz-Type",
        MODULE_TAB_VIEW:"Buzz-view",
        SELECTED_MODULE_ID:"current-module-id",
        IS_CLONED: "Is-Cloned",
        FORCE_RENDER: "Force-Render",
        SEARCH_PREFERENCE: "User-Search-Preference",
        TEXT_TO_SPEECH_PREFERENCE: "User-Text-to-Speech-Preference",
        IS_COMPLETED_COURSES_LIST_DISPLAY: "Is-Completed-Courses-List-Display",
        IS_ENROLLED_COURSES_LIST_DISPLAY: "Is-Enrolled-Courses-List-Display",
        LEARNER_ENROLMENT_TYPE_FOR_SKILLS_WIDGET: "Skill-Enrollment-Type",
        TRAINER_SEARCH_RESULT_VIEW_MODE: "Trainer-Search-Result-View-Mode",
        TRAINER_SEARCH_RESULT_FILTERS: "Trainer-Search-Result-Filters",
        TRAINER_SEARCH_TEXT: "Trainer-Search-Text",
        TRAINER_ANALYTICS_VIEW_MODE: "Trainer-Analytics-View-Mode",
        TRAINER_SKILLS_VIEWV2: "Trainer-Skills-ViewV2-MetaData",
        VIEWED_CONTESTS_LIST: "Viewed-Contests-List",
        USER_QUIZ_RESPONSE: "User-Quiz-Response-db{0}-u{1}-q{2}",
        PREVIOUS_VIEWED_COACHING_ID: "previous-viewed-coachingId",
        GAMEINAR_DATA:"GAMEINAR_DATA",
        GAMEINAR_SESSION_ID:"GAMEINAR_SESSION_ID",
        LATEST_VIEWED_WIDGET: "LATEST_VIEWED_WIDGET",
        IS_LOGOUT_TIME_REACHED: "isLogoutTimeReached",
        LAST_LOGOUT_USER: "Last-Logout-User",
        UNLICENSED_USER_OBJECT:"UNLICENSED_USER_OBJECT",

        // NATIVE APP STORAGE ITEMS
        NATIVE_APP_FLAG: "Is-Native-App",

        IS_API_MODE: "Is-Api-Mode",
        ACTIVITY_TO_OPEN: "Acvitity-To-Open",
        ASSIGNMENT_REVIEW: "Is-Review-Mode",
        MODULE_NOTIFY: "Is-Notify-Mode",
        LIVE_SESSION_ID: "Live-session-id",
        LEARNER_JOINED_CLASS: "Is-Learner-joined-class",
        LEARNER_IN_LIVE_CLASS: "Is-Learner-in-Live-class",
        LEARNER_IN_LIVE_CLASS_NOTESORREPLAY: "Is-Learner-in-Live-class-notes-replay",
        SESSION_TOKEN: "x-session-token",
        SELECTED_BATCH_ID: "current-batch-Id",
        SELECTED_TAB: "selected-tab",
        LAST_LOGIN_TIME: "lastlogintime",
        LAST_LOGOUT_TIME: "Last-Logout-Time",
        IS_INITIAL_CREATION_MODE: "isInitialCreationMode",
        QUIZ_UPDATE_IS_REVEAL: "isRevealed",
        EXPORT_IN_PROGRESS: "exportInProgress",
        MODULE_VIEW_SOURCE: "viewSource",
        RECOMMENDATION_CATEGORY: "category",
        CALENDAR_ACTIVE_DATE:"calender-active-date",
        MY_PEOPLE_ANALYTICS_FILTER: "my-people-analytics-filter",
        CONTENT_COLLECTION_LEARNER_FILTER: 'content-collection-learner-filter',
        CONTENT_COLLECTION_LEARNER_DETAILED: 'content-collection-learner-detailed',

        FROALA_EDITOR_KEY: "froala-editor-key",
        WIDGET_ID: "widgetId",
        IS_USER_TEAM_COACHMARK_CLOSED: "is-user-team-coachmark-closed",

        // Search V2
        LEARNER_SEARCH_PREFERENCE: "learner-search-type-preference",
        SKILLMASTER_SEARCH_PREFERENCE:"skillmaster-search-type-preference",
        FEEDBACK_SKIP_FLAG : "feedback-skip-flag"
    };

    const DatepickerQuickActions = {
        THIS_MONTH: "this-month",
        LAST_MONTH: "last-month",
        THIS_QUARTER:"this-quarter",
        LAST_QUARTER:"last-quarter",
        QUARTER_TILLDATE:"quarter-tilldate"
    };

    const loginRedirectionAllowedPaths = {
        "allowedPaths": [
                '/module/*',
                '/l/artifact/*'
        ]
    };

    var _appConfig;
    var _historyState = [];
    var _historyPrevState = [];
    var _liveClassWindow = null;
    var _loadingMaskShown = false;
    var _alertShown = false;
    var _moduleSearchResultsInfo = null;
    var _cacheInvalidatorValue = new Date().valueOf();
    var _froalaEditorKey;
    var _modularApiConfig = {};
    var _appUser = {};

    var _init = function (appConfig) {
        _appConfig = appConfig;
        setupPageVisibility();
        _removeServiceWorker(); //Unregister existing service worker
    };

    var _getDeploymentRegion = function(){
        return _appConfig.configuration?.deploymentRegion || "";
    };

    var _getFederatedRemotes = function(){
        return _appConfig.configuration.federatedRemotes;
    };

    var _removeServiceWorker = function(){
        navigator.serviceWorker?.getRegistrations()?.then((registrations)=>{
            const skilltronsw = registrations.find((registration)=>{
                return registration?.active?.scriptURL?.includes("skilltronsw.js")
            })
            skilltronsw?.unregister().then((isUnregistered)=>{
                if(isUnregistered){
                    console.debug("Successfully unregistered skilltronsw")
                    return;
                }
                console.error("Failed unregistering skilltronsw")
            });
        });
    };
    var _getHighlightProjectId = function()
    {
        return _appConfig.configuration.highlightProjectId;
    }

    var _getHighlightUrlBlocklist = function()
    {
        return _appConfig.configuration.highlightUrlBlocklist;
    }

    var _isHighlightEnabled = function()
    {
        return _appConfig.configuration.enableHighlight;
    }

    var _getHighlightTracingOrigin = function()
    {
        return _appConfig.configuration.highlightTracingOrigin;
    }


    var _getApiUrl = function (urlPath) {
        if(isApiMovedtoModularMonolith( _modularApiConfig, urlPath)){
            return  "{0}modular/{1}".format(_appConfig.configuration.server, urlPath);
        }

        return "{0}{1}".format(_appConfig.configuration.server, urlPath);
    };

    var _getMonolithApiUrl = function (urlPath) {
        return "{0}{1}".format(_appConfig.configuration.MonolithApiUrl, urlPath);
    };

    var _getAnalyticsApiUrl = function (urlPath) {
        return "{0}{1}".format(_appConfig.configuration.analyticsMicroServiceAPIUrl, urlPath);
    };
    var _getAnalyticsDotNet5MicroServiceAPIUrl = function (urlPath) {
        return "{0}{1}".format(_appConfig.configuration.analyticsDotNet5MicroServiceAPIUrl, urlPath);
    };
    var _getFileUploadApiUrl = function (urlPath) {
        return "{0}{1}".format(_appConfig.configuration.fileuploadMicroServiceAPIUrl, urlPath);
    };

    var _getContestMicroServiceAPIUrl = function (urlPath) {
        return "{0}{1}".format(_appConfig.configuration.contestMicroServiceAPIUrl, urlPath);
    };

    var _getLearningArchitectureMicroServiceAPIUrl = function (urlPath) {
        return "{0}{1}".format(_appConfig.configuration.learningArchitectureMicroServiceAPIUrl, urlPath);
    };

    var _getAdoptionMicroServiceAPIUrl = function (urlPath) {
        return "{0}{1}".format(_appConfig.configuration.adoptionMicroServiceAPIUrl, urlPath);
    };

    var _getLiveMicroServiceAPIUrl = function (urlPath) {
        return "{0}{1}".format(_appConfig.configuration.liveMicroServiceAPIUrl, urlPath);
    };

    var _getEvaluationMicroServiceAPIUrl = function (urlPath) {
        return "{0}{1}".format(_appConfig.configuration.evaluationMicroServiceAPIUrl, urlPath);
    };

    var _getOjtMicroServiceApiUrl = function (urlPath) {
        return "{0}{1}".format(_appConfig.configuration.ojtMicroServiceApiUrl, urlPath);
    };

    var _getClassroomMicroServiceApiUrl = function (urlPath) {
        return "{0}{1}".format(_appConfig.configuration.classroomMicroServiceApiUrl, urlPath);
    }

    var _getClassroomMicroFrontEndWebUrl = function (urlPath) {
        return "{0}{1}".format(_appConfig.configuration.classroomMicroFrontEndWebUrl, urlPath);
    }

    var _getApprovalWorkflowWebUrl = function(urlPath = ""){
        return "{0}{1}".format(_appConfig.configuration.approvalWorkflowWebUrl, urlPath);
    }

    var _getApprovalWorkflowAPIUrl = function(urlPath){
        return "{0}{1}".format(_appConfig.configuration.approvalWorkflowAPIUrl, urlPath);
    }

    var _getVideoUploadServiceApiUrl = function (urlPath) {
        var videoUploadserviceUrl = _appConfig.configuration.videoUploadMicroServiceAPIUrl;
        if (_appConfig.configuration.RegionalVideoServiceUrl)
        {
            videoUploadserviceUrl  = _appConfig.configuration.RegionalVideoServiceUrl;
        }
        return "{0}{1}".format(videoUploadserviceUrl, urlPath);
    };

    var _getWorkflowServiceUrl = function (urlPath) {
        return "{0}{1}".format(_appConfig.configuration.workflowServiceUrl, urlPath);
    };

    var _getSkillLearningServiceAPIUrl = function (urlPath) {
        return "{0}{1}".format(_appConfig.configuration.skillLearningServiceAPIUrl, urlPath);
    };

    var _getFrontlineenablementMicroServiceAPIUrl = function(urlPath) {
        return "{0}{1}".format(_appConfig.configuration.frontlineenablementMicroServiceAPIUrl, urlPath);
    };

    var _getCoachingMicroServiceAPIUrl = function (urlPath) {
        return "{0}{1}".format(_appConfig.configuration.coachingMicroServiceAPIUrl, urlPath);
    }

    var _getMetricsMicroServiceAPIUrl = function (urlPath) {
        return "{0}{1}".format(_appConfig.configuration.metricsMicroServiceAPIUrl, urlPath);
    }

    var _getQuizMicroServiceAPIUrl = function (urlPath) {
        return "{0}{1}".format(_appConfig.configuration.quizMicroServiceAPIUrl, urlPath)
    }

    var _getModularQuizMicroServiceAPIUrl = function (urlPath) {
        return "{0}{1}".format(_appConfig.configuration.modularQuizMicroServiceAPIUrl, urlPath)
    }

    var _getSAMLAuthServiceUrl = function (urlPath) {
        return "{0}{1}".format(_appConfig.configuration.moocAuthBaseUrl, urlPath);
    }
    var _getImageSearchMicroServiceUrl = function (urlPath) {
        return "{0}{1}".format(_appConfig.configuration.imageSearchMicroServiceAPIUrl, urlPath);
    }
    var _getNotificationMicroServiceAPIUrl = function (urlPath) {
        return "{0}{1}".format(_appConfig.configuration.notificationsMicroServiceAPIUrl, urlPath);
    };

    var _getJourneyServiceUrl = function (urlPath) {
        return "{0}{1}".format(_appConfig.configuration.journeyServiceUrl, urlPath)
    }

    var _getSearchServiceUrl = function (urlPath) {
        return "{0}{1}".format(_appConfig.configuration.searchServiceUrl, urlPath)
    }

    var _getMarketplaceMicroServiceApiUrl = function (urlPath = '') {
        return "{0}{1}".format(_appConfig.configuration.marketplaceMicroFrontEndWebUrl, urlPath);
    }

    var _getModularMonolithApiUrl = function (urlPath) {
        if(_getDeploymentRegion().toLowerCase() === "saudi" || _getDeploymentRegion().toLowerCase() === "saudigcp"){
            return _getModularMonolithApiUrlFromMSVC(urlPath)
        }
        return  "{0}modular/{1}".format(_appConfig.configuration.server, urlPath);
    }

    var _getModularMonolithApiUrlFromMSVC = function (urlPath) {
        return "{0}{1}".format(_appConfig.configuration.modularMonolithApiUrl, urlPath);
    }

    var _getParserSubmissionApiUrl = function (urlPath) {
        return "{0}{1}".format(_appConfig.configuration.parserSubmissionApiUrl, urlPath);
    }

    var _getAssessmentGenerationApiUrl = function (urlPath) {
        return "{0}{1}".format(_appConfig.configuration.assessmentGenerationApiUrl, urlPath);
    }
    var _getLxpEssentialsOnboardingMicroServiceApiUrl = function(urlPath =''){
        return "{0}{1}".format(_appConfig.configuration.LxpOnboardingServiceApiUrl, urlPath);
    }
    var _getFeatureFlagApiUrl = function () {
        return _appConfig.configuration.featureflagApiUrl;
    }
    var _getUniversalFeedbackApiUrl = function () {
        return _getModularMonolithApiUrl("v1/api/universal-feedback");
    }
    var _getCreatorEconomyApiUrl = function () {
        return _getModularMonolithApiUrl("v1/api/creator-economy");
    }
    var _getInvoicingServiceApiUrl = function (urlPath) {
        return "{0}{1}".format(_appConfig.configuration.invoicingServiceAPIURL, urlPath);
    }
    var _getAuditLogAPIUrl = function (urlPath) {
        return "{0}{1}".format(_appConfig.configuration.auditlogAPIUrl, urlPath);
    }

    var _getSelfpacedModuleApiUrl = function(urlPath){
        return "{0}{1}".format(_appConfig.configuration.selfpacedModuleApiUrl, urlPath);
    }

    var _getSsoServiceAPIUrl= function(urlPath){
        return "{0}{1}".format(_appConfig.configuration.SsoServiceAPIUrl, urlPath);
    }
 

    var _isInApiMode = function () {
        var apiModeFlag = localStorage.getItem(BrowserStorageItems.IS_API_MODE);
        return (apiModeFlag === "true");
    };
    var _learnerInsideLiveClass = function () {
        var learnerLiveClassFlag = sessionStorage.getItem(BrowserStorageItems.LEARNER_IN_LIVE_CLASS);
        return (learnerLiveClassFlag == "true");
    };
    var _learnerJoinedLiveClass = function () {
        var learnerLiveClassFlag = sessionStorage.getItem(BrowserStorageItems.LEARNER_JOINED_CLASS);
        return (learnerLiveClassFlag == "true");
    };
    var _learnerViewingNotesOrReplay = function () {
        var learnerLiveClassFlag = sessionStorage.getItem(BrowserStorageItems.LEARNER_IN_LIVE_CLASS_NOTESORREPLAY);
        return (learnerLiveClassFlag == "true");
    };
    var _getVersion = function () {
        return _appConfig.configuration.version;
    };

    var _storeUserSearchViewPreference = function (pref) {
        sessionStorage.setItem(BrowserStorageItems.SEARCH_PREFERENCE, JSON.stringify(pref));
    };

    var _retrieveUserSearchViewPreference = function () {
        try {
            return JSON.parse(sessionStorage.getItem(BrowserStorageItems.SEARCH_PREFERENCE) || "{}");
        } catch (err) {
            return {};
        }
    };

    var _storeTextToSpeechPreference = function (pref) {
        localStorage.setItem(BrowserStorageItems.TEXT_TO_SPEECH_PREFERENCE, JSON.stringify(pref));
    };

    var _retrieveTextToSpeechPreference = function () {
        try {
            return JSON.parse(localStorage.getItem(BrowserStorageItems.TEXT_TO_SPEECH_PREFERENCE) || "{}");
        } catch (err) {
            return {};
        }
    };

    var _storeQuizParticipantToLocal = function (dbPointer, userId, quizId, quizResponse) {
        localStorage.setItem(BrowserStorageItems.USER_QUIZ_RESPONSE.format(dbPointer, userId, quizId), JSON.stringify(quizResponse));
    };

    var _storeUserRequestedPathToLocal = function (path) {
        localStorage.setItem(Skilltron.app.AppHelper.BrowserStorageItems.USER_REQUESTED_PATH, path);        
    };

    var _getUserRequestedPathFromLocal = function () {
        return localStorage.getItem(Skilltron.app.AppHelper.BrowserStorageItems.USER_REQUESTED_PATH || null);
    };

    var _removeUserRequestedPathFromLocal  = function () {
        localStorage.removeItem(BrowserStorageItems.USER_REQUESTED_PATH);
    };

    var _storeLastLogoutTimeToLocal = function () {
        localStorage.setItem(Skilltron.app.AppHelper.BrowserStorageItems.LAST_LOGOUT_TIME,  new Date().valueOf());
    };

     var _getLastLogoutTimeFromLocal = function () {
        return localStorage.getItem(Skilltron.app.AppHelper.BrowserStorageItems.LAST_LOGOUT_TIME || null)
    };

    var _removeLastLogoutTimeFromLocal  = function () {
        localStorage.removeItem(BrowserStorageItems.LAST_LOGOUT_TIME);
    };

    var _storeLastLogoutUserToLocal = function (userName) {
        const encodedUserName = Skilltron.app.EncryptionHelper.doAESEncryption(Skilltron.model.EncryptionKey.DISPRZ_KEY_BYTES, Skilltron.model.EncryptionKey.DISPRZ_IV_BYTES, userName);
        localStorage.setItem(Skilltron.app.AppHelper.BrowserStorageItems.LAST_LOGOUT_USER,  encodedUserName);
    };

     var _getLastLogoutUserFromLocal = function () {
        const lastLogoutUser =  localStorage.getItem(Skilltron.app.AppHelper.BrowserStorageItems.LAST_LOGOUT_USER || null);
        return Skilltron.app.EncryptionHelper.doAESDecryption(Skilltron.model.EncryptionKey.DISPRZ_KEY_BYTES, Skilltron.model.EncryptionKey.DISPRZ_IV_BYTES, lastLogoutUser || '');
    };

    var _removeLastLogoutUserFromLocal  = function () {
        localStorage.removeItem(BrowserStorageItems.LAST_LOGOUT_USER);
    };

    var _storeIsLogoutTimeReachedToLocal = function (value) {
    localStorage.setItem(BrowserStorageItems.IS_LOGOUT_TIME_REACHED, JSON.stringify(value));
    };

    var _getIsLogoutTimeReachedFromLocal = function () {
    var value = localStorage.getItem(BrowserStorageItems.IS_LOGOUT_TIME_REACHED);
    return value ? JSON.parse(value) : null;
    };

    var _removeIsLogoutTimeReachedFromLocal = function () {
    localStorage.removeItem(BrowserStorageItems.IS_LOGOUT_TIME_REACHED);
    };

    var _retriveQuizParticipantFromLocal = function (dbPointer, userId, quizId) {
        return JSON.parse(localStorage.getItem(BrowserStorageItems.USER_QUIZ_RESPONSE.format(dbPointer, userId, quizId)));
    };

    var _setLatestViewedCoaching = function(coachingId){
        sessionStorage.setItem(BrowserStorageItems.PREVIOUS_VIEWED_COACHING_ID,coachingId);
    };

    var _getLatestViewedCoaching = function(){
        return JSON.parse(sessionStorage.getItem(BrowserStorageItems.PREVIOUS_VIEWED_COACHING_ID));
    };

    var _removeLatestViewedCoaching = function(){
        return sessionStorage.removeItem(BrowserStorageItems.PREVIOUS_VIEWED_COACHING_ID);
    };

    var _storeSessionToken = function (token) {
        sessionStorage.setItem(BrowserStorageItems.SESSION_TOKEN, token);
    };

    var _retrieveSessionToken = function () {
        return sessionStorage.getItem(BrowserStorageItems.SESSION_TOKEN);
    };

    var _clearSessionToken = function () {
        sessionStorage.removeItem(BrowserStorageItems.SESSION_TOKEN);
    };

    var _storeUserLanguage = function (lang) {
        localStorage.setItem(BrowserStorageItems.USER_LANGUAGE, lang);
    };

    var _storeBuzzType = function (type) {
        sessionStorage.setItem(BrowserStorageItems.BUZZ_TYPE, type);
    };

    var _storeModuleTabView = function (type) {
        sessionStorage.setItem(BrowserStorageItems.MODULE_TAB_VIEW, type);
    };

    var _getModuleTabView = function () {
        return sessionStorage.getItem(BrowserStorageItems.MODULE_TAB_VIEW);
    };

    var _removeModuleTabView = function () {
        return sessionStorage.removeItem(BrowserStorageItems.MODULE_TAB_VIEW);
    };

    var _storeModuleId = function (type) {
        sessionStorage.setItem(BrowserStorageItems.SELECTED_MODULE_ID, type);
    };

    var _getModuleId= function () {
        return sessionStorage.getItem(BrowserStorageItems.SELECTED_MODULE_ID);
    };

    var _clearTrainerSearchSession = function () {
        sessionStorage.setItem(BrowserStorageItems.TRAINER_SEARCH_RESULT_VIEW_MODE, 0);
        sessionStorage.setItem(BrowserStorageItems.TRAINER_SEARCH_TEXT, "");
    };

    var _removeModuleId = function () {
        return sessionStorage.removeItem(BrowserStorageItems.SELECTED_MODULE_ID);
    };

    var _getBuzzType = function () {
        return sessionStorage.getItem(BrowserStorageItems.BUZZ_TYPE);
    };
    var _getLiveSessionId = function () {
        return sessionStorage.getItem(BrowserStorageItems.LIVE_SESSION_ID);
    };
    var _removeBuzzType = function () {
        sessionStorage.removeItem(BrowserStorageItems.BUZZ_TYPE);
    };

    var _retrieveUserLanguage = function () {
        return localStorage.getItem(BrowserStorageItems.USER_LANGUAGE);
    };

    var _persistUIState = function (uiStateKey, newUiState) {
        var uiStateString = sessionStorage.getItem(BrowserStorageItems.SESSION_UI_STATE);
        var uiStateData = (uiStateString && uiStateString.length > 0) ? JSON.parse(uiStateString) : {};
        uiStateData[uiStateKey] = newUiState;
        sessionStorage.setItem(BrowserStorageItems.SESSION_UI_STATE, JSON.stringify(uiStateData));
    };

    var _getUIState = function (uiStateKey) {
        var uiStateString = sessionStorage.getItem(BrowserStorageItems.SESSION_UI_STATE);
        var uiStateData = (uiStateString && uiStateString.length > 0) ? JSON.parse(uiStateString) : {};
        return (uiStateData[uiStateKey] ? uiStateData[uiStateKey] : 0);
    };

    var _getLatestViewedWidget = function() {
        return sessionStorage.getItem(BrowserStorageItems.LATEST_VIEWED_WIDGET);
    }

    var _setLatestViewedWidget = function(widget) {
        sessionStorage.setItem(BrowserStorageItems.LATEST_VIEWED_WIDGET, widget);
    }

    var _persistNavState = function (navStateKey, newNavPath) {
        var uiNavString = localStorage.getItem(BrowserStorageItems.SESSION_NAV_STATE);
        var uiNavData = (uiNavString && uiNavString.length > 0) ? JSON.parse(uiNavString) : {};
        uiNavData[navStateKey] = newNavPath;
        localStorage.setItem(BrowserStorageItems.SESSION_NAV_STATE, JSON.stringify(uiNavData));
    };

    var _getNavState = function (uiNavKey) {
        var uiNavString = localStorage.getItem(BrowserStorageItems.SESSION_NAV_STATE);
        var uiNavData = (uiNavString && uiNavString.length > 0) ? JSON.parse(uiNavString) : {};
        return (uiNavData[uiNavKey] ? uiNavData[uiNavKey] : 0);
    };

    var _getCurrentHashPath = function () {
        return window.location.hash.slice(2);
    };

    var _setActivityCreationMode = function () {
        sessionStorage.setItem(BrowserStorageItems.IS_INITIAL_CREATION_MODE, true);
    };

    var _isInitialCreationMode = function () {
        var activityModeVariable = sessionStorage.getItem(BrowserStorageItems.IS_INITIAL_CREATION_MODE);
        return activityModeVariable === "true";
    };

    var _loadModularApiConfig = function(featureFlagUrl) {
      return new Promise(resolve=> {
        Skilltron.app.SimpleFileHelper.loadModularApiConfig(featureFlagUrl).then(config=> {
            if(config){
                _modularApiConfig = config
            }
            resolve()
        });
      })
    }

    var _getLanguageOptions = function () {
        return Skilltron.model.Languages;
    };

    var _getAllowedContentLanguages = (contentLanguages) => {
        var allowedContentLanguages = contentLanguages.map(
            (language) => {
                return {
                    languageCode: language,
                    languageName:
                        Skilltron.app.AppHelper.getLanguageOptions().find(
                            (languageOption) => {
                                return languageOption.lang === language;
                            },
                            this
                        )?.display,
                };
            }
        );
        return allowedContentLanguages;
    }

    var _getAdditionalUserFilter = function (allowedContexts) {
        var allContextsAndPermissions = [];
        allowedContexts.forEach(function (context) {
            Object.keys(Skilltron.app.AppHelper.UserContexts).forEach(function (data) {
                if (Skilltron.app.AppHelper.UserContexts[data] === context) {
                    allContextsAndPermissions.push({ 'contextTypeId': context, 'contextName': data })
                }
            })
        });
        var additionalUserFilters = [{
            type: "list",
            key: "userContexts",
            label: S.getLocaleText("admin.userAdministration.allowedViews"),
            multiSelect: true,
            options: allContextsAndPermissions.map(function (context) {
                return {
                    label: S.getLocaleText("admin.userAdministration.allowedContextViewLabel").format(context.contextName),
                    value: context.contextTypeId
                }
            })
        }, {
            type: "list",
            key: "userStatus",
            label: S.getLocaleText("common.userStatus"),
            multiSelect: false,
            options: Skilltron.model.User.getUserStatusOptions()
        }];
        return additionalUserFilters;
    };

    var _getJoinQueryString = function (params) {
        return Object.keys(params).reduce(function (r, k) {
            if (typeof params[k] !== "undefined") {
                r.push("{0}={1}".format(k, params[k]))
            }
            return r;
        }, []).join('&');
    };

    var _getFilterValues = function (selections) {
        var searchValues = [];
        Object.keys(selections).forEach(function (data) {
            if (selections[data] && data !== "searchString" && data !== "userFieldFilters") {
                var searchObj = {};
                searchObj["{0}".format(data)] = selections[data];
                searchValues.push(searchObj)
            }
        }, this);
        var selectedValues = selections.userFieldFilters.map(function (selection) {
            var fieldObject = { fieldId: selection.fieldId, fieldName: selection.fieldName };
            fieldObject.fieldValue = selection.listItemIds;

            if (selection.fieldType.toLowerCase() === "list") {
                fieldObject.fieldValue = selection.listItemIds;
                fieldObject.fieldValuesWithNames = selection.listItems;
            } else {
                fieldObject.fieldValue = selection.fieldValueSearchString;
                fieldObject.fieldValuesWithNames = selection.listItems;
            }
            return fieldObject;
        });
        return selectedValues.concat(searchValues);
    };

    var _persistTopicItemsToSync = function (lessonKey, activities) {
        var topicItemsToSync = localStorage.getItem(BrowserStorageItems.FILE_SYNC_DATA);
        var topicItemData = (topicItemsToSync && topicItemsToSync.length > 0) ? JSON.parse(topicItemsToSync) : {};
        topicItemData[lessonKey] = activities;
        localStorage.setItem(BrowserStorageItems.FILE_SYNC_DATA, JSON.stringify(topicItemData));
    };

    var _retrieveTopicItemsForSync = function (lessonKey) {
        var topicItemsForSync = localStorage.getItem(BrowserStorageItems.FILE_SYNC_DATA);
        var topicItemData = (topicItemsForSync && topicItemsForSync.length > 0) ? JSON.parse(topicItemsForSync) : {};
        return (topicItemData[lessonKey]) ? (topicItemData[lessonKey]) : [];
    };

    var _removeSyncedTopicItems = function (keyToRemove) {
        var topicItemsToRemove = localStorage.getItem(BrowserStorageItems.FILE_SYNC_DATA);
        var topicItemData = (topicItemsToRemove && topicItemsToRemove.length > 0) ? JSON.parse(topicItemsToRemove) : {};
        delete topicItemData[keyToRemove];
        localStorage.setItem(BrowserStorageItems.FILE_SYNC_DATA, JSON.stringify(topicItemData));
    };

    var _encodeTo64 = function (toEncode) {
        return btoa(unescape(encodeURIComponent(toEncode)));
    };

    var _decodeFrom64 = function (encodedString) {
        return decodeURIComponent(escape(atob(encodedString)));
    };

    var _validateEmail = function (emailAddress) {
        // Regex by RFC 5322 Standard
        var regexEmail = /^(([^<>()\[\]\\.,;:\s@"]+(\.[^<>()\[\]\\.,;:\s@"]+)*)|(".+"))@((\[[0-9]{1,3}\.[0-9]{1,3}\.[0-9]{1,3}\.[0-9]{1,3}])|(([a-zA-Z\-0-9]+\.)+[a-zA-Z]{2,}))$/;
        return regexEmail.test(emailAddress);
    };

    var _createAuthenticatedUserFromServerResponse = function (loginResponse) {
        var userConfig = {
            firstName: loginResponse.authenticatedUser.firstName,
            lastName: loginResponse.authenticatedUser.lastName,
            userName: loginResponse.authenticatedUser.userName,
            userPreferredLanguage: loginResponse.authenticatedUser.userPreferredLanguage,
            password: _decodeFrom64(loginResponse.authenticatedUser.password),
            isUserOnboarded : loginResponse.isUserOnboarded,
            userId: loginResponse.authenticatedUser.userId,
            email: loginResponse.authenticatedUser.email,
            roleName: loginResponse.authenticatedUser.roleName,
            defaultMetaValue: loginResponse.authenticatedUser.organizationMetaFieldValue,
            userImage: loginResponse.authenticatedUser.userImage,
            allowedContexts: loginResponse.authenticatedUser.contexts ?
                JSON.parse(loginResponse.authenticatedUser.contexts) : null,
            metaInformation: loginResponse.metaInformation,
            preference: loginResponse.authenticatedUser.preference,
            clientSegment: loginResponse.authenticatedUser.clientSegment,
            dbPointer: loginResponse.authenticatedUser.dbPointer,
            organizationName: loginResponse.authenticatedUser.organizationName,
            applicationSettings: loginResponse.authenticatedUser.applicationSettings,
            systemSettings: loginResponse.applicationSettings,
            businessRoleId: loginResponse.authenticatedUser.businessRoleId,
            businessRoleName: loginResponse.authenticatedUser.businessRoleName,
            restrictedAdminConfiguration: loginResponse.authenticatedUser.restrictedAdminConfiguration,
            walletBalance: (loginResponse.authenticatedUser.walletBalance !== "") ? parseFloat(loginResponse.authenticatedUser.walletBalance) : "",
            targetAudienceForBanners: loginResponse.authenticatedUser.targetAudienceForBanners,
            region : loginResponse.deploymentRegion,
            userLoginESignatureConfig: loginResponse.userLoginESignature,
        };

        if (loginResponse.authenticatedUser.productPermissions) {
            userConfig.productPermissions = loginResponse.authenticatedUser.productPermissions.map(function (p) {
                return p.permissionId;
            });
        }
        try {
            var settingValueJson = userConfig.applicationSettings.find(function (settingData) {
                return settingData.settingId === Skilltron.model.ApplicationSettingTypes.SYSTEM_CONFIGURATION
            }).settingValue;
            var settingValue = JSON.parse(settingValueJson);
            if (settingValue.enableProductFruit) {
                if ($productFruits.length == 0 && loginResponse.productFruitsWorkspaceId) {
                    let result = JSON.parse(loginResponse.authenticatedUser.contexts).map(id => Object.keys(Skilltron.app.AppHelper.UserContexts).find(k => Skilltron.app.AppHelper.UserContexts[k] === id));

                    $productFruits.push([
                        'init',
                        loginResponse.productFruitsWorkspaceId,
                        loginResponse.authenticatedUser.userPreferredLanguage.split("-")[0] || "en",
                        {
                            username: `${loginResponse.authenticatedUser.userName}_${loginResponse.authenticatedUser.organizationName}`,
                            firstname: loginResponse.authenticatedUser.firstName,
                            lastname: loginResponse.authenticatedUser.lastName,
                            role: JSON.stringify(result),
                            email: loginResponse.authenticatedUser.email,
                            signUpAt: loginResponse.authenticatedUser.createdOn,
                            props: {
                                language: loginResponse.authenticatedUser.userPreferredLanguage.split("-")[0] || "en",
                                region: loginResponse.deploymentRegion,
                                clientname: loginResponse.authenticatedUser.organizationName,
                                platformusername: loginResponse.authenticatedUser.userName
                            }
                        }
                    ]);
                }
            }
        } catch (ex) {
            console.log(ex, "Falied to ini productfruit");

        }

        var authenticatedUser;
        switch (userConfig.clientSegment) {
            case Skilltron.model.User.ClientSegments.CORPORATE:
                authenticatedUser = new Skilltron.model.CorpUser(userConfig);
                authenticatedUser.setReporteesFlag(loginResponse.authenticatedUser.hasReportees);
                authenticatedUser.setSkillsAssigned(loginResponse.authenticatedUser.isAssignedSkills);
                authenticatedUser.setAvailableManagerTypeDefinitions(loginResponse.authenticatedUser.managerTypeDefinitions);
                authenticatedUser.setPendingSurveys(loginResponse.authenticatedUser.pendingSurveys);
                authenticatedUser.setUserStatus(loginResponse.authenticatedUser.userStatus);
                authenticatedUser.setHasJourneys(loginResponse.authenticatedUser.isAssignedJourneys);
                break;
            case Skilltron.model.User.ClientSegments.K12:
                authenticatedUser = new Skilltron.model.K12User(userConfig);
                authenticatedUser.setPendingSurveys(loginResponse.authenticatedUser.pendingSurveys);
                break;
        }
        authenticatedUser.setOrganizationalUserDefinedFields(loginResponse.organizationalMetaDataFields);
        Skilltron.app.TerminologyHelper.init(loginResponse.terminologyInfoString, _retrieveUserLanguage(), _getAdditionalTerminologyItemsForTrainerSkillV2(authenticatedUser.isTrainerSkillsViewV2Enabled()));
        var userSearchWidgetConfig = JSON.parse(loginResponse?.userSearchWidgetConfigString || '[]');
        userSearchWidgetConfig?.forEach(searchConfig => {
            searchConfig.name = S.getLocaleText("common."+searchConfig.key, true) || searchConfig.name
        });
        loginResponse.userSearchWidgetConfigString = JSON.stringify(userSearchWidgetConfig);
        Skilltron.model.User.setUserSearchWidgetConfig(loginResponse.userSearchWidgetConfigString);
       //setting the logintime in sessionStorage
        sessionStorage.setItem(BrowserStorageItems.LAST_LOGIN_TIME, new Date().valueOf());
        _appUser = authenticatedUser;
        return authenticatedUser;
    };

    const _getAdditionalTerminologyItemsForTrainerSkillV2 = isTrainerSkillsViewV2Enabled => terminologyInfoItems => {
        var additionalTerminologyItems = [];
        const singularTypeProgramTerm = terminologyInfoItems?.find(t => t.itemIdentifier === "term_program")?.singularForm;
        const pluralTypeProgramTerm = terminologyInfoItems?.find(t => t.itemIdentifier === "term_program")?.pluralForm;
        const singularTypeSkillTerm = terminologyInfoItems?.find(t => t.itemIdentifier === "term_skill_short")?.singularForm;
        const pluralTypeSkillTerm = terminologyInfoItems?.find(t => t.itemIdentifier === "term_skill_short")?.pluralForm;

        additionalTerminologyItems.push({
                "itemIdentifier": "term_conditional_program",
                "itemName": "Conditional Program",
                "singularForm": isTrainerSkillsViewV2Enabled === true ? `${singularTypeProgramTerm} / ${S.getLocaleText("common.skillFamily.singular")}` : singularTypeProgramTerm,
                "pluralForm": isTrainerSkillsViewV2Enabled === true ? `${pluralTypeProgramTerm} / ${S.getLocaleText("common.skillFamily.plural")}` : pluralTypeProgramTerm
            },
            {
                "itemIdentifier": "term_conditional_skill",
                "itemName": "Conditional Skill",
                "singularForm": isTrainerSkillsViewV2Enabled === true ? `${singularTypeSkillTerm} / ${S.getLocaleText("common.pureSkill.singular")}` : singularTypeSkillTerm,
                "pluralForm": isTrainerSkillsViewV2Enabled === true ? `${pluralTypeSkillTerm} / ${S.getLocaleText("common.pureSkill.plural")}` : pluralTypeSkillTerm,
            });
        return additionalTerminologyItems;
    };

    var _navigateToUrl = function (newUrl, allowOffline, toNotAllowPrevState) {
        var currentUrl = _getCurrentHashPath();
        Skilltron.app.AppHelper.fire("routing:beforeRoute", currentUrl, newUrl);
        // gtag('event', 'page_view', {
        //     'page_hash_path': `${newUrl}`
        // });
        _historyState.push(newUrl);
        if (toNotAllowPrevState !== true) {
            _historyPrevState.push(currentUrl);
        }
        if (allowOffline === true) {
            ReactMiniRouter.navigate(newUrl);
            Skilltron.app.AppHelper.fire("routing:afterRoute", currentUrl, newUrl);
        } else {
            Skilltron.app.ConnectivityHelper.checkServerAccess(function () {
                if (Skilltron.app.SimpleFileHelper.isHttpUrl(newUrl)) {
                    location.href = newUrl;
                    return;
                }
                ReactMiniRouter.navigate(newUrl);
                Skilltron.app.AppHelper.fire("routing:afterRoute", currentUrl, newUrl);
            }, Skilltron.app.ConnectivityHelper.notifyUserAboutNetworkDisconnect);
        }
    };

    var _getNavigationUrl = function (newUrl) {
        return "{0}#!{1}".format(window.location.href.replace(window.location.hash, ''), newUrl);
    }

    var _replaceUrl = function (urlToReplace, toReplaceWithoutReRender) {
        var url = _getNavigationUrl(urlToReplace);
        if (toReplaceWithoutReRender === true) {
            window.history.replaceState({}, '', url);
        }
        else {
            window.location.replace(url);
        }
    };

    var _isPrevHistoryStateEmpty = function () {
        var historyStateWithoutEmpty = _historyState.filter(function (url) {
            return url !== "";
        });
        return historyStateWithoutEmpty.length === 0;
    };

    var _getLastPrevHistoryURL = function () {
        return _historyPrevState[_historyPrevState.length - 1];
    };

    var _clearHistory = function (currentUrl, toClearAll) {
        var clearedHistoryState = [];
        if (toClearAll !== true) {
            clearedHistoryState = _historyState.filter(function (url) {
                return url !== currentUrl;
            });
        }
        _historyState = clearedHistoryState;
    };

    var _clearPrevHistory = function (currentUrl, toClearAll) {
        var clearedPrevHistoryState = [];
        if (toClearAll !== true) {
            clearedPrevHistoryState = _historyPrevState.filter(function (url) {
                return url !== currentUrl;
            });
        }
        _historyPrevState = clearedPrevHistoryState;
    };

    var _reactNamespace = function (str) {
        var emptyRender = function () {
            return false;
        };

        var parts = str.split('.'), parent = window;
        for (var i = 0, partsLen = parts.length; i < partsLen; i++) {
            if (typeof parent[parts[i]] == 'undefined') { // Create a property if it doesn't already exist
                parent[parts[i]] = React.createClass({ render: emptyRender });
            }
            parent = parent[parts[i]];
        }
        return parent;
    };

    var _triggerFeatureFeedbackEvent = function(url, matchedEvent, callType)
    {
        Skilltron.app.AppHelper.fire("featurefeedback:show",url, true, matchedEvent, callType);
    }

    var _showLoadingMask = function (options) {
        Skilltron.app.AppHelper.fire("loadmask:show", options);
        _loadingMaskShown = true;
    };

    var _hideLoadingMask = function () {
        Skilltron.app.AppHelper.fire("loadmask:hide");
        _loadingMaskShown = false;
    };

    var _showUserAlert = function (options) {
        if (_loadingMaskShown) {
            const { canHideLoadingMask = true } = options || {};
            canHideLoadingMask && _hideLoadingMask();
            setTimeout(function () {
                _showUserAlert(options);
            }, 100); // Call this method itself again, after a short while, once the loadingMask has become hidden
            return;
        }
        Skilltron.app.AppHelper.fire("useralert:show", options);
        _alertShown = true;
    };

    var _hideUserAlert = function () {
        Skilltron.app.AppHelper.fire("useralert:hide");
        _alertShown = false;
    };

    var _showToast = function (options) {
        Skilltron.app.AppHelper.fire("toast:show", options);
    };

    var _hideToast = function () {
        Skilltron.app.AppHelper.fire("toast:hide");
    };

    var _isRtl = function () {
        var htmlRootNode = document.documentElement;
        return htmlRootNode && htmlRootNode.dir === "rtl";
    };

    var _getLocaleText = function (key, silent, multiplicityValue, preferredLocale) {
        // Preserve the original key to avoid modifying it during fallback to English language
        var originalKey = key;

        var locale = preferredLocale || _retrieveUserLanguage(); //document.documentElement && document.documentElement.dir === "rtl" ? "ar" : "en";
        if (typeof multiplicityValue === "number") {
            key += "." + (multiplicityValue === 1 ? "_singular" : "_plural");
        }
        var parts = key.split("."), value = (window.LocalMessages && window.LocalMessages[locale]) || {};
        for (var i = 0; i < parts.length; i++) {
            if (!value[parts[i]]) {
                if (locale !== "en") { // If this non-english key is not available, then fall back to english (English is already loaded in AppContainer load)
                    return _getLocaleText(originalKey, silent, multiplicityValue, "en");
                } else {
                    if (silent === true) {
                        return null;
                    } else {
                        throw "Value cannot be found for the key: " + key;
                    }
                }
            }
            value = value[parts[i]];
        }
        if (typeof value !== "string") { // Means that an object value for key existed in locales object
            // This is probably not expected
            return key;
        }

        value = Skilltron.app.TerminologyHelper.curateTerms(value);
        return value;
    };

    var _getTimeZoneString = function () {
        return new Date().toTimeString().match(new RegExp("[A-Z](?!.*[\(])", "g")).join('');
    };

    var _generateRandomNumber = function (length, isNumber) {
        isNumber === undefined ? false : isNumber;
        if (isNumber) {
            return Math.random().toString().substr(2, length);
        } else {
            var space = "\xa0",
                string = "";
            for (var i = 0; i < length; i++) {
                string += space;
            }
            ;
            return string;
        }
    };

    var _slugifyString = function (inputString) {
        var outPutString = inputString.replace(/[^a-zA-Z0-9]/g, '');
        outPutString = outPutString.replace(/\s\s+/g, ' ');
        outPutString = outPutString.replace(/\s/g, "_");
        return outPutString;
    };

    var _areObjectsEqual = function (nextProps, thisProps) {
        return thisProps.length === nextProps.length && thisProps.every(function (value, index) {
            return value === nextProps[index]
        });
    };

    var _openArtifact = function (artifact, viewSource, toUpdateWhatsNew, canIncludeSkillId, canIncludeDisprzSkillId) {
        Skilltron.app.AppHelper.navigateToUrl(artifact.getShareUrl(viewSource, toUpdateWhatsNew, canIncludeSkillId, canIncludeDisprzSkillId));
    };

    // desiredLanguage is passed to load a specific language file
    var _checkAndSetDefaultLanguageAndTheme = function (desiredLanguage, onDone) {
        if (LogoLoader && LogoLoader.getLogoConfig()) {
            var theme = LogoLoader.getLogoConfig().theme;
            if (theme) {
                var htmlRootNode = document.documentElement;
                htmlRootNode.className = theme; // Replace existing className with the correct one
            }
            _appendThemeStyle();
        }

        var currLanguage = desiredLanguage || _retrieveUserLanguage() || "en";
        // load lang file and then call onDone
        onDone = onDone || Utils.emptyFn;
        Skilltron.app.SimpleFileHelper.loadLanguageFile(currLanguage, function () {
            if (!desiredLanguage) {
                Skilltron.app.AppHelper.storeUserLanguage(currLanguage);
            }
            Skilltron.app.AppHelper.setRenderDirection();
            onDone();
        });
    };

    var _setRenderDirection = function () {
        var htmlRootNode = document.documentElement;
        var NumberMap = {
            1: '1',
            2: '2',
            3: '3',
            4: '4',
            5: '5',
            6: '6',
            7: '7',
            8: '8',
            9: '9',
            0: '0',
        };
        var getLocalePostFormatConfig = function (langCode) {
            return {
                parentLocale: langCode,
                postformat: function (string) {
                    return string.replace(/\d/g, function (match) {
                        return NumberMap[match];
                    });
                },
            }
        };
        if (htmlRootNode) {
            htmlRootNode.dir = (_retrieveUserLanguage() === "ar") ? "rtl" : "ltr";
        }
        var currLanguage = _retrieveUserLanguage() || "en";
        switch (currLanguage) {
            case 'es':
                moment.locale('es');
                break;
            case 'fr':
                moment.locale('fr');
                break;
            case 'de':
                moment.locale('de');
                break;
            case 'ar':
                moment.locale('ar', getLocalePostFormatConfig('ar'));
                break;
            case 'th':
                moment.locale('th');
                break;
            case 'ch':
                moment.locale('zh-cn');
                break;
            case 'jp':
                moment.locale('ja');
                break;
            case 'br':
                moment.locale('my', getLocalePostFormatConfig('my'));
                break;
            case 'km':
                moment.locale('km', getLocalePostFormatConfig('km'));
                break;
            case 'in-hi':
                moment.locale('hi', getLocalePostFormatConfig('hi'));
                break;
            case 'in-tl':
                moment.locale('ta-in', getLocalePostFormatConfig('ta'));
                break;
            case 'in-mr':
                moment.locale('mr', getLocalePostFormatConfig('mr'));
                break;
            case 'pt':
                moment.locale('pt');
                break;
            case 'bh-ind':
                moment.locale('id');
                break;
            case 'in-tel':
                moment.locale('te');
                break;
            case 'in-mal':
                moment.locale('ml');
                break;
            case 'in-ka':
                moment.locale('kn', getLocalePostFormatConfig('kn'));
                break;
            case 'in-ben':
                moment.locale('bn', getLocalePostFormatConfig('bn'));
                break;
            default:
                moment.locale('en');
                break;
        }
    };

    var _openClassUrl = function (classUrl, windowToPopulate, isK12Segment) {
        if (Skilltron.app.NativeAppHelper.isNativeApp()) {
            Skilltron.app.NativeAppHelper.openUrl(classUrl, isK12Segment);
        } else {
            if (windowToPopulate) { // Means URL opening may be happening post ajax call or on timeout
                windowToPopulate.location.href = classUrl;
            } else {
                if (Skilltron.model.User.isLearner(Skilltron.app.LiveSessionsHelper.getCurrentContext()) && Skilltron.app.LiveSessionsHelper.getAppUser().toOpenLiveClassInIframe()) {
                    Skilltron.view.LiveClassOperations.openLiveClassInIframe(classUrl);
                }
                else {
                    window.open(classUrl, "_blank");
                }
            }
        }
    };


    var _openLinkInBrowser = function (link) {
        if (Skilltron.app.NativeAppHelper.isNativeApp()) {
            var linkParts = (/(\w+):\/\/(.+)/i).exec(link);
            var linkWithoutProtocol = linkParts[linkParts.length - 1];
            var appLink = "googlechrome://{0}".format(link);
            window.open(appLink);
        }
        else {
            window.open(link, "_blank");
        }
    };

    var _allowOfflineAccess = function () {
        return Skilltron.app.NativeAppHelper.isNativeApp() && !Skilltron.app.NativeAppHelper.isiOSApp();
    };

    var _isWindows = function () {
        var userAgentDetect = livedetect.parse(navigator.userAgent);
        return userAgentDetect.os.name.toLowerCase().split(" ")[0] === "windows";
    };

    var _getGoogleRecaptchaKey = function () {
        return "6LefVagZAAAAAEXv98lXQ1emSXxd7DbcFbyUknfu";
    };

    var _getFlowPlayerKey = function () {
        var fpKeys = [
            "$863732616083910", // for localhost per https://flowplayer.org/i/flowplayer/setup:licence-for-localhost
            "$694570941863278", // talentedge.in
            "$715714643137655", // learntron.net
            "$157203594749916", // luckyinternationalschool.org
            "$546036332910781", // disprz.com,
            "$642768838741055", // myacademy.io
            "$882750053205232", // rudolphfoods.com
            "$115814669803990", // tatamotorsacademy.com
            "$940895256709768", // centumlearnpro.in
            "$882221453173372", // motilaloswal.com
            "$100379760501039", // wellnessforever.in
        ];
        var fpKeyValue = fpKeys.join(", ");
        return fpKeyValue;
    };

    var _getFroalaEditorKey = function () {
        return _froalaEditorKey;
    };

    var _setFroalaEditorKey = function (key) {
        _froalaEditorKey = key;
    };

    var _encodeParameterForURL = function (paramValue) {
        return unescape(encodeURIComponent(paramValue))
    };

    var _isChatEnabled=function (appUser) {
        var chatSupportConfig = appUser.getChatSupportConfiguration();
        return chatSupportConfig.enabled === true && (appUser.hasContext(chatSupportConfig.applicableContexts) || !!appUser.checkAndGetExclusiveContextBotWidgetId())

    }

    var _initializeIntercom = function (appUser) {
        var chatSupportConfig = appUser.getChatSupportConfiguration();
        if (chatSupportConfig.enabled !== true) return;
        const exclusiveContextWidgetId = appUser.checkAndGetExclusiveContextBotWidgetId();

        if (!appUser.hasContext(chatSupportConfig.applicableContexts)) {
            if (!exclusiveContextWidgetId) return;
        }

        switch (chatSupportConfig.providerType) {
            case Skilltron.model.ChatProviderTypes.INTERCOM: // INTERCOM
                var intercomTimer = null;
                var APP_ID = chatSupportConfig.providerConfig.appId;
                var initIntercom = function () {
                    if (window && window.Intercom) {
                        window.Intercom('boot', {
                            app_id: APP_ID,
                            name: appUser.getFullName(),
                            email: appUser.email,
                            firstName: appUser.firstName,
                            lastName: appUser.lastName,
                            "Full name": appUser.getFullName(),
                            "Disprz User Name": appUser.userName,
                            "URL": window.location.origin,
                            "Client Short Name": appUser.dbPointer
                        });
                        if (intercomTimer) {
                            clearInterval(intercomTimer);
                        }
                    }
                };

                (function () {
                    var w = window;
                    var ic = w.Intercom;
                    if (typeof ic === "function") {
                        ic('reattach_activator');
                        ic('update', w.intercomSettings);
                    } else {
                        var d = document;
                        var i = function () {
                            i.c(arguments);
                        };
                        i.q = [];
                        i.c = function (args) {
                            i.q.push(args);
                        };
                        w.Intercom = i;
                        var l = function () {
                            var s = d.createElement('script');
                            s.type = 'text/javascript';
                            s.async = true;
                            s.src = 'https://widget.intercom.io/widget/' + APP_ID;
                            var x = d.getElementsByTagName('script')[0];
                            x.parentNode.insertBefore(s, x);
                        };
                        l();
                    }
                })();

                intercomTimer = setInterval(function () {
                    initIntercom();
                }, 5000);
                break;
            case Skilltron.model.ChatProviderTypes.FRESHCHAT:
                canShowFreshchatWidget = !Heuristix.support.isMobilePhone()
                var freshChat = null;
                var APP_ID = chatSupportConfig.providerConfig.appId;
                var host = chatSupportConfig.providerConfig.host || "https://disprz.freshchat.com";
                var src = `${host}/js/widget.js`;
                var initProps = {
                    token: APP_ID,
                    host: host,
                    externalId: appUser.userId,
                    firstName: appUser.firstName,
                    lastName: appUser.lastName,
                    email: appUser.email,
                    config: {
                        headerProperty: {
                            hideChatButton: canShowFreshchatWidget,
                        },
                    },
                };
                if (chatSupportConfig.providerConfig.widgetUuid) {
                    initProps["widgetUuid"] = chatSupportConfig.providerConfig.widgetUuid;
                }
                //overriding widgetUuid if context exclusivity applicable
                if (!!exclusiveContextWidgetId) {
                    initProps["widgetUuid"] = exclusiveContextWidgetId
                }
                var freshChatInit = function () {
                    window.fcWidget.init(initProps);
                    window.fcWidget.user.setProperties({
                        "dbPointer": appUser.dbPointer
                    });
                };
                function initialize(i, t) {
                    var e;
                    i.getElementById(t) ? freshChatInit() : ((e = i.createElement("script")).id = t, e.async = !0, e.src = src, e.onload = freshChatInit, i.head.appendChild(e))
                }

                initialize(document, "Freshchat-js-sdk")
                break
            default:
                break;
        }

    };

    var _destroyIntercom = function () {
        if (window && window.Intercom) {
            Intercom('shutdown');
        }
    };

    var _setModuleSearchResultsInfo = function (moduleSearchResultsInfo) {
        var existingPath = _moduleSearchResultsInfo ? _moduleSearchResultsInfo.currentPath : "";
        _moduleSearchResultsInfo = moduleSearchResultsInfo;
        if (existingPath && _moduleSearchResultsInfo) {
            _moduleSearchResultsInfo.currentPath = existingPath; // So that subsequent searches take user back to same source page.
        }
    };

    var _getModuleSearchResultsInfo = function () {
        return _moduleSearchResultsInfo;
    };

    var _checkAndForceLogoutUser = function () {
        // Check if a logout redirect url is available
        var logoConfig = LogoLoader.getLogoConfig();
        if (Skilltron.app.NativeAppHelper.isNativeApp()) {
            if (logoConfig.mobileLogoutRedirectUrl && logoConfig.mobileLogoutRedirectUrl.length > 0) {
                window.location.href = logoConfig.mobileLogoutRedirectUrl;
            } else {
                Skilltron.app.AppHelper.navigateToUrl("/");
            }
        } else {
            if (logoConfig.logoutRedirectUrl && logoConfig.logoutRedirectUrl.length > 0) {
                window.location.href = logoConfig.logoutRedirectUrl;
            } else {
                Skilltron.app.AppHelper.navigateToUrl("/");
            }
            _appUser = {};
            Skilltron.app.StaticDataHelper.clearAll();
            Skilltron.app.AppHelper.fire("corporateflow:forceLogoutUser", true, null, true); // LoggedOut, No Callback, UnAuthorized
        }
    };

    var _convertToCashDisplay = function (cashValue) {
        var parts = cashValue.toString().split(".");
        return parts[0].replace(/\B(?=(\d{3})+(?!\d))/g, ",") + (parts[1] ? "." + parts[1] : "");
    };

    var _getOrCreateSessionIdentifier = function () {
        var identifier = Skilltron.app.AppHelper.retrieveSessionToken();
        if (!identifier) {
            identifier = new Date().valueOf();
            Skilltron.app.AppHelper.storeSessionToken(identifier);
        }
        return identifier;
    }

    var _getGuid = function () {
        function s4() {
            return Math.floor((1 + Math.random()) * 0x10000)
                .toString(16)
                .substring(1);
        }

        return s4() + s4() + '-' + s4() + '-' + s4() + '-' +
            s4() + '-' + s4() + s4() + s4();
    }

    var _setExportInProgress = function (value) {
        sessionStorage.setItem(BrowserStorageItems.EXPORT_IN_PROGRESS, value);
    }
    var _isExportInProgress = function () {
        var exportValue = sessionStorage.getItem(BrowserStorageItems.EXPORT_IN_PROGRESS);
        if (exportValue) {
            return exportValue === "true";
        }
    }

    var _logModuleAction = function (logData) {
        try {
            var _logModuleAction = new Heuristix.AjaxCaller({
                serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/logModuleAction"),
                callType: Heuristix.AjaxCaller.MethodTypes.POST,
                parameterString: (JSON.stringify(logData)),
                callback: function (data) {
                    var resp = JSON.parse(data);
                }
            });

            _logModuleAction.submitRequest();
        } catch (e) {
            console.warn("Error while logging data");
        }
    }

    var _getUserFeatureFeedbackEvents = function()
    {
        var getFeatureFeedbackEventsInfo = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getModularMonolithApiUrl("v1/api/feature-feedback/user-events"),
            headers: [{name: "Access-Token", value: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken")}],
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (resp) {
                var response = resp !="" ? JSON.parse(resp) : null;
                sessionStorage.setItem("user-events",JSON.stringify(response));
            }
        });
        getFeatureFeedbackEventsInfo.submitRequest();
    }

    var _getPartnerRedirectUrl = function(moduleId){
        return new Promise((resolve) => {
            _showLoadingMask({
                text: S.getLocaleText("exploreView.moduleDetailedPopup.pleaseWait")
            });
            new Heuristix.AjaxCaller({
                serviceUrl: _getApiUrl("api/mooc/url/{0}").format(moduleId),
                callType: Heuristix.AjaxCaller.MethodTypes.GET,
                callback: function (responseText) {
                    _hideLoadingMask();
                    resolve(JSON.parse(responseText));
                }
            }).submitRequest();
        });
    }
    var _getGoogleCalendarApi = function(){
        var script = document.createElement('script');
        script.src = "https://apis.google.com/js/api.js";
        script.async=true;
        document.body.append(script);
    };

    var _loadGoogleMapApiScript =  (apikey) => {
        var script = document.createElement('script');
        script.id = "google-maps-api";
        script.src = `https://maps.googleapis.com/maps/api/js?key=${apikey}&libraries=places&v=weekly&channel=2`;
        script.async = true;
        document.querySelector("head").appendChild(script);
        return new Promise((resolve)=>{
            script.onload = () =>{
                resolve();
            }
        })
    };

    var _getGcpKeyAndLoadScript =  () => {
        return new Promise((resolve) =>{
            if (!document.getElementById('google-maps-api')) {
                Skilltron.app.StaticDataHelper.getGcpKey()
                .then((key) => _loadGoogleMapApiScript(key))
                .then (resolve)
                .catch((error) => {
                    console.warn("Error while fetching the GCP key", error);
                });
            }
            else{
                resolve();
            }
        })
    };

      var _getAdminWebUrl = function (urlPath = "") {
        return "{0}{2}".format(_appConfig.configuration.adminWebBaseUrl, urlPath);
    }

    var _getAnalyticsWebUrl = function (urlPath) {
        return "{0}{2}".format(_appConfig.configuration.analyticsWebBaseUrl, urlPath);
    }

    var _getStandardJourneyWebUrl = function(urlPath) {
        return "{0}{1}".format(_appConfig.configuration.standardJourneyWebBaseUrl, urlPath);
    }

    var _getAdaptiveAssessmentsWebUrl = function (urlPath) {
        return "{0}{1}".format(_appConfig.configuration.adaptiveAssessmentsWebBaseUrl, urlPath);
    }
    
    var _getLxpSelfServiceWebUrl = function (urlPath = "", invalidateCache) {
        invalidateCache = typeof invalidateCache === 'undefined' ? true : invalidateCache;
        var lxpSelfServiceWebUrl = "{0}{2}".format(_appConfig.configuration.lxpSelfServiceWebUrl, urlPath);
        return invalidateCache ? _getCacheInvalidatedUrl(lxpSelfServiceWebUrl) : lxpSelfServiceWebUrl;
    }

    var _getLxpSkillsWebUrl = function (urlPath = "", invalidateCache) {
        invalidateCache = typeof invalidateCache === 'undefined' ? true : invalidateCache;
        var lxpSkillsWebUrl = "{0}{2}".format(_appConfig.configuration.lxpSkillsWebUrl, urlPath);
        return invalidateCache ? _getCacheInvalidatedUrl(lxpSkillsWebUrl) : lxpSkillsWebUrl;
    }

    var _getLxpSkillServiceAPIUrl = function (urlPath = "") {
        return "{0}{1}".format(_appConfig.configuration.lxpSkillServiceAPIUrl, urlPath);
    }

    var _appendThemeStyle = function () {

        var logoConfig = LogoLoader.getLogoConfig();
        var rgb = Skilltron.app.SimpleFileHelper.hexToRgb(logoConfig.themeColor);

        var css = ":root.disprz { ";
        css += "--accent: {0};".format(logoConfig.themeColor);
        css += "--accentVeryLight: {0};".format(Skilltron.app.SimpleFileHelper.lightenDarkenColor(logoConfig.themeColor, 40));
        css += "--accentLight: {0};".format(Skilltron.app.SimpleFileHelper.lightenDarkenColor(logoConfig.themeColor, 20));
        css += "--accentDark: {0};".format(Skilltron.app.SimpleFileHelper.lightenDarkenColor(logoConfig.themeColor, -20));
        css += "--accentTranslucent: rgba({0},{1},{2}, 0.6);".format(rgb.r, rgb.g, rgb.b);
        css += "--accentMildLight: rgba({0},{1},{2}, 0.12);".format(rgb.r, rgb.g, rgb.b);
        css += "--accentVeryMildLight: rgba({0},{1},{2}, 0.06);".format(rgb.r, rgb.g, rgb.b);
        css += "--accentGradientRight: rgba({0},{1},{2}, 0.02);".format(rgb.r, rgb.g, rgb.b);
        css += "}"

        Skilltron.app.SimpleFileHelper.appendStyle(css);
    }

    var _getCacheInvalidatedUrl = function (fullUrl) {
        var urlWithHashPath = fullUrl.split("#");
        var hashPath = typeof urlWithHashPath[1] === "undefined" ? "" : "#{0}".format(urlWithHashPath[1])
        var urlWithParams = urlWithHashPath[0].split("?");
        var params = urlWithParams[1];

        //Check if cacheInvaliator already present or not
        if (params) {
            var paramList = params.split("&"), isCacheInvaliatorPresent = false;
            paramList.forEach(function (param) {
                var paramKey = param.split("=")[0];
                if (paramKey && paramKey.toLowerCase() === "v") {
                    isCacheInvaliatorPresent = true;
                }
            });
            if (isCacheInvaliatorPresent) {
                return fullUrl;
            }
        }

        var microFrontendEndPoint = urlWithParams[0];
        var paramsWithCacheInvalidator = params
            ? "{0}&v={1}".format(params, _cacheInvalidatorValue)
            : "v={1}".format(_cacheInvalidatorValue);

        return "{0}?{1}{2}".format(microFrontendEndPoint, paramsWithCacheInvalidator, hashPath);
    }

    var _humanizeString = function(str) {
        var words = str.split('_');
        words = words.map(function(word) {
            return word.charAt(0).toUpperCase() + word.slice(1);
        })
        return words.join(' ');
    }



    var _includeTimeInDateField = function(appSettings) {
        var systemSettings = appSettings.find(function (settingData) {
            return settingData.settingId === Skilltron.model.ApplicationSettingTypes.SYSTEM_CONFIGURATION
        });
        return JSON.parse(systemSettings.settingValue).clientDefaults.displayTimeInCompletionReport;
    }

    var _getCompletionDatePeriodType = function() {
        return [{
            value: 1,
            label: S.getLocaleText("analyticsView.completionRatioAnalytics.datePeriodType.completedOn")
        }, {
            value: 2,
            label: S.getLocaleText("analyticsView.completionRatioAnalytics.datePeriodType.accessedOn")
        }, {
            value: 3,
            label: S.getLocaleText("analyticsView.completionRatioAnalytics.datePeriodType.enrolledOn")
        },{
            value: 0,
            label: S.getLocaleText("analyticsView.completionRatioAnalytics.datePeriodType.all")
        }
    ]
    }

    var _autoScrollToWidget = (widgetToScroll) => {
        if(widgetToScroll) {
            widgetToScroll.scrollIntoView({
                behavior : "smooth",
                block: "center"
            })
        }
    }

    var _isComponentInView =  (widgetId) => {
        if (widgetId) {
            var rect = widgetId.getBoundingClientRect();
            var top = Math.floor(rect.top);
            var right = Math.floor(rect.right);
            var left = Math.floor(rect.left);
            var dimension = Skilltron.app.AppHelper.isRtl() ? left : right;
            var isComponentInView = (
                top <= (window.innerHeight || document.documentElement.clientHeight) &&
                dimension <= (window.innerWidth || document.documentElement.clientWidth)
            );
            return isComponentInView;
        }
        return false;
    };

    var _toTitleCase = function (text) {
        var words = text?.split(' ');
        var result = '';
        for (var i = 0; i < words?.length; i++) {
            if (words[i].length > 0) {
                if (i === 0)
                    result += words[i][0].toUpperCase() + words[i].slice(1);
                else
                    result += " " + words[i][0].toUpperCase() + words[i].slice(1);
            }
        }
        return result;
    }

    var maximizeSession = function (props) {
        props.maximizeSession()
        // props.continueTogameinar()
        let gameinarSession=  sessionStorage.getItem(Skilltron.app.AppHelper.BrowserStorageItems.GAMEINAR_DATA)
        if (gameinarSession) {
            let gameinarData = JSON.parse(gameinarSession);
            gameinarData.isMinimized=false
            sessionStorage.setItem(Skilltron.app.AppHelper.BrowserStorageItems.GAMEINAR_DATA,JSON.stringify(gameinarData))
        }
    //     Skilltron.app.LiveSessionsHelper.getSocketServerInstance().sendMessageV2(
    //       {},Skilltron.model.SocketOperations.SKILLTRON_MAXIMIZE
    //  );
        // document.querySelector(".disprz-live-view.gameinar-app.dark").style.setProperty("display", `block`, "important");
        document.querySelector(".disprz-live-view.gameinar-app.dark").style.setProperty("transform", ``, "important");
    }

    var _getPIIFloatingMessageDetails = function () {
        return {
            messageTitle: S.getLocaleText("pii.messageTitle"),
            message: S.getLocaleText("pii.message"),
            definitionTitle: S.getLocaleText("pii.definitionTitle"),
            definition: S.getLocaleText("pii.definition"),
            messageForAsset: S.getLocaleText("pii.messageForAsset"),
        }
    }

    const _getFileNameFromURL = (url) => {
        const UrlString = new URL(url);
        const UrlSplit = decodeURIComponent(UrlString.pathname).split('/');
        return UrlSplit[UrlSplit.length - 1].split(/#|\?/)[0];
    }

    const _getFileSizeFromURL = (URL) => {
        const http = new XMLHttpRequest();
        http.open('HEAD', URL, false); // false = Synchronous

        http.send(null);

        return parseInt(http.getResponseHeader('content-length'));
    }

    const _getSizeDisplayString = (sizeInBytes) => {
        let fileSizeStr = sizeInBytes.toFixed(2) + ' byte';
        const sizeInMB = (sizeInBytes/(1024 * 1024)).toFixed(2);
        const sizeInKB = (sizeInBytes/1024).toFixed(2);
        if( +sizeInMB > 0){
            fileSizeStr = sizeInMB + ' MB';
        }
        else if( +sizeInKB > 0){
            fileSizeStr = sizeInKB + ' KB';
        }
        return fileSizeStr;
    }

    const _setScrollState = () => {
        var scrollValue = _getUIState("learner-landing-page");
        Skilltron.app.AppHelper.fire("scrollbar:updateRootScrollbarPosition", scrollValue, true);
    }

    const _isMoocPartnerAvailable = (moocPartnerId) => {
        return new Promise((resolve) => {
            Skilltron.app.StaticDataHelper.getMOOCPartners().then(allMoocPartners => {
                if (allMoocPartners?.length) {
                    const isPartnerAvailable = allMoocPartners?.some(partner => partner.partnerId === moocPartnerId);
                    resolve(isPartnerAvailable);
                } else {
                    resolve(false);
                }
            })
        })
    }

    const _storeFeedbackSkipFlag = (val=true) =>{
            localStorage.setItem(BrowserStorageItems.FEEDBACK_SKIP_FLAG,val)
    }

    const _getFeedbackSkipFlag = () =>{
            return JSON.parse(localStorage.getItem(BrowserStorageItems.FEEDBACK_SKIP_FLAG))
    }

    const _manageImpersonatedUser = (loginResponse,setIsImpersonatedUser,setImpersonatedTimerValue,setImpersonatedUserDetails, setLoginStateToNormal, resetImpersonatedState) => {
        if(!(loginResponse?.isImpersonated && !!loginResponse?.impersonationDetail && Object.keys(loginResponse.impersonationDetail).length > 0)){
            resetImpersonatedState && resetImpersonatedState()
            return;
        }
        const isImpersonated = loginResponse.isImpersonated;
        const { displayName, accessTokenGeneratedOn, accessTokenExpiry } = loginResponse.impersonationDetail;
        const generatedOnDate = new Date(accessTokenGeneratedOn);
        const generatedOnMillis = generatedOnDate.getTime();
        const fifteenMinutesLaterMillis = generatedOnMillis + accessTokenExpiry * 60 * 1000;
        const currentTimeMillis = new Date().getTime();
        const remainingTimeMillis = fifteenMinutesLaterMillis - currentTimeMillis;
        if (remainingTimeMillis < 0) {
            _showUserAlert({
                messageText: S.getLocaleText("impersonate.invalidSession"),
            })
            _checkAndForceLogoutUser()
            setLoginStateToNormal && setLoginStateToNormal()
        } else {
            setImpersonatedTimerValue({
                impersonatedTimerValue: remainingTimeMillis,
            })
            setImpersonatedUserDetails({impersonatedUsername: displayName, accessTokenGeneratedOn:accessTokenGeneratedOn, accessTokenExpiry:accessTokenExpiry })
        }
        setIsImpersonatedUser({ isImpersonatedUser: isImpersonated})
    };
    const _isGameinarEnabled = () => {
       return _isMoocPartnerAvailable(Skilltron.model.MOOCPartners.Partners.DISPRZ_LIVE_V2).then(value=>value).catch(()=>{return false})
    };
    const _getSchedulerToolServiceAPIUrl = (urlPath = '') => {
        return "{0}{1}".format(_appConfig.configuration.SchedulerToolServiceAPIUrl, urlPath);
    }
    const _getExternalAPIUrl = (urlPath = '') => {
        return "{0}{1}".format(_appConfig.configuration.externalAPIUrl, urlPath);
    }
    const _getSchedulerToolWebUrl = (urlPath = '') => {
        return "{0}{1}".format(_appConfig.configuration.SchedulerToolWebUrl, urlPath);
    }
    const _getReelPlayerWebUrl = (urlPath = '') => {
        return "{0}{1}".format(_appConfig.configuration.ReelPlayerWebUrl, urlPath);
    }
    const _getReelServerApiUrl = (urlPath = '') => {
        return "{0}{1}".format(_appConfig.configuration.ReelServerApiUrl, urlPath);
    }
    const _getContentGenerationApiUrl = (urlPath = '') => {
        return "{0}{1}".format(_appConfig.configuration.ContentAuthoringAPIUrl, urlPath);
    }
    const _getCdnUrl = () =>{
        return _appConfig.configuration?.cdnUrl
    }

    const _getTtlForApiResponseCaching = () => {
        return _appConfig.configuration?.ttlForApiResponseCaching;
    }

    const _getQuarterOptions =() => {
        const TIMEPERIOD_KEYS = {
            LIFETIME: "lifetime"
        };

        const lifetime = {
            "label": S.getLocaleText("learnerLanding.learningProgressWidget.lifetimeLbl"),
            "value": TIMEPERIOD_KEYS.LIFETIME
        }
        const now = new Date();
        const currentYear = now.getFullYear();
        const currentMonth = now.getMonth();
        const currentQuarter = Math.floor(currentMonth / 3);

        const quarters = [];
        quarters.push(lifetime)

        for (let i = 0; i < 4; i++) {
          let year = currentYear;
          let quarterIndex = currentQuarter - i;

          // for previous year's quarters
          if (quarterIndex < 0) {
            year = currentYear - 1;
            quarterIndex = 4 + quarterIndex;  // Convert negative index to last year's quarter
          }

          const quarterStartMonth = quarterIndex * 3;
          const monthDate = new Date(year, quarterStartMonth, 1);

          quarters.push({
            label: S.getLocaleText("learnerLanding.learningProgressWidget.toDate").format(`${monthDate.toLocaleString('default', { month: 'short' })} ${year}`),
            value: `Q${quarterIndex + 1}-${year}`
          });
        }

        return quarters;
      };

    function _getTimePeriodFromQuarter(quarter = "lifetime", canIgnoreISOString = false) {
        if(quarter == "lifetime"){
            return {
                fromTimePeriod:null,
                toTimePeriod:null
            }
        }
        const quarterMap = {
            "Q1": { startMonth: 0 },
            "Q2": { startMonth: 3 },
            "Q3": { startMonth: 6 },
            "Q4": { startMonth: 9 }
        };

        const match = quarter.match(/(Q[1-4])-(\d{4})/);
        if (!match) return null;

        const [_, q, year] = match;
        const { startMonth } = quarterMap[q];

        const fromDate = new Date(year, startMonth, 1, 0, 0, 0, 0);
        const toDate = new Date();
        toDate.setHours(23, 59, 59, 999);

        return {
            fromTimePeriod: canIgnoreISOString? fromDate : fromDate.toISOString(),
            toTimePeriod: canIgnoreISOString? toDate: toDate.toISOString()
        };
    };

    const getLastQuarter = () => {
        const now = new Date();
        const currentMonth = now.getMonth();
        const lastQuarterStartMonth = Math.floor((currentMonth - 3) / 3) * 3;
        const from = new Date(now.getFullYear(), lastQuarterStartMonth, 1, 0, 0, 0, 0);
        const to = new Date(now.getFullYear(), lastQuarterStartMonth + 3, 0, 23, 59, 59, 999);
        return { from, to };
    };

    const getLastMonth = () => {
        const now = new Date();
        const from = new Date(now.getFullYear(), now.getMonth() - 1, 1, 0, 0, 0, 0);
        const to = new Date(now.getFullYear(), now.getMonth(), 0, 23, 59, 59, 999);
        return { from, to };
    };

    const getCurrentMonth = () => {
        const now = new Date();
        now.setDate(now.getDate() - 1);
        now.setHours(23, 59, 59, 999);
        const from = new Date(now.getFullYear(), now.getMonth(), 1, 0, 0, 0, 0);
        return { from, to: now };
    };

    const _getDatePickerQuickActions = (toInclude = []) => {
        let quickActions = [
            {
                id: DatepickerQuickActions.THIS_MONTH,
                label: S.getLocaleText("analyticsView.completionRatioAnalytics.quickActionLabels.thisMonth"),
                onCustomRange: callback => {
                    const { from, to } = getCurrentMonth();
                    callback([from, to]);
                }
            },
            {
                id: DatepickerQuickActions.LAST_MONTH,
                label: S.getLocaleText("analyticsView.completionRatioAnalytics.quickActionLabels.lastMonth"),
                range: 30,
                onCustomRange: callback => {
                    const { from, to } = getLastMonth();
                    callback([from, to]);
                }
            },
            {
                id: DatepickerQuickActions.LAST_QUARTER,
                label: S.getLocaleText("analyticsView.completionRatioAnalytics.quickActionLabels.lastQuarter"),
                range: 30,
                onCustomRange: callback => {
                    const { from, to } = getLastQuarter();
                    callback([from, to]);
                }
            }
        ];

        quickActions = quickActions.filter(action => toInclude.includes(action.id));
        if(toInclude.length > 0 && toInclude.includes(DatepickerQuickActions.QUARTER_TILLDATE)){
            const quarterActions = _getQuarterOptions();
            const newQuickActions = quarterActions.reduce((acc, quarter) => {
                if(quarter.value !== "lifetime") {
                    acc.push({
                        id: quarter.value,
                        label: quarter.label,
                        onCustomRange: callback => {
                            const { fromTimePeriod: from, toTimePeriod: to } = _getTimePeriodFromQuarter(quarter.value,true);
                            callback([from, to]);
                        }
                    });
                }
                return acc;
            }, []);

            quickActions.push(...newQuickActions);
        }
        return quickActions;
    }

    const _getKPIWebUrl = (urlPath = "") => {
        return "{0}{1}".format(_appConfig.configuration.KpiWebUrl, urlPath);
    };
    const _getContestWebUrl = (urlPath = "") => {
        return "{0}{1}".format(_appConfig.configuration.ContestWebUrl, urlPath);
    };
    const _getOjtWebUrl = (urlPath = "") => {
        return "{0}{1}".format(_appConfig.configuration.OjtWebUrl, urlPath);
    };
    const _getReportBuilderWebUrl = (urlPath = "") => {
        return "{0}{1}".format(_appConfig.configuration.ReportBuilderWebUrl, urlPath);
    };
    const _getEvaluationWebUrl = (urlPath = "") => {
        return "{0}{1}".format(_appConfig.configuration.EvaluationWebUrl, urlPath);
    };
    const _getClientImplementationServiceApiUrl= (urlPath="")=>{
        //end point for custom form submission 
        return "{0}{1}".format(_appConfig.configuration?.ClientImplementationServiceAPIUrl??"", urlPath);
    };
    const _getAppConfigurations=()=>{
        return _appConfig.configuration;
    }
    const _isWithin24Hours = (timestamp) => {
        const MILLISECONDS_IN_A_DAY = 24 * 60 * 60 * 1000;
        const now = Date.now(); 
        const diff = now - timestamp; 
        return diff <= MILLISECONDS_IN_A_DAY && diff >= 0;
    };
    const _isMatchedWithAllowedPaths = (requestedPath) => {
        const allowedPaths = loginRedirectionAllowedPaths.allowedPaths;
        return allowedPaths.some(path => {
            const regexPattern = '^' + path.replace('*', '.*') + '$';
            const regex = new RegExp(regexPattern);
            return regex.test(requestedPath);
        });
    }
    const _storeCurrentUserLogoutDetails = (userName) => {
        var path = _getCurrentHashPath();
        if (path && path !== "/") {
            _storeUserRequestedPathToLocal(path);
            _storeLastLogoutTimeToLocal();
            _storeLastLogoutUserToLocal(userName);
        }
    }
    const _clearUserLogoutDetails = () => {
        _removeUserRequestedPathFromLocal();
        _removeLastLogoutTimeFromLocal();
        _removeLastLogoutUserFromLocal();
    }
    const _getUserAdminConfiguration=(appSettings)=>
    {
        var systemSettings = appSettings.find(function (settingData) {
            return settingData.settingId === Skilltron.model.ApplicationSettingTypes.SYSTEM_CONFIGURATION
        });
        return JSON.parse(systemSettings.settingValue).userAdministrationConfiguration;
    }
     
 
    return {
        reactNamespace: _reactNamespace,
        init: _init,
        openClassUrl: _openClassUrl,
        getServerUrl: _getApiUrl,
        getHighlightProjectId : _getHighlightProjectId,
        getHighlightUrlBlocklist :_getHighlightUrlBlocklist,
        isHighlightEnabled : _isHighlightEnabled,
        getHighlightTracingOrigin :_getHighlightTracingOrigin,
        getAnalyticsMicroServiceAPIUrl: _getAnalyticsApiUrl,
        getAnalyticsDotNet5MicroServiceAPIUrl: _getAnalyticsDotNet5MicroServiceAPIUrl,
        getFileUploadApiUrl: _getFileUploadApiUrl,
        getEvaluationMicroServiceAPIUrl: _getEvaluationMicroServiceAPIUrl,
        getOjtMicroServiceApiUrl: _getOjtMicroServiceApiUrl,
        getClassroomMicroServiceApiUrl: _getClassroomMicroServiceApiUrl,
        getClassroomMicroFrontEndWebUrl: _getClassroomMicroFrontEndWebUrl,
        getApprovalWorkflowWebUrl: _getApprovalWorkflowWebUrl,
        getApprovalWorkflowAPIUrl: _getApprovalWorkflowAPIUrl,
        getVideoUploadServiceApiUrl: _getVideoUploadServiceApiUrl,
        getSkillLearningServiceAPIUrl: _getSkillLearningServiceAPIUrl,
        getFrontlineenablementMicroServiceAPIUrl: _getFrontlineenablementMicroServiceAPIUrl,
        getMetricsMicroServiceAPIUrl: _getMetricsMicroServiceAPIUrl,
        getCoachingMicroServiceAPIUrl: _getCoachingMicroServiceAPIUrl,
        getContestMicroServiceAPIUrl: _getContestMicroServiceAPIUrl,
        getLearningArchitectureMicroServiceAPIUrl: _getLearningArchitectureMicroServiceAPIUrl,
        getAdoptionMicroServiceAPIUrl: _getAdoptionMicroServiceAPIUrl,
        getLiveMicroServiceAPIUrl: _getLiveMicroServiceAPIUrl,
        getQuizMicroServiceAPIUrl: _getQuizMicroServiceAPIUrl,
        getModularQuizMicroServiceAPIUrl: _getModularQuizMicroServiceAPIUrl,
        getSAMLAuthMicroServiceAPIUrl: _getSAMLAuthServiceUrl,
        getImageSearchMicroServiceAPIUrl: _getImageSearchMicroServiceUrl,
        getNotificationMicroServiceAPIUrl:_getNotificationMicroServiceAPIUrl,
        getWorkflowServiceUrl: _getWorkflowServiceUrl,
        isInApiMode: _isInApiMode,
        getVersion: _getVersion,
        UserContexts: UserContexts,
        AuthManager:AuthManager,
        AppViews: AppViews,
        TrainerTabs: TrainerTabs,
        BrowserStorageItems: BrowserStorageItems,
        DatepickerQuickActions:DatepickerQuickActions,
        storeUserSearchViewPreference: _storeUserSearchViewPreference,
        retrieveUserSearchViewPreference: _retrieveUserSearchViewPreference,
        storeTextToSpeechPreference: _storeTextToSpeechPreference,
        retrieveTextToSpeechPreference: _retrieveTextToSpeechPreference,
        storeQuizParticipantToLocal: _storeQuizParticipantToLocal,
        retriveQuizParticipantFromLocal: _retriveQuizParticipantFromLocal,
        getLatestViewedCoaching: _getLatestViewedCoaching,
        removeLatestViewedCoaching: _removeLatestViewedCoaching,
        setLatestViewedCoaching: _setLatestViewedCoaching,
        storeSessionToken: _storeSessionToken,
        retrieveSessionToken: _retrieveSessionToken,
        clearSessionToken: _clearSessionToken,
        storeUserLanguage: _storeUserLanguage,
        retrieveUserLanguage: _retrieveUserLanguage,
        createAuthenticatedUserFromServerResponse: _createAuthenticatedUserFromServerResponse,
        navigateToUrl: _navigateToUrl,
        getNavigationUrl: _getNavigationUrl,
        replaceUrl: _replaceUrl,
        isPrevHistoryStateEmpty: _isPrevHistoryStateEmpty,
        getLastPrevHistoryURL: _getLastPrevHistoryURL,
        clearHistory: _clearHistory,
        clearPrevHistory: _clearPrevHistory,
        showLoadingMask: _showLoadingMask,
        hideLoadingMask: _hideLoadingMask,
        showUserAlert: _showUserAlert,
        hideUserAlert: _hideUserAlert,
        showToast: _showToast,
        hideToast: _hideToast,
        isRtl: _isRtl,
        getLocaleText: _getLocaleText,
        generateRandomNumber: _generateRandomNumber,
        getUserLocale: _retrieveUserLanguage,
        checkAndSetDefaultLanguageAndTheme: _checkAndSetDefaultLanguageAndTheme,
        setRenderDirection: _setRenderDirection,
        allowOfflineAccess: _allowOfflineAccess,
        persistUIState: _persistUIState,
        persistNavState: _persistNavState,
        getUIState: _getUIState,
        getNavState: _getNavState,
        getCurrentHashPath: _getCurrentHashPath,
        getFilterValues: _getFilterValues,
        getAdditionalUserFilter: _getAdditionalUserFilter,
        getJoinQueryString: _getJoinQueryString,
        retrieveTopicItemsForSync: _retrieveTopicItemsForSync,
        persistTopicItemsToSync: _persistTopicItemsToSync,
        removeSyncedTopicItems: _removeSyncedTopicItems,
        isWindows: _isWindows,
        openLinkInBrowser: _openLinkInBrowser,
        getGoogleRecaptchaKey: _getGoogleRecaptchaKey,
        getFlowPlayerKey: _getFlowPlayerKey,
        getFroalaEditorKey: _getFroalaEditorKey,
        encodeParameterForURL: _encodeParameterForURL,
        initializeIntercom: _initializeIntercom,
        isChatEnabled: _isChatEnabled,
        destroyIntercom: _destroyIntercom,
        setModuleSearchResultsInfo: _setModuleSearchResultsInfo,
        getModuleSearchResultsInfo: _getModuleSearchResultsInfo,
        checkAndForceLogoutUser: _checkAndForceLogoutUser,
        storeBuzzType: _storeBuzzType,
        storeModuleTabView: _storeModuleTabView,
        getModuleTabView: _getModuleTabView,
        removeModuleTabView: _removeModuleTabView,
        storeModuleId:_storeModuleId,
        getModuleId:_getModuleId,
        clearTrainerSearchSession: _clearTrainerSearchSession,
        removeModuleId:_removeModuleId,
        removeBuzzType: _removeBuzzType,
        getBuzzType: _getBuzzType,
        getLiveSessionId: _getLiveSessionId,
        learnerInsideLiveClass: _learnerInsideLiveClass,
        learnerJoinedLiveClass: _learnerJoinedLiveClass,
        learnerViewingNotesOrReplay: _learnerViewingNotesOrReplay,
        getTimeZoneString: _getTimeZoneString,
        convertToCashDisplay: _convertToCashDisplay,
        slugifyString: _slugifyString,
        areObjectsEqual: _areObjectsEqual,
        openArtifact: _openArtifact,
        getOrCreateSessionIdentifier: _getOrCreateSessionIdentifier,
        getLanguageOptions: _getLanguageOptions,
        getAllowedContentLanguages:_getAllowedContentLanguages,
        setActivityCreationMode: _setActivityCreationMode,
        isInitialCreationMode: _isInitialCreationMode,
        getGuid: _getGuid,
        setExportInProgress: _setExportInProgress,
        isExportInProgress: _isExportInProgress,
        encodeTo64: _encodeTo64,
        decodeFrom64: _decodeFrom64,
        logModuleAction: _logModuleAction,
        getAdminWebUrl: _getAdminWebUrl,
        getAnalyticsWebUrl: _getAnalyticsWebUrl,
        getStandardJourneyWebUrl: _getStandardJourneyWebUrl,
        validateEmail: _validateEmail,
        getAdaptiveAssessmentsWebUrl: _getAdaptiveAssessmentsWebUrl,
        getLxpSelfServiceWebUrl: _getLxpSelfServiceWebUrl,
        getLxpSkillsWebUrl: _getLxpSkillsWebUrl,
        getLxpSkillServiceAPIUrl : _getLxpSkillServiceAPIUrl,
        getCacheInvalidatedUrl: _getCacheInvalidatedUrl,
        humanizeString: _humanizeString,
        getCompletionDatePeriodType: _getCompletionDatePeriodType,
        includeTimeInDateField: _includeTimeInDateField,
        autoScrollToWidget: _autoScrollToWidget,
        loadGoogleCalendarApi: _getGoogleCalendarApi,
        toTitleCase: _toTitleCase,
        maximizeSession,
        getPIIFloatingMessageDetails: _getPIIFloatingMessageDetails,
        setFroalaEditorKey: _setFroalaEditorKey,
        getPIIFloatingMessageDetails: _getPIIFloatingMessageDetails,
        getFileNameFromURL: _getFileNameFromURL,
        getFileSizeFromURL: _getFileSizeFromURL,
        getSizeDisplayString: _getSizeDisplayString,
        setScrollState: _setScrollState,
        loadModularApiConfig: _loadModularApiConfig,
        getPartnerRedirectUrl: _getPartnerRedirectUrl,
        getJourneyServiceUrl : _getJourneyServiceUrl,
        getSearchServiceUrl: _getSearchServiceUrl,
        getAdditionalTerminologyItemsForTrainerSkillV2 : _getAdditionalTerminologyItemsForTrainerSkillV2,
        isMoocPartnerAvailable: _isMoocPartnerAvailable,
        getMarketplaceMicroServiceApiUrl: _getMarketplaceMicroServiceApiUrl,
        storeFeedbackSkipFlag:_storeFeedbackSkipFlag,
        getFeedbackSkipFlag:_getFeedbackSkipFlag,
        getModularMonolithApiUrl: _getModularMonolithApiUrl,
        getMonolithApiUrl: _getMonolithApiUrl,
        getModularMonolithApiUrlFromMSVC: _getModularMonolithApiUrlFromMSVC,
        getUniversalFeedbackApiUrl: _getUniversalFeedbackApiUrl,
        getInvoicingServiceApiUrl: _getInvoicingServiceApiUrl,
        getCreatorEconomyApiUrl: _getCreatorEconomyApiUrl,
        getFeatureFlagApiUrl: _getFeatureFlagApiUrl,
        getParserSubmissionApiUrl: _getParserSubmissionApiUrl,
        getAssessmentGenerationApiUrl: _getAssessmentGenerationApiUrl,
        getInvoicingServiceApiUrl: _getInvoicingServiceApiUrl,
        getAuditlogAPIUrl: _getAuditLogAPIUrl,
        getFederatedRemotes : _getFederatedRemotes,
        triggerFeatureFeedbackEvent: _triggerFeatureFeedbackEvent,
        getUserFeatureFeedbackEvents: _getUserFeatureFeedbackEvents,
        isComponentInView : _isComponentInView,
        manageImpersonatedUser:_manageImpersonatedUser,
        getSelfpacedModuleApiUrl: _getSelfpacedModuleApiUrl,
        IsGameinarEnabled : _isGameinarEnabled,
        getSchedulerToolServiceAPIUrl : _getSchedulerToolServiceAPIUrl,
        getSchedulerToolWebUrl : _getSchedulerToolWebUrl,
        getExternalAPIUrl : _getExternalAPIUrl,
        getGcpKeyAndLoadScript: _getGcpKeyAndLoadScript,
        getLatestViewedWidget: _getLatestViewedWidget,
        setLatestViewedWidget: _setLatestViewedWidget,
        getReelPlayerWebUrl: _getReelPlayerWebUrl,
        getReelServerApiUrl: _getReelServerApiUrl,
        getContentGenerationApiUrl: _getContentGenerationApiUrl,
        getCdnUrl:_getCdnUrl,
        getTtlForApiResponseCaching: _getTtlForApiResponseCaching,
        getLxpEssentialsOnboardingAPIUrl:_getLxpEssentialsOnboardingMicroServiceApiUrl,
        getQuarterOptions:_getQuarterOptions,
        getTimePeriodFromQuarter:_getTimePeriodFromQuarter,
        getDeploymentRegion:_getDeploymentRegion,
        getSsoServiceAPIUrl:_getSsoServiceAPIUrl,
        getDatePickerQuickActions:_getDatePickerQuickActions,
        IsGameinarEnabled : _isGameinarEnabled,
        getKPIWebUrl : _getKPIWebUrl,
        getContestWebUrl : _getContestWebUrl,
        getOjtWebUrl: _getOjtWebUrl,
        getReportBuilderWebUrl: _getReportBuilderWebUrl,
        getEvaluationWebUrl: _getEvaluationWebUrl,
        storeIsLogoutTimeReachedToLocal: _storeIsLogoutTimeReachedToLocal,
        getIsLogoutTimeReachedFromLocal: _getIsLogoutTimeReachedFromLocal,
        removeIsLogoutTimeReachedFromLocal: _removeIsLogoutTimeReachedFromLocal,
        isWithin24Hours: _isWithin24Hours,
        isMatchedWithAllowedPaths: _isMatchedWithAllowedPaths,
        storeUserRequestedPathToLocal: _storeUserRequestedPathToLocal,
        getUserRequestedPathFromLocal: _getUserRequestedPathFromLocal,
        removeUserRequestedPathFromLocal: _removeUserRequestedPathFromLocal,
        storeLastLogoutTimeToLocal: _storeLastLogoutTimeToLocal,
        getLastLogoutTimeFromLocal: _getLastLogoutTimeFromLocal,
        removeLastLogoutTimeFromLocal: _removeLastLogoutTimeFromLocal,
        storeLastLogoutUserToLocal: _storeLastLogoutUserToLocal,
        getLastLogoutUserFromLocal: _getLastLogoutUserFromLocal,
        removeLastLogoutUserFromLocal: _removeLastLogoutUserFromLocal,
        storeCurrentUserLogoutDetails: _storeCurrentUserLogoutDetails,
        clearUserLogoutDetails: _clearUserLogoutDetails,
        getClientImplementationServiceApiUrl: _getClientImplementationServiceApiUrl,
        getAppConfigurations: _getAppConfigurations,
        getUserAdminConfiguration:_getUserAdminConfiguration
    };
})();

Heuristix.observable.mixin(Skilltron.app.AppHelper);
Skilltron.app.AppHelper.addEvent("loadmask:show");
Skilltron.app.AppHelper.addEvent("loadmask:hide");
Skilltron.app.AppHelper.addEvent("useralert:show");
Skilltron.app.AppHelper.addEvent("useralert:hide");
Skilltron.app.AppHelper.addEvent("dialogbox:show");
Skilltron.app.AppHelper.addEvent("dialogbox:hide");
Skilltron.app.AppHelper.addEvent("appflow:skillchosen");
Skilltron.app.AppHelper.addEvent("appflow:modulechosen");
Skilltron.app.AppHelper.addEvent("appflow:activitychosen");
Skilltron.app.AppHelper.addEvent("appflow:userSignedInAndReady"); // Fired on user auth and live class config init
Skilltron.app.AppHelper.addEvent("appflow:analyticsIdReceived");
Skilltron.app.AppHelper.addEvent("appflow:analyticsReadyToSave");
Skilltron.app.AppHelper.addEvent("scrollbar:updateRootScrollbar"); //Fired when root scrollbar needs to be updated
Skilltron.app.AppHelper.addEvent("scrollbar:updateRootScrollbarPosition"); //Fired when root scrollbar position needs to be updated
Skilltron.app.AppHelper.addEvent("appflow:beforeBack"); // Fired when Back button action is triggered
Skilltron.app.AppHelper.addEvent("routing:beforeRoute"); // Fired before navigating to a new route
Skilltron.app.AppHelper.addEvent("routing:afterRoute"); // Fired after navigating to a new route
Skilltron.app.AppHelper.addEvent("eduflow:lessonloaded"); // fired after loading lesson for loading activities from url
Skilltron.app.AppHelper.addEvent("eduflow:lessonContentDownloaded"); //fired after lesson content download complete
Skilltron.app.AppHelper.addEvent("corporateflow:moduleContentDownloaded");//fired after module content download complete
Skilltron.app.AppHelper.addEvent("eduflow:lessonContentDownloadFailed"); //fired after lesson content download failed
Skilltron.app.AppHelper.addEvent("corporateflow:moduleContentDownloadFailed");//fired after module content download failed
Skilltron.app.AppHelper.addEvent("eduflow:newLessonContentAvailable");//fired if there any new topics/activity under the selected lesson
//Skilltron.app.AppHelper.addEvent("corporateflow:updateNotification");
Skilltron.app.AppHelper.addEvent("draftjs:colorPickerSelected");
Skilltron.app.AppHelper.addEvent("appflow:assignmentReopen");
Skilltron.app.AppHelper.addEvent("appflow:setPageVisibilityChange");

Skilltron.app.AppHelper.addEvent("eduflow:liveClassStarted"); //Fires when a student joins a session inside iframe
Skilltron.app.AppHelper.addEvent("eduflow:liveClassEnded");//Fires when a student log out a session inside iframe
Skilltron.app.AppHelper.addEvent("eduflow:activityOpened");//Fires when a student open a activity when inside iframe
Skilltron.app.AppHelper.addEvent("eduflow:activityClosed");//Fires when a student open a completed a activity when joins live class inside iframe

Skilltron.app.AppHelper.addEvent("corporateflow:activityCreationClosed");

Skilltron.app.AppHelper.addEvent("eduflow:addToJourneyHandler");
Skilltron.app.AppHelper.addEvent("corporateflow:learnerNotificationClicked");

Skilltron.app.AppHelper.addEvent("corporateflow:enrolledToModule"); //Fires when a learner enrolls to a module
Skilltron.app.AppHelper.addEvent("corporateflow:unenrollFromModule"); //Fires when a learner unenroll from a module
Skilltron.app.AppHelper.addEvent("corporateflow:clicklearningpartner"); //Fires when a learning partner is clicked
Skilltron.app.AppHelper.addEvent("corporateflow:guestuserLoggedout");
Skilltron.app.AppHelper.addEvent("corporateflow:evaluationFeedbackSubmitted"); // Fires when an evaluation Feedback is Submitted
Skilltron.app.AppHelper.addEvent("corporateflow:surveySubmitted"); // Fires when a survey submitted from Pending
Skilltron.app.AppHelper.addEvent("corporateflow:refreshNotificationCount");//Fires when a learner completed a module
Skilltron.app.AppHelper.addEvent("corporateflow:displayJourneyUpdates");//Fires when a learner completes a skill assessment
Skilltron.app.AppHelper.addEvent("corporateflow:refreshRecommendations");
Skilltron.app.AppHelper.addEvent("corporateflow:onNSFWContentReport");//Fires when a nsfw content is reported
Skilltron.app.AppHelper.addEvent("corporateflow:onCacheRefreshClick");//Fires when a cache refresh is clicked
// survey popup

Skilltron.app.AppHelper.addEvent("corporateflow:operationStart");
Skilltron.app.AppHelper.addEvent("corporateflow:operationEnd");

Skilltron.app.AppHelper.addEvent("paymentalert:show");
Skilltron.app.AppHelper.addEvent("paymentalert:hide");

//Events for handling lazy loading on scroll in learner landing page
Skilltron.app.AppHelper.addEvent("corporateflow:learnerLandingScroll");
Skilltron.app.AppHelper.addEvent("corporateflow:learnerWidgetInView");
Skilltron.app.AppHelper.addEvent("corporateflow:learnerWidgetToRemove");
Skilltron.app.AppHelper.addEvent("corporateflow:userswidgetresize");

Skilltron.app.AppHelper.addEvent("corporateflow:displayLearnerCoursesList");
Skilltron.app.AppHelper.addEvent("corporateflow:goToHome");
Skilltron.app.AppHelper.addEvent("corporateflow:forceLogoutUser");


Skilltron.app.AppHelper.addEvent("corporateflow:progressOperationStart");
Skilltron.app.AppHelper.addEvent("corporateflow:progressOperationEnd");
Skilltron.app.AppHelper.addEvent("corporateflow:progressOperationData");

Skilltron.app.AppHelper.addEvent("corporateflow:activitySettingClicked");
Skilltron.app.AppHelper.addEvent("corporateflow:activityAnalyticsClicked");
Skilltron.app.AppHelper.addEvent("corporateflow:onActivitySettingClose");
Skilltron.app.AppHelper.addEvent("corporateflow:assignmentReviewSubmissionsClicked");
Skilltron.app.AppHelper.addEvent("corporateflow:onActivitySave");
Skilltron.app.AppHelper.addEvent("corporateflow:onActivityDelete");
Skilltron.app.AppHelper.addEvent("corporateflow:quizSettingUpdate");
Skilltron.app.AppHelper.addEvent("corporateflow:updateActivityDetails");
Skilltron.app.AppHelper.addEvent("corporateflow:activityDetailFetched");
Skilltron.app.AppHelper.addEvent("corporateflow:onFileUploadInProgress");
Skilltron.app.AppHelper.addEvent("corporateflow:onSelectedActivityUpdate");
Skilltron.app.AppHelper.addEvent("corporateflow:toRefreshTrainerSearchResult");
Skilltron.app.AppHelper.addEvent("corporateflow:handleOnboardingView")
Skilltron.app.AppHelper.addEvent("corporateflow:onSelectAllCurrentPageModules");
Skilltron.app.AppHelper.addEvent("corporateflow:onActivityNameChange");
Skilltron.app.AppHelper.addEvent("corporateflow:onQuizParticipantUnMount");
Skilltron.app.AppHelper.addEvent("corporateflow:scrollToWidget");

Skilltron.app.AppHelper.addEvent("corporateflow:onBuzzCreate");
Skilltron.app.AppHelper.addEvent("corporateflow:onActivityUpdate");
Skilltron.app.AppHelper.addEvent("notification:showCoachingPopup");
Skilltron.app.AppHelper.addEvent("notification:navigateToReportees");

Skilltron.app.AppHelper.addEvent("languageSelectionPopup:show");
Skilltron.app.AppHelper.addEvent("corporateflow:onVideoBeforeDrag");
Skilltron.app.AppHelper.addEvent("corporateflow:navigateToTrainerModuleScreen");

Skilltron.app.AppHelper.addEvent("trainerSearchSwitch:NewToOld")
Skilltron.app.AppHelper.addEvent("trainerSearchSwitch:OldToNew")
Skilltron.app.AppHelper.addEvent("learnerSearchSwitch:NewToOld")
Skilltron.app.AppHelper.addEvent("learnerSearchSwitch:OldToNew")
Skilltron.app.AppHelper.addEvent("appflow:performLogout");

module.exports = Skilltron.app.AppHelper;
