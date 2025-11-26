import Suspense from "../Suspense";
import CareerAdvancement from './views/corporate/careerAdvancement/CareerAdvancement';
import AdoptionLogger from "./views/corporate/adoption/AdoptionLogger";
import GameinarLearnerTrainerRedirect from './views/livev2/GameinarLearnerTrainerRedirect';
import MicroExperienceTypeSelectionView from "./views/corporate/microExperience/MicroExperienceTypeSelectionView";
import MicroExperienceCreationView from "./views/corporate/microExperience/MicroExperienceCreationView";
import JourneyNavigationView from "./views/journey/JourneyNavigationView";
import MicroExperienceNavigationView from "./views/corporate/microExperience/MicroExperienceNavigationView";
import MICRO_EXPERIENCE_POST_MESSAGE_TYPE from "./model/microExperience/MicroExperiencePostMessageType";
import LxpSkillsWebExternalPageView from "./views/corporate/skills/LxpSkillsWebExternalPageView";
import ApprovalWorkflowExternalPageView from "./views/corporate/approvalWorkflow/ApprovalWorkflowExternalPageView";
import ApprovalWorkflowPostMessageType from "./model/approvalWorkflow/ApprovalWorkFlowPostMessageType";
import GetLiveProviderJoinURL from "./views/livev2/GetLiveProviderJoinURL";
import ContentGenerationMicroExperienceView from "./views/contentGeneration/components/ContentGenerationMicroExperienceView";
import ESignMfeWeb from "./views/admin/eSign/ESignMfeWeb";
import LearnerDashboardView from "./views/corporate/learnerDashboard/LearnerDashboardView";
import NoLicenseAssignedView from "./views/NoLicenseAssignedView";
import ExternalMoreMenuContainer from "./components/hoc/moreMenu/ExternalMoreMenuContainer";

Skilltron.app.AppHelper.reactNamespace("SkilltronUI.mixin");

const chunkNameToRoutesConfig = {
    [Skilltron.model.ChunkName.LOGIN]: {
        "/": "routeToLogin",
        "/autoSignIn/:userRef": "routeToAutoSignIn",
        "/autoSignIn/:userRef/:landingUrl/:desiredUserContext":
            "routeToAutoSignInWithLandingUrl",
        "/auth/:encryptedUserRef/:landingUrl/:desiredUserContext":
            "routeToAuthTypeDetermination",
        "/passwordreset/:encryptedUserRef/": "routeToPasswordResetFlow",
        "/welcome/:encryptedAuthRef": "routeToFirstTimePassswordSetFlow",
        "/mode/:param": "routeToLoginOnParam",
    },
    [Skilltron.model.ChunkName.POST_LOGIN]: {
        "/noLisenceAssigned/:encodedUserObj":"routeToNoLicenseAssigned",
        "/autoSignIn/:userRef/notification/:notificationJSON":
            "routeToAutoSignInWithNotificationObject",
        "/handlesaml/:samlRequest/:relayState": "routeToSamlHandler",
        "/handlesamlIdpInitiated/:RelayState/:lp": "routeToIdpInitiatedHandler",
        "/guest/thankyou": "routeToThankyouPage",
        "/authdelegation/:postAuthLandingUrl": "routeToPostAuthLandingUrl",
        "/l/programspage/:fromLogin": "routeToPrograms",
        "/tr/programspage/:fromLogin": "routeToPrograms", // K12 Teacher context
        "/st/programspage/:fromLogin": "routeToPrograms", // K12 Student context
        "/programs/add": "routeToProgramAddition",
        "/programs/edit/:programId": "routeToProgramEdit",
        "/parent/welcome": "routeToParentWelcome", // K12 Parent context welcome screen
        "/l/myskillslandingpage/:viewState": "routeToMySkillsLandingPage",
        '/l/myskillassessments/list':'routeToMySkillAssessments',
        "/l/allPersonalizedSkillsListingView":
            "routeToAllPersonalizedSkillsListingView",
        '/l/:skillId/assessmenttype/:assessmentType': 'routeToAssessmentPopup',
        "/l/:skillId/assessment/:assessmentId/:assessmentType/:viewType":
            "routeToAssessmentRedirect",
        "/l/adoptionlogger/:viewSource/:region/:entityId/:identifier/:redirectPath":
            "routeToAdoptionLogger",
        "/l/landingpage": "routeToNewCorporateLandingPage",
        "/l/landingPage/fullscreen/:componentToRender/pending": "routeToNewCorporateLandingPageWithFullScreenPending",
        "/l/landingpage/fullscreen/:componentToRender/:viewMode?":
            "routeToNewCorporateLandingPageWithFullScreen",
        "/l/landingPage/fullscreen/:componentToRender/pending/:selectedJourney": "routeToNewCorporateLandingPageWithFullScreenPending",
        "/l/landingpage/fullscreen/:componentToRender/:viewState/:accordionState":
            "routeToNewCorporateLandingPageWithFullScreenWithTab",
        "/l/landingpage/fullscreen/categorizedSkillsView/:filterMode":
            "routeToSkillsWidgetInFullScreenWithFilterMode",
        "/l/landingpage/all/personalizedSkillsView":
            "routeToPersonalizedSkillsWidgetInFullScreenWithFilterMode",
        "/l/landingpage/fullscreen/personalizedSkillsView/:filterMode":
            "routeToPersonalizedSkillsWidgetInFullScreenWithFilterMode",
        "/l/contentCollection/:collectionId": "routeToContentCollectionDetailsView",
        "/landingpage/:moduleId": "routeToNewCorporateLandingPageEnrollPopup",
        "/landingpage/journey/:journeyId": "routeToJourneyViewPage",
        "/l/landingpage/evaluation/:evaluationId/:evaluationRunId/:evaluationCategory":
            "routeToNewCorporateLandingPageEvaluation",
        "/l/landingpage/explore": "routeToNewCorporateLandingPageExploreTab",
        "/l/landingpage/mybuzz": "routeToNewCorporateLandingPageMyBuzzTab",
        "/l/landingpage/myteams": "routeToNewCorporateLandingPageMyTeamsTab",
        "/organizationalanalytics":
            "routeToNewCorporateLandingPageOrganizationalanalytics",
        "/myLearningTeams": "routeToNewCorporateLandingPageMyLearningTeams",
        "/l/landingpage/myDirectReportees/:tabView":
            "routeToNewCorporateLandingPageMyDirectReportees",
        "/l/landingpage/myevents": "routeToNewCorporateLandingPageMyEventsTab", // Naspers ONLY
        "/l/explore": "routeToExplore",
        "/l/search/:skillId/:encodedsearchText": "routeToSearchResults",
        "/l/searchV2/:encodedsearchText": "routeToSearchResultsV2",
        "/t/searchV2/:encodedsearchText/:currentTabId": "routeToTrainerSearchResultsV2",
        "/l/search/:skillId/:encodedsearchText/:metaString":
            "routeToSearchResults",
        "/l/searchV2/:encodedsearchText/:metaString": "routeToSearchResultsV2",
        "/l/othercourses": "routeToOtherCourses",
        "/l/artifact/:id/:viewSource": "routeToArtifactView",
        "/landingpage/:moduleId/:batchId":
            "routeToNewCorporateLandingPageInvitePopup",
        "/s/search/:encodedsearchText": "routeToTrainerSearchResults", // Trainer Search

        "/programs/:programId": "routeToCorpLandingPage",
        "/programs/:programId/:programCategoryId/skill/add":
            "routeToSkillAddition",
        "/programs/:programId/skill/edit/:skillId": "routeToSkillEdit",
        "/programs/:programId/:programCategoryId/course/add":
            "routeToSkillAddition", // K12
        "/programs/:programId/buzz/creation/:buzzType":
            "routeToBuzzPostCreation",
        "/l/programs/:programId/buzz/:buzzId": "routeToLearnerBuzzPostView",
        "/programs/:programId/buzz/:buzzId": "routeToBuzzPostView",
        "/programanalytics/:programId": "routeToProgramAnalytics",
        //Share doc to Reportee/Attendee(ILT)
        "/documentshare/:contextId/buzz/:buzzId":
            "routeToBuzzPostCreationForSpecific",

        // Mobile screen
        "/mobile/programs/:programId": "routeToCorpLandingPageMobile",
        "/mobile/:programId/skills": "routeToSkillsPageMobile",
        "/mobile/:programId/buzz": "routeToBuzzMobile",
        "/mobile/:programId/upcomingclass": "routeToUpcomingliveclassMobile",

        "/skillarea/:skillId": "routeToSkillareaModules",
        "/skillarea/:skillId/modules": "routeToSkillareaModules",
        "/skillarea/:skillId/colleagues": "routeToSkillarea",
        "/skillarea/:skillId/analytics": "routeToSkillareaAnalytics",
        "/skillarea/:skillId/buzz": "routeToSkillareaBuzz",
        "/skillarea/:programId/:skillId/buzz/creation/:buzzType":
            "routeToBuzzPostCreationUnderSkill",
        "/skillarea/:programId/:skillId/buzz/:buzzId":
            "routeToBuzzPostViewUnderSkill",
        "/skill/:skillId/:skillDetailViewState/:viewState":
            "routeToNewSkillDetailsPage", // New skill page
        "/personalizedSkill/:skillId/:skillDetailViewState/:viewState/": "routeToPersonalizedSkillDetailsPage",
        "/personalizedSkill/:skillId/:skillDetailViewState/:viewState/:skillProficiency":
            "routeToPersonalizedSkillDetailsPage", // personalized skill page
        "/skill/:skillId/:programId/:viewState/buzz/":
            "routeToSkillDetailBuzzView", // New skill page Buzz

        "/module/:moduleId": "routeToModule",
        "/module/mooc/:moduleId": "routeToHostedModule",
        "/module/:moduleId/buzz/creation/:buzzType":
            "routeToBuzzPostCreationUnderModule",
        "/module/:moduleId/buzz/:buzzId": "routeToBuzzPostViewUnderModule",
        "/classroom/create/:skillId/:moduleId/:moduleType/:meta?":
            "routeToClassRoomModule",
        "/module/:moduleId/:activityId": "routeToModuleActivity",
        "/module/mooc/:moduleId/:activityId": "routeToMoocModuleActivity",
        "/module/selfpaced/:skillId/:moduleId": "routeToSelfPacedModule",
        "/module/create/:skillId/:moduleId/:moduleType": "routeToLiveModule",
        "/module/create/:skillId/:moduleId/:moduleType/:viewState":
            "routeToLiveModule",
        "/module/create/:skillId/:moduleId/:moduleType/:viewState/:viewMode":
            "routeToLiveModule",
        "/module/join/livesession/:moduleId/:mode": "routeToLiveModuleView",
        "/l/module/join/livesession/:liveSessionId":
            "routeToLearnerLiveModuleView",
        "/l/module/join/livesession/:liveSessionId/:queryParams":
            "routeToLearnerLiveModuleView",

        "/module/live/replay/:skillId/:moduleId":
            "routeToExternalLiveModuleReplay",
        "/l/module/live/replay/:moduleId":
            "routeToLearnerExternalLiveModuleReplay",
        "/module/disprzlive/join/:moduleId": "routeToJoinDisprzLiveV2",
        "/module/disprzlive/start/:moduleId": "routeToStartDisprzLiveV2",
        "/module/disprzlive/prepare/:moduleId": "routeToPrepareDisprzLiveV2",
        "/module/disprzlive/replay/:moduleId": "routeToReplayDisprzLiveV2",
        "/module/disprzlive/test/:moduleId": "routeToTestDisprzLiveV2",
        "/classroom/gameinar/start/:moduleId/:batchId/:entityId/:entityType/:sessionId":
            "routeToStartClassroomGameinarSession",
        "/classroom/gameinar/prepare/:moduleId/:batchId/:entityId/:entityType/:sessionId":
            "routeToPrepareClassroomGameinarSession",
        "/gameinar/start/:moduleId/:batchId": "routeToStartGameinarSession",
        "/gameinar/prepare/:moduleId/:batchId": "routeToPrepareGameinarSession",
        "/l/gameinar/register/:gameinarSessionId/:queryParams":
            "routeToRegisterGameinarSession",
        "/l/gameinar/join/:moduleId/:batchId/:gameinarSessionId":
            "routeToJoinGameinarSession",
        "/l/classroom/gameinar/join/:sessionId":
            "routeToJoinClassroomGameinarSession",
        "/l/classroom/liveprovider/getmeetinglink/1/:userId/:sessionId":
            "routeToJoinClassroomTeamsSession",
        "/activity/:activityType/:activityId/": "routeToActivity",
        "/activity/:activityType/:activityId/:isNew": "routeToActivity",
        "/userprofile": "routeToUserProfile",
        "/reporthub":"routeToReportHub",
        "/trainingcalendar": "routeToTrainingCalendar",
        "/myteams/:viewState": "routeToTeamsView",
        "/studentProgressReport": "routeToStudentProgressReport",
        "/buzzhome": "routeToBuzzHome",

        "/classroom/create/:skillId/:moduleId/:moduleType/:meta/:activityId":
            "routeToModuleAssignmentSubmission",
        "/selfpaced/create/:skillId/:moduleId/:moduleType/:meta/:activityId":
            "routeToModuleAssignmentSubmission",
        "/iframe/:iframeConfig":"routeToIFrameViewer",

        //K-12
        // '/teacher/courses': 'routeToCourses',
        // '/teacher/courses/add': 'routeToAddCourse',
        // '/student/courses': 'routeToCourses',

        "/admin": "routeToAdminModule",
        "/admin/:viewType": "routeToAdminModule",
        "/admin/:viewType/:viewMode": "routeToAdminModuleWithViewMode",

        "/pendingeSignature": "routeToESignature",

        //lesson planning
        "/course/:courseId/buzz": "routeToCourseLevelBuzz",
        "/course/:courseId/vault": "routeToCourseLevelVault",
        "/course/users/:courseId": "routeToCourseUserManagement",
        "/course/batchcontrol/:courseId": "routeToBatchControl",
        "/course/:courseId": "routeToLessonsUnderCourse",
        "/course/:courseId/:lessonId": "routeToLessonsUnderCourseWithLesson",
        "/course/:courseId/:lessonId/:activityId":
            "routeToLessonsUnderCourseWithLessonAndActivity",
        "/course/:programId/:courseId/buzz/creation/:buzzType":
            "routeToBuzzPostCreationUnderCourse",
        "/course/:programId/:courseId/buzz/:buzzId":
            "routeToBuzzPostViewUnderCourse",

        "/gradeBook/:courseId": "routeToGradeBook",

        "/journey": "routeToJourneyCreation",
        "/journey/yourjourney": "routeToJourneyListing",
        "/learnerjourney/:journeyId/:journeyView": "routeToJourney",
        "/journey/:journeyId/:userId": "routeToJourneyManager",
        "/journey/masterjourneys": "routeToMasterJourneyView",
        "/idapjourney/": "routeToIdapJourneyView",
        "/idapjourney/:userId/:userName": "routeToSkillMasterIdapJourneyView",
        "/l/journey/exploreSkills/:journeyId":
            "routeToJourneySKillExploreViewForLearner",

        "/teams/myLearningTeams": "routeToTeamListing",
        "/teams/create/:creationMode": "routeToTeamsCreation",
        "/teams/:teamId": "routeToTeam",
        "/teams/:teamId/buzz/creation": "routeToBuzzPostCreationUnderTeam",
        "/teams/:teamId/buzz/:buzzId": "routeToBuzzPostViewUnderTeam",

        //Trainer New Dashboard
        "/t/trainerskillsview/:tab/:programId": "routeToTrainerSkillsView",
        "/t/trainerskilldetailsview/:skillId/:tab":
            "routeToSkillUserManagementView",
        "/t/trainerprogramsview/journeys/:journeyId": "routeToTrainerJourneyView",
        "/t/trainerprogramsview/microExperiences/:ojtId/:tabName?": "routeToTrainerOjtView",
        "/t/trainerprogramsview/:tab/:itemId?": "routeToTrainerProgramsView",


        "/t/moduleTypeSelectorView/:meta": "routeToModuleTypeSelectorView",

        // New Module creation routes
        "/liveModule/create/:skillId/:moduleId/:moduleType/:meta":
            "routeToNewLiveModule",
        "/selfpaced/create/:skillId/:moduleId/:moduleType/:meta":
            "routeToNewSelfpacedModule",
        "/mooc/create/:skillId/:moduleId/:moduleType/:meta":
            "routeToMoocModule",

        // Wallet
        "/l/learningwalletdashboard": "routeToLearnerWalletPage",
        "/l/learningwalletdashboard/:status": 'routeToLearnerWalletPageWithStatus',

        // Career Advancement
        '/l/careeradvancement/:viewType/:learnerUserId/': 'routeToCareerAdvancement',

        // Lxp Skills Web
        '/l/skill/:viewType/': 'routeToSkillAssessment',
        '/l/skill/managerAssessment/:id': 'routeToManagerAssessingScreen',

        // Micro Experience
        '/t/microExperiences/typeSelection': 'routeToMicroExperienceTypeSelectionView',
        '/t/microExperiences/creation': 'routeToMicroExperienceCreationView',
        '/t/microExperiences/edit/:id/:fromExternalPageView': 'routeToMicroExperienceEditView',
        '/l/ojt/:type/:showOtp/:isHistory': 'routeToOjtList',

        //Approval workflow
        '/workflow/approval-actions/:encodedData/:action?': 'routeToApprovalWorkflowAction',

        //Creator's Economy
        '/l/landingpage/creatorEconomy/*': 'routeToCreatorEconomy',

        //Content Generation
        '/trainer/contentGeneration': 'routeToContentGeneration',

        // Onboadring LXP Essentials
        '/l/onboarding/':'routeToLxpEssentialsOnboarding',
        //Custom Ojt manager dashboard
        '/ojt-manager-dashboard': 'routeToOjtManagerDashboard',
        //Ojt checkpoint response
        '/skydive-response/:encodedData': 'routeToOjtResponseScreen'

    },
    [Skilltron.model.ChunkName.NONE]: {
        "/oAuthSignIn": "routeToOAuthSignIn",
    },
};

