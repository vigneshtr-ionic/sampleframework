import { Provider } from "react-redux";
import Toast from "./components/Toast";
import { openFeatureFeedback } from "./helpers/FeatureFeedbackHelper";
import store from "./redux/store";
import PaymentAlert from "./views/admin/paymentAlert/PaymentAlert";
import GameinarMinimizeButton from "./views/livev2/GameinarMinimizeButton";
import GameinarSpeechTranslation from "./views/livev2/GameinarSpeechTranslation";
import SupportFloatingActionButtonWithMenu from "./components/inputcontrols/SupportFloatingActionButtonWithMenu";
import PerformanceMetricTracker from "./PerformanceMetricTracker";
import DisprzDialogBox from "./components/disprz-components/DialogBox/DisprzDialogBox";
import ImpersonatedUserTimer from "./components/widgets/ImpersonatedUserTimer";
import { initHighlight } from "./helpers/HighlightConfig";
import { resetImpersonatedState, setImpersonatedTimerValue, setImpersonatedUserDetails, setIsImpersonatedUser } from "./redux/actions/impersonatedUser/impersonatedUserAction";
import InactivityTracker from "./components/InactivityTracker";
import ESignConsentForm from "./views/admin/eSign/ESignConsentForm";
// Initialize app variables
var webappConfigFile = 'Scripts/App/config/dev-webapp-config.json';
var RouterMixin = ReactMiniRouter.RouterMixin;

// Create the App as a React component and initialize it for render
Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view");