const routesToChunkNameMap = Object.keys(chunkNameToRoutesConfig).reduce(function (acc, chunkRoute) {
    return {
        ...acc,
        ...Object.keys(chunkNameToRoutesConfig[chunkRoute]).reduce((res, route) => {
            return {
                ...res,
                [route]: parseInt(chunkRoute, 10),
            };
        }, {})
    }
}, {});

const routes = Object.values(chunkNameToRoutesConfig).reduce((acc, routeMap) => ({...acc, ...routeMap}), {});

SkilltronUI.mixin.AppRouteDefinitions = {
    // App routes
    routes: routes,

    routeAndUserContextMap: {
        routeToMySkillsLandingPage:
        Skilltron.app.AppHelper.UserContexts.LEARNER,
        routeToAllPersonalizedSkillsListingView: Skilltron.app.AppHelper.UserContexts.LEARNER,
        routeToAssessmentPopup: Skilltron.app.AppHelper.UserContexts.LEARNER,
        routeToAssessmentRedirect: Skilltron.app.AppHelper.UserContexts.LEARNER,
        routeToAdoptionLogger: Skilltron.app.AppHelper.UserContexts.LEARNER,
        routeToNewCorporateLandingPage:
        Skilltron.app.AppHelper.UserContexts.LEARNER,
        routeToNewCorporateLandingPageEnrollPopup:
        Skilltron.app.AppHelper.UserContexts.LEARNER,
        routeToJourneyViewPage: Skilltron.app.AppHelper.UserContexts.LEARNER,
        routeToNewCorporateLandingPageEvaluation:
        Skilltron.app.AppHelper.UserContexts.LEARNER,
        routeToNewCorporateLandingPageExploreTab:
        Skilltron.app.AppHelper.UserContexts.LEARNER,
        routeToNewCorporateLandingPageMyBuzzTab:
        Skilltron.app.AppHelper.UserContexts.LEARNER,
        routeToNewCorporateLandingPageMyTeamsTab:
        Skilltron.app.AppHelper.UserContexts.LEARNER,
        routeToNewCorporateLandingPageInvitePopup:
        Skilltron.app.AppHelper.UserContexts.LEARNER,
        routeToExplore: Skilltron.app.AppHelper.UserContexts.LEARNER,
        routeToSearchResults: Skilltron.app.AppHelper.UserContexts.LEARNER,
        routeToSearchResultsV2: Skilltron.app.AppHelper.UserContexts.LEARNER,
        routeToTrainerSearchResultsV2: Skilltron.app.AppHelper.UserContexts.SKILLMASTER,
        routeToNewSkillDetailsPage:
        Skilltron.app.AppHelper.UserContexts.LEARNER, // New skill page
        routeToPersonalizedSkillDetailsPage:
        Skilltron.app.AppHelper.UserContexts.LEARNER, // personalized skill page
        routeToContentCollectionDetailsView:
        Skilltron.app.AppHelper.UserContexts.LEARNER,
        routeToSkillDetailBuzzView:
        Skilltron.app.AppHelper.UserContexts.LEARNER, // New skill page Buzz
        routeToModule: Skilltron.app.AppHelper.UserContexts.LEARNER,
        routeToHostedModule: Skilltron.app.AppHelper.UserContexts.LEARNER,
        routeToModuleActivity: Skilltron.app.AppHelper.UserContexts.LEARNER,
        routeToMoocModuleActivity: Skilltron.app.AppHelper.UserContexts.LEARNER,

        routeToTrainerSearchResults:
        Skilltron.app.AppHelper.UserContexts.SKILLMASTER, // Trainer Search

        routeToAdminModule: Skilltron.app.AppHelper.UserContexts.ADMINISTRATOR,
        routeToAdminModuleWithViewMode: Skilltron.app.AppHelper.UserContexts.ADMINISTRATOR,
        'routeToArtifactView': Skilltron.app.AppHelper.UserContexts.LEARNER,
        'routeToCareerAdvancement': Skilltron.app.AppHelper.UserContexts.LEARNER,
        routeToLearnerBuzzPostView: Skilltron.app.AppHelper.UserContexts.LEARNER,
        routeToTrainerOjtView: Skilltron.app.AppHelper.UserContexts.SKILLMASTER,
        routeToSkillAssessment: Skilltron.app.AppHelper.UserContexts.LEARNER,
        routeToManagerAssessingScreen: Skilltron.app.AppHelper.UserContexts.LEARNER,
        routeToESignature: Skilltron.app.AppHelper.UserContexts.LEARNER,
        routeToLxpEssentialsOnboarding:Skilltron.app.AppHelper.UserContexts.LEARNER,
        routeToMySkillAssessments:Skilltron.app.AppHelper.UserContexts.LEARNER,
        routeToNewCorporateLandingPageWithFullScreen: Skilltron.app.AppHelper.UserContexts.LEARNER,
        routeToCreatorEconomy: Skilltron.app.AppHelper.UserContexts.LEARNER,
        routeToNewCorporateLandingPageWithFullScreenPending: Skilltron.app.AppHelper.UserContexts.LEARNER,
        routeToNewCorporateLandingPageWithFullScreenWithTab: Skilltron.app.AppHelper.UserContexts.LEARNER
    },

    checkAndGetUserContextForRoute: function (route) {
        if (!route) {
            return 0;
        }

        var matchedRoute = this.matchRoute(route);
        if (!matchedRoute || !matchedRoute.handler) {
            return 0;
        }

        var handlerName = matchedRoute.handler.name;
        handlerName =
        handlerName.split(" ").length > 1 ? handlerName.split(" ")[1] : "";

        var userContext =
            handlerName && this.routeAndUserContextMap[handlerName]
                ? this.routeAndUserContextMap[handlerName]
                : 0;
        return userContext;
    },

    suspenseWrapper: function (params) {
        const {handler, args, originalUrl} = params;
        return (
            <Suspense
                chunkName={routesToChunkNameMap[originalUrl]}
                key={routesToChunkNameMap[originalUrl]}
            >
                {() => handler.apply(this, args)}
            </Suspense>
        );
    },

    routeToLogin: function () {
        var oAuthCode = Utils.getQueryStringValue("code") || "";
        if (oAuthCode) {
            console.log("Url from MS = " + window.location.href);
            if (Heuristix.support.isMobilePhone()) {
                // this is required for Shine mobile app
                window.parent.postMessage(
                    JSON.stringify({
                        type: "oAuthCode",
                        authToken: oAuthCode,
                    }),
                    "*"
                );
                return <div/>;
            }
        }
        var samlRequest = Utils.getQueryStringValue("SAMLRequest") || "",
            toBypassPendingSurveys = false;
        var relayState = Utils.getQueryStringValue("RelayState") || "0";
        if (samlRequest) {
            toBypassPendingSurveys = true;
            setTimeout(function () {
                //Skilltron.app.AppHelper.navigateToUrl("/handlesaml/{0}/{1}".format(encodeURIComponent(samlRequest),
                //    encodeURIComponent(relayState)), true);
                window.location.href = "{0}#!/handlesaml/{1}/{2}".format(
                    window.location.pathname,
                    encodeURIComponent(samlRequest),
                    encodeURIComponent(relayState)
                );
            }, 500);
            return <div/>;
        }

        let loginView = <SkilltronUI.view.LoginView
                            canLogin={this.state.appConfigLoaded}
                            oAuthCode={oAuthCode}
                            samlRequest={samlRequest}
                            relayState={relayState}
                            onAuthenticationSuccess={this.setAppUser}
                            key={"routeToLogin"}
                        />;
        let checkAppOnlyConfig = this.checkModalMessageAndRender(loginView, {});
        let loginPage = this.isLoginViewEnabled(checkAppOnlyConfig, {});
        return loginPage;
    },

    routeToSamlHandler: function (samlRequest, relayState,queryParam) {

        var isNewMoocV2Enabled = queryParam?.ssobridge === "true";
        return this.checkUserAndRender(
            <SkilltronUI.view.SAMLRequestHandlerView
                samlRequest={decodeURIComponent(samlRequest)}
                relayState={decodeURIComponent(relayState)}
                isNewMoocV2Enabled={isNewMoocV2Enabled}
            />,
            {
                appView: Skilltron.app.AppHelper.AppViews.PROGRAMS,
                includeScrollExperience: true,
                noTopBar: true,
                bypassAppOnlyDisplay: true,
                bypassPendingSurveys: true,
            }
        );
    },

    routeToIdpInitiatedHandler: function (relayState, lp,queryParam) {
        var disprzConfigId = queryParam?.disprzconfigid ?? 0;
        return this.checkUserAndRender(
            <SkilltronUI.view.IDPInitiatedHandlerView
                relayState={decodeURIComponent(relayState)}
                lp={decodeURIComponent(lp)}
                disprzConfigId={disprzConfigId}
            />,
            {
                appView: Skilltron.app.AppHelper.AppViews.PROGRAMS,
                includeScrollExperience: true,
                noTopBar: true,
                bypassAppOnlyDisplay: true,
                bypassPendingSurveys: true,
            }
        );
    },

    routeToLoginOnParam: function (param) {
        var bypassAppOnlyDisplay =
            param !== "" && atob(param) === "bypassAppOnlyDisplay";
        return this.checkModalMessageAndRender(
            <SkilltronUI.view.LoginView
                canLogin={this.state.appConfigLoaded}
                onAuthenticationSuccess={this.setAppUser}
            />,
            {bypassAppOnlyDisplay: bypassAppOnlyDisplay}
        );
    },

    routeToAutoSignIn: function (userRef) {
        return this.checkModalMessageAndRender(
            <SkilltronUI.view.LoginView
                canLogin={this.state.appConfigLoaded}
                userRef={userRef}
                userRefEncrypted={false}
                onAuthenticationSuccess={this.setAppUser}
            />
        );
    },

    routeToAutoSignInWithLandingUrl: function (
        userRef,
        landingUrl,
        desiredUserContext
    ) {
        landingUrl = landingUrl === "0" ? "" : landingUrl; // For handling forced empty value
        var toBypassPendingSurveys = landingUrl.startsWith("http");
        desiredUserContext =
            desiredUserContext === "0" ? "" : desiredUserContext; // For handling forced empty value
        return this.checkModalMessageAndRender(
            <SkilltronUI.view.LoginView
                canLogin={this.state.appConfigLoaded}
                userRef={userRef}
                userRefEncrypted={false}
                desiredUserContext={decodeURIComponent(desiredUserContext)}
                postLoginLandingUrl={decodeURIComponent(landingUrl)}
                onAuthenticationSuccess={this.setAppUser}
            />,
            {
                bypassPendingSurveys: toBypassPendingSurveys,
            }
        );
    },
    routeToAutoSignInWithNotificationObject: function (
        userRef,
        notificationJSON
    ) {
        notificationJSON = decodeURIComponent(notificationJSON);

        var config = JSON.parse(atob(notificationJSON)),
            notificationObject =
                new Skilltron.model.notification.NotificationEntity(config);

        if (notificationObject.isLiveModuleStartedNotification()) {
            /*Skilltron.app.AppHelper.bind("appflow:userSignedInAndReady", function () {
                Skilltron.app.ConnectivityHelper.checkServerAccess(function() {
                    Skilltron.app.AppHelper.fire("appflow:opennotification");
                }, Utils.emptyFn);
            }, this, {fireOnce: true});*/
            // TODO: Implement logic to join directly
            /*if (Skilltron.app.ConnectivityHelper.isSocketConnected()) {
                notificationObject.joinLiveModule(this.state.appUser);
            }
            if (/!*class is live now*!/ 1) {
                notificationObject.recordLiveModuleAttendance();
            } else {
                Skilltron.app.ConnectivityHelper.bind("liveclass:started", function () {
                    notificationObject.recordLiveModuleAttendance();
                }, this, {fireOnce: true});
            }*/
        }
        var landingUrl = notificationObject.getActionUrl(),
            desiredUserContext = notificationObject.getDesiredUserContext();
        Skilltron.app.AppHelper.navigateToUrl(landingUrl);
        return this.checkUserAndRender(
            <div className={"routing"}>Redirecting...</div>
        );
    },
    routeToOAuthSignIn: function () {
        //var state = new Date().valueOf();
        var redirectURI = location.href.substring(
            0,
            location.href.indexOf(location.hash)
        ); // removing hash section
        sessionStorage.setItem(
            Skilltron.app.AppHelper.BrowserStorageItems.OAUTH_REDIRECT_URI,
            redirectURI
        );
        var authUrl =
            "https://sts.mahindra.com/adfs/oauth2/authorize?response_type=code&client_id=skilltronoauth&resource=skilltronmflp&state=oAuthSignIn&redirect_uri=" +
            redirectURI;
        window.location.href = authUrl;
        return "";
    },
    routeToAuthTypeDetermination: function (
        encryptedUserRefString,
        landingUrl,
        desiredUserContext
    ) {
        var isUserRefEncrypted = false;
        if (encryptedUserRefString) {
            isUserRefEncrypted = true;
        }
        landingUrl = landingUrl === "0" ? "" : landingUrl; // For handling forced empty value
        var toBypassPendingSurveys = landingUrl.startsWith("http"),
            bypassAppOnlyDisplay = toBypassPendingSurveys;
        desiredUserContext =
            desiredUserContext === "0" ? "" : desiredUserContext; // For handling forced empty value

        return this.checkModalMessageAndRender(
            <SkilltronUI.view.LoginView
                canLogin={this.state.appConfigLoaded}
                userRef={decodeURIComponent(encryptedUserRefString)}
                userRefEncrypted={isUserRefEncrypted}
                desiredUserContext={decodeURIComponent(desiredUserContext)}
                postLoginLandingUrl={decodeURIComponent(landingUrl)}
                onAuthenticationSuccess={this.setAppUser}
            />,
            {
                bypassPendingSurveys: toBypassPendingSurveys,
                bypassAppOnlyDisplay: bypassAppOnlyDisplay,
            }
        );
    },

    routeToPasswordResetFlow: function (encryptedUserRefString) {
        var isUserRefEncrypted = false;
        if (encryptedUserRefString) {
            isUserRefEncrypted = true;
        }

        return this.checkModalMessageAndRender(
            <SkilltronUI.view.LoginView
                canLogin={this.state.appConfigLoaded}
                userRef={decodeURIComponent(encryptedUserRefString)}
                userRefEncrypted={isUserRefEncrypted}
                isPasswordResetFlow={true}
                onAuthenticationSuccess={this.setAppUser}
            />,
            {
                bypassPendingSurveys: true,
                bypassAppOnlyDisplay: true,
            }
        );
    },

    routeToFirstTimePassswordSetFlow: function (encryptedAuthRef) {
        return this.checkModalMessageAndRender(
            <SkilltronUI.view.LoginView
                canLogin={this.state.appConfigLoaded}
                encryptedAuthRef={encryptedAuthRef}
                isPasswordResetFlow={true}
                onAuthenticationSuccess={this.setAppUser}
                isNewPasswordFlow={true}
            />,
            {
                bypassPendingSurveys: true,
                bypassAppOnlyDisplay: true,
            }
        );
    },

    routeToTrainerJourneyView: function (journeyId) {
        return this.checkUserAndRender(
            <JourneyNavigationView
                user={this.state.appUser}
                userContext={this.state.userContext}
                journeyId={journeyId}
            />,
            {
                appView: Skilltron.app.AppHelper.AppViews.PROGRAMS
            }
        )
    },

    routeToTrainerProgramsView: function (tab, itemId) {
        return this.checkUserAndRender(
            <SkilltronUI.view.corporate.TrainerProgramsView
                user={this.state.appUser}
                userContext={this.state.userContext}
                key={this.state.userContext}
                activeTab={tab}
                itemId={parseInt(itemId)}
            />,
            {appView: Skilltron.app.AppHelper.AppViews.PROGRAMS}
        );
    },
    routeToTrainerSkillsView: function (tab, programId) {
        return this.checkUserAndRender(
            <SkilltronUI.view.corporate.TrainerSkillsView
                user={this.state.appUser}
                userContext={this.state.userContext}
                key={this.state.userContext}
                activeTab={tab}
                programId={parseInt(programId)}
            />,
            {appView: Skilltron.app.AppHelper.AppViews.COURSES}
        );
    },
    routeToSkillUserManagementView: function (skillId, tab) {
        return this.checkUserAndRender(
            <SkilltronUI.view.skilldetail.TrainerSkillDetailView
                user={this.state.appUser}
                userContext={this.state.userContext}
                key={`${this.state.userContext}-${skillId}`}
                skillId={parseInt(skillId)}
                activeTab={tab}
            />,
            {appView: Skilltron.app.AppHelper.AppViews.SKILLAREA}
        );
    },

    routeToModuleTypeSelectorView: function (meta) {
        var metaData =
            Skilltron.model.skill.SkillModule.getDecodedMetaForModuleUrl(meta);
        return this.checkUserAndRender(
            <SkilltronUI.view.skilldetail.ModuleTypeSelectorV2
                ctrCls="full-height"
                user={this.state.appUser}
                key={this.state.userContext}
                metaData={metaData}
                haveLiveProvider={this.state.haveLiveProvider}
            />,
            {
                appView: Skilltron.app.AppHelper.AppViews.SKILLAREA,
                noTopBar: true,
                includeScrollExperience: true,
            }
        );
    },

    routeToMicroExperienceTypeSelectionView: function () {
        return this.checkUserAndRender(
            <MicroExperienceTypeSelectionView
                user={this.state.appUser}
                userContext={this.state.userContext}
                ctrCls="v-span-viewport-below-top-bar gr-full-width"
            />,
            {
                appView: Skilltron.app.AppHelper.AppViews.PROGRAMS,
                noTopBar: true,
                includeScrollExperience: true,
            }
        );
    },

    routeToMicroExperienceCreationView: function () {
        return this.checkUserAndRender(
            <MicroExperienceCreationView
                user={this.state.appUser}
                userContext={this.state.userContext}
                ctrCls="v-span-viewport-below-top-bar gr-full-width"
            />,
            {
                appView: Skilltron.app.AppHelper.AppViews.PROGRAMS,
                noTopBar: true,
                includeScrollExperience: true,
            }
        );
    },

    routeToMicroExperienceEditView: function (id, fromExternalPageView) {
        return this.checkUserAndRender(
            <MicroExperienceCreationView
                user={this.state.appUser}
                userContext={this.state.userContext}
                ctrCls="v-span-viewport-below-top-bar gr-full-width"
                id={id}
                isEdit={true}
                fromExternalPageView={fromExternalPageView}
            />,
            {
                appView: Skilltron.app.AppHelper.AppViews.PROGRAMS,
                noTopBar: true,
                includeScrollExperience: true,
            }
        );
    },

    routeToTrainerOjtView: function (ojtId, tabName = "") {
        Skilltron.app.AppHelper.replaceUrl(`/t/trainerprogramsview/microExperiences/${ojtId}`, true);
        return this.checkUserAndRender(
            <MicroExperienceNavigationView
                user={this.state.appUser}
                userContext={this.state.userContext}
                postMessage={{
                    ojt: new Skilltron.model.Ojt({ojtId: parseInt(ojtId)}),
                    tabName: tabName
                }}
                onClose={() => Skilltron.app.AppHelper.navigateToUrl("/t/trainerprogramsview/microExperiences")}
                postMessageType={MICRO_EXPERIENCE_POST_MESSAGE_TYPE.OJT_CREATION}
            />,
            {
                appView: Skilltron.app.AppHelper.AppViews.PROGRAMS,
                includeScrollExperience: true,
                noTopBar: true
            }
        )
    },

    routeToOjtList: function (type, showOtp, isHistory) {
        return this.checkUserAndRender(
            <MicroExperienceNavigationView
                user={this.state.appUser}
                userContext={this.state.userContext}
                postMessage={{
                    ojtType: type,
                    showOtp,
                    isHistory
                }}
                onClose={() => Skilltron.app.AppHelper.navigateToUrl("/l/landingpage")}
                postMessageType={MICRO_EXPERIENCE_POST_MESSAGE_TYPE.OJT_LIST_LEARNER}
            />,
            {
                appView: Skilltron.app.AppHelper.AppViews.PROGRAMS,
                includeScrollExperience: true,
                noTopBar: true
            }
        )
    },

    routeToOjtManagerDashboard: function () {
        return this.checkUserAndRender(
            <MicroExperienceNavigationView
                user={this.state.appUser}
                userContext={this.state.userContext}
                postMessage={{
                    ojtType: 'CONDUCT',
                    showOtp:false,
                    isHistory: false
                }}
                onClose={() => Skilltron.app.AppHelper.navigateToUrl("/l/landingpage")}
                postMessageType={MICRO_EXPERIENCE_POST_MESSAGE_TYPE.CUSTOM_MANAGER_DASHBOARD}
            />,
            {
                appView: Skilltron.app.AppHelper.AppViews.PROGRAMS,
                includeScrollExperience: true,
                noTopBar: true
            }
        )
    },

    routeToOjtResponseScreen: function (encodedData) {
        return this.checkUserAndRender(
            <MicroExperienceNavigationView
                user={this.state.appUser}
                userContext={this.state.userContext}
                postMessage={{
                    encodedData: encodedData ,
                    showOtp:false,
                    isHistory: false
                }}
                onClose={() => Skilltron.app.AppHelper.navigateToUrl("/l/landingpage")}
                postMessageType={MICRO_EXPERIENCE_POST_MESSAGE_TYPE.OJT_CHECKPOINT_RESPONSE_SCREEN}
            />,
            {
                appView: Skilltron.app.AppHelper.AppViews.PROGRAMS,
                includeScrollExperience: true,
                noTopBar: true
            }
        )
    },

    routeToESignature: function() {
        return  this.checkUserAndRender(
            <ESignMfeWeb
                    user={this.state.appUser}
                    userContext={this.state.userContext}
                    onClose={this.goToHome}
                    />,
            {
                noTopBar: true,
                includeScrollExperience: true,
                appView: Skilltron.app.AppHelper.AppViews.LEARNER
            }
        )
    },

    routeToApprovalWorkflowAction: function (encodedData, action = "") {
        return this.checkUserAndRender(
            <div className={"approver-list-container view-on-top"}>
            <ApprovalWorkflowExternalPageView
                user={this.state.appUser}
                userContext={this.state.userContext}
                onCloseIframe={this.goToHome}
                encodedData={encodedData}
                page={`approver/approval-actions/${encodedData}/${action}`}
                initialPostMessageType={ApprovalWorkflowPostMessageType.APPROVAL_WORKFLOW_WEB_DATA_REQUEST}
            />
            </div>,
            {
                appView: Skilltron.app.AppHelper.AppViews.PROGRAMS,
                includeScrollExperience: true,
                noTopBar: true
            }
        )
    },

    routeToCreatorEconomy: function () {
        return this.checkUserAndRender(
            <SkilltronUI.view.corporate.CreatorEconomy.FullScreenView
                user={this.state.appUser}
                userContext={this.state.userContext}
            />,
            {
                appView: Skilltron.app.AppHelper.AppViews.CORPWELCOME,
                includeScrollExperience: true,
                noTopBar: true
            }
        )
    },

    routeToContentGeneration() {
        return this.checkUserAndRender(
            <ContentGenerationMicroExperienceView
                user={this.state.appUser}
                userContext={this.state.userContext}/>,
            {
                noTopBar: true,
                includeScrollExperience: true,
                appView: Skilltron.app.AppHelper.AppViews.PROGRAMS
            }
        )
    },
    routeToLxpEssentialsOnboarding (){
        return this.checkUserAndRender( (!this.state.showOnboardingView || !this.state.appUser?.isLxpEssentialsClient())?
            Skilltron.app.AppHelper.navigateToUrl('/l/landingpage')
        :
            <SkilltronUI.util.LocalizedOverlay ctrCls={"full-app-overlay lxp-onboarding-view"}>
                <SkilltronUI.view.onboarding.EssentialsUserOnboarding
                user={this.state.appUser}
                userContext={this.state.userContext}
                onClose={this.handleGrowthOnboardingView}
                onUserImageOrStyleUpdate={this.handleUserImageOrStyleUpdation}
                >
                </SkilltronUI.view.onboarding.EssentialsUserOnboarding>
            </SkilltronUI.util.LocalizedOverlay>,
            {
                noTopBar: true,
                includeScrollExperience: false,
                appView: Skilltron.app.AppHelper.AppViews.CORPWELCOME
            }
        );
    },
    routeToPrograms: function (fromLogin) {
        fromLogin = parseInt(fromLogin);
        return this.checkUserAndRender(
            <SkilltronUI.view.programs.ProgramsView
                user={this.state.appUser}
                userContext={this.state.userContext}
                key={this.state.userContext}
                fromLogin={fromLogin === 1}
            />,
            {appView: Skilltron.app.AppHelper.AppViews.PROGRAMS}
        );
    },

    routeToMySkillsLandingPage: function (view) {
        var viewState = view === undefined ? 1 : Number(view);

        return this.checkUserAndRender(
            <SkilltronUI.view.skills.MySkillsView
                user={this.state.appUser}
                ctrCls="v-span-viewport-below-top-bar gr-full-width"
                userContext={this.state.userContext}
                key={this.state.userContext}
                isFirstTime={viewState !== 1}
            />,
            {
                appView: Skilltron.app.AppHelper.AppViews.PROGRAMS,
                includeScrollExperience: !Heuristix.support.os.ios,
                noTopBar: true,
            }
        );
    },

    routeToAllPersonalizedSkillsListingView: function () {
        return this.checkUserAndRender(
            <SkilltronUI.view.skills.AllPersonalizedSkillsView
                user={this.state.appUser}
                ctrCls="v-span-viewport-below-top-bar gr-full-width"
                userContext={this.state.userContext}
                key={this.state.userContext}
            />,
            {
                appView: Skilltron.app.AppHelper.AppViews.PROGRAMS,
                includeScrollExperience: !Heuristix.support.os.ios,
                noTopBar: true,
            }
        );
    },

    routeToAssessmentRedirect: function (skillId, assessmentId, assessmentType, viewType) {
        return this.checkUserAndRender(
            <SkilltronUI.view.corporate.skills.AssessmentRedirectRoute
                user={this.state.appUser}
                ctrCls="v-span-viewport-below-top-bar gr-full-width"
                skillId={skillId}
                assessmentId={assessmentId}
                viewType={parseInt(viewType)}
                assessmentType={parseInt(assessmentType)}
                key={this.state.userContext}
            />,
            {
                appView: Skilltron.app.AppHelper.AppViews.PROGRAMS,
                noTopBar: false,
            }
        );
    },

    routeToAdoptionLogger: function (
        viewSource,
        region,
        entityId,
        identifier,
        redirectPath
    ) {
        return this.checkUserAndRender(
            <AdoptionLogger
                user={this.state.appUser}
                viewSource={viewSource}
                region={region}
                entityId={entityId}
                identifier={identifier}
                redirectPath={redirectPath}
            />,
            {
                appView: Skilltron.app.AppHelper.AppViews.PROGRAMS,
                noTopBar: false,
            }
        );
    },

    routeToCareerAdvancement: function (viewType, learnerUserId) {
        return this.checkUserAndRender(
            <CareerAdvancement
                user={this.state.appUser}
                learnerUserId={learnerUserId}
                viewType={viewType}
            />,
            {
                appView: Skilltron.app.AppHelper.AppViews.PROGRAMS,
                noTopBar: true
            }
        );
    },

    routeToSkillAssessment: function (viewType) {
        return this.checkUserAndRender(
            <LxpSkillsWebExternalPageView
                user={this.state.appUser}
                userContext={this.state.userContext}
                routeToLoad={viewType}
                postMessage={{lxpSkillCategories: this.state.appUser.getConfiguredProgramCategoriesForLXP()}}
                learnerId={0}
            />,
            {
                appView: Skilltron.app.AppHelper.AppViews.PROGRAMS,
                noTopBar: true
            }
        );
    },

    routeToManagerAssessingScreen: function (id) {
        return this.checkUserAndRender(
            <LxpSkillsWebExternalPageView
                user={this.state.appUser}
                userContext={this.state.userContext}
                routeToLoad={LxpSkillsWebExternalPageView.MFERouteTypes.MANAGER_ASSESSMENT}
                postMessage={{
                    lxpSkillCategories: this.state.appUser.getConfiguredProgramCategoriesForLXP(),
                    routeParams: {
                        skillAssessmentGroupId: id
                    }
                }}
                learnerId={0}
            />,
            {
                appView: Skilltron.app.AppHelper.AppViews.PROGRAMS,
                noTopBar: true
            }
        );
    },
    routeToMySkillAssessments:function(){
        return this.checkUserAndRender(<SkilltronUI.view.corporate.skills.PersonalizedSkillWidgetV2
                user={this.state.appUser}
                userContext={this.state.userContext}
            />,
            {
                appView: Skilltron.app.AppHelper.AppViews.CORPWELCOME,
                includeScrollExperience: !Heuristix.support.os.ios,
                noTopBar: true,
                componentKey: "my_skill_assessments"
            }
        );
    },
    routeToAssessmentPopup: function (skillId, assessmentType) {
        return this.checkUserAndRender(
            <SkilltronUI.view.corporate.skills.AssessmentPopupRedirectView
                user={this.state.appUser}
                skillId={skillId}
                assessmentType={assessmentType}/>,
            {
                appView: Skilltron.app.AppHelper.AppViews.PROGRAMS,
                noTopBar: false
            }
        );
    },

    routeToExplore: function (includeSkills) {
        return this.checkUserAndRender(
            <SkilltronUI.view.exploration.ExploreView
                ctrCls="v-span-viewport-below-top-bar gr-full-width"
                user={this.state.appUser}
                userContext={this.state.userContext}
                key={this.state.userContext}
            />,
            {appView: Skilltron.app.AppHelper.AppViews.PROGRAMS}
        );
    },


    routeToSearchResultsV2: function(encodedSearchText, metaString) {
        if(this.state?.userContext === null || this.state?.appUser === null){
            return this.checkSSOConfigurationAndNavigate({bypassAppOnlyDisplay: false})
        }
        var isLearner = Skilltron.model.User.isLearner(this.state.userContext);
        var isCerebroSearchEnabled = this.state.appUser?.isCerebroSearchEnabled();
        var searchText = decodeURIComponent(encodedSearchText);
        searchText = searchText === "*" ? "" : searchText;
        var metaData =
        typeof metaString === "string"
            ? Skilltron.model.skill.SkillModule.getDecodedMetaForModuleUrl(
                metaString
            )
            : {};

        if(isLearner && isCerebroSearchEnabled) {
            return this.checkUserAndRender(
                <SkilltronUI.view.exploration.ModuleSearchResultsViewV2
                                                searchText={searchText}
                                                user={this.state.appUser}
                                                userContext={this.state.userContext}
                                                key={"search-{0}".format(searchText)}
                                                metaData={metaData}

                                                />,
                                                {
                                                    appView: Skilltron.app.AppHelper.AppViews.PROGRAMS,
                                                    searchText: searchText,
                                                    newSearchMetaData: typeof metaString === "string" ? metaString : ''
                                                }
            );
        } else return null;
    },

    routeToTrainerSearchResultsV2: function(encodedSearchText,currentTabId, metaString) {
        if(this.state?.userContext === null || this.state?.appUser === null){
            return this.checkSSOConfigurationAndNavigate({bypassAppOnlyDisplay: false})
        }
        var isTrainer = Skilltron.model.User.isTeacher(this.state.userContext);
        var isCerebroSearchEnabled = this.state.appUser?.isCerebroSearchEnabled();
        var searchText = decodeURIComponent(encodedSearchText);
        searchText = searchText === "*" ? "" : searchText;
        var metaData =
        typeof metaString === "string"
            ? Skilltron.model.skill.SkillModule.getDecodedMetaForModuleUrl(
                metaString
            )
            : {};

        if(isTrainer && isCerebroSearchEnabled) {
            return this.checkUserAndRender(
                <SkilltronUI.view.exploration.ModuleTrainerSearchResultsViewV2
                                                searchText={searchText}
                                                user={this.state.appUser}
                                                userContext={this.state.userContext}
                                                key={"search-{0}".format(searchText)}
                                                metaData={metaData}
                                                currentTabId={currentTabId || "1"}
                                                />,
                                                {
                                                    appView: Skilltron.app.AppHelper.AppViews.PROGRAMS,
                                                    searchText: searchText
                                                }
            );
        } else return null;
    },

    routeToSearchResults: function (skillId, encodedSearchText, metaString) {
        var metaData =
        typeof metaString === "string"
            ? Skilltron.model.skill.SkillModule.getDecodedMetaForModuleUrl(
                metaString
            )
            : null;
        if(this.state.appUser?.isCerebroSearchEnabled()){
            if(metaData) {
                Skilltron.app.AppHelper.replaceUrl("/l/searchV2/{0}/{1}".format(encodedSearchText, metaString));
            } else {
                Skilltron.app.AppHelper.replaceUrl("/l/searchV2/{0}".format(encodedSearchText));
            }
            return null;
        }
        var searchText = decodeURIComponent(encodedSearchText);
        var searchSkillId = parseInt(skillId || 0);
        searchText = searchText === "*" ? "" : searchText;
        var toRenderAsLearnerSearchWidget =
                metaData && metaData.toRenderAsLearnerSearchWidget === true,
            searchKey = searchSkillId,
            selectedDefaultFilters = [];
        if (toRenderAsLearnerSearchWidget) {
            searchKey = metaData.searchKey;
            selectedDefaultFilters = metaData.selectedDefaultFilters;
        }
        var searchParams = {
            searchText: searchText,
            user: this.state.appUser,
            skillId: searchSkillId,
            userContext: this.state.userContext,
            sortType:
                this.state.appUser &&
                this.state.appUser.getDefaultSearchSortType(),
            filters: selectedDefaultFilters,
        };
        var canMapArtifactsToSkillId =
            searchSkillId > 0 && metaData && metaData.mapArtifactsToSkillId;

        return this.checkUserAndRender(
            <SkilltronUI.view.exploration.ModuleSearchResultsView
                ctrCls={"v-span-viewport-below-top-bar gr-full-width {0}".format(
                    searchParams.skillId > 0 ? "skill-modules-filter" : ""
                )}
                searchText={searchText}
                moduleSearchPromise={Skilltron.app.SearchHelper.retrieve(
                    searchParams, true
                )}
                user={this.state.appUser}
                toRenderAsLearnerSearchWidget={toRenderAsLearnerSearchWidget}
                selectedDefaultFilters={selectedDefaultFilters}
                userContext={this.state.userContext}
                skillId={parseInt(skillId || 0)}
                canMapArtifactsToSkillId={canMapArtifactsToSkillId}
                key={"search-{0}-{1}".format(searchText, searchKey)}
            />,
            {
                appView: Skilltron.app.AppHelper.AppViews.PROGRAMS,
                searchText: searchText,
                skillIdFilter: searchParams.skillId,
                selectedDefaultFilters: selectedDefaultFilters,
                toRenderAsLearnerSearchWidget: toRenderAsLearnerSearchWidget,
            }
        );
    },

    routeToTrainerSearchResults: function (encodedSearchText) {
        if(this.state.appUser?.isCerebroSearchEnabled()){
            Skilltron.app.AppHelper.replaceUrl("/t/searchV2/{0}/1".format(encodedSearchText));
            return null;
        }
        var searchText = decodeURIComponent(encodedSearchText);

        searchText = searchText === "*" ? "" : searchText;
        var searchParams = {
            searchText: searchText,
            user: this.state.appUser,
            userContext: this.state.userContext,
        };
        var ignoreCache = Skilltron.app.StaticDataHelper.getDataFromCache(
            "toRefreshTrainerSearchResult"
        );
        return this.checkUserAndRender(
            <SkilltronUI.view.exploration.TrainerSearchResultsView
                ctrCls="v-span-viewport-below-top-bar gr-full-width"
                searchText={searchText}
                user={this.state.appUser}
                userContext={this.state.userContext}
                key={"search-{0}".format(searchText)}
                moduleSearchPromise={Skilltron.app.SearchHelper.retrieve(
                    searchParams,
                    !!ignoreCache
                )}
            />,
            {
                appView: Skilltron.app.AppHelper.AppViews.PROGRAMS,
                searchText: searchText,
            }
        );
    },

    routeToNewCorporateLandingPage: function () {
        // var includeScrollExperience = typeof this.state.appUser.isK12Segment === "function" ? (!this.state.appUser.isK12Segment() && Skilltron.model.User.isLearner(this.state.userContext)) : false;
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

        if(this.state.appUser?.isLearnerDashboardEnabled()) {
            return this.routeToLearnerDashboard();
        }

        return this.checkUserAndRender(
            <SkilltronUI.view.corporate.CorporateLandingPageView
                ctrCls="v-span-viewport-below-top-bar gr-full-width"
                user={this.state.appUser}
                userContext={this.state.userContext}
                key={this.state.userContext}
            />,
            {
                appView: Skilltron.app.AppHelper.AppViews.PROGRAMS,
                includeScrollExperience: !Heuristix.support.os.ios,
                includeBanner: true,
                toRenderAsLearnerSearchWidget: toRenderAsLearnerSearchWidget, // Since it is used in Search widget also, Including additional props for topbar in landing page
                selectedDefaultFilters: [],
                isLearnerLandingPage: toRenderAsLearnerSearchWidget,
            }
        );
    },

    routeToLearnerDashboard: function (params = {}) {
        return this.checkUserAndRender(
            <LearnerDashboardView
                user={this.state.appUser}
                key={this.state.userContext}
                moduleId={params?.moduleId}
                batchId={params?.batchId}
                evaluationId={params?.evaluationId || 0}
                evaluationRunId={params?.evaluationRunId || 0}
                evaluationCategory={params?.evaluationCategory || 0}
                openModuleExplorerPopup={params?.batchId || params?.moduleId ? true : false}/>,
            {
                appView: Skilltron.app.AppHelper.AppViews.PROGRAMS,
                includeScrollExperience: false,
                includeBanner: true,
                toRenderAsLearnerSearchWidget: this.getToRenderAsLearnerSearchWidget(), // Since it is used in Search widget also, Including additional props for topbar in landing page
                selectedDefaultFilters: [],
                isLearnerLandingPage: this.getToRenderAsLearnerSearchWidget()
            }
        )
    },

    routeToNewCorporateLandingPageWithFullScreenPending: function(componentToRender, selectedJourney = 0) {
        if(JSON.stringify(selectedJourney) == '{}')
            selectedJourney = 0;
        return this.routeToLearnerDashboardWithFullScreen(componentToRender, { showOnlyPendingJourney : true, selectedJourney : parseInt(selectedJourney)});
    },

    routeToNewCorporateLandingPageWithFullScreen: function (componentToRender, viewMode = null) {
        if(this.state.appUser?.isLearnerDashboardEnabled()) {
        return this.routeToLearnerDashboardWithFullScreen(componentToRender, {viewMode});
        }
        return this.checkUserAndRender(
            <SkilltronUI.view.corporate.CorporateLandingPageView
                ctrCls="v-span-viewport-below-top-bar gr-full-width widget-full-screen"
                user={this.state.appUser}
                userContext={this.state.userContext}
                key={this.state.userContext}
                fullScreenComponent={componentToRender}
            />,
            {
                appView: Skilltron.app.AppHelper.AppViews.PROGRAMS,
                includeScrollExperience: !Heuristix.support.os.ios,
                noTopBar: true,
            }
        );
    },

    routeToLearnerDashboardWithFullScreen: function (componentToRender, params = {}) {

        return this.checkUserAndRender(
            <LearnerDashboardView 
                user={this.state.appUser}
                key={this.state.userContext}
                fullScreenComponent={componentToRender}
                showOnlyPendingJourney={params?.showOnlyPendingJourney}
                selectedJourney={params?.selectedJourney || 0}
                tabViewState={params?.tabViewState || 0}
                viewMode={params?.viewMode}
            />,
            {
                appView: Skilltron.app.AppHelper.AppViews.PROGRAMS,
                includeScrollExperience: false,// scroll is not needed for dashboard full screen view.
                includeBanner: true,
                toRenderAsLearnerSearchWidget: this.getToRenderAsLearnerSearchWidget(), // Since it is used in Search widget also, Including additional props for topbar in landing page
                selectedDefaultFilters: [],
                isLearnerLandingPage: this.getToRenderAsLearnerSearchWidget()
            }
        )
    },

    routeToNewCorporateLandingPageWithFullScreenWithTab: function (
        componentToRender,
        viewState,
        accordionState
    ) {
        if(this.state.appUser?.isLearnerDashboardEnabled()) {
            return this.routeToLearnerDashboardWithFullScreen(componentToRender, {tabViewState: parseInt(viewState), selectedJourney: parseInt(accordionState)});
        }
        return this.checkUserAndRender(
            <SkilltronUI.view.corporate.CorporateLandingPageView
                ctrCls="v-span-viewport-below-top-bar gr-full-width widget-full-screen"
                user={this.state.appUser}
                userContext={this.state.userContext}
                key={this.state.userContext}
                fullScreenComponent={componentToRender}
                tabViewState={parseInt(viewState)}
                accordionState={parseInt(accordionState)}
            />,
            {
                appView: Skilltron.app.AppHelper.AppViews.PROGRAMS,
                includeScrollExperience: !Heuristix.support.os.ios,
                noTopBar: true,
            }
        );
    },
    routeToSkillsWidgetInFullScreenWithFilterMode: function (filterMode) {
        window.sessionStorage.setItem(
            Skilltron.app.AppHelper.BrowserStorageItems
                .LEARNER_ENROLMENT_TYPE_FOR_SKILLS_WIDGET,
            filterMode
        );
        return this.checkUserAndRender(
            <SkilltronUI.view.corporate.CorporateLandingPageView
                ctrCls="v-span-viewport-below-top-bar gr-full-width widget-full-screen"
                user={this.state.appUser}
                userContext={this.state.userContext}
                key={this.state.userContext}
                fullScreenComponent={"categorizedSkillsView"}
            />,
            {
                appView: Skilltron.app.AppHelper.AppViews.PROGRAMS,
                includeScrollExperience: !Heuristix.support.os.ios,
                noTopBar: true,
            }
        );
    },
    routeToPersonalizedSkillsWidgetInFullScreenWithFilterMode: function (
        filterMode
    ) {
        window.sessionStorage.setItem(
            Skilltron.app.AppHelper.BrowserStorageItems
                .LEARNER_ENROLMENT_TYPE_FOR_SKILLS_WIDGET,
            filterMode
        );
        return this.checkUserAndRender(
            <SkilltronUI.view.corporate.CorporateLandingPageView
                ctrCls="v-span-viewport-below-top-bar gr-full-width widget-full-screen"
                user={this.state.appUser}
                userContext={this.state.userContext}
                key={this.state.userContext}
                fullScreenComponent={"personalizedSkillsView"}
            />,
            {
                appView: Skilltron.app.AppHelper.AppViews.PROGRAMS,
                includeScrollExperience: !Heuristix.support.os.ios,
                noTopBar: true,
            }
        );
    },
    routeToNewCorporateLandingPageEvaluation: function (
        evaluationId,
        evaluationRunId,
        evaluationCategory
    ) {
        if(this.state.appUser?.isLearnerDashboardEnabled()) {
            return this.routeToLearnerDashboard({evaluationId: parseInt(evaluationId), evaluationRunId: parseInt(evaluationRunId), evaluationCategory: parseInt(evaluationCategory)});
        }
        return this.checkUserAndRender(
            <SkilltronUI.view.corporate.CorporateLandingPageView
                ctrCls="v-span-viewport-below-top-bar gr-full-width"
                user={this.state.appUser}
                evaluationId={parseInt(evaluationId)}
                evaluationRunId={parseInt(evaluationRunId)}
                evaluationCategory={parseInt(evaluationCategory)}
                userContext={this.state.userContext}
                key={this.state.userContext}
            />,
            {
                appView: Skilltron.app.AppHelper.AppViews.PROGRAMS,
                includeScrollExperience: !Heuristix.support.os.ios,
                includeBanner: true,
            }
        );
    },
    routeToNewCorporateLandingPageEnrollPopup: function (moduleId, queryParam) {
        var viewSource =
            typeof queryParam == "object" ? queryParam.viewSource : "";
        var category =
            typeof queryParam == "object" ? queryParam.categoryId : "";
        if (viewSource === Skilltron.model.Artifact.ViewSource.EMAIL) {
            sessionStorage.setItem(
                Skilltron.app.AppHelper.BrowserStorageItems.MODULE_VIEW_SOURCE,
                viewSource
            );
            sessionStorage.setItem(
                Skilltron.app.AppHelper.BrowserStorageItems
                    .RECOMMENDATION_CATEGORY,
                category
            );
            Skilltron.app.AppHelper.replaceUrl(
                "/landingpage/{0}".format(moduleId)
            );
        }

        if(this.state.appUser?.isLearnerDashboardEnabled()) {
            return this.routeToLearnerDashboard({moduleId: moduleId});
        }

        return this.checkUserAndRender(
            <SkilltronUI.view.corporate.CorporateLandingPageView
                ctrCls="v-span-viewport-below-top-bar gr-full-width"
                user={this.state.appUser}
                openModuleExplorerPopup={true}
                moduleId={parseInt(moduleId)}
                userContext={this.state.userContext}
                key={this.state.userContext}
            />,
            {
                appView: Skilltron.app.AppHelper.AppViews.PROGRAMS,
                includeScrollExperience: !Heuristix.support.os.ios,
                includeBanner: true,
            }
        );
    },

    routeToJourneyViewPage: function (journeyId) {
        return this.checkUserAndRender(
            <SkilltronUI.view.corporate.developmentjourney.JourneyLandingPageView
                journeyId={journeyId}
                changeUserContext={this.changeUserContext}
                user={this.state.appUser}
            />,
            {
                appView: Skilltron.app.AppHelper.AppViews.PROGRAMS,
                includeScrollExperience: !Heuristix.support.os.ios,
                noTopBar: true,
            }
        );
    },

    routeToNewCorporateLandingPageInvitePopup: function (moduleId, batchId) {
        if(this.state.appUser?.isLearnerDashboardEnabled()) {
            return this.routeToLearnerDashboard({moduleId: moduleId, batchId: batchId});
        }
        return this.checkUserAndRender(
            <SkilltronUI.view.corporate.CorporateLandingPageView
                ctrCls="v-span-viewport-below-top-bar gr-full-width"
                user={this.state.appUser}
                openModuleExplorerPopup={true}
                batchId={parseInt(batchId)}
                moduleId={parseInt(moduleId)}
                userContext={this.state.userContext}
                key={this.state.userContext}
            />,
            {
                appView: Skilltron.app.AppHelper.AppViews.PROGRAMS,
                includeScrollExperience: !Heuristix.support.os.ios,
                includeBanner: true,
            }
        );
    },

    routeToNewCorporateLandingPageExploreTab: function () {
        //var includeScrollExperience = typeof this.state.appUser.isK12Segment === "function" ? (!this.state.appUser.isK12Segment() && Skilltron.model.User.isLearner(this.state.userContext)) : false;
        return this.checkUserAndRender(
            <SkilltronUI.view.corporate.CorporateLandingPageView
                ctrCls="v-span-viewport-below-top-bar gr-full-width"
                viewMode={2}
                user={this.state.appUser}
                userContext={this.state.userContext}
                key={this.state.userContext}
            />,
            {
                appView: Skilltron.app.AppHelper.AppViews.PROGRAMS,
                includeScrollExperience: !Heuristix.support.os.ios,
            }
        );
    },

    routeToNewCorporateLandingPageMyBuzzTab: function () {
        //var includeScrollExperience = typeof this.state.appUser.isK12Segment === "function" ? (!this.state.appUser.isK12Segment() && Skilltron.model.User.isLearner(this.state.userContext)) : false;
        return this.checkUserAndRender(
            <SkilltronUI.view.corporate.CorporateLandingPageView
                ctrCls="v-span-viewport-below-top-bar gr-full-width"
                viewMode={3}
                user={this.state.appUser}
                userContext={this.state.userContext}
                key={this.state.userContext}
            />,
            {
                appView: Skilltron.app.AppHelper.AppViews.PROGRAMS,
                includeScrollExperience: !Heuristix.support.os.ios,
            }
        );
    },

    routeToSkillDetailBuzzView: function (skillId, programId, viewState) {
        programId = parseInt(programId);
        skillId = parseInt(skillId);
        viewState = parseInt(viewState);
        return this.checkUserAndRender(
            <SkilltronUI.view.corporate.SkillDetailsPageView
                user={this.state.appUser}
                isExploreView={false}
                loadingState={this.state.loadingState}
                skillDetailViewState={3}
                tabViewState={viewState}
                userContext={this.state.userContext}
                programId={programId}
                skillId={skillId}
            />,
            {
                appView: Skilltron.app.AppHelper.AppViews.PROGRAMS,
                includeScrollExperience: !Heuristix.support.os.ios,
                noTopBar: true,
            }
        );
    },

    routeToNewCorporateLandingPageMyTeamsTab: function () {
        //var includeScrollExperience = typeof this.state.appUser.isK12Segment === "function" ? (!this.state.appUser.isK12Segment() && Skilltron.model.User.isLearner(this.state.userContext)) : false;
        return this.checkUserAndRender(
            <SkilltronUI.view.corporate.CorporateLandingPageView
                ctrCls="v-span-viewport-below-top-bar gr-full-width"
                viewMode={4}
                user={this.state.appUser}
                userContext={this.state.userContext}
                key={this.state.userContext}
            />,
            {
                appView: Skilltron.app.AppHelper.AppViews.PROGRAMS,
                includeScrollExperience: !Heuristix.support.os.ios,
            }
        );
    },

    routeToNewCorporateLandingPageOrganizationalanalytics: function () {
        //var includeScrollExperience = typeof this.state.appUser.isK12Segment === "function" ? (!this.state.appUser.isK12Segment() && Skilltron.model.User.isLearner(this.state.userContext)) : false;
        return this.checkUserAndRender(
            <SkilltronUI.view.corporate.CorporateLandingPageView
                ctrCls="v-span-viewport-below-top-bar gr-full-width"
                viewMode={5}
                user={this.state.appUser}
                userContext={this.state.userContext}
                key={this.state.userContext}
            />,
            {
                appView: Skilltron.app.AppHelper.AppViews.PROGRAMS,
                includeScrollExperience: true,
                noTopBar: true,
            }
        );
    },

    routeToNewCorporateLandingPageMyLearningTeams: function () {
        //var includeScrollExperience = typeof this.state.appUser.isK12Segment === "function" ? (!this.state.appUser.isK12Segment() && Skilltron.model.User.isLearner(this.state.userContext)) : false;
        return this.checkUserAndRender(
            <SkilltronUI.view.corporate.CorporateLandingPageView
                ctrCls="v-span-viewport-below-top-bar gr-full-width"
                viewMode={6}
                user={this.state.appUser}
                userContext={this.state.userContext}
                key={this.state.userContext}
            />,
            {
                appView: Skilltron.app.AppHelper.AppViews.PROGRAMS,
                includeScrollExperience: true,
                noTopBar: true,
            }
        );
    },

    routeToNewCorporateLandingPageMyDirectReportees: function (tabView) {
        //var includeScrollExperience = typeof this.state.appUser.isK12Segment === "function" ? (!this.state.appUser.isK12Segment() && Skilltron.model.User.isLearner(this.state.userContext)) : false;
        return this.checkUserAndRender(
            <SkilltronUI.view.corporate.CorporateLandingPageView
                ctrCls="v-span-viewport-below-top-bar gr-full-width"
                viewMode={7}
                tabView={parseInt(tabView)}
                user={this.state.appUser}
                userContext={this.state.userContext}
                key={this.state.userContext}
            />,
            {
                appView: Skilltron.app.AppHelper.AppViews.PROGRAMS,
                includeScrollExperience: true,
                noTopBar: true,
            }
        );
    },

    routeToNewCorporateLandingPageMyEventsTab: function () {
        return this.checkUserAndRender(
            <SkilltronUI.view.corporate.CorporateLandingPageView
                ctrCls="v-span-viewport-below-top-bar gr-full-width"
                viewMode={7}
                user={this.state.appUser}
                userContext={this.state.userContext}
                key={this.state.userContext}
            />,
            {
                appView: Skilltron.app.AppHelper.AppViews.PROGRAMS,
                includeScrollExperience: !Heuristix.support.os.ios,
            }
        );
    },

    routeToOtherCourses: function () {
        return this.checkUserAndRender(
            <SkilltronUI.view.course.AllCoursesView
                ctrCls="v-span-viewport-below-top-bar gr-full-width"
                user={this.state.appUser}
                userContext={this.state.userContext}
                key={this.state.userContext}
            />,
            {appView: Skilltron.app.AppHelper.AppViews.PROGRAMS}
        );
    },
    routeToArtifactView: function (id, viewSource, queryParam) {
        var meta =
            Skilltron.model.skill.SkillModule.getDecodedMetaForModuleUrl(id);
        var category =
            typeof queryParam == "object" ? queryParam.categoryId : "";
        if (viewSource === Skilltron.model.Artifact.ViewSource.EMAIL) {
            sessionStorage.setItem(
                Skilltron.app.AppHelper.BrowserStorageItems.MODULE_VIEW_SOURCE,
                viewSource
            );
            sessionStorage.setItem(
                Skilltron.app.AppHelper.BrowserStorageItems
                    .RECOMMENDATION_CATEGORY,
                category
            );
        }
        return this.checkUserAndRender(
            <SkilltronUI.util.ArtifactView
                user={this.state.appUser}
                key={"artifact_{0}".format(id)}
                moduleData={meta}
                userContext={this.state.userContext}
                toUpdateWhatsNew={meta.toUpdateWhatsNew}
                viewSource={
                    viewSource || Skilltron.model.Artifact.ViewSource.LINK
                }
            />,
            {
                appView: Skilltron.app.AppHelper.AppViews.PROGRAMS,
                noTopBar: true,
                includeScrollExperience: true,
            }
        );
    },

    routeToProgramAddition: function () {
        return this.checkUserAndRender(
            <SkilltronUI.view.programs.ProgramsView
                key={V.ProgramsViewTypes.PROGRAM_ADDITION}
                user={this.state.appUser}
                userContext={this.state.userContext}
                viewType={V.ProgramsViewTypes.PROGRAM_ADDITION}
            />,
            {appView: Skilltron.app.AppHelper.AppViews.PROGRAMS}
        );
    },

    routeToProgramEdit: function (programId) {
        programId = parseInt(programId);
        return this.checkUserAndRender(
            <SkilltronUI.view.programs.ProgramsView
                key={"edit-" + programId}
                user={this.state.appUser}
                userContext={this.state.userContext}
                programId={programId}
                viewType={V.ProgramsViewTypes.PROGRAM_EDIT_VIEW}
            />,
            {appView: Skilltron.app.AppHelper.AppViews.PROGRAMS}
        );
    },

    routeToParentWelcome: function () {
        return this.checkUserAndRender(
            <SkilltronUI.view.parent.ParentStudentsView
                user={this.state.appUser}
                userContext={this.state.userContext}
                onStudentSelection={this.impersonateUserAndContext}
            />,
            {appView: Skilltron.app.AppHelper.AppViews.CORPWELCOME}
        );
    },

    routeToCorpLandingPage: function (programId) {
        programId = parseInt(programId);
        return this.checkUserAndRender(
            <SkilltronUI.view.CorpLandingPageView
                user={this.state.appUser}
                userContext={this.state.userContext}
                programId={programId}
            />,
            {appView: Skilltron.app.AppHelper.AppViews.CORPWELCOME}
        );
    },

    routeToSkillAddition: function (programId, programCategoryId) {
        programId = parseInt(programId);
        programCategoryId = parseInt(programCategoryId);
        return this.checkUserAndRender(
            <SkilltronUI.view.CorpLandingPageView
                user={this.state.appUser}
                userContext={this.state.userContext}
                programId={programId}
                programCategoryId={programCategoryId}
                viewType={V.WelcomeViewTypes.SKILL_ADDITION}
            />,
            {appView: Skilltron.app.AppHelper.AppViews.CORPWELCOME}
        );
    },
    routeToSkillEdit: function (programId, skillId) {
        var skillId = parseInt(skillId);
        var programId = parseInt(programId);
        return this.checkUserAndRender(
            <SkilltronUI.view.CorpLandingPageView
                user={this.state.appUser}
                userContext={this.state.userContext}
                entityId={skillId}
                programId={programId}
                viewType={V.WelcomeViewTypes.SKILL_EDIT}
            />,
            {appView: Skilltron.app.AppHelper.AppViews.CORPWELCOME}
        );
    },

    routeToProgramAnalytics: function (programId) {
        return this.checkUserAndRender(
            <SkilltronUI.view.programs.ProgramAnalyticsView
                user={this.state.appUser}
                userContext={this.state.userContext}
                programId={parseInt(programId)}
            />,
            {appView: Skilltron.app.AppHelper.AppViews.CORPWELCOME}
        );
    },

    routeToBuzzPostCreation: function (programId, buzzType) {
        programId = parseInt(programId);
        buzzType = parseInt(buzzType);
        var viewType = V.WelcomeViewTypes.BUZZPOST_CREATION;
        return this.checkUserAndRender(
            <SkilltronUI.view.CorpLandingPageView
                user={this.state.appUser}
                userContext={this.state.userContext}
                programId={programId}
                buzzType={buzzType}
                viewType={viewType}
            />,
            {appView: Skilltron.app.AppHelper.AppViews.CORPWELCOME}
        );
    },
    routeToBuzzPostView: function (programId, buzzPostId) {
        programId = parseInt(programId);
        buzzPostId = parseInt(buzzPostId);
        var viewType = V.WelcomeViewTypes.BUZZPOST_EDIT_VIEW;
        return this.checkUserAndRender(
            <SkilltronUI.view.CorpLandingPageView
                user={this.state.appUser}
                userContext={this.state.userContext}
                programId={programId}
                entityId={buzzPostId}
                viewType={viewType}
            />,
            {appView: Skilltron.app.AppHelper.AppViews.CORPWELCOME}
        );
    },

    routeToLearnerBuzzPostView: function (programId, buzzPostId) {
        programId = parseInt(programId);
        buzzPostId = parseInt(buzzPostId);
        var viewType = V.WelcomeViewTypes.BUZZPOST_EDIT_VIEW;
        return this.checkUserAndRender(
            <SkilltronUI.view.CorpLandingPageView
                user={this.state.appUser}
                userContext={this.state.userContext}
                programId={programId}
                entityId={buzzPostId}
                viewType={viewType}
            />,
            {appView: Skilltron.app.AppHelper.AppViews.CORPWELCOME}
        );
    },

    routeToCorpLandingPageMobile: function (programId) {
        programId = parseInt(programId);
        return this.checkUserAndRender(
            <SkilltronUI.view.MobileCorpLandingPageView
                user={this.state.appUser}
                userContext={this.state.userContext}
                programId={programId}
                key={this.state.userContext}
            />,
            {appView: Skilltron.app.AppHelper.AppViews.CORPWELCOME}
        );
    },
    routeToSkillsPageMobile: function (programId) {
        programId = parseInt(programId);
        return this.checkUserAndRender(
            <SkilltronUI.view.MobileCorpLandingPageView
                user={this.state.appUser}
                userContext={this.state.userContext}
                viewType={V.MobileWelcomeViewTypes.SKILLS}
                programId={programId}
                key={this.state.userContext}
            />,
            {appView: Skilltron.app.AppHelper.AppViews.CORPWELCOME}
        );
    },
    routeToBuzzMobile: function (programId) {
        programId = parseInt(programId);
        return this.checkUserAndRender(
            <SkilltronUI.view.MobileCorpLandingPageView
                user={this.state.appUser}
                userContext={this.state.userContext}
                viewType={V.MobileWelcomeViewTypes.BUZZ}
                programId={programId}
                key={this.state.userContext}
            />,
            {appView: Skilltron.app.AppHelper.AppViews.CORPWELCOME}
        );
    },
    routeToUpcomingliveclassMobile: function (programId) {
        programId = parseInt(programId);
        return this.checkUserAndRender(
            <SkilltronUI.view.MobileCorpLandingPageView
                user={this.state.appUser}
                userContext={this.state.userContext}
                viewType={V.MobileWelcomeViewTypes.UPCOMINGLIVECLASSES}
                programId={programId}
                key={this.state.userContext}
            />,
            {appView: Skilltron.app.AppHelper.AppViews.CORPWELCOME}
        );
    },

    routeToNewSkillDetailsPage: function (
        skillId,
        skillDetailViewState,
        viewState
    ) {
        // var includeScrollExperience = typeof this.state.appUser.isK12Segment === "function" ? (!this.state.appUser.isK12Segment() && Skilltron.model.User.isLearner(this.state.userContext)) : false;
        viewState = parseInt(viewState);
        return this.checkUserAndRender(
            <SkilltronUI.view.corporate.SkillDetailsPageView
                skillId={parseInt(skillId)}
                key={"skill_" + skillId}
                skillDetailViewState={parseInt(skillDetailViewState)}
                tabViewState={viewState}
                user={this.state.appUser}
                userContext={this.state.userContext}
            />,
            {
                appView: Skilltron.app.AppHelper.AppViews.CORPWELCOME,
                includeScrollExperience: !Heuristix.support.os.ios,
                noTopBar: true,
                componentKey: "skill_detail_{0}".format(parseInt(skillId)),
            }
        );
    },

    routeToPersonalizedSkillDetailsPage: function (
        skillId,
        skillDetailViewState,
        viewState,
        skillProficiency = 0
    ) {
        viewState = parseInt(viewState);
        const CompToRender = this.state.appUser?.getLxpConfigurations()?.isEnabled
            ? SkilltronUI.view.corporate.skills.PersonalizedSkillWidgetV2
            : SkilltronUI.view.corporate.PersonalizedSkillDetailsPageView;
        return this.checkUserAndRender(
            <CompToRender
                skillId={parseInt(skillId)}
                key={"skill_" + skillId}
                skillDetailViewState={parseInt(skillDetailViewState)}
                tabViewState={viewState}
                user={this.state.appUser}
                userContext={this.state.userContext}
                currentProficiencyLevel={skillProficiency}
            />,
            {
                appView: Skilltron.app.AppHelper.AppViews.CORPWELCOME,
                includeScrollExperience: !Heuristix.support.os.ios,
                noTopBar: true,
                componentKey: "personalized_skill_detail_{0}".format(
                    parseInt(skillId)
                ),
            }
        );
    },

    routeToContentCollectionDetailsView: function (collectionId) {
        window.location.href.includes("/l/contentCollection/") && window.sessionStorage.setItem(
            Skilltron.app.AppHelper.BrowserStorageItems.CONTENT_COLLECTION_LEARNER_DETAILED,
            collectionId
        );

        return this.checkUserAndRender(
            <SkilltronUI.view.corporate.CorporateLandingPageView
                ctrCls="v-span-viewport-below-top-bar gr-full-width widget-full-screen"
                key={"collection_" + collectionId}
                user={this.state.appUser}
                userContext={this.state.userContext}
                fullScreenComponent={"contentCollection"}
            />,
            {
                appView: Skilltron.app.AppHelper.AppViews.PROGRAMS,
                includeScrollExperience: !Heuristix.support.os.ios,
                noTopBar: true,
                componentKey: "content_collection_detail_{0}".format(parseInt(collectionId)),
            }
        );
    },

    routeToSkillarea: function (skillId) {
        var isMobileOrTabletPortariat =
            Heuristix.support.isMobilePhone() ||
            (Heuristix.support.isTablet() &&
                window.innerHeight > window.innerWidth);
        if (isMobileOrTabletPortariat) {
            return this.checkUserAndRender(
                <SkilltronUI.view.skilldetail.SkillDetailedView
                    skillId={parseInt(skillId)}
                    viewType={V.SkillDetailedViewTypes.USERLISTING}
                    user={this.state.appUser}
                    userContext={this.state.userContext}
                />,
                {
                    appView: Skilltron.app.AppHelper.AppViews.SKILLAREA,
                    entityId: skillId,
                }
            );
        }
        return this.routeToSkillareaModules(skillId);
    },

    routeToSkillareaModules: function (skillId) {
        return this.checkUserAndRender(
            <SkilltronUI.view.skilldetail.SkillDetailedView
                skillId={parseInt(skillId)}
                viewType={V.SkillDetailedViewTypes.MODULES}
                user={this.state.appUser}
                userContext={this.state.userContext}
            />,
            {
                appView: Skilltron.app.AppHelper.AppViews.SKILLAREA,
                entityId: skillId,
            }
        );
    },
    routeToSkillareaAnalytics: function (skillId) {
        return this.checkUserAndRender(
            <SkilltronUI.view.skilldetail.SkillDetailedView
                skillId={parseInt(skillId)}
                viewType={V.SkillDetailedViewTypes.ANALYTICS}
                user={this.state.appUser}
                userContext={this.state.userContext}
            />,
            {
                appView: Skilltron.app.AppHelper.AppViews.SKILLAREA,
                entityId: skillId,
            }
        );
    },
    routeToSkillareaBuzz: function (skillId) {
        return this.checkUserAndRender(
            <SkilltronUI.view.skilldetail.SkillDetailedView
                skillId={parseInt(skillId)}
                viewType={V.SkillDetailedViewTypes.BUZZ}
                user={this.state.appUser}
                userContext={this.state.userContext}
            />,
            {appView: Skilltron.app.AppHelper.AppViews.CORPWELCOME}
        );
    },
    routeToBuzzPostCreationUnderSkill: function (programId, skillId, buzzType) {
        programId = parseInt(programId);
        skillId = parseInt(skillId);
        buzzType = parseInt(buzzType);
        return this.checkUserAndRender(
            <SkilltronUI.view.buzz.BuzzView
                ctrCls="v-span-viewport-below-top-bar gr-full-width"
                viewState={2}
                programId={programId}
                contextId={skillId}
                shareType={
                    Skilltron.model.BuzzPostItem.ShareTypes.SPECIFIC_CONTEXT
                }
                toShowOnlyContentFolders={Skilltron.model.User.isLearner(this.state.userContext) && this.state.appUser.canShowContentFolderTile()}
                buzzType={buzzType}
                user={this.state.appUser}
                userContext={this.state.userContext}
            />,
            {appView: Skilltron.app.AppHelper.AppViews.CORPWELCOME}
        );
    },

    routeToBuzzPostCreationUnderCourse: function (
        programId,
        courseId,
        buzzType
    ) {
        programId = parseInt(programId);
        courseId = parseInt(courseId);
        buzzType = parseInt(buzzType);
        return this.checkUserAndRender(
            <SkilltronUI.view.buzz.BuzzView
                ctrCls="v-span-viewport-below-top-bar gr-full-width"
                viewState={2}
                programId={programId}
                contextId={courseId}
                buzzType={buzzType}
                user={this.state.appUser}
                userContext={this.state.userContext}
            />,
            {appView: Skilltron.app.AppHelper.AppViews.CORPWELCOME}
        );
    },

    routeToBuzzPostCreationUnderTeam: function (contextId) {
        contextId = parseInt(contextId);
        return this.checkUserAndRender(
            <SkilltronUI.view.buzz.BuzzView
                ctrCls="v-span-viewport-below-top-bar gr-full-width"
                viewState={2}
                programId={0}
                shareType={
                    Skilltron.model.BuzzPostItem.ShareTypes.SPECIFIC_TEAM
                }
                contextId={contextId}
                user={this.state.appUser}
                userContext={this.state.userContext}
            />,
            {appView: Skilltron.app.AppHelper.AppViews.CORPWELCOME}
        );
    },

    routeToBuzzPostCreationUnderModule: function (moduleId, buzzType) {
        moduleId = parseInt(moduleId);
        buzzType = parseInt(buzzType);
        return this.checkUserAndRender(
            <SkilltronUI.view.buzz.BuzzView
                ctrCls="v-span-viewport-below-top-bar gr-full-width"
                viewState={2}
                programId={0}
                shareType={
                    Skilltron.model.BuzzPostItem.ShareTypes.SPECIFIC_MODULE
                }
                contextId={moduleId}
                buzzType={buzzType}
                user={this.state.appUser}
                userContext={this.state.userContext}
            />,
            {appView: Skilltron.app.AppHelper.AppViews.CORPWELCOME}
        );
    },

    routeToBuzzPostCreationForSpecific: function (contextId, buzzId) {
        contextId = parseInt(contextId);
        return this.checkUserAndRender(
            <SkilltronUI.view.buzz.BuzzView
                ctrCls="v-span-viewport-below-top-bar gr-full-width"
                viewState={2}
                programId={0}
                shareType={Skilltron.model.BuzzPostItem.ShareTypes.SPECIFIC}
                contextId={contextId}
                incomingBuzzPostId={parseInt(buzzId)}
                user={this.state.appUser}
                userContext={this.state.userContext}
            />,
            {appView: Skilltron.app.AppHelper.AppViews.CORPWELCOME}
        );
    },

    routeToBuzzPostViewUnderTeam: function (contextId, buzzId) {
        contextId = parseInt(contextId);
        return this.checkUserAndRender(
            <SkilltronUI.view.buzz.BuzzView
                ctrCls="v-span-viewport-below-top-bar gr-full-width"
                viewState={2}
                programId={0}
                shareType={
                    Skilltron.model.BuzzPostItem.ShareTypes.SPECIFIC_TEAM
                }
                contextId={contextId}
                incomingBuzzPostId={parseInt(buzzId)}
                user={this.state.appUser}
                userContext={this.state.userContext}
            />,
            {appView: Skilltron.app.AppHelper.AppViews.CORPWELCOME}
        );
    },

    routeToBuzzPostViewUnderSkill: function (programId, skillId, buzzId) {
        programId = parseInt(programId);
        skillId = parseInt(skillId);
        buzzId = parseInt(buzzId);
        return this.checkUserAndRender(
            <SkilltronUI.view.buzz.BuzzView
                ctrCls="v-span-viewport-below-top-bar gr-full-width"
                viewState={2}
                programId={programId}
                contextId={skillId}
                incomingBuzzPostId={buzzId}
                user={this.state.appUser}
                userContext={this.state.userContext}
            />,
            {appView: Skilltron.app.AppHelper.AppViews.CORPWELCOME}
        );
    },

    routeToBuzzPostViewUnderCourse: function (programId, courseId, buzzId) {
        programId = parseInt(programId);
        courseId = parseInt(courseId);
        buzzId = parseInt(buzzId);
        return this.checkUserAndRender(
            <SkilltronUI.view.buzz.BuzzView
                ctrCls="v-span-viewport-below-top-bar gr-full-width"
                viewState={2}
                programId={programId}
                contextId={courseId}
                incomingBuzzPostId={buzzId}
                user={this.state.appUser}
                userContext={this.state.userContext}
            />,
            {appView: Skilltron.app.AppHelper.AppViews.CORPWELCOME}
        );
    },

    routeToBuzzPostViewUnderModule: function (moduleId, buzzId) {
        moduleId = parseInt(moduleId);
        buzzId = parseInt(buzzId);
        return this.checkUserAndRender(
            <SkilltronUI.view.buzz.BuzzView
                ctrCls="v-span-viewport-below-top-bar gr-full-width"
                viewState={2}
                programId={0}
                contextId={moduleId}
                incomingBuzzPostId={buzzId}
                user={this.state.appUser}
                userContext={this.state.userContext}
            />,
            {appView: Skilltron.app.AppHelper.AppViews.CORPWELCOME}
        );
    },

    routeToModule: function (moduleId) {
        return this.checkUserAndRender(
            <SkilltronUI.view.skilldetail.ModuleActivitiesListingView
                uiStateId={moduleId + "-activitieslisting"}
                moduleId={parseInt(moduleId)}
                user={this.state.appUser}
                userContext={this.state.userContext}
            />,
            {
                appView: Skilltron.app.AppHelper.AppViews.MODULE,
                entityId: moduleId,
            }
        );
    },

    routeToClassRoomModule: function (skillId, moduleId, moduleType, meta, queryParams = {}) {
        var metaData =
            Skilltron.model.skill.SkillModule.getDecodedMetaForModuleUrl(meta);
        return this.checkUserAndRender(
            <SkilltronUI.view.skilldetail.ClassRoomDetailedView
                skillId={parseInt(skillId)}
                moduleId={parseInt(moduleId)}
                moduleType={parseInt(moduleType)}
                ctrCls="full-height"
                user={this.state.appUser}
                metaData={metaData}
                userContext={this.state.userContext}
                queryParams={queryParams}
            />,
            {
                appView: Skilltron.app.AppHelper.AppViews.MODULE,
                entityId: moduleId,
            }
        );
    },

    routeToSelfPacedModule: function (skillId, moduleId) {
        return this.checkUserAndRender(
            <SkilltronUI.view.skilldetail.SelfpacedModuleCreationView
                skillId={parseInt(skillId)}
                moduleId={parseInt(moduleId)}
                user={this.state.appUser}
                userContext={this.state.userContext}
            />,
            {
                appView: Skilltron.app.AppHelper.AppViews.MODULE,
                entityId: moduleId,
            }
        );
    },

    routeToMoocModule: function (skillId, moduleId, moduleType, meta) {
        var metaData =
            Skilltron.model.skill.SkillModule.getDecodedMetaForModuleUrl(meta);
        return this.checkUserAndRender(
            <SkilltronUI.view.skilldetail.MoocModuleCreationView
                skillId={parseInt(skillId)}
                moduleId={parseInt(moduleId)}
                metaData={metaData}
                moduleType={parseInt(moduleType)}
                user={this.state.appUser}
                userContext={this.state.userContext}
            />,
            {
                appView: Skilltron.app.AppHelper.AppViews.MODULE,
                entityId: moduleId,
            }
        );
    },

    routeToLiveModule: function (
        skillId,
        moduleId,
        moduleType,
        viewState,
        viewMode
    ) {
        viewState = !viewState ? 1 : viewState;
        viewMode = !viewMode ? 1 : viewMode;
        if (parseInt(moduleType) === 1) {
            return this.checkUserAndRender(
                <SkilltronUI.view.skilldetail.designer.SelfpacedModuleCreationViewV2
                    key={moduleId}
                    skillId={parseInt(skillId)}
                    moduleId={parseInt(moduleId)}
                    moduleType={parseInt(moduleType)}
                    viewState={parseInt(viewState)}
                    user={this.state.appUser}
                    userContext={this.state.userContext}
                />,
                {
                    appView: Skilltron.app.AppHelper.AppViews.MODULE,
                    entityId: moduleId,
                }
            );
        } else {
            return this.checkUserAndRender(
                <SkilltronUI.view.skilldetail.LiveModuleCreationView
                    skillId={parseInt(skillId)}
                    moduleId={parseInt(moduleId)}
                    moduleType={parseInt(moduleType)}
                    viewState={parseInt(viewState)}
                    viewMode={parseInt(viewMode)}
                    user={this.state.appUser}
                    userContext={this.state.userContext}
                />,
                {
                    appView: Skilltron.app.AppHelper.AppViews.MODULE,
                    entityId: moduleId,
                }
            );
        }
    },

    routeToNewSelfpacedModule: function (
        skillId,
        moduleId,
        moduleType,
        meta,
        viewState
    ) {
        viewState = !viewState ? 1 : viewState;
        var metaData =
            Skilltron.model.skill.SkillModule.getDecodedMetaForModuleUrl(meta);
        return this.checkUserAndRender(
            <SkilltronUI.view.skilldetail.designer.SelfpacedModuleCreationViewV2
                key={moduleId}
                skillId={parseInt(skillId)}
                moduleId={parseInt(moduleId)}
                moduleType={parseInt(moduleType)}
                metaData={metaData}
                viewState={parseInt(viewState)}
                user={this.state.appUser}
                userContext={this.state.userContext}
            />,
            {
                appView: Skilltron.app.AppHelper.AppViews.MODULE,
                entityId: moduleId,
            }
        );
    },

    routeToModuleAssignmentSubmission: function (
        skillId,
        moduleId,
        moduleType,
        meta,
        activityId
    ) {
        activityId = parseInt(activityId);
        moduleType = parseInt(moduleType);
        localStorage.setItem(
            Skilltron.app.AppHelper.BrowserStorageItems.ACTIVITY_TO_OPEN,
            activityId
        );
        localStorage.setItem(
            Skilltron.app.AppHelper.BrowserStorageItems.ASSIGNMENT_REVIEW,
            true
        );

        var metaData =
            Skilltron.model.skill.SkillModule.getDecodedMetaForModuleUrl(meta);
        if (
            moduleType ===
            Skilltron.model.skill.SkillModule.ModuleTypes.SELFPACED
        ) {
            return this.checkUserAndRender(
                <SkilltronUI.view.skilldetail.designer.SelfpacedModuleCreationViewV2
                    key={moduleId}
                    skillId={parseInt(skillId)}
                    moduleId={parseInt(moduleId)}
                    moduleType={parseInt(moduleType)}
                    metaData={metaData}
                    viewState={1}
                    user={this.state.appUser}
                    userContext={this.state.userContext}
                />,
                {
                    appView: Skilltron.app.AppHelper.AppViews.MODULE,
                    entityId: moduleId,
                }
            );
        } else if (
            moduleType ===
            Skilltron.model.skill.SkillModule.ModuleTypes.CLASSROOM
        ) {
            return this.checkUserAndRender(
                <SkilltronUI.view.skilldetail.ClassRoomDetailedView
                    skillId={parseInt(skillId)}
                    moduleId={parseInt(moduleId)}
                    moduleType={parseInt(moduleType)}
                    ctrCls="full-height"
                    user={this.state.appUser}
                    metaData={metaData}
                    userContext={this.state.userContext}
                />,
                {
                    appView: Skilltron.app.AppHelper.AppViews.MODULE,
                    entityId: moduleId,
                }
            );
        }
    },

    routeToNewLiveModule: function (
        skillId,
        moduleId,
        moduleType,
        meta,
        viewState
    ) {
        viewState = !viewState ? 1 : viewState;
        var metaData =
            Skilltron.model.skill.SkillModule.getDecodedMetaForModuleUrl(meta);
        return this.checkUserAndRender(
            <SkilltronUI.view.skilldetail.LiveModuleCreationView
                skillId={parseInt(skillId)}
                moduleId={parseInt(moduleId)}
                moduleType={parseInt(moduleType)}
                viewState={parseInt(viewState)}
                metaData={metaData}
                user={this.state.appUser}
                userContext={this.state.userContext}
            />,
            {
                appView: Skilltron.app.AppHelper.AppViews.MODULE,
                entityId: moduleId,
            }
        );
    },

    routeToTestDisprzLiveV2: function (moduleId) {
        return this.checkUserAndRender(
            <SkilltronUI.view.live.DisprzLiveV2
                userContext={this.state.userContext}
                user={this.state.appUser}
                mode={SkilltronUI.view.live.DisprzLiveV2.Modes.TEST}
                isInstructor={true}
                moduleId={parseInt(moduleId)}
            />,
            {
                appView: Skilltron.app.AppHelper.AppViews.MODULE,
                entityId: moduleId,
            }
        );
    },
    routeToPrepareDisprzLiveV2: function (moduleId) {
        return this.checkUserAndRender(
            <SkilltronUI.view.live.DisprzLiveV2
                userContext={this.state.userContext}
                user={this.state.appUser}
                mode={SkilltronUI.view.live.DisprzLiveV2.Modes.PREPARE}
                isInstructor={true}
                moduleId={parseInt(moduleId)}
            />,
            {
                appView: Skilltron.app.AppHelper.AppViews.MODULE,
                entityId: moduleId,
            }
        );
    },
    routeToReplayDisprzLiveV2: function (moduleId) {
        return this.checkUserAndRender(
            <SkilltronUI.view.live.DisprzLiveV2
                userContext={this.state.userContext}
                user={this.state.appUser}
                mode={SkilltronUI.view.live.DisprzLiveV2.Modes.REPLAY}
                isInstructor={true}
                moduleId={parseInt(moduleId)}
            />,
            {
                appView: Skilltron.app.AppHelper.AppViews.MODULE,
                entityId: moduleId,
            }
        );
    },
    routeToStartClassroomGameinarSession: function (
        moduleId,
        batchId,
        entityId,
        entityType,
        sessionId
    ) {
        return this.checkUserAndRender(
            <GameinarLearnerTrainerRedirect
                userContext={this.state.userContext}
                user={this.state.appUser}
                entityId={parseInt(entityId)}
                entityType={parseInt(entityType)}
                moduleId={parseInt(moduleId)}
                batchId={parseInt(batchId)}
                mode={SkilltronUI.view.live.DisprzLiveV2.Modes.LIVE}
                isInstructor={true}
                gameinarSessionId={sessionId}
            />,
            {
                appView: Skilltron.app.AppHelper.AppViews.MODULE,
                entityId: moduleId,
            }
        );
    },
    routeToPrepareClassroomGameinarSession: function (
        moduleId,
        batchId,
        entityId,
        entityType,
        sessionId
    ) {
        return this.checkUserAndRender(
            <GameinarLearnerTrainerRedirect
                userContext={this.state.userContext}
                user={this.state.appUser}
                entityId={parseInt(entityId)}
                entityType={parseInt(entityType)}
                moduleId={parseInt(moduleId)}
                batchId={parseInt(batchId)}
                mode={SkilltronUI.view.live.DisprzLiveV2.Modes.PREPARE}
                isInstructor={true}
                gameinarSessionId={sessionId}
            />,
            {
                appView: Skilltron.app.AppHelper.AppViews.MODULE,
                entityId: moduleId,
            }
        );
    },
    routeToJoinClassroomGameinarSession: function (sessionId) {
        return this.checkUserAndRender(<GameinarLearnerTrainerRedirect
                userContext={this.state.userContext}
                user={this.state.appUser}
                mode={SkilltronUI.view.live.DisprzLiveV2.Modes.LIVE}
                isInstructor={false}
                gameinarSessionId={sessionId}
            />,
            {
                appView: Skilltron.app.AppHelper.AppViews.MODULE,
                entityId: sessionId,
            }
        );
    },
    routeToStartGameinarSession: function (moduleId, batchId) {
        return this.checkUserAndRender(
            <SkilltronUI.view.live.GameinarSession
                userContext={this.state.userContext}
                user={this.state.appUser}
                batchId={parseInt(batchId)}
                mode={SkilltronUI.view.live.DisprzLiveV2.Modes.LIVE}
                isInstructor={true}
                moduleId={parseInt(moduleId)}
            />,
            {
                appView: Skilltron.app.AppHelper.AppViews.MODULE,
                entityId: moduleId,
            }
        );
    },
    routeToPrepareGameinarSession: function (moduleId, batchId) {
        return this.checkUserAndRender(
            <SkilltronUI.view.live.GameinarSession
                userContext={this.state.userContext}
                user={this.state.appUser}
                batchId={parseInt(batchId)}
                mode={SkilltronUI.view.live.DisprzLiveV2.Modes.PREPARE}
                isInstructor={true}
                moduleId={parseInt(moduleId)}
            />,
            {
                appView: Skilltron.app.AppHelper.AppViews.MODULE,
                entityId: moduleId,
            }
        );
    },
    routeToJoinGameinarSession: function (
        moduleId,
        batchId,
        gameinarSessionId
    ) {
        return this.checkUserAndRender(
            <SkilltronUI.view.live.GameinarSession
                userContext={this.state.userContext}
                user={this.state.appUser}
                mode={SkilltronUI.view.live.DisprzLiveV2.Modes.LIVE}
                isInstructor={false}
                batchId={parseInt(batchId)}
                gameinarSessionId={gameinarSessionId}
                moduleId={parseInt(moduleId)}
            />,
            {
                appView: Skilltron.app.AppHelper.AppViews.MODULE,
                entityId: moduleId,
            }
        );
    },
    routeToStartDisprzLiveV2: function (moduleId) {
        return this.checkUserAndRender(
            <SkilltronUI.view.live.DisprzLiveV2
                userContext={this.state.userContext}
                user={this.state.appUser}
                mode={SkilltronUI.view.live.DisprzLiveV2.Modes.LIVE}
                isInstructor={true}
                moduleId={parseInt(moduleId)}
            />,
            {
                appView: Skilltron.app.AppHelper.AppViews.MODULE,
                entityId: moduleId,
            }
        );
    },
    routeToJoinDisprzLiveV2: function (moduleId) {
        return this.checkUserAndRender(
            <SkilltronUI.view.live.DisprzLiveV2
                userContext={this.state.userContext}
                user={this.state.appUser}
                mode={SkilltronUI.view.live.DisprzLiveV2.Modes.LIVE}
                moduleId={parseInt(moduleId)}
            />,
            {
                appView: Skilltron.app.AppHelper.AppViews.MODULE,
                entityId: moduleId,
            }
        );
    },
    routeToLearnerExternalLiveModuleReplay: function (moduleId) {
        return this.checkUserAndRender(
            <SkilltronUI.view.live.ViewExternalReplay
                userContext={this.state.userContext}
                user={this.state.appUser}
                moduleId={parseInt(moduleId)}
            />,
            {
                appView: Skilltron.app.AppHelper.AppViews.MODULE,
                entityId: moduleId,
            }
        );
    },
    routeToExternalLiveModuleReplay: function (skillId, moduleId) {
        return this.checkUserAndRender(
            <SkilltronUI.view.live.ViewExternalReplay
                userContext={this.state.userContext}
                user={this.state.appUser}
                skillId={parseInt(skillId)}
                isInstructor={true}
                moduleId={parseInt(moduleId)}
            />,
            {
                appView: Skilltron.app.AppHelper.AppViews.MODULE,
                entityId: moduleId,
            }
        );
    },
    routeToLiveModuleView: function (moduleId, mode) {
        return this.checkUserAndRender(
            <SkilltronUI.util.LiveModuleActivitySwitching
                userContext={this.state.userContext}
                user={this.state.appUser}
                liveClassMode={parseInt(mode)}
                moduleId={parseInt(moduleId)}
            />,
            {
                appView: Skilltron.app.AppHelper.AppViews.MODULE,
                entityId: moduleId,
            }
        );
    },
    routeToLearnerLiveModuleView: function (liveSessionId, queryParams) {
        if (typeof queryParams === "string") {
            return this.checkModalMessageAndRender(
                <SkilltronUI.view.RegistrationView
                    user={this.state.appUser}
                    retrievingUser={this.state.retrievingUser}
                    queryParams={queryParams}
                />,
                {
                    bypassPendingSurveys: true,
                }
            );
        }

        return this.checkUserAndRender(
            <SkilltronUI.util.LearnerLiveModuleActivitiesView
                liveSessionId={parseInt(liveSessionId)}
                user={this.state.appUser}
                userContext={this.state.userContext}
            />,
            {
                appView: Skilltron.app.AppHelper.AppViews.MODULE,
                entityId: liveSessionId,
            }
        );
    },
    routeToRegisterGameinarSession: function (gameinarSessionId, queryParams) {
        return this.checkModalMessageAndRender(
            <SkilltronUI.view.RegistrationView
                user={this.state.appUser}
                queryParams={queryParams}
                gameinarSessionId={gameinarSessionId}
                retrievingUser={this.state.retrievingUser}
            />,
            {
                bypassPendingSurveys: true,
            }
        );
    },
    routeToThankyouPage: function () {
        return <SkilltronUI.view.RegistrationView viewState={4}/>;
    },
    routeToPostAuthLandingUrl: function (postAuthLandingUrl) {
        return this.checkUserAndNavigate(
            decodeURIComponent(postAuthLandingUrl),
            {appView: Skilltron.app.AppHelper.AppViews.CORPWELCOME}
        );
    },
    routeToHostedModule: function (moduleId) {
        return this.checkUserAndRender(
            <SkilltronUI.view.skilldetail.ModuleActivitiesListingView
                uiStateId={moduleId + "-activitieslisting"}
                moduleId={parseInt(moduleId)}
                user={this.state.appUser}
                isHostedModule={true}
                userContext={this.state.userContext}
            />,
            {
                appView: Skilltron.app.AppHelper.AppViews.MODULE,
                entityId: moduleId,
            }
        );
    },
    routeToModuleActivity: function (moduleId, activityId) {
        return this.checkUserAndRender(
            <SkilltronUI.view.skilldetail.ModuleActivitiesListingView
                uiStateId={moduleId + "-activitieslisting"}
                moduleId={parseInt(moduleId)}
                user={this.state.appUser}
                activityIdToTrigger={parseInt(activityId)}
                userContext={this.state.userContext}
            />,
            {
                appView: Skilltron.app.AppHelper.AppViews.MODULE,
                entityId: moduleId,
            }
        );
    },
    routeToMoocModuleActivity: function (moduleId, activityId) {
        return this.checkUserAndRender(
            <SkilltronUI.view.skilldetail.ModuleActivitiesListingView
                uiStateId={moduleId + "-activitieslisting"}
                moduleId={parseInt(moduleId)}
                user={this.state.appUser}
                isHostedModule={true}
                activityIdToTrigger={parseInt(activityId)}
                userContext={this.state.userContext}
            />,
            {
                appView: Skilltron.app.AppHelper.AppViews.MODULE,
                entityId: moduleId,
            }
        );
    },
    routeToActivity: function (activityType, activityId, activityIsNew) {
        var activityData = {
            activityType: parseInt(activityType),
            activityId: parseInt(activityId),
            isNew: activityIsNew === "true",
        };
        return this.checkUserAndRender(
            <SkilltronUI.view.ActivityViewHelper
                user={this.state.appUser}
                activityData={activityData}
                userContext={this.state.userContext}
            />,
            {
                appView: Skilltron.app.AppHelper.AppViews.ACTIVITY,
                entityId: activityId,
            }
        );
    },
    routeToUserProfile: function () {
        return this.checkUserAndRender(
            <SkilltronUI.view.UserProfileView
                userData={this.state.appUser}
                userContext={this.state.userContext}
                onSave={this.updateAppUserWithLatestProfile}
                handleUserImageOrStyleUpdation={this.handleUserImageOrStyleUpdation}
            />,
            {appView: Skilltron.app.AppHelper.AppViews.USERPROFILE}
        );
    },
    routeToReportHub: function () {
        return this.checkUserAndRender(
            <SkilltronUI.view.ReportHubView
                user={this.state.appUser}
                userContext={this.state.userContext}
            />,
            {
                appView: Skilltron.app.AppHelper.AppViews.REPORTHUB,
                noTopBar: true,
                includeScrollExperience: true,
            }
        );
    },
    routeToTrainingCalendar: function () {
        return this.checkUserAndRender(
            <SkilltronUI.view.TrainingCalendarView
                user={this.state.appUser}
                userContext={this.state.userContext}
            />,
            {appView: Skilltron.app.AppHelper.AppViews.TRAININGCALENDAR}
        );
    },

    routeToTeamsView: function (viewState) {
        return this.checkUserAndRender(
            <SkilltronUI.view.teams.TeamsView
                user={this.state.appUser}
                ctrCls={"teams-view-ctr"}
                viewState={parseInt(viewState)}
                userContext={this.state.userContext}
            />,
            {appView: Skilltron.app.AppHelper.AppViews.CORPWELCOME}
        );
    },

    routeToStudentProgressReport: function () {
        return this.checkUserAndRender(
            <SkilltronUI.view.StudentLearningAnalyticsView
                user={this.state.appUser}
                userContext={this.state.userContext}
            />,
            {appView: Skilltron.app.AppHelper.AppViews.CORPWELCOME}
        );
    },

    routeToJoinClassroomTeamsSession: function (userId, sessionId) {
        return this.checkUserAndRender(<GetLiveProviderJoinURL
            userId={userId}
            mode={SkilltronUI.view.live.DisprzLiveV2.Modes.LIVE}
            sessionId={sessionId}
            user={this.state.appUser}
            userContext={this.state.userContext}
        />,
        {
            appView: Skilltron.app.AppHelper.AppViews.MODULE,
            entityId: sessionId,
        }
    );
        },


    routeToAdminModule: function (viewType, searchParams) {
        viewType = !searchParams ? undefined : viewType || undefined;
        return this.checkUserAndRender(
            <SkilltronUI.view.admin.AdministrationView
                user={this.state.appUser}
                viewType={viewType}
                userContext={this.state.userContext}
            />,
            {
                appView: Skilltron.app.AppHelper.AppViews.ADMINISTRATION,
                includeScrollExperience: viewType
                    ? !Heuristix.support.os.ios
                    : Heuristix.support.os.ios,
                noTopBar: viewType ? true : false,
            }
        );
    },

    routeToAdminModuleWithViewMode: function (viewType, viewMode) {
        return this.checkUserAndRender(
            <SkilltronUI.view.admin.AdministrationView
                user={this.state.appUser}
                viewType={viewType}
                viewMode={viewMode}
                userContext={this.state.userContext}
            />,
            {
                appView: Skilltron.app.AppHelper.AppViews.ADMINISTRATION,
                includeScrollExperience: !Heuristix.support.os.ios,
                noTopBar: true,
            }
        );
    },

    /*routeToCourses: function () {
     return this.checkUserAndRender(
     <SkilltronUI.view.courses.CoursesView user={this.state.appUser} userContext={this.state.userContext}
     key={this.state.userContext}/>,
     {appView: Skilltron.app.AppHelper.AppViews.COURSES});
     },

     routeToAddCourse: function () {
     return this.checkUserAndRender(
     <SkilltronUI.view.courses.AddCourseView user={this.state.appUser} userContext={this.state.userContext}
     key={this.state.userContext}/>,
     {appView: Skilltron.app.AppHelper.AppViews.ADDCOURSE});
     },*/

    routeToCourseUserManagement: function (courseId) {
        courseId = parseInt(courseId);
        return this.checkUserAndRender(
            <SkilltronUI.view.courses.CourseUserManagementView
                user={this.state.appUser}
                userContext={this.state.userContext}
                courseId={courseId}
            />,
            {appView: Skilltron.app.AppHelper.AppViews.CORPWELCOME}
        );
    },

    routeToLessonsUnderCourse: function (courseId) {
        courseId = parseInt(courseId);
        return this.checkUserAndRender(
            <SkilltronUI.view.CourseDetailedView
                user={this.state.appUser}
                userContext={this.state.userContext}
                courseId={courseId}
                key={this.state.userContext}
            />,
            {appView: Skilltron.app.AppHelper.AppViews.CORPWELCOME}
        );
    },

    routeToLessonsUnderCourseWithLesson: function (courseId, lessonId) {
        courseId = parseInt(courseId);
        lessonId = parseInt(lessonId);
        return this.checkUserAndRender(
            <SkilltronUI.view.CourseDetailedView
                user={this.state.appUser}
                userContext={this.state.userContext}
                courseId={courseId}
                lessonId={lessonId}
                key={this.state.userContext}
            />,
            {appView: Skilltron.app.AppHelper.AppViews.CORPWELCOME}
        );
    },

    routeToLessonsUnderCourseWithLessonAndActivity: function (
        courseId,
        lessonId,
        activityId
    ) {
        courseId = parseInt(courseId);
        lessonId = parseInt(lessonId);
        activityId = parseInt(activityId);
        return this.checkUserAndRender(
            <SkilltronUI.view.CourseDetailedView
                user={this.state.appUser}
                userContext={this.state.userContext}
                courseId={courseId}
                lessonId={lessonId}
                activityId={activityId}
                key={this.state.userContext}
            />,
            {appView: Skilltron.app.AppHelper.AppViews.CORPWELCOME}
        );
    },
    routeToCourseLevelBuzz: function (courseId) {
        courseId = parseInt(courseId);
        return this.checkUserAndRender(
            <SkilltronUI.view.CourseDetailedView
                user={this.state.appUser}
                userContext={this.state.userContext}
                courseId={courseId}
                selectedTab={2}
                key={this.state.userContext}
            />,
            {appView: Skilltron.app.AppHelper.AppViews.CORPWELCOME}
        );
    },
    routeToCourseLevelVault: function (courseId) {
        courseId = parseInt(courseId);
        return this.checkUserAndRender(
            <SkilltronUI.view.CourseDetailedView
                user={this.state.appUser}
                userContext={this.state.userContext}
                courseId={courseId}
                selectedTab={3}
                key={this.state.userContext}
            />,
            {appView: Skilltron.app.AppHelper.AppViews.CORPWELCOME}
        );
    },

    routeToBatchControl: function (courseId) {
        courseId = parseInt(courseId);
        return this.checkUserAndRender(
            <SkilltronUI.view.courses.CourseUserManagementView
                inBatchControlMode={true}
                user={this.state.appUser}
                userContext={this.state.userContext}
                courseId={courseId}
            />,
            {appView: Skilltron.app.AppHelper.AppViews.CORPWELCOME}
        );
    },

    routeToGradeBook: function (courseId) {
        courseId = parseInt(courseId);
        return this.checkUserAndRender(
            <SkilltronUI.view.gradebook.GradebookListing
                courseId={courseId}
                user={this.state.appUser}
                userContext={this.state.userContext}
            />,
            {appView: Skilltron.app.AppHelper.AppViews.CORPWELCOME}
        );
    },

    routeToJourney: function (journeyId, journeyView) {
        journeyId = parseInt(journeyId);
        journeyView = parseInt(journeyView);
        return this.checkUserAndRender(
            <SkilltronUI.view.JourneyView
                user={this.state.appUser}
                userContext={this.state.userContext}
                journeyId={journeyId}
                journeyView={journeyView}
                key={journeyId}
                ctrCls="v-span-viewport-below-top-bar gr-full-width"
            />,
            {appView: Skilltron.app.AppHelper.AppViews.CORPWELCOME}
        );
    },

    routeToJourneySKillExploreViewForLearner: function (journeyId) {
        journeyId = parseInt(journeyId);
        return this.checkUserAndRender(
            <SkilltronUI.view.CorpJourneyExploreMoreSkillsView
                user={this.state.appUser}
                journeyId={journeyId}
                key={journeyId}
                ctrCls="v-span-viewport-below-top-bar gr-full-width"
            />,
            {
                appView: Skilltron.app.AppHelper.AppViews.CORPWELCOME,
                includeScrollExperience: true,
                noTopBar: true,
            }
        );
    },

    routeToJourneyCreation: function () {
        return this.checkUserAndRender(
            <SkilltronUI.view.JourneyView
                user={this.state.appUser}
                userContext={this.state.userContext}
                ctrCls="v-span-viewport-below-top-bar gr-full-width"
            />,
            {appView: Skilltron.app.AppHelper.AppViews.CORPWELCOME}
        );
    },

    routeToMasterJourneyView: function () {
        return this.checkUserAndRender(
            <SkilltronUI.view.SkillMasterJourneyView
                user={this.state.appUser}
                userContext={this.state.userContext}
            />,
            {appView: Skilltron.app.AppHelper.AppViews.CORPWELCOME}
        );
    },

    routeToIdapJourneyView: function () {
        return this.checkUserAndRender(
            <SkilltronUI.view.IDAPCreationView
                user={this.state.appUser}
                userId={this.state.appUser.userId}
                userName={this.state.appUser.userName}
                userContext={this.state.userContext}
            />,
            {appView: Skilltron.app.AppHelper.AppViews.CORPWELCOME}
        );
    },

    routeToSkillMasterIdapJourneyView: function (userId, userName) {
        return this.checkUserAndRender(
            <SkilltronUI.view.IDAPCreationView
                user={this.state.appUser}
                userId={parseInt(userId)}
                userName={atob(userName)}
                userContext={this.state.userContext}
            />,
            {appView: Skilltron.app.AppHelper.AppViews.CORPWELCOME}
        );
    },

    routeToJourneyManager: function (journeyId, learnerUserId) {
        journeyId = parseInt(journeyId);
        learnerUserId = parseInt(learnerUserId);

        return this.checkUserAndRender(
            <SkilltronUI.view.JourneyView
                user={this.state.appUser}
                userContext={this.state.userContext}
                journeyId={journeyId}
                key={journeyId}
                learnerUserId={learnerUserId}
                isInApprovalMode={true}
                ctrCls="v-span-viewport-below-top-bar gr-full-width"
            />,
            {appView: Skilltron.app.AppHelper.AppViews.CORPWELCOME}
        );
    },

    routeToJourneyListing: function () {
        return this.checkUserAndRender(
            <SkilltronUI.view.JourneyListingView
                user={this.state.appUser}
                userContext={this.state.userContext}
                ctrCls="v-span-viewport-below-top-bar gr-full-width"
            />,
            {appView: Skilltron.app.AppHelper.AppViews.CORPWELCOME}
        );
    },

    routeToTeamListing: function () {
        return this.checkUserAndRender(
            <SkilltronUI.view.LearningTeamListingView
                user={this.state.appUser}
                userContext={this.state.userContext}
                ctrCls="v-span-viewport-below-top-bar gr-full-width teams-view"
            />,
            {appView: Skilltron.app.AppHelper.AppViews.CORPWELCOME}
        );
    },

    routeToTeam: function (teamId) {
        teamId = parseInt(teamId);
        return this.checkUserAndRender(
            <SkilltronUI.view.LearningTeamView
                user={this.state.appUser}
                userContext={this.state.userContext}
                teamId={teamId}
                isNew={false}
                ctrCls="v-span-viewport-below-top-bar gr-full-width teams-view"
            />,
            {
                appView: Skilltron.app.AppHelper.AppViews.CORPWELCOME,
                includeScrollExperience: true,
                noTopBar: true,
            }
        );
    },

    routeToTeamsCreation: function (creationMode) {
        let creationType = parseInt(creationMode);
        return this.checkUserAndRender(
            <SkilltronUI.view.LearningTeamView
                isNew={true}
                user={this.state.appUser}
                userContext={this.state.userContext}
                ctrCls="v-span-viewport-below-top-bar gr-full-width teams-view"
                creationMode={creationType}
            />,
            {appView: Skilltron.app.AppHelper.AppViews.CORPWELCOME}
        );
    },

    routeToLearnerWalletPage: function () {
        return this.checkUserAndRender(
            <SkilltronUI.view.corporate.LearningWalletDashboard
                user={this.state.appUser}
                userContext={this.state.userContext}
                ctrCls="v-span-viewport-below-top-bar gr-full-width teams-view"
            />,
            {
                appView: Skilltron.app.AppHelper.AppViews.CORPWELCOME,
                includeScrollExperience: true,
                noTopBar: true,
            }
        );
    },

    routeToLearnerWalletPageWithStatus: function (status) {
        return this.checkUserAndRender(
            <SkilltronUI.view.corporate.LearningWalletDashboard
                user={this.state.appUser}
                userContext={this.state.userContext}
                walletRechargeStatus={status}
                ctrCls="v-span-viewport-below-top-bar gr-full-width teams-view"
            />,
            {
                appView: Skilltron.app.AppHelper.AppViews.CORPWELCOME,
                includeScrollExperience: true,
                noTopBar: true,
            }
        );
    },

    routeToNoLicenseAssigned: function(encodedUserObj){
        var unlicensedUserObj = localStorage.getItem(Skilltron.app.AppHelper.BrowserStorageItems.UNLICENSED_USER_OBJECT);
        localStorage.removeItem(Skilltron.app.AppHelper.BrowserStorageItems.UNLICENSED_USER_OBJECT);
        if(encodedUserObj === unlicensedUserObj)
            return <NoLicenseAssignedView />
        return this.notFound();
    },

    routeToIFrameViewer(iframeConfig){
        const config = Skilltron.model.skill.SkillModule.getDecodedMetaForModuleUrl(iframeConfig);
        return this.checkUserAndRender(
                        <ExternalMoreMenuContainer
                            user={this.state.appUser}
                            userContext={this.state.userContext}
                            pageUrl={config.url}/>,
                   
                    {});
    }
};