SkilltronUI.view.AppContainer = React.createClass({
    mixins: [RouterMixin, SkilltronUI.mixin.AppRouteDefinitions],
    _userSessionTimer: null,
    scrollTop: 0,
    navbarCtrCls: "",
    allowAnonymousUIAccess: false,
    rootScrollbarRef: null,
    classroomGameinarSessionRef: null,

    // Component Lifecycle methods
    getInitialState: function () {
        this.isAdminAuthTriggered = false;
        this.showWalkThrough = true;
        return {
            modalMessage: null,
            displayNoButton: false,
            toastText: null,
            toastType: Toast.Type.WARNING,
            showToast: false,
            toastProps: null,
            modalMessageButtonHandler: null,
            userContext: null,
            retrievingUser: true,
            appUser: null,
            impersonatingUser: null, // Pointer to User who will impersonate another user
            impersonatingUserContext: null, // Pointer to UserContext of impersonatingUser
            appConfigLoaded: false,
            liveClassMinimizeState: false,
            showMinimizeButton: false,
            toShowOperationProgress: false,
            operationMessage: '',
            bodyDomPosition: 0,
            isAdminAuthenticatedUser: false,
            showLanguagePopup: false,
            showCloseIcon: false,
            paymentDueDate: "",
            paymentAlertEnabled: false,
            isShowPaymentDueWarning: false,
            showOnboardingView: false,
            canAutoNavigateToSsoSignInPageDuringInitialLoad: true,
            isGameinarEnabled: false,
            dialogBoxConfig: null,
            haveLiveProvider:false,
            showESignaturePopUp:false,
            userLoginESignatureConfig:[]
        };
    },
      isUserLoggedIn: function () {
        return this.state.userContext && this.state.appUser;
    },

    componentDidMount: function () {
        if (window.location.host.indexOf("localhost") === -1) { // Rough approximation for PROD
            // http://stackoverflow.com/questions/737022/how-do-i-disable-right-click-on-my-web-page
            document.body.addEventListener("contextmenu", this.disableRightClick);
        }
        Skilltron.app.AppHelper.bind("useralert:show", this.showUserAlert, this);
        Skilltron.app.AppHelper.bind("useralert:hide", this.hideUserAlert, this);
        Skilltron.app.AppHelper.bind("dialogbox:show", this.showDialogBox, this);
        Skilltron.app.AppHelper.bind("dialogbox:hide", this.hideDialogBox, this);
        Skilltron.app.AppHelper.bind("paymentalert:show", this.showPaymentAlert, this);
        Skilltron.app.AppHelper.bind("paymentalert:hide", this.hidePaymentAlert, this);
        Skilltron.app.AppHelper.bind("toast:show", this.showToast, this);
        Skilltron.app.AppHelper.bind("toast:hide", this.hideToast, this);
        Heuristix.appEvents.bind("ajax:failure", Skilltron.app.ConnectivityHelper.notifyUserAboutAjaxFailure, this);
        Skilltron.app.AppHelper.bind("routing:beforeRoute", this.resetNavBarState, this);
        Skilltron.app.AppHelper.bind("featurefeedback:show", this.triggerFeedbackPopup, this)

        Skilltron.app.AppHelper.bind("scrollbar:updateRootScrollbar", this.updateScrollbar, this);
        Skilltron.app.AppHelper.bind("scrollbar:updateRootScrollbarPosition", this.updateScrollbarPosition, this);
        Skilltron.app.AppHelper.bind("corporateflow:learnerNotificationClicked", this.onNotificationClick, this);
        Skilltron.app.AppHelper.bind("corporateflow:navigateToTrainerModuleScreen", this.navigateToTrainerModuleScreen, this);
        Skilltron.app.AppHelper.bind("corporateflow:operationStart", this.displayOperationProgressMessage, this);
        Skilltron.app.AppHelper.bind("corporateflow:operationEnd", this.hideOperationProgressMessage, this);
        Skilltron.app.AppHelper.bind("corporateflow:displayLearnerCoursesList", this.displayLearnerCoursesList, this);
        Skilltron.app.AppHelper.bind("corporateflow:goToHome", this.goToHome, this);
        Skilltron.app.AppHelper.bind("corporateflow:forceLogoutUser", this.executeLoginCleanup, this);
        Skilltron.app.AppHelper.bind("corporateflow:enrolledToSkill", this.clearPersonalizedSkillsApiCache, this);
        Skilltron.app.AppHelper.bind("corporateflow:enrolledToModule", this.clearPersonalizedSkillsApiCache, this);
        Skilltron.app.AppHelper.bind("corporateflow:toRefreshTrainerSearchResult", this.refreshSearchCount, this);
        Skilltron.app.AppHelper.bind("corporateflow:handleOnboardingView", this.handleGrowthOnboardingView, this);
        Skilltron.app.AppHelper.bind("corporateflow:showloginSignature", this.handleESignaturePopUp, this);

        var me = this;
        var initOnDemandFiles = function (appConfig) {
            Skilltron.app.AppHelper.init(appConfig);
            me.setState({
                appConfigLoaded: true
            }, function () {
                if (me.state.retrievingUser) {
                    me.attemptUserRetrievalAndUpdateView();
                }
                if (Skilltron.app.NativeAppHelper.isAndroidApp()) {
                    Skilltron.app.NetworkListener.setNetworkStatus(true, false);
                }
            });
        };
        this.loadClientLogoConfig(initOnDemandFiles);
    },

    triggerFeedbackPopup: function (url, canHideLoadingMask, matchedEvent = null, callType = null) {
        let events = JSON.parse(sessionStorage.getItem("featureFeedbackEvents")) || [];
        if (events.length > 0) {
            let event = matchedEvent ? [ matchedEvent ] : Skilltron.app.StaticDataHelper.checkForSameUrl(events, url, callType);
            if (event?.length > 0) {
                openFeatureFeedback(this.state.appUser, this.state.userContext, event[0]?.Event_Name, canHideLoadingMask);
            }
        }
    },

    loadClientLogoConfig: function (callback) {
        callback = callback || Utils.emptyFn;
        var hostname = LogoLoader.getLogoIdentifier();
        hostname = hostname.replaceAll(".", "_");
        var scriptFileToLoad = "https://disprzcdn.disprz.com/clientconfigs/{0}.js?v={1}".format(hostname, new Date().valueOf());
        Skilltron.app.SimpleFileHelper.loadClientScript(scriptFileToLoad,
            function () {
                // Prepare the logo config for the loaded client instance
                LogoLoader.initializeInstanceConfig();

                var logoConfig = LogoLoader.getLogoConfig();
                if (logoConfig && logoConfig.languages && logoConfig.languages.length > 0) {
                    var languageToLoad = Skilltron.app.AppHelper.retrieveUserLanguage();
                    if (!logoConfig.languages.includes(languageToLoad)) {
                        languageToLoad = logoConfig.languages[0];
                        Skilltron.app.AppHelper.storeUserLanguage(languageToLoad);
                    }
                }

                if (logoConfig.enableCookieConsent && logoConfig.cookieConsentScriptId) {
                    if (logoConfig.enableAutoBlockCookie) {
                        const autoBlockCookieScript = document.createElement("script");
                        autoBlockCookieScript.src = "https://cookie-cdn.cookiepro.com/consent/{0}/OtAutoBlock.js".format(logoConfig.cookieConsentScriptId);
                        document.head.insertBefore(autoBlockCookieScript, document.head.firstChild);
                    }
                    var newScript = document.createElement("script");
                    newScript.setAttribute("data-domain-script", logoConfig.cookieConsentScriptId)
                    document.head.appendChild(newScript);
                    newScript.src = "https://cookie-cdn.cookiepro.com/scripttemplates/otSDKStub.js";
                }
                // IN below call passing null (for preferredLanguage param) since we want it to load acc to current language (per local storage)
                Skilltron.app.AppHelper.checkAndSetDefaultLanguageAndTheme(null, function () {
                    // Check and load Recaptcha
                    if (logoConfig.authManager === LogoLoader.SignInProviders.RECAPTCHA) {
                        Skilltron.app.SimpleFileHelper.loadClientScript("https://www.google.com/recaptcha/api.js?render=" + Skilltron.app.AppHelper.getGoogleRecaptchaKey());
                    }

                    // Load client-specific JS and CSS as needed
                    if (logoConfig && logoConfig.clientIdentifier) {
                        callback({
                            "configuration": {
                                server: logoConfig.server,
                                highlightProjectId: logoConfig.highlightProjectId,
                                enableHighlight : logoConfig.enableHighlight,
                                highlightUrlBlocklist : logoConfig.highlightUrlBlocklist,
                                highlightTracingOrigin : logoConfig.highlightTracingOrigin,
                                analyticsMicroServiceAPIUrl: logoConfig.analyticsMicroServiceAPIUrl,
                                analyticsDotNet5MicroServiceAPIUrl: logoConfig.analyticsDotNet5MicroServiceAPIUrl,
                                fileuploadMicroServiceAPIUrl: logoConfig.fileuploadMicroServiceAPIUrl,
                                evaluationMicroServiceAPIUrl: logoConfig.evaluationMicroServiceAPIUrl,
                                ojtMicroServiceApiUrl: logoConfig.ojtMicroServiceApiUrl,
                                videoUploadMicroServiceAPIUrl: logoConfig.videoUploadMicroServiceAPIUrl,
                                regionalVideoUploadMicroServiceAPIUrl : logoConfig.RegionalVideoServiceUrl,
                                skillLearningServiceAPIUrl: logoConfig.skillLearningServiceAPIUrl,
                                frontlineenablementMicroServiceAPIUrl: logoConfig.frontlineenablementMicroServiceAPIUrl,
                                metricsMicroServiceAPIUrl: logoConfig.metricsMicroServiceAPIUrl,
                                coachingMicroServiceAPIUrl: logoConfig.coachingMicroServiceAPIUrl,
                                contestMicroServiceAPIUrl: logoConfig.contestMicroServiceAPIUrl,
                                learningArchitectureMicroServiceAPIUrl: logoConfig.learningArchitectureMicroServiceAPIUrl,
                                adminWebBaseUrl: logoConfig.adminWebBaseUrl,
                                analyticsWebBaseUrl: logoConfig.analyticsWebBaseUrl,
                                standardJourneyWebBaseUrl: logoConfig.standardJourneyWebBaseUrl,
                                adaptiveAssessmentsWebBaseUrl: logoConfig.adaptiveAssessmentsWebBaseUrl,
                                liveMicroServiceAPIUrl: logoConfig.liveMicroServiceAPIUrl,
                                quizMicroServiceAPIUrl: logoConfig.quizMicroServiceAPIUrl,
                                moocAuthBaseUrl: logoConfig.moocAuthBaseUrl,
                                imageSearchMicroServiceAPIUrl: logoConfig.imageSearchMicroServiceAPIUrl,
                                version: logoConfig.version,
                                notificationsMicroServiceAPIUrl: logoConfig.notificationsMicroServiceAPIUrl,
                                adoptionMicroServiceAPIUrl: logoConfig.adoptionMicroServiceAPIUrl,
                                lxpSelfServiceWebUrl: logoConfig.lxpSelfServiceWebUrl,
                                lxpSkillServiceAPIUrl: logoConfig.lxpSkillServiceAPIUrl,
                                lxpSkillsWebUrl: logoConfig.lxpSkillsWebUrl,
                                journeyServiceUrl: logoConfig.journeyServiceUrl,
                                searchServiceUrl: logoConfig.searchServiceUrl,
                                classroomMicroFrontEndWebUrl: logoConfig.classroomMicroFrontEndWebUrl,
                                classroomMicroServiceApiUrl: logoConfig.classroomMicroServiceApiUrl,
                                workflowServiceUrl: logoConfig.workflowServiceUrl,
                                modularMonolithApiUrl: logoConfig.modularMonolithApiUrl,
                                featureflagApiUrl: logoConfig.featureflagApiUrl,
                                approvalWorkflowWebUrl: logoConfig.approvalWorkflowWebUrl,
                                approvalWorkflowAPIUrl: logoConfig.approvalWorkflowAPIUrl,
                                auditlogAPIUrl: logoConfig.auditlogAPIUrl,
                                parserSubmissionApiUrl: logoConfig.parserSubmissionApiUrl,
                                assessmentGenerationApiUrl: logoConfig.assessmentGenerationApiUrl
                            }
                        });
                    } else {
                        // Set main configuration on JS layer needed for all AJAX
                        callback({
                            "configuration": {
                                server: logoConfig.server,
                                highlightProjectId: logoConfig.highlightProjectId,
                                enableHighlight : logoConfig.enableHighlight,
                                highlightUrlBlocklist : logoConfig.highlightUrlBlocklist,
                                highlightTracingOrigin : logoConfig.highlightTracingOrigin,
                                analyticsMicroServiceAPIUrl: logoConfig.analyticsMicroServiceAPIUrl,
                                analyticsDotNet5MicroServiceAPIUrl: logoConfig.analyticsDotNet5MicroServiceAPIUrl,
                                fileuploadMicroServiceAPIUrl: logoConfig.fileuploadMicroServiceAPIUrl,
                                evaluationMicroServiceAPIUrl: logoConfig.evaluationMicroServiceAPIUrl,
                                ojtMicroServiceApiUrl: logoConfig.ojtMicroServiceApiUrl,
                                videoUploadMicroServiceAPIUrl: logoConfig.videoUploadMicroServiceAPIUrl,
                                regionalVideoUploadMicroServiceAPIUrl : logoConfig.RegionalVideoServiceUrl,
                                skillLearningServiceAPIUrl: logoConfig.skillLearningServiceAPIUrl,
                                frontlineenablementMicroServiceAPIUrl: logoConfig.frontlineenablementMicroServiceAPIUrl,
                                metricsMicroServiceAPIUrl: logoConfig.metricsMicroServiceAPIUrl,
                                coachingMicroServiceAPIUrl: logoConfig.coachingMicroServiceAPIUrl,
                                contestMicroServiceAPIUrl: logoConfig.contestMicroServiceAPIUrl,
                                learningArchitectureMicroServiceAPIUrl: logoConfig.learningArchitectureMicroServiceAPIUrl,
                                adminWebBaseUrl: logoConfig.adminWebBaseUrl,
                                analyticsWebBaseUrl: logoConfig.analyticsWebBaseUrl,
                                standardJourneyWebBaseUrl: logoConfig.standardJourneyWebBaseUrl,
                                adaptiveAssessmentsWebBaseUrl: logoConfig.adaptiveAssessmentsWebBaseUrl,
                                liveMicroServiceAPIUrl: logoConfig.liveMicroServiceAPIUrl,
                                quizMicroServiceAPIUrl: logoConfig.quizMicroServiceAPIUrl,
                                moocAuthBaseUrl: logoConfig.moocAuthBaseUrl,
                                imageSearchMicroServiceAPIUrl: logoConfig.imageSearchMicroServiceAPIUrl,
                                version: logoConfig.version,
                                notificationsMicroServiceAPIUrl: logoConfig.notificationsMicroServiceAPIUrl,
                                adoptionMicroServiceAPIUrl: logoConfig.adoptionMicroServiceAPIUrl,
                                lxpSelfServiceWebUrl: logoConfig.lxpSelfServiceWebUrl,
                                lxpSkillServiceAPIUrl: logoConfig.lxpSkillServiceAPIUrl,
                                lxpSkillsWebUrl: logoConfig.lxpSkillsWebUrl,
                                journeyServiceUrl: logoConfig.journeyServiceUrl,
                                searchServiceUrl: logoConfig.searchServiceUrl,
                                classroomMicroFrontEndWebUrl: logoConfig.classroomMicroFrontEndWebUrl,
                                classroomMicroServiceApiUrl: logoConfig.classroomMicroServiceApiUrl,
                                workflowServiceUrl: logoConfig.workflowServiceUrl,
                                modularMonolithApiUrl: logoConfig.modularMonolithApiUrl,
                                approvalWorkflowWebUrl: logoConfig.approvalWorkflowWebUrl,
                                approvalWorkflowAPIUrl: logoConfig.approvalWorkflowAPIUrl,
                                auditlogAPIUrl: logoConfig.auditlogAPIUrl,
                                parserSubmissionApiUrl: logoConfig.parserSubmissionApiUrl,
                                assessmentGenerationApiUrl: logoConfig.assessmentGenerationApiUrl
                            }
                        });
                    }
                });
            });
    },

    updateScrollbar: function () {
        this.rootScrollbarRef && this.rootScrollbarRef.forceUpdate();
    },

    updateScrollbarPosition: function (scrollState) {
        if (this.rootScrollbarRef && scrollState && scrollState.top) {
            this.rootScrollbarRef.scrollTop(scrollState.top);
    }
},

    componentWillUnmount: function () {
        if (window.location.host.indexOf("localhost") === -1) { // Rough approximation for PROD
            document.body.removeEventListener("contextmenu", this.disableRightClick);
        }
        Skilltron.app.AppHelper.unbind("useralert:show", this.showUserAlert, this);
        Skilltron.app.AppHelper.unbind("useralert:hide", this.hideUserAlert, this);
        Skilltron.app.AppHelper.unbind("dialogbox:show", this.showDialogBox, this);
        Skilltron.app.AppHelper.unbind("dialogbox:hide", this.hideDialogBox, this);
        Skilltron.app.AppHelper.unbind("paymentalert:show", this.showPaymentAlert, this);
        Skilltron.app.AppHelper.unbind("paymentalert:hide", this.hidePaymentAlert, this);
        Skilltron.app.AppHelper.unbind("toast:show", this.showToast, this);
        Skilltron.app.AppHelper.unbind("toast:hide", this.hideToast, this);
        Skilltron.app.AppHelper.unbind("routing:beforeRoute", this.resetNavBarState, this);
        Heuristix.appEvents.unbind("ajax:failure", Skilltron.app.ConnectivityHelper.notifyUserAboutAjaxFailure, this);
        Skilltron.app.AppHelper.unbind("featurefeedback:show", this.triggerFeedbackPopup, this)

        Skilltron.app.AppHelper.unbind("corporateflow:learnerNotificationClicked", this.onNotificationClick, this);
        Skilltron.app.AppHelper.unbind("corporateflow:navigateToTrainerModuleScreen", this.navigateToTrainerModuleScreen, this);

        Skilltron.app.AppHelper.unbind("eduflow:liveClassStarted", this.setLiveClassState, this);
        Skilltron.app.AppHelper.unbind("eduflow:liveClassEnded", this.setLiveClassState, this);
        Skilltron.app.AppHelper.unbind("eduflow:activityOpened", this.minimizeLiveClass, this);
        Skilltron.app.AppHelper.unbind("eduflow:activityClosed", this.maximizeLiveClass, this);

        Skilltron.app.LiveSessionsHelper.unbind("liveclass:feedbackLaunched", this.updatePendingSurveys, this);
        Skilltron.app.AppHelper.unbind("scrollbar:updateRootScrollbar", this.updateScrollbar, this);
        Skilltron.app.AppHelper.unbind("scrollbar:updateRootScrollbarPosition", this.updateScrollbarPosition, this);

        Skilltron.app.AppHelper.unbind("corporateflow:operationStart", this.displayOperationProgressMessage, this);
        Skilltron.app.AppHelper.unbind("corporateflow:operationEnd", this.hideOperationProgressMessage, this);
        Skilltron.app.AppHelper.unbind("corporateflow:displayLearnerCoursesList", this.displayLearnerCoursesList, this);
        Skilltron.app.AppHelper.unbind("corporateflow:goToHome", this.goToHome, this);
        Skilltron.app.AppHelper.unbind("corporateflow:forceLogoutUser", this.executeLoginCleanup, this);
        Skilltron.app.AppHelper.unbind("corporateflow:enrolledToSkill", this.clearPersonalizedSkillsApiCache, this);
        Skilltron.app.AppHelper.unbind("corporateflow:enrolledToModule", this.clearPersonalizedSkillsApiCache, this);
        Skilltron.app.AppHelper.unbind("corporateflow:toRefreshTrainerSearchResult", this.refreshSearchCount, this);
        Skilltron.app.AppHelper.unbind("corporateflow:handleOnboardingView", this.handleGrowthOnboardingView, this);
        Skilltron.app.AppHelper.unbind("corporateflow:showloginSignature", this.handleESignaturePopUp, this);
    },

    refreshSearchCount: function () {
        Skilltron.app.StaticDataHelper.setDataInCache("toRefreshTrainerSearchResult", true);
    },


    attemptUserRetrievalAndUpdateView: function () {
        var me = this;
        if (Skilltron.app.AppHelper.isHighlightEnabled())
        {
            initHighlight(Skilltron.app.AppHelper.getServerUrl(),Skilltron.app.AppHelper.getHighlightProjectId(),Skilltron.app.AppHelper.getHighlightUrlBlocklist(),Skilltron.app.AppHelper.getHighlightTracingOrigin());
        }
        var sessionIdentifier = Skilltron.app.AppHelper.getOrCreateSessionIdentifier();
        var userRetrievalOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/account/checkWhetherUserisLoggedin"),
            callType: Heuristix.AjaxCaller.MethodTypes.POST,
            isAnonymous: true,
            headers: [{ "name": "x-session-token", "value": sessionIdentifier }],
            parameterString: JSON.stringify({
                sessionIdentifier: new Date().valueOf(),
                language: Skilltron.app.AppHelper.retrieveUserLanguage(),
                lastLoginTime: sessionStorage.getItem(Skilltron.app.AppHelper.BrowserStorageItems.LAST_LOGIN_TIME),
                dbPointer: LogoLoader.getLogoConfig().clientIdentifier
            }),
            callback: function (responseText) {
                var loginResponse = JSON.parse(responseText),
                    authenticatedUser = null, showOnboardingView = false;
                    if (loginResponse.authResult) {
                    Skilltron.app.AppHelper.manageImpersonatedUser(loginResponse,me.setIsImpersonatedUser,me.setImpersonatedTimerValue,me.setImpersonatedUserDetails, me.resetImpersonatedState);
                    authenticatedUser = Skilltron.app.AppHelper.createAuthenticatedUserFromServerResponse(loginResponse);
                    Skilltron.app.StaticDataHelper.setDataInCache("accessToken", loginResponse.accessToken);
                    Skilltron.app.StaticDataHelper.setDataInCache("sid", loginResponse.sid);
                    Skilltron.app.StaticDataHelper.setDataInCache("userIdentity", loginResponse.userIdentity);//used for universal feedback component
                    Skilltron.app.StaticDataHelper.setDataInCache("userId", loginResponse.authenticatedUser.userId);
                    Skilltron.app.StaticDataHelper.setDataInCache("dbPointer", loginResponse.authenticatedUser.dbPointer);
                    if (loginResponse.featureFeedbackEventUrl) {
                        Skilltron.app.SimpleFileHelper.getDataFromBlob(
                            loginResponse.featureFeedbackEventUrl
                        )
                            .then((data) => {
                                if (data) {
                                    sessionStorage.setItem(
                                        "featureFeedbackEvents",
                                        JSON.stringify(data)
                                    );
                                } else {
                                    console.log("No data retrieved");
                                }
                            })
                            .catch((err) => console.error(err));
                    }
                    Skilltron.app.AppHelper.getUserFeatureFeedbackEvents();
                    var logoConfig = LogoLoader.getLogoConfig();
                    var config = { configuration: {} };
                    Object.assign(config.configuration, loginResponse.msvcConfig);
                    config.configuration.version = logoConfig.version;
                    config.configuration.server = logoConfig.server;
                    config.configuration.cdnUrl = loginResponse.cdnUrl;
                    config.configuration.deploymentRegion = loginResponse.deploymentRegion;
                    var featureflagApiUrl = config.configuration.featureflagApiUrl;
                    if (featureflagApiUrl) {
                        Skilltron.app.AppHelper.loadModularApiConfig(featureflagApiUrl);
                    }
                    Skilltron.app.AppHelper.init(config);
                    var path = Skilltron.app.AppHelper.getCurrentHashPath();
                    if (path && path !== "/") {
                        localStorage.setItem(Skilltron.app.AppHelper.BrowserStorageItems.USER_REQUESTED_PATH, path);
                    }
                    me.setAppUser(authenticatedUser);
                    var userContext = me.determineUserContextForUserBasedOnPath(authenticatedUser, path)
                    showOnboardingView = userContext === Skilltron.app.AppHelper.UserContexts.LEARNER && (authenticatedUser.isLxpGrowthClient() || authenticatedUser.isLxpEssentialsClient())
                    if (showOnboardingView) {
                        me.handleGrowthOnboardingView(!authenticatedUser.isUserOnboarded)
                    }
                } else {
                    me.setState({
                        retrievingUser: false
                    });
                }
            }
        });
        userRetrievalOperation.submitRequest();
    },

    setImpersonatedTimerValue :  function (data) {
        store.dispatch(setImpersonatedTimerValue(data))
    },

    setIsImpersonatedUser :  function (data) {
        store.dispatch(setIsImpersonatedUser(data))
    },

    setImpersonatedUserDetails :  function (data) {
        store.dispatch(setImpersonatedUserDetails(data))
    },

    resetImpersonatedState :  function () {
        store.dispatch(resetImpersonatedState())
    },

    determineUserContextForUserBasedOnPath: function (user, path) {
        var userContextToReturn = user?.getBaseUserContext();
        if (path) { // Get allowed context for the requested route
            var userContextForRequestedPath = this.checkAndGetUserContextForRoute(path);
            if (userContextForRequestedPath) {
                userContextToReturn = userContextForRequestedPath;
            }
        }
        return userContextToReturn;
    },

    /*componentWillUpdate: function (nextProps, nextState) {
     if (nextState.appUser instanceof Skilltron.model.User && nextState.path) {
     this.checkAndChangeUserContextOnUrlChange(nextState, nextState.path);
     }
     },*/


    checkAndRenderSurveyForm: function (renderConfig) {
        renderConfig = renderConfig || {};
        if (typeof renderConfig.bypassPendingSurveys === "undefined") {
            var featureWalkthroughData = this.getFeatureWalkthroughData();
            renderConfig.bypassPendingSurveys = featureWalkthroughData.toShow;
        }
        var toRender = "", pendingSurveys = (this.state.appUser && renderConfig.bypassPendingSurveys !== true) ?
            this.state.appUser.pendingSurveys : null;
        if (pendingSurveys && pendingSurveys.length > 0) {
            toRender = <SkilltronUI.util.PendingSurveys user={this.state.appUser}
                onClose={this.closeSurvey}
                key={this.state.appUser.userId}
                userContext={this.state.userContext}
                pendingSurveys={pendingSurveys} />
        }
        return toRender;
    },

    checkAndRenderFeaturesWalkThrough: function () {
        var toRender = "", featureWalkThroughData = this.getFeatureWalkthroughData();
        if (featureWalkThroughData.toShow) {
            toRender = <SkilltronUI.util.FeaturesWalkThrough user={this.state.appUser}
                slidesConfig={featureWalkThroughData.walkThroughSlides}
                userContext={this.state.userContext}
                onClose={this.closeWalkThrough}
                onDone={this.completeWalkThrough} />
        }
        return toRender;
    },

    getFeatureWalkthroughData: function () {
        var appUser = this.state.appUser;
        if (appUser) {
            var walkThroughSlides = this.state.appUser.getFeturesWalkThroughConfig(this.state.userContext);
            if (walkThroughSlides && walkThroughSlides.slides && walkThroughSlides.slides.length > 0) {
                var isUserCompletedWalkThrough = this.getUserWalkThroughStatus().filter(function (user) {
                    return user.userId === appUser.userId && user.userContext === this.state.userContext && user.dbPointer === appUser.dbPointer.toLowerCase()
                }, this);
                if (this.showWalkThrough && isUserCompletedWalkThrough && isUserCompletedWalkThrough.length === 0) {
                    return { toShow: true, walkThroughSlides: walkThroughSlides };
                }
            }
        }
        return { toShow: false };
    },

    showLanguageChangePopup: function () {
        this.setState({
            showLanguagePopup: true,
            showCloseIcon: true
        });
    },

    closeLanguagePopup: function () {
        this.setState({
            showLanguagePopup: false
        });
    },

    closeSurvey: function () {
        var appUser = this.state.appUser;
        appUser.pendingSurveys = [];
        this.setState({
            appUser: appUser
        })
    },

    getUserWalkThroughStatus: function () {
        var userWalkThrough = localStorage.getItem("userWalkedThrough");
        return userWalkThrough ? JSON.parse(userWalkThrough) : [];
    },

    closeWalkThrough: function () {
        this.showWalkThrough = false;
        this.setState({}); // to trigger render for hiding the walkthrough
    },

    completeWalkThrough: function () {
        var appUser = this.state.appUser;
        var currentUser = {
            "userId": appUser.userId,
            "userContext": this.state.userContext,
            "dbPointer": appUser.dbPointer.toLowerCase()
        }
        localStorage.setItem("userWalkedThrough", JSON.stringify(this.getUserWalkThroughStatus() ? this.getUserWalkThroughStatus().concat(currentUser) : [currentUser]));
        this.setState({
            appUser: appUser
        })
    },

    getSurveyDetail: function (content) {
        if (Skilltron.app.AppHelper.learnerInsideLiveClass() && this.state.userContext === Skilltron.app.AppHelper.UserContexts.LEARNER) {
            var me = this;
            var getPendingSurveys = new Heuristix.AjaxCaller({
                serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/getLearnerySurveyTemplate/{0}/{1}".format(content.message.moduleId, content.message.surveyId)),
                callType: Heuristix.AjaxCaller.MethodTypes.GET,
                callback: function (data) {
                    var surveys = JSON.parse(data);
                    var appUser = me.state.appUser;
                    appUser.pendingSurveys = surveys;
                    me.setState({
                        appUser: appUser
                    })
                }
            });
            getPendingSurveys.submitRequest();
        }
    },

    displayOperationProgressMessage: function (messageText) {
        this.setState({
            toShowOperationProgress: true,
            operationMessage: messageText
        });
    },

    displayLearnerCoursesList: function (moduleCategoryState) {
        Skilltron.app.AppHelper.showUserAlert({
            messageText: (
                <SkilltronUI.util.LocalizedOverlay ctrCls={"learner-courses-list-overlay"}>
                    <SkilltronUI.view.corporate.learnerCourses.LearnerCoursesView user={this.state.appUser}
                        moduleCategoryState={moduleCategoryState}
                        userContext={this.state.userContext} />
                </SkilltronUI.util.LocalizedOverlay>
            )
        });
    },

    displayPaymentAlert() {
        var toRender = <PaymentAlert paymentDueDate={this.state.paymentDueDate} />;
        return toRender;
    },

    hideOperationProgressMessage: function () {
        this.setState({
            toShowOperationProgress: false,
            operationMessage: ''
        });
    },

    updatePendingSurveys: function () {
        var me = this;
        var getPendingSurveys = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/user/getPendingSurveys"),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (data) {
                var surveys = JSON.parse(data);
                var appUser = me.state.appUser;
                appUser.pendingSurveys = surveys;
                me.setState({
                    appUser: appUser
                })
            }
        });
        getPendingSurveys.submitRequest();
    },

    handleGrowthOnboardingView: function (showOnboardingView) {
        this.setState({
            showOnboardingView: showOnboardingView
        })
    },
    handleESignaturePopUp: function (canShowESignaturePopup,signatureId=null) {
        this.setState({
            showESignaturePopUp: canShowESignaturePopup,
            userLoginESignatureConfig: (!this.state.userLoginESignatureConfig || this.state.userLoginESignatureConfig.length === 0)?this.state.appUser.userLoginESignatureConfig:this.getFilteredUserLoginSignatureConfig(signatureId)
        })
    },
    handleUserImageOrStyleUpdation: function (userImage, style, isStyleUpdate = false) {
        var user = this.state.appUser;
        user.setUserImage(isStyleUpdate ? user.userImage : userImage ?? "");
        Skilltron.app.AppHelper?.fire("corporateflow:updateThumbnailUrl", isStyleUpdate ? user.userImage : userImage ?? "", style);

    },

    render: function () {
        if (!this.state.appConfigLoaded) {
            return <SkilltronUI.util.LoadingMask shown={true} />;
        }
        return (
            <PerformanceMetricTracker>
                <Provider store={store}>
                    {this.renderCurrentRoute()}
                </Provider>
            </PerformanceMetricTracker>
        )
    },

    notFound: function (path) {
        return <div className="not-found">Page Not Found - Please check your browser address bar</div>;
    },

    // Component utility methods
    checkModalMessageAndRender: function (componentToRender, renderConfig) {
        this.allowAnonymousUIAccess = true;

        renderConfig = renderConfig || {};
        var isMobileOrTabletPortrait = (Heuristix.support.isMobilePhone() || Heuristix.support.isTablet());
        var appOnlyConfig = LogoLoader.getLogoConfig().appOnlyConfig;
        if (renderConfig.bypassAppOnlyDisplay !== true && isMobileOrTabletPortrait && appOnlyConfig) {
            return <SkilltronUI.view.AppOnlyWarningView ctrCls="mobile-landing-page" />
        } else {
            var userAlert = this.getUserAlert();
            return (<div className="position-relative">
                {componentToRender}
                {userAlert}
            </div>)
        }
    },

    isTopBarWithoutBanner: function (config) {
        return config.includeScrollExperience && !config.noTopBar && !config.includeBanner;
    },

    checkAndRenderAdminView: function (toRenderAdminView) {
        var me = this,
            adminView = <SkilltronUI.util.LoadingMask shown={true} text={S.getLocaleText("appContainer.authentication")}
                key="admin-authentication" />;
        if (this.state.isAdminAuthenticatedUser) {
            adminView = toRenderAdminView;
        } else if (!this.isAdminAuthTriggered) {
            Skilltron.app.StaticDataHelper.checkAuthenticatedAdminUser().then(function () {
                me.setState({
                    isAdminAuthenticatedUser: true
                })
            });
            /*
                * Since checkAuthenticatedAdminUser method would not return if un-authorized(401).
                * Used instance class variable 'isAdminAuthTriggered' to check if checkAuthenticatedAdminUser is triggered or not
                * And if it is true, no need to call checkAuthenticatedAdminUser method again
             */
            this.isAdminAuthTriggered = true;
            setTimeout(function () {
                Skilltron.app.AppHelper.hideLoadingMask()
            }, 2000);
        } else {
            // do nothing
        }
        return adminView;
    },

    checkUserAndNavigate: function (navigationUrl, renderConfig) {
        this.allowAnonymousUIAccess = false;

        var isMobileOrTabletPortrait = (Heuristix.support.isMobilePhone() || Heuristix.support.isTablet());
        var appOnlyConfig = LogoLoader.getLogoConfig().appOnlyConfig;
        if (renderConfig.bypassAppOnlyDisplay !== true && isMobileOrTabletPortrait && appOnlyConfig) {
            return <SkilltronUI.view.AppOnlyWarningView ctrCls="mobile-landing-page" />;
        } else {
            renderConfig = renderConfig || {};
            if (!this.state.appConfigLoaded) {
                return <SkilltronUI.util.LoadingMask shown={true} key="step1" />;
            } else if (this.state.retrievingUser) {
                return <SkilltronUI.util.LoadingMask shown={true} text={S.getLocaleText("appContainer.authentication")}
                    key="step2" />;
            } else if (!this.state.appUser) { // After retrieving appUser is null, means that auth is required
                return this.checkSSOConfigurationAndNavigate(renderConfig);
            } else {
                let separator = '?';
                if (navigationUrl.indexOf('?') > -1) {
                    separator = '&'
                }
                window.location.href = "{0}{1}token={2}&apiUrl={3}".format(navigationUrl, separator, encodeURIComponent(Skilltron.app.StaticDataHelper.getDataFromCache("accessToken")), encodeURIComponent(Skilltron.app.AppHelper.getAnalyticsDotNet5MicroServiceAPIUrl("")));
            }
        }
    },
    checkAndRenderOnBoardingView:function(){
        if(this.state.showOnboardingView){
            if(this.state.appUser.isLxpGrowthClient() || this.state.appUser.isLegacyStyleLxpOnboarding()){
                return  <SkilltronUI.util.LocalizedOverlay ctrCls={"full-app-overlay"}>
                <SkilltronUI.view.onboarding.GrowthUserOnboarding user={this.state.appUser}
                    ctrCls="v-span-viewport-below-top-bar gr-full-width learner-onboarding-view"
                    onClose={this.handleGrowthOnboardingView}
                    onUserImageUpdate={this.handleUserImageOrStyleUpdation}
                />
            </SkilltronUI.util.LocalizedOverlay>;
            } else if(this.state.appUser.isLxpEssentialsClient()){
                Skilltron.app.AppHelper.navigateToUrl("/l/onboarding");
            }
        }
        return null;
    },
    checkUserAndRender: function (componentToRender, renderConfig) {
        this.allowAnonymousUIAccess = false;
        var requestedPath = Skilltron.app.AppHelper.getCurrentHashPath();
        var userContext = this.determineUserContextForUserBasedOnPath(this.state.appUser, requestedPath)

        if(this.state.userContext !== userContext && this.state.appUser)
             this.changeUserContext(userContext, true);

        var isMobileOrTabletPortrait = (Heuristix.support.isMobilePhone() || Heuristix.support.isTablet());
        var appOnlyConfig = LogoLoader.getLogoConfig().appOnlyConfig;
        var toRender;
        if (renderConfig.bypassAppOnlyDisplay !== true && isMobileOrTabletPortrait && appOnlyConfig) {
            toRender = <SkilltronUI.view.AppOnlyWarningView ctrCls="mobile-landing-page" />;
        } else {
            renderConfig = renderConfig || {};
            if (!this.state.appConfigLoaded) {
                return <SkilltronUI.util.LoadingMask shown={true} key="step1" />;
            } else if (this.state.retrievingUser) {
                toRender =
                    <SkilltronUI.util.LoadingMask shown={true} text={S.getLocaleText("appContainer.authentication")}
                        key="step2" />;
            } else if (!this.state.appUser) { // After retrieving appUser is null, means that auth is required
                return this.checkSSOConfigurationAndNavigate(renderConfig);
            } else {
                const isUserCurrentlyOnSearchV2Screen = this.state.appUser?.isCerebroSearchEnabled() && Skilltron.app.AppHelper.getCurrentHashPath().includes('searchV2')
                var canShowUniversalFeedback = (!Heuristix.support.isMobilePhone() && this.state.appUser.isUniversalFeedbackEnabled(this.state.userContext)) && !isUserCurrentlyOnSearchV2Screen;
                var isInApiMode = Skilltron.app.AppHelper.isInApiMode();
                var bodyElems = "", scrollExperienceCls = "", paymentAlert = "";
                var banners = this.state.appUser.getApplicableBannersForCurrentUser(); // Filter the banners by targetAudience
                var logoConfig = LogoLoader.getLogoConfig();
                var toShowConfigLanguage = false;
                if (logoConfig && logoConfig.languages && logoConfig.languages.length > 0) {
                    var userPreferredLanguage = this.state.appUser.userPreferredLanguage;
                    if (!logoConfig.languages.includes(userPreferredLanguage)) {
                        toShowConfigLanguage = true;
                    }
                }
                if(toShowConfigLanguage && this.state.appUser.isChatStyleLxpOnboarding() && Skilltron.model.User.isLearner(this.state.userContext)){
                    toShowConfigLanguage = false;
                }
                if (renderConfig.includeScrollExperience || renderConfig.noTopBar) {
                    var rootCls = "";
                    if (renderConfig.noTopBar) {
                        rootCls = "no-top-bar";
                    } else if (banners.length === 0) {
                        rootCls = "without-banner";
                    } else {
                        // do nothing
                    }
                    bodyElems = (
                        <Scrollbars isRenderingMainScrollbar={true} ref={this.setRootScrollBarRef} id="body-without-nav"
                            onScrollFrame={this.updateNavbarPosition}
                            key={renderConfig.componentKey ? renderConfig.componentKey : Skilltron.app.AppHelper.getCurrentHashPath()}
                            className={"body-without-nav {0} ".format(rootCls)}
                            onScroll={this.fireLandingPageScrollForLearner}>
                            <div
                                className={"full-height {0}".format(this.isTopBarWithoutBanner(renderConfig) ? "nav-with-scroll-experience" : "")}>
                                {componentToRender}
                            </div>
                        </Scrollbars>
                    );
                    scrollExperienceCls = "scroll-experience-cls";
                } else {
                    bodyElems = componentToRender;
                    scrollExperienceCls = ""
                }

                if (renderConfig && renderConfig.appView && renderConfig.appView === Skilltron.app.AppHelper.AppViews.ADMINISTRATION) {
                    bodyElems = this.checkAndRenderAdminView(componentToRender);
                    paymentAlert = (this.state.paymentAlertEnabled && this.state.isShowPaymentDueWarning) ? this.displayPaymentAlert() : "";
                }
                var topBarKey = "top-bar-{0}".format(this.state.userContext);

                // Set client-segment CSS
                var ctrCls = [this.state.appUser.dbPointer.toLowerCase()];
                var isBannerBg = renderConfig.includeBanner === true && banners.length > 0 && this.state.bodyDomPosition < 100;
                ctrCls.push(this.state.appUser.getClientSegmentCls() || "");
                ctrCls.push(this.state.impersonatingUserContext ? "is-impersonated" : "");
                ctrCls.push(isInApiMode ? "api-mode" : "");
                ctrCls.push(Heuristix.BrowserDetect.isIE() ? "IE-support" : "");
                ctrCls.push(Heuristix.BrowserDetect.isChrome() ? (this.getChromeVersion() === 56 ? 'chrome-56-support' : '') : ""); // chrome ver. 56 support class
                ctrCls.push(this.isEdge() ? (this.getEdgeVersion() < 17 ? "edge-support" : "") : ""); // For Edge version < 17 support class
                ctrCls.push(isBannerBg ? "with-banner" : "");
                ctrCls.push(this.state.appUser.isRestrictedAdminUser() ? "restricted-admin-user" : "");
                toRender = (
                    <div className={"app-content-container position-relative " + ctrCls.join(" ")} key={topBarKey}>
                        <SkilltronUI.CollapsibleTopBar appView={renderConfig.appView}
                            userContext={this.state.userContext}
                            onUserContextChange={this.checkAndShowLoginSignature}
                            onUserLoggedOut={this.executeLoginCleanup}
                            onHome={this.goToHome}
                            isBannerBg={isBannerBg}
                            searchText={renderConfig.searchText}
                            skillIdFilter={renderConfig.skillIdFilter}
                            ctrCls={"{0} {1} ".format((renderConfig.includeScrollExperience ? (renderConfig.noTopBar ? "hide" : "") : ""), scrollExperienceCls)}
                            user={this.state.appUser}
                            selectedDefaultFilters={renderConfig.selectedDefaultFilters}
                            toRenderAsLearnerSearchWidget={renderConfig.toRenderAsLearnerSearchWidget === true}
                            isLearnerLandingPage={renderConfig.isLearnerLandingPage === true}
                            notificationCount="10"
                            onUpdateLanguage={this.showLanguageChangePopup}
                            newSearchMetaData={renderConfig.newSearchMetaData}
                        />
                        {bodyElems}
                        {paymentAlert}
                        {this.getClassMinimizeButton()}
                        {this.getUserAlert()}
                        {this.renderToast()}
                        {this.renderDialogBox()}
                        {this.checkAndRenderSurveyForm(renderConfig)}
                        {this.checkAndRenderFeaturesWalkThrough()}
                        {this.getExportLoadingPopUp()}
                        {((this.state.appUser.userPreferredLanguage === "" && this.state.appUser.toCapturePreferredLanguage() && ((!this.state.appUser.isChatStyleLxpOnboarding() && Skilltron.model.User.isLearner(this.state.userContext)) || !Skilltron.model.User.isLearner(this.state.userContext))) || (this.state.showLanguagePopup) || toShowConfigLanguage) &&
                            <SkilltronUI.view.LanguageSelectionView user={this.state.appUser}
                                closable={this.state.showCloseIcon}
                                closeLanguagePopup={this.closeLanguagePopup}
                            />
                        }
                        {this.checkAndRenderOnBoardingView()}
                        {this.checkAndRenderESignWeb()}
                        <SkilltronUI.view.live.ClassroomGameinarSession
                            ref={this.setClassroomGameinarSessionRef}
                            userContext={this.state.userContext}
                            user={this.state.appUser}
                        />
                        <GameinarMinimizeButton onButtonMicClick={this.handleButtonClick} user={this.state.appUser} />
                        {(canShowUniversalFeedback || Skilltron.app.AppHelper.isChatEnabled(this.state.appUser)) &&
                            <SupportFloatingActionButtonWithMenu
                                canShowUniversalFeedback={canShowUniversalFeedback}
                                canShowChatBot={Skilltron.app.AppHelper.isChatEnabled(this.state.appUser)}
                                user={this.state.appUser}
                                userContext={this.state.userContext}
                            />
                        }
                        <InactivityTracker currContext={this.state.userContext} userName={this.state.appUser.userName} />
                        <ImpersonatedUserTimer />
                        <GameinarSpeechTranslation />
                    </div>);

                var requestedPath = Skilltron.app.AppHelper.getCurrentHashPath();

                if (requestedPath && requestedPath !== "/") {
                    var userContext = this.determineUserContextForUserBasedOnPath(this.state.appUser, requestedPath),
                        isUserAuthorized = this.state.appUser.allowedContexts?.includes(userContext),
                        accessType = Skilltron.app.AppHelper.getLocaleText('common.administrator');

                    if (userContext === Skilltron.app.AppHelper.UserContexts.LEARNER) accessType = Skilltron.app.AppHelper.getLocaleText('common.learner');
                    else if (userContext === Skilltron.app.AppHelper.UserContexts.SKILLMASTER) accessType = Skilltron.app.AppHelper.getLocaleText('common.skillMaster');
                    else if (userContext === Skilltron.app.AppHelper.UserContexts.ADMINISTRATOR) accessType = Skilltron.app.AppHelper.getLocaleText('common.administrator');

                    if (!isUserAuthorized) {
                        toRender = <SkilltronUI.view.UnauthorizedResourceAccessView user={this.state.appUser}
                            accessType={accessType} />;
                    }
                }
            }
        }
        return toRender;
    },

    isLoginViewEnabled: function (componentToRender, renderConfig) {
        let skipLoginPage = this.canHideLoginFormWithSingleSsoConfig() && LogoLoader.getLogoConfig().skipLoginPage;
        if (skipLoginPage)
            return this.checkSSOConfigurationAndNavigate(renderConfig);
        else
            return componentToRender;
    },

    handleButtonClick: function () {
        return this.classroomGameinarSessionRef?.getWrappedInstance().state.handleItemClick();
    },

    fireLandingPageScrollForLearner: function () {
        if (Skilltron.model.User.isLearner(this.state.userContext)) {
            var scrollbar = this.rootScrollbarRef || null;
            Heuristix.appEvents.fire("corporateflow:learnerLandingScroll", scrollbar);
        }
    },

    getExportLoadingPopUp: function () {
        var toRender = "";
        if (this.state.toShowOperationProgress) {
            toRender = (<div className={"export-loading-wrapper"}>
                <div className={"export-text"}>{this.state.operationMessage}</div>
                <div className={"progress"}>
                    <div className={"progress-bar progress-bar-success progress-bar-striped active"} />
                </div>
            </div>);
        }
        return toRender;
    },

    getChromeVersion: function () {
        var pieces = navigator.userAgent.match(/Chrom(?:e|ium)\/([0-9]+)\.([0-9]+)\.([0-9]+)\.([0-9]+)/);
        if (pieces == null || pieces.length !== 5) {
            return undefined;
        }
        pieces = pieces.map(function (piece) {
            return parseInt(piece, 10);
        });

        return pieces[1];
    },

    isEdge: function () {
        var browser = Detect._detect(navigator.userAgent).name;
        if (browser === 'Microsoft Edge') {
            return true;
        } else {
            return false;
        }
    },

    getEdgeVersion: function () {
        return Detect._detect(navigator.userAgent).version;
    },

    showliveClassMinimizeButton: function () {
        return (this.state.appUser.toOpenLiveClassInIframe() && Skilltron.model.User.isLearner(this.state.userContext));
    },

    minimizeLiveClass: function () {
        if (this.showliveClassMinimizeButton()) {
            Skilltron.view.LiveClassOperations.switchToActivity("minimize");
            this.setState({
                liveClassMinimizeState: true
            });
        }
    },

    setLiveClassState: function (data) {
        if (this.showliveClassMinimizeButton()) {
            this.setState({
                showMinimizeButton: data.loginState
            })
        }
    },

    maximizeLiveClass: function () {
        if (this.showliveClassMinimizeButton()) {
            Skilltron.view.LiveClassOperations.switchToLiveClass();
            this.setState({
                liveClassMinimizeState: false
            });
        }
    },

    resetNavBarState: function () {
        if (this.state.appUser && typeof this.state.appUser.isK12Segment === "function") {
            var isCorpLearner = !this.state.appUser.isK12Segment() && Skilltron.model.User.isLearner(this.state.userContext);
            if (isCorpLearner) {
                this.navbarCtrCls = "";
            }
        }
    },

    updateNavbarPosition: function (scrollConfig) {
        if (scrollConfig.scrollTop > 0 && scrollConfig.scrollTop > this.scrollTop && this.navbarCtrCls === "") {
            var headerEl = document.querySelector(".top-bar-container.new-top-bar");
            if (headerEl && !headerEl.classList.contains("collapsed-navbar")) {
                headerEl.classList.add("collapsed-navbar");
            }
            this.navbarCtrCls = "collapsed-navbar";
        }

        if (scrollConfig.top < 1 && scrollConfig.scrollTop < this.scrollTop && this.navbarCtrCls === "collapsed-navbar") {
            var headerEl = document.querySelector(".top-bar-container.new-top-bar");
            if (headerEl && headerEl.classList.contains("collapsed-navbar")) {
                headerEl.classList.remove("collapsed-navbar");
            }
            this.navbarCtrCls = "";
        }

        this.setState({
            bodyDomPosition: scrollConfig.scrollTop
        });

        this.scrollTop = scrollConfig.scrollTop;
    },

    getClassMinimizeButton: function () {
        var switchToActivityButton = "";
        if (this.showliveClassMinimizeButton() && this.state.showMinimizeButton) {//move to separate method and call it in render
            if (this.state.liveClassMinimizeState) {
                switchToActivityButton = (<AppButton buttonLabel="common.switchToLiveClass"
                    buttonCls="text-uppercase switch"
                    clickHandler={this.maximizeLiveClass} />);
            } else {
                switchToActivityButton = (<AppButton buttonLabel="common.minimize"
                    buttonCls="text-uppercase switch"
                    clickHandler={this.minimizeLiveClass} />);
            }
        }
        return switchToActivityButton;
    },

    goToHome: function (unImpersonateUser) {
        if (unImpersonateUser === true && this.state.impersonatingUserContext) {
            var me = this, homeUrlForImpersonatingUserContext =
                this.state.appUser.getStartPageForUser(this.state.impersonatingUserContext, true);

            // trigger server-side call to unimpersonate
            console.log("Unimpersonating now...");
            var unImpersonateCall = new Heuristix.AjaxCaller({
                serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/user/unImpersonateUser"),
                callType: Heuristix.AjaxCaller.MethodTypes.GET,
                callback: function (responseText) {
                    var result = JSON.parse(responseText);
                    if (result) {
                        me.setState({
                            userContext: me.state.impersonatingUserContext,
                            impersonatingUserContext: null
                        }, function () {
                            Skilltron.app.AppHelper.navigateToUrl(homeUrlForImpersonatingUserContext);
                        });
                    }
                }
            });
            unImpersonateCall.submitRequest();
            return;
        }

        var homeUrl = this.state.appUser.getStartPageForUser(this.state.userContext, true);
        Skilltron.app.AppHelper.navigateToUrl(homeUrl);
    },

    getUserAlert: function () {
        var toRender = "";

        if (typeof this.state.modalMessage === "object") {
            toRender = this.state.modalMessage;
        } else if (!this.state.modalMessage || !this.state.modalMessage.length) {
            toRender = "";
        } else {
            toRender = (
                <SkilltronUI.util.LocalizedOverlay ctrCls={"full-app-overlay"}>
                    <SkilltronUI.util.CorporateUserConfirmationAlert
                        messageText={this.state.modalMessage}
                        yesButtonText={this.state.displayNoButton ? "common.confirmButton" : "common.okayButton"}
                        noButtonText={this.state.displayNoButton ? "common.cancelButton" : "common.noButton"}
                        displayNoButton={this.state.displayNoButton}
                        onCancel={this.onCancelUserAlert}
                        onSubmit={this.hideUserAlert}>
                    </SkilltronUI.util.CorporateUserConfirmationAlert>
                </SkilltronUI.util.LocalizedOverlay>);
        }
        return toRender;
    },

    renderDialogBox: function () {
        const { dialogBoxConfig } = this.state;
        if(!dialogBoxConfig) {
            return null;
        }
        return (
            <DisprzDialogBox
                bodyCtrCls="dialogbox"
                uniqueId={1697720513621}
                {...dialogBoxConfig}
                onCloseButtonClick={() =>this.hideDialogBox(dialogBoxConfig.onCloseButtonClick)}
                onDismissDialogBox={() =>this.hideDialogBox(dialogBoxConfig.onDismissDialogBox)}
            />
        );
    },

    renderToast: function () {
        if (this.state.showToast) {
            return (
                <Toast
                    toastId={new Date().valueOf()}
                    message={this.state.toastText}
                    type={this.state.toastType}
                    onClose={this.hideToast}
                    {...this.state.toastProps}
                />)
        }
    },

    logoutGuestUser: function () {
        Skilltron.app.LiveSessionsHelper.unbind("liveclass:started", Skilltron.app.LiveSessionsHelper.renderClassAlert);
        this.updateSessionInformation(true, function () {
            Skilltron.app.AppHelper.navigateToUrl("/guest/thankyou");
        });
    },

    executeLoginCleanup: function (isLoggedOut, callback, isUnAuthorized) {
        Skilltron.app.LiveSessionsHelper.unbind("liveclass:started", Skilltron.app.LiveSessionsHelper.renderClassAlert);
        var me = this;
        this.updateSessionInformation(isLoggedOut, function () {
            me.setState({
                appUser: null,
                userContext: null,
                pendingSurveys: [],
                canAutoNavigateToSsoSignInPageDuringInitialLoad: false,
                isAdminAuthenticatedUser: false, // Will check and update when user try to access admin screens,
                showESignaturePopUp: false,
                userLoginESignatureConfig:[] //resetting login e-signature config
            }, function () {
                this.isAdminAuthTriggered = false; // will check and update once admin authentication method 'checkAuthenticatedAdminUser' is triggered
                this.showWalkThrough = true;
            });
            if (callback) {
                callback.call(me);
            }
            if (window.fcWidget) {
                window.fcWidget.destroy();
            }
            sessionStorage.clear();
            Skilltron.app.AppHelper.clearHistory(null, true);
            Skilltron.app.AppHelper.clearPrevHistory(null, true);
            Skilltron.app.StaticDataHelper.clearAll();
            Skilltron.app.SearchHelper.clearAllCache();
            // TODO: Navigate to "!#/" to "/";
        }, isUnAuthorized);
    },

    clearPersonalizedSkillsApiCache: function () {
        Skilltron.app.StaticDataHelper.clearCacheForPersonalisedSkills({
            userName: this.state.appUser.userName,
            loggingEnabled: this.state.appUser.isLoggingEnabled(),
            logSender: "MyPersonalisedSkillsListing",
            dbPointer: this.state.appUser.dbPointer,
            includeAssessmentDetails: this.state.appUser.isLxpProClient() || this.state.appUser.isSkillAssessmentsEnabled(),
            excludeNonDisprzSkills: !!this.state.appUser.getPersonalisedSkillsWidgetConfig()?.excludeNonDisprzSkills,
            includeUserRoleInfo: this.state.appUser.isLxpProClient() && !!this.state.appUser.getPersonalisedSkillsWidgetConfig()?.showRoleTile
        });
        Skilltron.app.StaticDataHelper.clearCacheForHomePageAnalyticsSummaryForLearner({
            userName: this.state.appUser.userName,
            dbPointer: this.state.appUser.dbPointer,
            noPeriodicExpiry: true
        });
    },

    updateSessionInformation: function (isLoggedOut, callback, isUnAuthorized) {
        isLoggedOut = isLoggedOut || false;
        callback = callback || Utils.emptyFn;

        if (isLoggedOut === true) {
            Skilltron.app.StaticDataHelper.clearAll(); // Clearing any data so that it can all be refetched on login
            Skilltron.app.AppHelper.showLoadingMask({ text: S.getLocaleText("appContainer.signOutInProgress") });
        }
        var lastLoggedinMode = this.state.impersonatingUserContext || this.state.userContext;
        var _toPerformAfterLoggedOut = function () {
            if (isLoggedOut === true) {
                Skilltron.app.AppHelper.hideLoadingMask();
                Skilltron.app.AppHelper.destroyIntercom();
            }
            callback.call();
        }
        if (lastLoggedinMode && !isUnAuthorized) {
            var sessionUpdateOperation = new Heuristix.AjaxCaller({
                serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/system/updateUserSession"),
                suppressEvents: true,
                parameterString: JSON.stringify({
                    lastLoggedinMode: this.state.impersonatingUserContext || this.state.userContext,
                    isLoggedOut: isLoggedOut
                }),
                callback: function (data) {
                    _toPerformAfterLoggedOut();
                }
            });
            sessionUpdateOperation.submitRequest();
        } else {
            // To address the issue of delayed state update for showLoadingMask, we're introducing a 3-second time delay.
            setTimeout(() => _toPerformAfterLoggedOut(), 3000);
        }
    },

    initializeFroalaEditorKey: function () {
        Skilltron.app.StaticDataHelper.getFroalaKey().then((key) => {
            Skilltron.app.AppHelper.setFroalaEditorKey(key);
        }).catch((error) => {
            console.warn("Error while fetching froala key", error);
        });
    },

    initializeUserSessionTracker: function () {
        console.log("Initializing the Session Timer");
        this._userSessionTimer = new Heuristix.PeriodicActionTimer({
            periodicAction: this.updateSessionInformation,
            scope: this,
            actionInterval: 120
        });
        this._userSessionTimer.start();
    },

    getUpdatedPendingSurveys: function (pendingSurveys) {
        var surveys = sessionStorage.getItem('submittedSurveys');
        var updatedPendingSurveys = surveys ? JSON.parse(surveys) : [];
        pendingSurveys = pendingSurveys?.filter((item) => !updatedPendingSurveys.includes(item.surveyId));
        return pendingSurveys;
    },

    setAppUser: function (authenticatedUser) {
        var requestedPath = Skilltron.app.AppHelper.getUserRequestedPathFromLocal(),
            lastLogoutTime = Skilltron.app.AppHelper.getLastLogoutTimeFromLocal(),
            lastLogoutUser = Skilltron.app.AppHelper.getLastLogoutUserFromLocal(),
            userContextToSet = this.determineUserContextForUserBasedOnPath(authenticatedUser, requestedPath);
        var updatedPendingSurveys = [];
        updatedPendingSurveys = this.getUpdatedPendingSurveys(authenticatedUser?.pendingSurveys)
        authenticatedUser.pendingSurveys = updatedPendingSurveys;
        this.setState({
            retrievingUser: false,
            appUser: authenticatedUser,
            userContext: userContextToSet,
            showESignaturePopUp: true,
            userLoginESignatureConfig: (!this.state.userLoginESignatureConfig ||this.state.appUser || this.state.userLoginESignatureConfig.length === 0) ?authenticatedUser.userLoginESignatureConfig:this.getFilteredUserLoginSignatureConfig(null)    
        }, function () {
            if(lastLogoutTime && requestedPath){
                const isWithin24Hours = Skilltron.app.AppHelper.isWithin24Hours(lastLogoutTime);
                const isMatchedWithAllowedPaths = Skilltron.app.AppHelper.isMatchedWithAllowedPaths(requestedPath); 
                Skilltron.app.AppHelper.clearUserLogoutDetails();
               
                 if(lastLogoutUser == this.state.appUser.userName && isWithin24Hours && isMatchedWithAllowedPaths){
                    Skilltron.app.AppHelper.navigateToUrl(requestedPath);
                }
                else{
                    var pathToNavigate = authenticatedUser.getStartPageForUser(null, true);
                    Skilltron.app.AppHelper.navigateToUrl(pathToNavigate, true);
                }
            }
            else if (requestedPath) {
                Skilltron.app.AppHelper.removeUserRequestedPathFromLocal();
                Skilltron.app.AppHelper.navigateToUrl(requestedPath);
            } 
            else {
                var pathToNavigate = authenticatedUser.getStartPageForUser(null, true);
                Skilltron.app.AppHelper.navigateToUrl(pathToNavigate, true);
            }
        

            this.checkAndInitializeLiveSessionConfiguration();
            if (this.state.appUser?.isCerebroSearchEnabled()) {
                LogoLoader.getSearchV2();
            }
            this.checkAndInitializeCalendarApi();
            Skilltron.app.AppHelper.initializeIntercom(authenticatedUser);
        });
        //this.initializeUserSessionTracker();
        this.initializeFroalaEditorKey();

        this.initializeUserSessionTracker();
    },

    onNotificationClick(notification) {
        const successCallback = () => {
            if (notification.eventType === Skilltron.model.notification.NotificationEntity.EventTypes.ASSIGNMENT_SUBMITTED) {
                setTimeout(() => {
                    const widgetToScroll = document.getElementById("pendingEvaluations");
                    Skilltron.app.AppHelper.autoScrollToWidget(widgetToScroll);
                }, 2000)
            }
        }
        this.setUserContextAndNavigate(notification.desiredUserContext, notification.getActionUrl(), successCallback);
    },

    navigateToTrainerModuleScreen(targetUserContext, targetUrl, successCallback = Utils.emptyFn, openInNewTab = false) {
        this.setUserContextAndNavigate(targetUserContext, targetUrl, successCallback, openInNewTab);
    },

    setUserContextAndNavigate(targetUserContext, targetUrl, successCallback = Utils.emptyFn, openInNewTab = false) {
        if (this.state.userContext !== targetUserContext) {
            this.setState({
                userContext: targetUserContext
            }, () => {
                openInNewTab ? window.open("{0}/#!{1}".format(window.location.origin, targetUrl)) : Skilltron.app.AppHelper.navigateToUrl(targetUrl);
                successCallback();
            })
        } else {
            openInNewTab ? window.open("{0}/#!{1}".format(window.location.origin, targetUrl)) : Skilltron.app.AppHelper.navigateToUrl(targetUrl);
        }
    },

    checkAndInitializeCalendarApi: function () {
        var me = this;
        Skilltron.app.StaticDataHelper.getMOOCPartners().then(function (allMoocPartners) {
            if (allMoocPartners.length > 0) {
                var gMeetProvider = allMoocPartners.find(function (partner) {
                    return partner.partnerId === Skilltron.model.MOOCPartners.Partners.GMEET;
                });
                var gameinarProvider = allMoocPartners.find(function (partner) {
                    return partner.partnerId === Skilltron.model.MOOCPartners.Partners.DISPRZ_LIVE_V2;
                });
                var liveProvider = allMoocPartners.filter(function (partner) {
                    return partner.partnerId >=50000 && partner.partnerId  <=50010;//Live provider series
                });
                me.setState({
                    isGameinarEnabled: gameinarProvider ? true : false,
                    haveLiveProvider : liveProvider.length>0 ? true : false
                });
                if (gMeetProvider) {
                    Skilltron.app.AppHelper.loadGoogleCalendarApi();
                }
            }
        });
    },

    checkAndInitializeLiveSessionConfiguration: function () {
        if (!this.state.appUser || !this.state.appUser.isLiveFeatureEnabled()) {
            return;
        }
        var me = this;
        if (this.state.appUser.isK12Segment()) {
            if (Skilltron.model.User.isTeacher(this.state.userContext)) {
                var getLiveSessionConfigOperationForTeacher = new Heuristix.AjaxCaller({
                    serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/user/getLiveSessionConfigForTeacher"),
                    callType: Heuristix.AjaxCaller.MethodTypes.GET,
                    callback: function (responseText) {
                        var liveSessionConfig = JSON.parse(responseText);
                        liveSessionConfig.userContext = me.state.userContext;
                        if(me.state.isGameinarEnabled){
                            Skilltron.app.LiveSessionsHelper.init(liveSessionConfig, me.state.appUser);
                        }
                        Skilltron.app.AppHelper.fire("appflow:userSignedInAndReady", me.state.appUser);
                    }
                });
                getLiveSessionConfigOperationForTeacher.submitRequest();
            } else if (Skilltron.model.User.isLearner(this.state.userContext)) {
                if (this.state.appUser.toOpenLiveClassInIframe()) {
                    Skilltron.app.AppHelper.bind("eduflow:liveClassStarted", this.setLiveClassState, this);
                    Skilltron.app.AppHelper.bind("eduflow:liveClassEnded", this.setLiveClassState, this);
                    Skilltron.app.AppHelper.bind("eduflow:activityOpened", this.minimizeLiveClass, this);
                    Skilltron.app.AppHelper.bind("eduflow:activityClosed", this.maximizeLiveClass, this);
                }
                Skilltron.app.LiveSessionsHelper.bind("liveclass:feedbackLaunched", this.updatePendingSurveys, this);
                var getLiveSessionConfigOperation = new Heuristix.AjaxCaller({
                    serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/user/getLiveSessionConfigForStudent"),
                    callType: Heuristix.AjaxCaller.MethodTypes.GET,
                    suppressEvents: true,
                    callback: function (responseText) {
                        var liveSessionConfig = JSON.parse(responseText);
                        liveSessionConfig.userContext = me.state.userContext;
                        if(me.state.isGameinarEnabled){
                            Skilltron.app.LiveSessionsHelper.init(liveSessionConfig, me.state.appUser);
                        }
                        Skilltron.app.AppHelper.fire("appflow:userSignedInAndReady", me.state.appUser);
                    }
                });
                getLiveSessionConfigOperation.submitRequest();
            }
        } else { // if corporate
            if (Skilltron.model.User.isLearner(this.state.userContext) || Skilltron.model.User.isTeacher(this.state.userContext)) {
                var getLiveClassConfigOperation = new Heuristix.AjaxCaller({
                    serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/getLiveModuleConfig"),
                    callType: Heuristix.AjaxCaller.MethodTypes.GET,
                    callback: function (responseText) {
                        var liveSessionConfig = JSON.parse(responseText);
                        liveSessionConfig.isCorporate = true;
                        liveSessionConfig.userContext = me.state.userContext;
                        if(me.state.isGameinarEnabled){
                            Skilltron.app.LiveSessionsHelper.init(liveSessionConfig, me.state.appUser);
                        }
                        Skilltron.app.AppHelper.fire("appflow:userSignedInAndReady", me.state.appUser);
                    }
                });
                getLiveClassConfigOperation.submitRequest();
                if (this.state.appUser.isGuest()) {
                    Skilltron.app.AppHelper.bind("corporateflow:guestuserLoggedout", this.logoutGuestUser, this, { fireOnce: true })
                }
                Skilltron.app.LiveSessionsHelper.bind("liveclass:surveyLaunched", this.getSurveyDetail, this);
            }
        }
    },

    changeUserContext: function (newUserContext, ignoreRedirection = false) {
        if (this.state.userContext === newUserContext) {
            return;
        }

        var newLandingUrl = this.state.appUser.getStartPageForUser(newUserContext, true),
            currentUrl = Skilltron.app.AppHelper.getCurrentHashPath();
        this.showWalkThrough = true;
        if (currentUrl.indexOf(newLandingUrl) !== 0 && ignoreRedirection === false) {
            /* Developer Note: Below code flow needs to do two things:
             * - Set the newUserContext on the component state
             * - Navigate to a different URL
             * Both these will trigger a re-render as a result of setState, but we want
             * to trigger the render-cycle only once at the end of both the operations,
             * since that is when the render logic will use the newUserContext correctly
             * under the new URL. In order to achieve this, this.state is being mutated
             * as an interim fix. A better solution would be to implement additional logic
             * inside shouldComponentUpdate().
             */
            this.state.userContext = newUserContext; // FIXME: Done for the sake context change to happen in tandem with url change
            Skilltron.app.AppHelper.navigateToUrl(newLandingUrl); // THIS WILL CALL SETSTATE AND HENCE RE-RENDER
            setTimeout(function () {
                this.updateSessionInformation();
            }.bind(this), 1000); // Defer this update, since the new URL routing will need AJAX bandwidth
        } else {
            this.setState({
                userContext: newUserContext
            }, this.updateSessionInformation);
        }
        Skilltron.app.AppHelper.setModuleSearchResultsInfo(null); // Setting it to null to not affecting Search result of newUserContext
    },

    impersonateUserAndContext: function (impersonatingContext, contextToImpersonateAs, userToImpersonate) {
        this.setState({
            impersonatingUserContext: impersonatingContext
        }, function () {
            this.changeUserContext(contextToImpersonateAs);
        });
    },

    // If newUrl corresponds to a different User Context than what's on the state, then
    // update the state accly
    /*checkAndChangeUserContextOnUrlChange: function (state, newUrl) {
     // Find out if newUrl is a startPage for the user's contexts
     var userStartPageUrls = [], userContexts = [], userContext;
     for (var u in Skilltron.app.AppHelper.UserContexts) {
     userContext = Skilltron.app.AppHelper.UserContexts[u];
     userContexts.push(userContext);
     userStartPageUrls.push(state.appUser.getStartPageForUser(userContext));
     }

     var position = userStartPageUrls.indexOf(newUrl);
     if (position === -1) { // If not in the list, just return to allow the url change to proceed as-is
     return;
     }

     // Find the userContext corresponding to the newUrl and compare with the current userContext value
     var userContextForNewUrl = userContexts[position];
     if (userContextForNewUrl === state.userContext) { // If they are same, just return
     return;
     } else {
     /!* Developer Note: At this point the URL is about to change, triggering the
     * render-cycle. And we also need to update the user's context to userContextForNewUrl
     * for the render logic to be able to use that value correctly under the new URL. In
     * order to achieve this, this.state is being mutated as an alternate approach to
     * setState(), since the latter will trigger re-render which we want to avoid. A better
     * solution would be to implement additional logic inside shouldComponentUpdate().
     *!/
     state.userContext = userContextForNewUrl;
     }
     },*/

    updateAppUserWithLatestProfile: function (userProfileInfo) {
        var appUser = this.state.appUser;
        appUser.setFirstName(userProfileInfo.firstName);
        appUser.setLastName(userProfileInfo.lastName);
        appUser.setUserName(userProfileInfo.userName);
        appUser.setPassword(userProfileInfo.password);
        appUser.setEmail(userProfileInfo.email);
        appUser.setUserImage(userProfileInfo.userImage);
        this.setState({
            appUser: appUser
        });
    },

    showUserAlert: function (options) {
        options = options || {};
        this.setState({
            modalMessage: options.messageText || "Alert!!",
            modalMessageButtonHandler: options.okButtonClickHandler || null,
            displayNoButton: options.displayNoButton || false,
        }, function () {
            if (typeof options.onRender === "function") {
                options.onRender.call(this);
            }
        });
    },

    hideUserAlert: function () {
        let callback = null;
        if (typeof this.state.modalMessageButtonHandler === "function") {
            callback = this.state.modalMessageButtonHandler();
        }
        this.setState({
            modalMessage: null,
            modalMessageButtonHandler: null,
            displayNoButton: false
        }, () => {
            if (typeof callback === "function") {
                callback();
            }
        });
    },

    showDialogBox: function (config) {
        const dialogBoxConfig = {
            isVisible: true,
            canShowOkButton: true,
            canShowCloseButton: false,
            canShowHeaderCloseButton: false,
            ...config,
        };
        this.setState({
            dialogBoxConfig: dialogBoxConfig
        });
    },

    hideDialogBox: function(callback = null) {
        this.setState({
            dialogBoxConfig: null
        },() => {
            callback && callback();
        });
    },

    onCancelUserAlert() {
        this.setState({
            modalMessage: null,
            modalMessageButtonHandler: null,
            displayNoButton: false
        });
    },

    showPaymentAlert(options) {
        this.setState({
            paymentDueDate: options?.paymentDueDate || this.state.paymentDueDate,
            paymentAlertEnabled: options?.paymentAlertEnabled || this.state.paymentAlertEnabled,
            isShowPaymentDueWarning: options?.paymentAlertEnabled || this.state.paymentAlertEnabled,
        });
    },

    hidePaymentAlert() {
        this.setState({
            isShowPaymentDueWarning: false
        });
    },

    showToast: function (options) {
        this.setState({
            toastText: options.toastText,
            toastType: options?.toastType || Toast.Type.WARNING,
            showToast: true,
            toastProps: options
        });
    },

    hideToast: function () {
        this.setState({
            toastText: null,
            showToast: false,
            toastType: Toast.Type.WARNING,
            toastProps: null
        });
    },

    disableRightClick: function (e) {
        e.preventDefault();
    },

    setRootScrollBarRef: function (ref) {
        this.rootScrollbarRef = ref;
    },

    setClassroomGameinarSessionRef: function (ref) {
        this.classroomGameinarSessionRef = ref;
    },

    checkSSOConfigurationAndNavigate: function (renderConfig) {
        let logoConfig = LogoLoader.getLogoConfig();
        let canRedirectToSsoPage = this.canHideLoginFormWithSingleSsoConfig() && this.state.canAutoNavigateToSsoSignInPageDuringInitialLoad;
        if (canRedirectToSsoPage) {
            let requestedPath = location.hash.substring(2);
            if (requestedPath && requestedPath.length > 0)
                localStorage.setItem(Skilltron.app.AppHelper.BrowserStorageItems.USER_REQUESTED_PATH, requestedPath);
            let ssoButtonConfig = logoConfig.additionalSignInButtons[0];
            let signInHelper = new Skilltron.app.SignInProviderHelper(ssoButtonConfig);
            let ssoSignInHandler = signInHelper.getSignInHandler();
            ssoSignInHandler(null, ssoButtonConfig);
        } else
            return <SkilltronUI.view.UserUnauthorizedView requestedPath={location.hash.substring(2)}
                bypassAppOnlyDisplay={renderConfig.bypassAppOnlyDisplay} />;

    },

    canHideLoginFormWithSingleSsoConfig: function () {
        let logoConfig = LogoLoader.getLogoConfig();
        let hasSingleSsoConfig = logoConfig.additionalSignInButtons?.length === 1;
        return logoConfig.uiOptions_hideLoginForm && hasSingleSsoConfig;
    },

    getToRenderAsLearnerSearchWidget: function() {
        var toRenderAsLearnerSearchWidget = false;
        if (this.state.appUser) {
            var widgetOrdering =
                this.state.appUser.getLearnerLandingPageConfiguration()
                    .widgetsOrdering;
            var canShowLearnerSearch = widgetOrdering.contains("learnerSearch");
            toRenderAsLearnerSearchWidget =
                canShowLearnerSearch &&
                this.state.appUser.isWidgetIncludedOnLearnerLandingPage(
                    "learnerSearch"
                ) &&
                this.state.appUser.isNLPSearchEnabled();
        }
        return toRenderAsLearnerSearchWidget;
    },
    checkAndRenderESignWeb:function(){
        if(this.canShowLoginESignaturePopup()){
            const matchingSignature = this.state.userLoginESignatureConfig.find(x => x.userContext === this.state.userContext)
            return(  
                <SkilltronUI.util.LocalizedOverlay ctrCls={"full-app-overlay"}>
                    <ESignConsentForm
                     user={this.state.appUser}
                     userContext={this.state.userContext}
                    onCancel ={()=>Skilltron.app.AppHelper.fire("appflow:performLogout")}
                    onSubmit={ () => this.handleESignaturePopUp(false,matchingSignature.signatureId)}
                    viewType={"loginForm"}
                    signatureId={matchingSignature.signatureId}
                    />
               </SkilltronUI.util.LocalizedOverlay>
            );
        }
        return null;
    },
    checkAndShowLoginSignature:function(newUserContext){
        if(this.state.userLoginESignatureConfig?.some(x=>x.userContext===newUserContext))
        {
            this.setState({
                showESignaturePopUp: true
            },this.changeUserContext(newUserContext));
        }
        else{
            this.changeUserContext(newUserContext);
        }
    },
    canShowLoginESignaturePopup:function(){
        return this.state.showESignaturePopUp && this.state.userLoginESignatureConfig?.some(x=>x.userContext===this.state.userContext);
    },
    getFilteredUserLoginSignatureConfig:function(signatureId)
    {
        if (signatureId && this.state.appUser?.userLoginESignatureConfig) {
            return this.state.appUser.userLoginESignatureConfig?.filter(signature => signature.signatureId !== signatureId);
        }
        return this.state.appUser.userLoginESignatureConfig
    }

});

//ReactDOM.render(<SkilltronUI.util.LoadingMask shown={true} text={"  "} />, document.getElementById("loadingMask"));

// Loading english by default for basic UI loading to work, as most clients will have this as their language
Skilltron.app.AppHelper.checkAndSetDefaultLanguageAndTheme("en", function () {

    try {
        ReactDOM.render(<SkilltronUI.util.LoadingMask />, document.getElementById("loadingMask"));
        window.appContainer = ReactDOM.render(<SkilltronUI.view.AppContainer />, document.getElementById('appContent'));
        // setTimeout(Skilltron.app.AppHelper.hideLoadingMask, 500);

        // This is done inorder to fix the rendering of SVG menu icons for IE11
        if (Heuristix.BrowserDetect.isIE()) {
            svg4everybody();
        }
    } catch (e) {
        console.log("Caught error - ", e);
    }
});



