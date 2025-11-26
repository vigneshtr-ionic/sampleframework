import {setRefreshProgram} from "../redux/actions/program/ProgramActions";
import {connect} from "react-redux";
import {setRefreshSkill} from "../redux/actions/skill/SkillActions";
import {setRefreshModule} from "../redux/actions/module/ModuleActions";
import {destroyCurrentSessionStore} from "../redux/reducers/rootActions";
import ClassroomAttendanceListModal from "../views/skilldetail/designer/classroommodule/ClassroomAttendanceListModal";
import {Actions,AppTypes,ViewSources} from "../model/enum/LoggerTypes";
import {logActionEvent} from "../helpers/LogHelper";
import { SearchVersions } from "../model/enum/SearchVersions";
import ApprovalWorkflowLearnerWidget from '../views/corporate/approvalWorkflow/ApprovalWorkflowLearnerWidget';
import { ApprovalWorkflowWidgetType } from '../model/enum/ApprovalWorkflowEnum';
import LearningTeamCoachMark from "../views/learningteam/LearningTeamCoachMark";
import {setCanShowTimer} from "../redux/actions/impersonatedUser/impersonatedUserAction";
import withImpersonatedUserTimer from "./hoc/withImpersonatedUserTimer";
import PlatformLinkQrCodePopup from "./PlatformLinkQrCodePopup";
import DisprzDialogBox from "./disprz-components/DialogBox/DisprzDialogBox";
import POST_MESSAGE_TYPE from "../model/enum/PostMessageType";
import CollapsibleLearnerTopBar from "./CollapsibleLearnerTopBar";
import withMoreCustomMenu from "./hoc/moreMenu/withMoreCustomMenu";

Skilltron.app.AppHelper.reactNamespace("SkilltronUI");

const CollapsibleTopBar = React.createClass({
    autoCollapseTopBarTimer: null,

    propTypes: {
        appView: React.PropTypes.number,
        userContext: React.PropTypes.number.isRequired,
        onUserContextChange: React.PropTypes.func,
        onUserLoggedOut: React.PropTypes.func,
        onHome: React.PropTypes.func,
        onUpdateLanguage: React.PropTypes.func,
        user: React.PropTypes.object,
        ctrCls: React.PropTypes.string,
        searchText: React.PropTypes.string,
        skillIdFilter: React.PropTypes.number,
        isBannerBg: React.PropTypes.bool,
        selectedDefaultFilters: React.PropTypes.array,
        toRenderAsLearnerSearchWidget: React.PropTypes.bool,
        isLearnerLandingPage: React.PropTypes.bool,
        newSearchMetaData: React.PropTypes.string,
        // autoCollapseTime: React.PropTypes.number
    },

    getDefaultProps: function () {
        return {
            onUserContextChange: Utils.emptyFn,
            onUserLoggedOut: Utils.emptyFn,
            onHome: Utils.emptyFn,
            onUpdateLanguage: Utils.emptyFn,
            ctrCls: "",
            searchText: "",
            skillIdFilter: 0,
            isBannerBg: false,
            selectedDefaultFilters: [],
            toRenderAsLearnerSearchWidget: false,
            isLearnerLandingPage: false,
            searchUserPreference:0,
            newSearchMetaData: ''
            // autoCollapseTime: 10
        };
    },

    userContextMap: null,

    getInitialState: function () {
        // Initializing this object inside getInitialState, since getLocaleText should be ready
        this.userContextMap = {
            1: {label: S.getLocaleText("common.skillMaster"), iconCls: "icon-skill-master"},
            2: {label: S.getLocaleText("common.learner"), iconCls: "icon-learner"},
            3: {label: S.getLocaleText("common.administrator"), iconCls: "icon-administrator"},
            4: {label: S.getLocaleText("common.teacher"), iconCls: "icon-skill-master"},
            5: {label: S.getLocaleText("common.student"), iconCls: "icon-learner"},
            6: {label: S.getLocaleText("common.parent"), iconCls: "icon-skill-master"},
            7: {label: S.getLocaleText("common.administrator"), iconCls: "icon-administrator"},
        };

        return {
            isCollapsed: false,
            userContextValue: this.props.userContext,
            fetchingNotifications: false,
            showNotification: false,
            notificationsCount: 0,
            isSearchPerformed: false,
            liveModuleLessonIds: [], // Used for CORP flow
            isSearchInFocus: false,
            userImage: this.props.user.getThumbnailUrl(),
            showClassroomAttendancePopup: false,
            showFeedbackPopup: false,
            approverPageToView: "",
            searchUserPreference:"",
            shouldShowCoachMark:true,
            showSearchExpiryAlert:false,
            canRenderPlatformLinkQrCodePopup: false
        };
    },

    componentDidMount: function () {
        Skilltron.app.AppHelper.bind("appflow:opennotification", this.toggleNotificationDisplay, this);
        Skilltron.app.AppHelper.bind("corporateflow:refreshNotificationCount", this.fetchNotificationCountAndUpdate, this);
        Skilltron.app.AppHelper.bind("corporateflow:updateThumbnailUrl", this.updateThumbnailUrl,this);
        Skilltron.app.AppHelper.bind("appflow:performLogout", this.performLogout,this);
        // For Corp flow, when live module starts for learner and skillmaster
        if ((Skilltron.model.User.isLearner(this.props.userContext) || Skilltron.model.User.isTeacher(this.props.userContext)) && !this.props.user.isK12Segment()) {
            Skilltron.app.LiveSessionsHelper.bind("liveclass:started", this.indicateClassInProgress, this);
            Skilltron.app.LiveSessionsHelper.bind("liveclass:ended", this.removeClassInProgress, this);
        }
        if (Skilltron.model.User.isTeacher(this.props.userContext)) {
            Skilltron.app.LiveSessionsHelper.bind("liveclass:activitySubmitted", this.liveClassActivitySubmitted);
        }
        this.fetchNotificationCountAndUpdate({});

        /*var eventNames = ['oTransitionEnd', 'webkitTransitionEnd', 'transitionend', 'MSTransitionEnd', 'otransitionend'];
         eventNames.forEach(function (eventType) {
         this.refs.topbarContainer.addEventListener(eventType, this.transitionEndHandler, false);
         }, this);

         this.autoCollapseTopBarTimer = setTimeout(this.collapseTopBar, this.props.autoCollapseTime * 1000);*/
    },

    componentWillUnmount: function () {
        Skilltron.app.AppHelper.unbind("appflow:opennotification", this.toggleNotificationDisplay, this);
        Skilltron.app.AppHelper.unbind("corporateflow:refreshNotificationCount", this.fetchNotificationCountAndUpdate, this);
        Skilltron.app.AppHelper.unbind("corporateflow:updateThumbnailUrl", this.updateThumbnailUrl,this);
        Skilltron.app.AppHelper.unbind("appflow:performLogout", this.performLogout,this);
        // For Corp flow, when live module starts for learner and skillmaster
        if ((Skilltron.model.User.isLearner(this.props.userContext) || Skilltron.model.User.isTeacher(this.props.userContext)) && !this.props.user.isK12Segment()) {
            Skilltron.app.LiveSessionsHelper.unbind("liveclass:started", this.indicateClassInProgress, this);
            Skilltron.app.LiveSessionsHelper.unbind("liveclass:ended", this.removeClassInProgress, this);
        }

        /*var eventNames = ['oTransitionEnd', 'webkitTransitionEnd', 'transitionend', 'MSTransitionEnd', 'otransitionend'];
         eventNames.forEach(function (eventType) {
         this.refs.topbarContainer.removeEventListener(eventType, this.transitionEndHandler);
         }, this);

         if (this.autoCollapseTopBarTimer) {
         clearTimeout(this.autoCollapseTopBarTimer);
         }*/
    },

    componentDidUpdate: function (prevProps,prevState) {
        if(prevState.showFeedbackPopup !== this.state.showFeedbackPopup && this.state.showFeedbackPopup){
            this.refs.feedback?.addEventListener("submit-feedback",this.redirectingToOldSearch);
            this.refs.feedback?.addEventListener("close-feedback-popup", this.closeFeedbackPopup);
        } else if(prevState.showFeedbackPopup !== this.state.showFeedbackPopup) {
            this.refs.feedback?.removeEventListener("close-feedback",this.closeFeedback);
            logActionEvent(
                AppTypes.SEARCH,
                Actions.SEARCHSWITCHNEWTOOLD,
                this.props.user.dbPointer,
                this.props.user.userId,
                { "view-source": ViewSources.LANDINGPAGE }
            );
            this.refs.feedback?.removeEventListener("submit-feedback",this.redirectingToOldSearch);
            this.refs.feedback?.removeEventListener("close-feedback-popup", this.closeFeedbackPopup);
        }
    },

    /*collapseTopBar: function () {
     if (this.autoCollapseTopBarTimer) {
     clearTimeout(this.autoCollapseTopBarTimer);
     }
     if (!this.state.isCollapsed) {
     this.setState({
     isCollapsed: true
     });
     }
     },*/

    updateThumbnailUrl : function (thumbnailUrl) {
      this.forceUpdate();
        
    },

    render: function () {
        var isLearner = Skilltron.model.User.isLearner(this.props.userContext);
        const isNewLearnerLandingPageEnabled = this.props.user.isNewLearnerLandingPageEnabled();
        const isLearnerLandingPage = Skilltron.app.AppHelper.getCurrentHashPath().split('/').contains('landingpage');
        const pageCtrCls = isLearnerLandingPage ? "" : "not-landing-page";
        if(isLearner && isNewLearnerLandingPageEnabled) {
            return (<div className={`learner-view-new-top-bar ${this.props.ctrCls} ${pageCtrCls}`}>
                {this.renderPlatformLinkQrCodePopup()}
                {this.renderNotificationView()}
                {this.renderApprovalPage()}
                <CollapsibleLearnerTopBar user={this.props.user}
                                            clearCacheOnSkillMasterListScreens={this.clearCacheOnSkillMasterListScreens}
                                            userContext={this.props.userContext}
                                            searchText={this.props.searchText}
                                            displaySearchResultsV2={this.displaySearchResultsV2}
                                            displaySearchResults={this.displaySearchResults}
                                            clearSearchResults={this.clearSearchResults}
                                            skillIdFilter={this.props.skillIdFilter}
                                            selectedDefaultFilters={this.state.selectedDefaultFilters}
                                            toRenderAsLearnerSearchWidget={this.props.toRenderAsLearnerSearchWidget}
                                            isLearnerLandingPage={this.props.isLearnerLandingPage}
                                            intializeAuthForSupport={this.intializeAuth}
                                            navigateToModuleExploration={this.navigateToModuleExploration}
                                            navigateToTrainingCalendar={this.navigateToTrainingCalendar}
                                            onPlatformQRClick={this.onPlatformQRClick}
                                            toggleNotificationDisplay={this.toggleNotificationDisplay}
                                            navigateToUserProfile={this.showUserProfile}
                                            viewApprovalRequestPage={this.setApprovalRequestPage}
                                            viewCompletedCourse={this.viewCompletedCourse}
                                            viewMyPeopleAnalytics={this.viewMyPeopleAnalytics}
                                            performLogout={this.performLogout}
                                            onUpdateLanguage={this.props.onUpdateLanguage}
                                            changeUserContext={this.changeUserContext}
                                            notificationsCount={this.state.notificationsCount}
                                            navigateToPendingeSignature={this.navigateToPendingeSignature}
                                            />
            </div>)
        }
        if (!this.props.user.isK12Segment()) {
            return this.renderNewTopBar();
        }
        var extraCtrCls = "",
            isSkillMaster = Skilltron.model.User.isTeacher(this.props.userContext);

        /*if (this.props.appView === Skilltron.app.AppHelper.AppViews.ADMINISTRATION) {
            extraCtrCls = "admin-view";
        }*/

        var logoConfig = LogoLoader.getLogoConfig();
        var topLogoStyle = {
            backgroundColor: logoConfig.bgColor
        };

        var helpBtn = null, helpMenuOptions = this.getHelpMenuOptions();
        if (helpMenuOptions[this.state.userContextValue]) {
            helpBtn = this.showUserHelpDropdown();
        }

        var notificationCountElement = this.state.notificationsCount === 0 ? "" : (
            <span className="notification-count-bubble">
                {this.state.notificationsCount > 5 ? "5+" : this.state.notificationsCount}
            </span>);
        var notificationBtn = "", notificationContainer = "", backgroundOverlay = "";
        if (this.state.fetchingNotifications === true) {
            notificationBtn = <div className="loading-spinner pull-right"/>;
        } else {
            var notificationBtnCls = "top-bar-button position-relative pull-right";
            if (this.state.showNotification) {
                notificationBtnCls += " expanded";
            }
            if (this.state.liveModuleLessonIds > 0 || this.state.activitySubmitted) {
                notificationBtnCls += " seek-attention";
            }
            notificationBtn =
                <AppButton tooltipText={S.getLocaleText("topBar.tooltipMessagess.notifications")}
                           buttonCls={notificationBtnCls} buttonIconCls="icon-notifications-36"
                           isNewIcon={true}
                           clickHandler={this.toggleNotificationDisplay}>
                    {notificationCountElement}
                </AppButton>;

            if (this.state.showNotification) {
                var clsName = (isLearner && !this.props.user.isK12Segment()) ? "full-length-notification-container" : "";
                notificationContainer =
                    <SkilltronUI.view.notification.NotificationView user={this.props.user}
                                                                    userContext={this.props.userContext}
                                                                    liveModuleLessonIds={this.state.liveModuleLessonIds}
                                                                    onDismiss={this.updateNotificationListChange}
                                                                    onClose={this.toggleNotificationDisplay}
                                                                    ctrCls={clsName}
                                                                    onNotificationDeleteCompletion={this.emptyNotificationsCount}
                                                                    onOpenNotifications={this.updateCountFromNotificationListCount}/>;
                backgroundOverlay =
                    <div className="notification-overlay" onClick={this.toggleNotificationDisplay}/>;
            }
        }

        var topBarCtrCls = "top-bar-container";
        return (
            <div className={topBarCtrCls} ref="topbarContainer">
                <div className="top-bar-border"/>
                <div className={"row collapsible-top-bar user-thumbnail-list" + extraCtrCls}>
                    <AppButton tooltipText={S.getLocaleText("topBar.tooltipMessagess.back")}
                               buttonCls="top-bar-button invisible" buttonIconCls="icon-back"/>
                    {this.props.user.userImage === '' ?
                        <div className="user-thumbnail clickable"
                             title={S.getLocaleText("topBar.tooltipMessagess.profile")} onClick={this.showUserProfile}>
                            <div className="thumbnail-name">
                                {Skilltron.model.User.getProfileAlias(this.props.user.getFullName())}
                            </div>
                        </div> :
                        <SkilltronUI.util.SlickImage tooltipText={S.getLocaleText("topBar.tooltipMessagess.profile")}
                                                     ctrCls="user-thumbnail clickable"
                                                     onClick={this.showUserProfile}
                                                     imageUrl={this.props.user.getThumbnailUrl()}/>
                    }
                    {this.showNavStateInfo()}
                    {this.showUserContextDropdown()}

                    {/* Below items in reverse order, since they right-floated */}
                    <div className="user-thumbnail client-branding hidden-xs pull-right" style={topLogoStyle}
                         onClick={this.triggerNavigationToHome}>
                        <img src={logoConfig.toplogoSmall}/>
                        <div className="minor-tint hide"/>
                    </div>
                    <AppButton tooltipText={S.getLocaleText("topBar.tooltipMessagess.logout")}
                               buttonCls="top-bar-button pull-right logout-button" buttonIconCls="icon-startnow"
                               clickHandler={this.performLogout}/>
                    {helpBtn}
                    {notificationBtn}
                    <AppButton tooltipText={S.getLocaleText("topBar.tooltipMessagess.home")}
                               buttonCls="top-bar-button pull-right hidden-xs home-button" buttonIconCls="icon-home-36"
                               isNewIcon={true}
                               clickHandler={this.triggerNavigationToHome}/>
                    {this.checkProgressReport()}
                    {this.checkAndRenderMoreOptions()}
                    {this.checkAndRenderOtherCourses()}
                </div>
                {/*topbarCollarButtonElement*/}
                {notificationContainer}
                {backgroundOverlay}
                {this.renderApprovalPage()}
            </div>
        );
    },

    onCloseClassroomAttendancePopup () {
        this.setState({
            showClassroomAttendancePopup: false
        })
    },

    renderFeedbackView: function () {

        //if feedback flag is true, no need to render feedback poupup, redirecting to old search
        let feedbackFlag = Skilltron.app.AppHelper.getFeedbackSkipFlag()
        if(this.state.showFeedbackPopup && feedbackFlag) return this.redirectingToOldSearch()

        let isCerebroSearchEnabled = this.props.user.isCerebroSearchEnabled();
        if(isCerebroSearchEnabled && this.state.showFeedbackPopup) {
            return <div className={`feedback-ctr full-app-overlay ${this.state.showFeedbackPopup ? "show-feedback": ""}`}> <feedback-popup ref="feedback" isFullScreen={true}/></div>
        }

        return "";
    },

    closeFeedbackPopup(){
        Skilltron.app.AppHelper.storeFeedbackSkipFlag()
        this.redirectingToOldSearch()
        this.setState(
            {
                showFeedbackPopup:false
            }
        )
    },

    redirectingToOldSearch: function () {
        var searchText = this.props.searchText || "*";
        var encodedSearchText = encodeURIComponent(searchText);
        var isLearner = Skilltron.model.User.isLearner(this.props.userContext)
        Skilltron.app.AppHelper.storeFeedbackSkipFlag()
        this.setState({
            showFeedbackPopup: false
        },function() {
            if (!this.props.user.isOnHomePage(this.props.userContext)) {
                let path;
                if (searchText == "*") {
                    path = isLearner
                        ? "/l/search/{0}/{1}".format(0, encodedSearchText)
                        : "/t/trainerprogramsview/programs";
                } else {
                    path = isLearner
                        ? "/l/search/{0}/{1}".format(0, encodedSearchText)
                        : "/s/search/{0}".format(encodedSearchText);
                }
                const modulesTabId = 1;
                sessionStorage.setItem(Skilltron.app.AppHelper.BrowserStorageItems.TRAINER_SEARCH_RESULT_VIEW_MODE,modulesTabId);
                Skilltron.app.AppHelper.navigateToUrl(path);
            }
        },this);
    },

    checkAndRenderClassroomAttendancePopup () {
        if (this.state.showClassroomAttendancePopup) {
            return <ClassroomAttendanceListModal
                        user={this.props.user}
                        appView={this.props.appView}
                        onClose={this.onCloseClassroomAttendancePopup} />
        }
        return null;
    },

    updateLanguage: function (lang) {
        Skilltron.app.AppHelper.showLoadingMask();

        var updateUserLanguage = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/user/updateUserLanguage"),
            parameterString: JSON.stringify({language: lang}),
            callType: Heuristix.AjaxCaller.MethodTypes.POST,
            callback: function (responseText) {
                window.location.reload();
            }
        });
        updateUserLanguage.submitRequest();
    },

    renderImpersonateHeader: function(){
        return  <div className="impersonate-coachmark-header">
                    <img className="impersonate-img" src="Images/illustrations/impersonate-bar.svg" alt="Popup Image"/>
                </div>
    },

    renderImpersonateBody: function(){
        return <div className="impersonate-coachmark-body">
                    <h5 className="heading">{S.getLocaleText("topBar.impersonateCoachBar.header").format(this.props.impersonatedUsername)}</h5>
                    <p className="description">{S.getLocaleText("topBar.impersonateCoachBar.body")} {Date.formatToTimeString(this.props.remainingDuration)}</p>
                </div>
    },

    renderImpersonateFooter: function(){
        return <div className = "impersonate-coachmark-footer">
            <AppButton buttonCls="got-it-button"
                       buttonLabel={S.getLocaleText("topBar.impersonateCoachBar.footerButtonLabel")}
                       clickHandler={this.closeImpersonateCoachMark}/>
            </div>
    },

    closeImpersonateCoachMark: function () {
        this.props.setCanShowTimer({
            canShowTimer: true
        })
        this.setState({ shouldShowCoachMark: false })
    },

    getImpersonateCoachMark: function(){
        return <div className="create-team-coachmark">
            {this.renderImpersonateHeader()}
            {this.renderImpersonateBody()}
            {this.renderImpersonateFooter()}
        </div>
    },

    renderImpersonationAlert: function(){
        return(
            <div className="impersonation-alert" onClick={this.showCoachBar}><AppIcon iconCls="danger" ctrCls="search-switching-view-icon click-icon" isNewIcon={true} /></div>
        )
    },

    showCoachBar: function(){
        this.setState({ shouldShowCoachMark: true})
    },

    showImpersonateCoachMark: function () {
        const canShowCoachmark = !!this.props.impersonatedTimerValue
        return canShowCoachmark && <div className="impersonate-coach-mark">
            <LearningTeamCoachMark
                renderer={this.getImpersonateCoachMark}
                shouldRenderCoachMark={this.state.shouldShowCoachMark}
            >
            {this.renderImpersonationAlert()}
            </LearningTeamCoachMark>
        </div>
    },

    renderNewTopBar: function () {
        var isLearner = Skilltron.model.User.isLearner(this.props.userContext),
            isSkillMaster = Skilltron.model.User.isTeacher(this.props.userContext);
        const isAdminView = Skilltron.model.User.isAdministrator(this.props.userContext);
        const isSuperAdmin = this.props.user.isSuperAdmin();
        var toRenderAsLearnerSearchWidget = this.props.toRenderAsLearnerSearchWidget;
        var isLearnerLandingPage = this.props.isLearnerLandingPage;
        var logoConfig = LogoLoader.getLogoConfig();
        var isOnHomePage = this.props.user.isOnHomePage(this.props.userContext);
        var topLogoStyle = this.props.isBannerBg && logoConfig.bnwTopLogo ? {} : {
            backgroundColor: logoConfig.bgColor
        };

        var helpBtn = null, helpMenuOptions = this.getHelpMenuOptions();
        if (helpMenuOptions[this.state.userContextValue]) {
            helpBtn = this.showUserHelpDropdown();
        }

        var notificationCountElement = this.state.notificationsCount === 0 ? "" : (
            <span className="notification-count-bubble">
                {this.state.notificationsCount > 5 ? "5+" : this.state.notificationsCount}
            </span>);
        var notificationBtn = "", notificationContainer = "", backgroundOverlay = "";
        if (this.state.fetchingNotifications === true) {
            notificationBtn = <div className="loading-spinner pull-right"/>;
        } else {
            var notificationBtnCls = "top-bar-button position-relative pull-right hidden-xs";
            if (this.state.showNotification) {
                notificationBtnCls += " expanded";
            }
            if (this.state.liveModuleLessonIds > 0) {
                notificationBtnCls += " seek-attention";
            }
            notificationBtn =
                <AppButton tooltipText={S.getLocaleText("topBar.tooltipMessagess.notifications")}
                           buttonCls={notificationBtnCls} buttonIconCls="icon-notifications-36"
                           isNewIcon={true}
                           clickHandler={this.toggleNotificationDisplay}>
                    {notificationCountElement}
                </AppButton>;

            if (!Heuristix.support.isMobilePhone()) {
                if (this.state.showNotification) {
                    var clsName = "full-length-notification-container";
                    notificationContainer =
                        <SkilltronUI.view.notification.NotificationView user={this.props.user}
                                                                        userContext={this.props.userContext}
                                                                        liveModuleLessonIds={this.state.liveModuleLessonIds}
                                                                        onDismiss={this.updateNotificationListChange}
                                                                        onClose={this.toggleNotificationDisplay}
                                                                        ctrCls={clsName}
                                                                        onNotificationDeleteCompletion={this.emptyNotificationsCount}
                                                                        onOpenNotifications={this.updateCountFromNotificationListCount}/>;
                    backgroundOverlay =
                        <div className="notification-overlay" onClick={this.toggleNotificationDisplay}/>;
                }
            }
        }

        var trainingCalendarElement = isLearner || (isSkillMaster)
            ? (<AppButton tooltipText={S.getLocaleText("topBar.tooltipMessagess.calendar")}
                          buttonCls="top-bar-button pull-right training-calendar-button hidden-xs"
                          buttonIconCls="calendar-icon-36"
                          isNewIcon={true}
                          clickHandler={this.navigateToTrainingCalendar}/>)
            : null;

        const classroomAttendanceBtn = isSkillMaster ? (
            <AppButton
                buttonCls="top-bar-button pull-right training-qrcode-button hidden-xs"
                buttonIconCls="icon-qr-code"
                isNewIcon={true}
                clickHandler={() => this.setState({ showClassroomAttendancePopup: true})}/>
        ) : null;

        // Hiding Search based on this setting
        var moduleSearchCls = (isSkillMaster || (isLearner && this.props.user.toDisplayExploreTab())) ? "" : "invisible";
        var searchPerformed = this.state.isSearchPerformed;
        var extraCls = this.props.ctrCls;
        if (searchPerformed) {
            extraCls += " search-results-mode";
        }
        var logoSrc = this.props.isBannerBg && logoConfig.bnwTopLogo ? logoConfig.bnwTopLogo : logoConfig.toplogoSmall;

        if (toRenderAsLearnerSearchWidget) {
            extraCls += " learner-search-widget";
        }
        if (isLearnerLandingPage) {
            extraCls += " landing-page-search";
        }
        var canVisible = true;
        if (isLearnerLandingPage && !this.state.isSearchInFocus) {
            canVisible = true;
        } else if (toRenderAsLearnerSearchWidget) {
            canVisible = false;
        } else {
            // do nothing
        }
        if (!canVisible) {
            extraCls += " hide-extra-elements";
        }
        var profileInfoClassName = this.state.isImpersonatedUser ? "profile-info profile-info-impersonate":"profile-info profile-info-not-impersonate"
        return (
            <div className={"top-bar-container new-top-bar {0}".format(extraCls)}>
                <div className="top-bar-border"/>
                <div className={"row collapsible-top-bar user-thumbnail-list"}>
                    <AppButton tooltipText={S.getLocaleText("topBar.tooltipMessagess.back")}
                               buttonCls="top-bar-button invisible hidden-xs" buttonIconCls="icon-back"/>
                    <div className="user-thumbnail client-branding " style={topLogoStyle}
                         onClick={this.triggerNavigationToHome}>
                        <img src={logoSrc} key={this.props.isBannerBg ? 0 : 1}/>
                        <div className="minor-tint hide"/>
                    </div>
                    <AppButton
                        buttonCls={"copy-link-icon"}
                        buttonIconCls={"icon-copy-url"}
                        isNewIcon={true}
                        clickHandler={this.onPlatformQRClick}
                    />
                    {this.getModuleSearchControl()}

                    {isLearner && this.props.user.toDisplayExploreTab() ?
                        <div className={"top-bar-action explore"} onClick={this.navigateToModuleExploration}>
                            {S.getLocaleText("corpLandPageView.exploreTabText")}
                        </div> : ""}
                    {isAdminView && isSuperAdmin && this.renderMarketPlaceButton()}
                    {this.checkAndRenderMoreOptions()}
                    {classroomAttendanceBtn}
                    {trainingCalendarElement}
                    {!isLearner && this.renderReportHubButton()}
                    {this.props.user.getSupportButtonVisibility(this.props.userContext) && this.renderSupportButton()}
                    {notificationBtn}
                    {helpBtn}
                    {!isOnHomePage &&
                        <AppButton tooltipText={S.getLocaleText("topBar.tooltipMessagess.home")}
                                   buttonCls="top-bar-button pull-right hidden-xs home-button"
                                   buttonIconCls="icon-home-36"
                                   isNewIcon={true}
                                   clickHandler={this.triggerNavigationToHome}/>}
                    <div className={profileInfoClassName} onClick={this.triggerProfileOptionDropDown}>
                        {this.props.user.userImage === '' ?
                            <div className="user-thumbnail" title={S.getLocaleText("topBar.tooltipMessagess.profile")}>
                                <div className="thumbnail-name">
                                    {Skilltron.model.User.getProfileAlias(this.props.user.getFullName())}
                                </div>
                            </div> :
                            <SkilltronUI.util.SlickImage ctrCls="user-thumbnail new-top-bar-profile-image"
                                imageUrl={this.props.user.getThumbnailUrl()} />
                        }
                        {this.showNavStateInfo()}
                        {this.displayProfileOptions()}
                    </div>
                    {this.props.isImpersonatedUser && (

                        <div>
                            {this.showImpersonateCoachMark()}
                        </div>
                    )}
                </div>
                {this.checkAndRenderClassroomAttendancePopup()}
                {notificationContainer}
                {backgroundOverlay}
                {this.renderApprovalPage()}
                {this.renderFeedbackView()}
                {this.renderPlatformLinkQrCodePopup()}
            </div>
        );
    },

    renderNotificationView: function() {
        if (Heuristix.support.isMobilePhone() || !this.state.showNotification) {
            return 
        }
        var clsName = "full-length-notification-container",
            notificationContainer =
                        <SkilltronUI.view.notification.NotificationView user={this.props.user}
                                                                        userContext={this.props.userContext}
                                                                        liveModuleLessonIds={this.state.liveModuleLessonIds}
                                                                        onDismiss={this.updateNotificationListChange}
                                                                        onClose={this.toggleNotificationDisplay}
                                                                        ctrCls={clsName}
                                                                        onNotificationDeleteCompletion={this.emptyNotificationsCount}
                                                                        onOpenNotifications={this.updateCountFromNotificationListCount}/>,
            backgroundOverlay =
                        <div className="notification-overlay" onClick={this.toggleNotificationDisplay}/>
        return <div>
            {notificationContainer}
            {backgroundOverlay}
        </div>
    },

    renderPlatformLinkQrCodePopup: function () {
        if(this.state.canRenderPlatformLinkQrCodePopup)
            return <SkilltronUI.util.LocalizedOverlay ctrCls={"full-app-overlay"}>
                        <PlatformLinkQrCodePopup onClosePopup={this.hideNShowPlatformLinkQrCodePopup} />
                    </SkilltronUI.util.LocalizedOverlay>
    },

    onPlatformQRClick: function() {
        this.hideNShowPlatformLinkQrCodePopup(!this.state.canRenderPlatformLinkQrCodePopup);
    },

    hideNShowPlatformLinkQrCodePopup: function (enable) {
        this.setState({
            canRenderPlatformLinkQrCodePopup: enable
        });
    },

    getModuleSearchControl:function() {
        var isLearner = Skilltron.model.User.isLearner(this.props.userContext),
        isSkillMaster = Skilltron.model.User.isTeacher(this.props.userContext);
        var isCerebroSearchEnabled = this.props.user.isCerebroSearchEnabled();
        var searchTxtKey = this.props.toRenderAsLearnerSearchWidget ? "" : this.props.searchText; // Not needed to re-render for new search widget
        var moduleSearchCls = (isSkillMaster || (isLearner && this.props.user.toDisplayExploreTab())) ? "" : "invisible";

        if(isCerebroSearchEnabled) {
            if(isLearner) {
                return <SkilltronUI.view.exploration.ModuleSearchControlV2
                                                ctrCls={"module-search-form hidden-xs " + moduleSearchCls}
                                                user={this.props.user}
                                                userContext={this.props.userContext}
                                                key={this.props.searchText}
                                                searchText={this.props.searchText}
                                                onSearchComplete={this.displaySearchResultsV2}
                                            />
            } else if (isSkillMaster){
                return (
                    <SkilltronUI.view.exploration.ModuleSearchControlV2
                        ctrCls={"module-search-form hidden-xs " + moduleSearchCls}
                        user={this.props.user}
                        userContext={this.props.userContext}
                        key={this.props.searchText}
                        searchText={this.props.searchText}
                        onSearchComplete={this.displaySearchResultsV2}
                    />
                );
            }
        }

        return <SkilltronUI.view.exploration.ModuleSearchControl
                                            ctrCls={"module-search-form hidden-xs " + moduleSearchCls}
                                            user={this.props.user}
                                            userContext={this.props.userContext}
                                            onSearchComplete={this.displaySearchResults}
                                            onSearchClear={this.clearSearchResults}
                                            searchText={this.props.searchText}
                                            skillIdFilter={this.props.skillIdFilter}
                                            selectedDefaultFilters={this.props.selectedDefaultFilters}
                                            toRenderAsLearnerSearchWidget={this.props.toRenderAsLearnerSearchWidget}
                                            isLearnerLandingPage={this.props.isLearnerLandingPage}
                                            onSearchFocus={this.searchFocus}
                                            key={"{0}-{1}".format(searchTxtKey, this.props.skillIdFilter)}
                                        />
    },

    searchFocus: function (isSearchInFocus) {
        this.setState({
            isSearchInFocus: isSearchInFocus === true
        })
    },

    triggerProfileOptionDropDown: function (e) {
        var dropdown = this.refs.dropdownbox;
        dropdown.handleMouseDown(e);
    },

    clearCacheOnSkillMasterListScreens() {
        this.props.setRefreshProgram({
            refreshProgram: true
        })
        this.props.setRefreshSkill({
            refreshSkill: true
        })
        this.props.setRefreshModule({
            refreshModule: true
        })
    },

    displaySearchResultsV2: function(moduleSearchResultsInfo) {
        var searchText = moduleSearchResultsInfo.searchText || "*";
        var currentTabId = moduleSearchResultsInfo.currentTabId || "1";
        var encodedSearchText = encodeURIComponent(searchText);

        if (Skilltron.model.User.isLearner(this.props.userContext)) {
            this.props.newSearchMetaData
                ? Skilltron.app.AppHelper.navigateToUrl("/l/searchV2/{0}/{1}".format(encodedSearchText, this.props.newSearchMetaData), false)
                : Skilltron.app.AppHelper.navigateToUrl("/l/searchV2/{0}".format(encodedSearchText), false)
        }
        else if (Skilltron.model.User.isTeacher(this.props.userContext)) {
            Skilltron.app.AppHelper.navigateToUrl("/t/searchV2/{1}/{2}".format(encodedSearchText,currentTabId), false)
            // alert("Switched to Search 2.0");
            // window.location.reload();
        }


    },

    displaySearchResults: function (moduleSearchResultsInfo, selectedDefaultFilters) {
        this.clearCacheOnSkillMasterListScreens();
        this.setState({
            isSearchPerformed: true
        }, function () {
            var searchText = moduleSearchResultsInfo?.searchText || "*";
            var encodedSearchText = encodeURIComponent(searchText);
            var path = "";
            var isOnHomePage = this.props.user.isOnHomePage(this.props.userContext);
            if (Skilltron.model.User.isTeacher(this.props.userContext)) {
                sessionStorage.setItem(Skilltron.app.AppHelper.BrowserStorageItems.TRAINER_SEARCH_RESULT_VIEW_MODE, 0);
                sessionStorage.setItem(Skilltron.app.AppHelper.BrowserStorageItems.TRAINER_SEARCH_TEXT, encodedSearchText);
                path = "/s/search/{0}".format(encodedSearchText);
            } else if (Skilltron.model.User.isLearner(this.props.userContext)) {
                if (this.props.toRenderAsLearnerSearchWidget) {
                    var metaData = {
                        "selectedDefaultFilters": selectedDefaultFilters,
                        "toRenderAsLearnerSearchWidget": true,
                        "searchKey": new Date().valueOf()
                    };
                    var meta = Skilltron.model.skill.SkillModule.getEncodedMetaForModuleUrl(metaData);
                    path = "/l/search/0/{0}/{1}".format(encodedSearchText, meta);
                } else {
                    var skillId = moduleSearchResultsInfo?.skillIdFilter || 0;
                    path = "/l/search/{0}/{1}".format(skillId, encodedSearchText);
                }
            }
            if (this.props.toRenderAsLearnerSearchWidget && !isOnHomePage) { // Avoid replace url from Home page
                Skilltron.app.AppHelper.replaceUrl(path);
            } else {
                Skilltron.app.AppHelper.navigateToUrl(path, false);
            }
        });
    },

    clearSearchResults: function () {
        this.setState({
            isSearchPerformed: false
        }, function () {
            var moduleSearchResultsInfo = Skilltron.app.AppHelper.getModuleSearchResultsInfo();
            if (moduleSearchResultsInfo && moduleSearchResultsInfo.currentPath) {
                var currentPath = moduleSearchResultsInfo.currentPath;
                Skilltron.app.AppHelper.setModuleSearchResultsInfo(null);
                Skilltron.app.AppHelper.navigateToUrl(currentPath);
            }
        });
    },

    /*transitionEndHandler: function (event) {
     var element = event.currentTarget;
     if (element.classList.contains("collapsed") && !element.classList.contains("transition-zindex")) {
     element.classList.add("transition-zindex");
     }
     },*/

    fetchNotificationCountAndUpdate: function () {
        var me = this;
        //getting notification count
        var getNotifications = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getNotificationMicroServiceAPIUrl("currentuser/notifications/count"),
            headers: [{name: "Access-Token", value: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken")}],
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            suppressEvents: true, // Ignore errors when this server-side call does not succeed
            isOfflineEnabled: Skilltron.app.AppHelper.allowOfflineAccess(),
            failSilentlyOffline: true,
            callback: function (data) {
                var notificationsCount = JSON.parse(data);
                me.setState({
                    notificationsCount: notificationsCount
                });
            }
        });
        getNotifications.submitRequest();
    },

    performLogout: function (redirectUrl="") {
        Skilltron.app.NativeAppHelper.signalUserLogoutToNativePlatform();
        Skilltron.app.AppHelper.hideUserAlert();
        sessionStorage.removeItem(Skilltron.app.AppHelper.BrowserStorageItems.LAST_LOGIN_TIME);
        var me = this;
        this.props.onUserLoggedOut(true, function () {
            // Check if a logout redirect url is available
            var logoConfig = LogoLoader.getLogoConfig();
            if (Skilltron.app.NativeAppHelper.isNativeApp()) {
                if (logoConfig.mobileLogoutRedirectUrl && logoConfig.mobileLogoutRedirectUrl.length > 0) {
                    window.location.href = logoConfig.mobileLogoutRedirectUrl;
                } else {
                    Skilltron.app.AppHelper.navigateToUrl("/", true);
                }
            } else {
                if(redirectUrl){
                    window.location.href = redirectUrl;
                }
                else if (logoConfig.logoutRedirectUrl && logoConfig.logoutRedirectUrl.length > 0) {
                    window.location.href = logoConfig.logoutRedirectUrl;

                }
                else {
                    Skilltron.app.AppHelper.navigateToUrl("/", true);
                }
            }
            me.props.destroyCurrentSessionStore();
        });
    },

    toggleNotificationDisplay: function () {
        var toggledDisplayState = !this.state.showNotification;
        this.setState({
            showNotification: toggledDisplayState,
            activitySubmitted: false
        });
    },

    updateNotificationListChange: function () {
        var newCount = this.state.notificationsCount - 1;
        var notificationCount = (newCount > 0) ? newCount : 0;
        this.setState({
            notificationsCount: notificationCount
        });
    },

    updateCountFromNotificationListCount: function (notificationListCount) {
        if (notificationListCount > this.state.notificationsCount) {
            this.setState({
                notificationsCount: notificationListCount
            });
            return;
        }
        if (this.state.notificationsCount <= 10 && notificationListCount < this.state.notificationsCount) {
            this.setState({
                notificationsCount: notificationListCount
            });
        }
    },

    emptyNotificationsCount: function () {
        this.setState({
            notificationsCount: 0
        })
    },

    /*showBackButton: function () {
     var isOnHome = (this.props.appView === Skilltron.app.AppHelper.AppViews.CORPWELCOME ||
     this.props.appView === Skilltron.app.AppHelper.AppViews.ADMINISTRATION),
     iconCls = isOnHome ? "icon-startnow" : "icon-back",
     hide = isOnHome ? "hide" : "";

     return <AppButton buttonCls={"back-button invisible " + hide} buttonIconCls={iconCls}
     clickHandler={this.goBack}/>;
     },*/

    showNavStateInfo: function () {
        /*var displayName = this.props.user.getFullName();
         return this.props.user.defaultMetaValue ?
         <p className="contextual-info hidden-xs">
         <span className="primary-text">{displayName}</span>
         <span className="secondary-text text-uppercase">{this.props.user.defaultMetaValue}</span>
         </p> :
         <p className="contextual-info single-line hidden-xs">
         <span className="primary-text">{displayName}</span>
         </p>;*/

        return (
            <p className="contextual-info single-line">
                <span className="primary-text">{this.props.user.getFullName()}</span>
            </p>);
    },

    showUserContextDropdown: function () {
        var dropdownItems = [], i;
        var permittedUserContexts = this.props.user.getPermittedUserContexts();
        for (i = 0; i < permittedUserContexts.length; i++) {
            dropdownItems.push({
                value: permittedUserContexts[i],
                display: this.userContextMap[permittedUserContexts[i]].label
            });
        }

        var userContextControl = "";
        if (dropdownItems.length > 1) {
            var itemIndexToSelect = 0;
            for (i = 0; i < dropdownItems.length; i++) {
                if (this.state.userContextValue === dropdownItems[i].value) {
                    itemIndexToSelect = i;
                    break;
                }
            }
            var contextItemRenderer = function (dropdownItem) {
                return (
                    <div className="user-context-item">
                        <AppIcon iconCls={this.userContextMap[dropdownItem.value].iconCls}/>
                        <div
                            className="item-text">{S.getLocaleText("topBar.userContext.View").format(dropdownItem.label)}</div>
                    </div>);
            };

            userContextControl =
                <SkilltronUI.util.Dropdown key={new Date().valueOf()} ctrCls="user-context-dropdown"
                                           items={dropdownItems} valueRenderFunction={contextItemRenderer.bind(this)}
                                           onSelect={this.changeUserContext} defaultItemIndex={itemIndexToSelect}/>;
        }

        return userContextControl;
    },

    showUserHelpDropdown: function () {
        var items = this.getUserSpecificHelpOptions();
        var displayRenderer = function () {
            return (
                <div title={S.getLocaleText("topBar.tooltipMessagess.help")} className="user-help-item" data-value={-1}>
                    <AppIcon iconCls="icon-help2" ctrCls={"user-help-icon"}/>
                </div>
            );
        };

        var itemRenderer = function (dropdownItem) {
            return (
                <div className="user-help-item" data-value={dropdownItem.value}>
                    <AppIcon iconCls={dropdownItem.iconCls}/>
                    <div title={dropdownItem.label} className="item-text">  {dropdownItem.label} </div>
                </div>
            );
        };

        var dropDown = (
            <SkilltronUI.util.Dropdown items={items} onSelect={this.props.navigateHelpOptions}
                                       ctrCls="user-help-dropdown top-bar-button pull-right hidden-xs "
                                       valueRenderFunction={itemRenderer.bind(this)}
                                       displayTriggerRenderer={displayRenderer}/>
        );

        return dropDown;
    },

    getUserSpecificHelpOptions: function () {
        var dropdownItems = [], allHelpMenuOptions = this.getHelpMenuOptions();
        allHelpMenuOptions[this.state.userContextValue].forEach(function (helpOption, index) {
            dropdownItems.push({
                optionId: helpOption.optionId,
                value: index,
                iconCls: helpOption.iconCls,
                display: helpOption.display,
                iosUrl: helpOption.iosUrl,
                url: helpOption.url,
                androidUrl: helpOption.androidUrl
            });
        }, this);

        return dropdownItems;
    },

    changeUserContext: function (selectedContextItem) {
        var newUserContextValue = selectedContextItem.value,
            existingUserContextValue = this.state.userContextValue,
            me = this,showOnboardingView;
        showOnboardingView = !me.props.user.isUserOnboarded && (me.props.user.isLxpGrowthClient()|| me.props.user.isLxpEssentialsClient()) && selectedContextItem?.value === 2;
        if(showOnboardingView){
            Skilltron.app.AppHelper.fire("corporateflow:handleOnboardingView",true);
        }

        /* if (existingUserContextValue !== newUserContextValue) {*/
        Skilltron.app.ConnectivityHelper.checkServerAccess(function () {
            me.setState({
                userContextValue: newUserContextValue
            }, function () {
                me.props.onUserContextChange(newUserContextValue);
            });
        }, function () {
            me.setState({
                userContextValue: existingUserContextValue
            }, function () {
                Skilltron.app.ConnectivityHelper.notifyUserAboutNetworkDisconnect();
            });
        });
        // }
    },

    expandCollapseTopBar: function () {
        this.setState({
            isCollapsed: !this.state.isCollapsed,
            showNotification: false
        });
    },

    showUserProfile: function () {
        sessionStorage.setItem(Skilltron.app.AppHelper.BrowserStorageItems.USER_REQUESTED_PATH, Skilltron.app.AppHelper.getCurrentHashPath());
        Skilltron.app.AppHelper.navigateToUrl("/userprofile");
    },

    navigateToTrainingCalendar: function () {
        Skilltron.app.AppHelper.navigateToUrl("/trainingcalendar");
    },

    navigateToPendingeSignature: function () {
        Skilltron.app.AppHelper.navigateToUrl("/pendingeSignature");
    },

    navigateToModuleExploration: function () {
        const searchUserPreference = this.props.user.isCerebroSearchEnabled() ? SearchVersions.CEREBRO : SearchVersions.OLD;
        if(this.props.user.isCerebroSearchEnabled() && searchUserPreference == SearchVersions.CEREBRO) {
            logActionEvent(AppTypes.SEARCH,Actions.ALLMODULECLICK,this.props.user.dbPointer,this.props.user.userId,{"view-source" : ViewSources.LANDINGPAGE});
            Skilltron.app.AppHelper.navigateToUrl("/l/searchV2/*");
        } else {
            Skilltron.model.User.goToExplore(this.props.user.isCerebroSearchEnabled());
        }
    },

    triggerNavigationToHome: function () {
        this.clearCacheOnSkillMasterListScreens();
        Skilltron.app.AppHelper.clearTrainerSearchSession();
        this.props.onHome(true);
    },

    getHelpMenuOptions: function () {
        var menuOptionsByUserContext = {}, UserContexts = Skilltron.app.AppHelper.UserContexts;
        menuOptionsByUserContext[UserContexts.TEACHER] = [
            {
                iconCls: "icon-training-manual",
                display: S.getLocaleText("topBar.helpDropdown.userManuals"),
                url: "https://learntron.freshdesk.com/support/solutions/folders/14000114312",
                iosUrl: "googlechrome://learntron.freshdesk.com/support/solutions/folders/14000114312",
                androidUrl: "googlechrome://navigate?url=learntron.freshdesk.com/support/solutions/folders/14000114312"
            }, {
                iconCls: "icon-training-videos",
                display: S.getLocaleText("topBar.helpDropdown.videoTutorials"),
                url: "https://www.youtube.com/playlist?list=PLlE3rVXZ3fWE99YyZEkCrC76slBZn5sFb",
                iosUrl: "googlechrome://www.youtube.com/playlist?list=PLlE3rVXZ3fWE99YyZEkCrC76slBZn5sFb",
                androidUrl: "googlechrome://navigate?url=www.youtube.com/playlist?list=PLlE3rVXZ3fWE99YyZEkCrC76slBZn5sFb"
            }
        ];
        menuOptionsByUserContext[UserContexts.K12ADMINISTRATOR] = [
            {
                iconCls: "icon-training-manual",
                display: S.getLocaleText("topBar.helpDropdown.userManuals"),
                url: "https://learntron.freshdesk.com/support/solutions/folders/14000114376",
                iosUrl: "googlechrome://learntron.freshdesk.com/support/solutions/folders/14000114376",
                androidUrl: "googlechrome://navigate?url=learntron.freshdesk.com/support/solutions/folders/14000114376"
            }, {
                iconCls: "icon-training-videos",
                display: S.getLocaleText("topBar.helpDropdown.videoTutorials"),
                url: "https://www.youtube.com/playlist?list=PLlE3rVXZ3fWE_qMQjAu74Md34Yg-gNNTk",
                iosUrl: "googlechrome://www.youtube.com/playlist?list=PLlE3rVXZ3fWE_qMQjAu74Md34Yg-gNNTk",
                androidUrl: "googlechrome://navigate?url=www.youtube.com/playlist?list=PLlE3rVXZ3fWE_qMQjAu74Md34Yg-gNNTk"
            }
        ];
        if (this.props.user.toShowContactUsSetting()) {
            for (var contextName in Skilltron.app.AppHelper.UserContexts) {
                var userContext = Skilltron.app.AppHelper.UserContexts[contextName];
                menuOptionsByUserContext[userContext] = menuOptionsByUserContext[userContext] || [];

                var helpOption = {
                    optionId: "contact-us",
                    iconCls: "icon-questions",
                    display: this.props.user.getSettingValue(Skilltron.model.ApplicationSettingTypes.CONTACT_US_TEXT) ||
                        S.getLocaleText("topBar.contactUsLabel")
                };
                var contactUsValue =
                    this.props.user.getSettingValue(Skilltron.model.ApplicationSettingTypes.CONTACT_US_VALUE) || "";
                if (contactUsValue.isUrl()) {
                    helpOption.url = contactUsValue;
                    helpOption.iosUrl = "googlechrome://" + contactUsValue;
                    helpOption.androidUrl = "googlechrome://navigate?url=" + contactUsValue;
                }
                menuOptionsByUserContext[userContext].push(helpOption);
            }
        }
        return menuOptionsByUserContext;
    },
    liveClassActivitySubmitted: function () {
        this.setState({
            activitySubmitted: true,
            showNotification: true
        });
    },

    //// CORPORATE LIVE SESSIONS IN PROGRESS INDICATION HANDLER METHODS

    indicateClassInProgress: function (lessonIdsOfLiveSessions) {
        if (Skilltron.model.User.isAdministrator(this.state.userContextValue)) {
            return;
        }
        lessonIdsOfLiveSessions = lessonIdsOfLiveSessions || [];
        var liveSessionIds = lessonIdsOfLiveSessions.map(function (elem) {
            return elem.liveSessionId;
        });
        if (liveSessionIds.length > 0) {
            this.setState({
                liveModuleLessonIds: this.state.liveModuleLessonIds.concat(liveSessionIds)
            });
        }
    },

    removeClassInProgress: function (lessonIdsOfOffliveSessions) {
        if (Skilltron.model.User.isAdministrator(this.state.userContextValue)) {
            return;
        }
        lessonIdsOfOffliveSessions = lessonIdsOfOffliveSessions || [];
        if (lessonIdsOfOffliveSessions.length > 0) {
            var liveSessionIds = lessonIdsOfOffliveSessions.map(function (elem) {
                return elem.liveSessionId;
            });
            var liveModuleLessonIds = this.state.liveModuleLessonIds;
            liveSessionIds.forEach(function (lessonIdToRemove) {
                if (liveModuleLessonIds.contains(lessonIdToRemove)) {
                    liveModuleLessonIds.remove(lessonIdToRemove);
                }
            }, this);
            this.setState({
                liveModuleLessonIds: liveModuleLessonIds
            });
        }
    },

    checkAndRenderMoreOptions: function () {
        if (!this.props.user.toShowMoreOptionsSetting()) {
            return "";
        }
        var items = this.props.getCustomMoreOptions();
        
        if (items.length === 0) {
            return "";
        }
        var moreOptionsText = this.props.user.getSettingValue(Skilltron.model.ApplicationSettingTypes.MORE_OPTIONS_MENU_TEXT) || "[]";
        var displayRenderer = function () {
            return <div className="more-option-button" data-value={-1}>{moreOptionsText}</div>;
        };

        var dropDown = (
            <SkilltronUI.util.Dropdown items={items} onSelect={this.triggerOption}
                                       ctrCls="user-context-dropdown more-options-dropdown pull-right hidden-xs"
                                       displayTriggerRenderer={displayRenderer}/>
        );

        return dropDown;
    },

    triggerOption: function (selectedOption) {
        this.props.navigateHelpOptions(selectedOption);
    },

    checkAndRenderOtherCourses: function () {
        if (!this.props.user.isK12Segment() || !Skilltron.model.User.isLearner(this.props.userContext)) {
            return "";
        }

        return <AppButton buttonCls="top-bar-text-button pull-right hidden-xs other-courses-button"
                          buttonLabel={"topBar.otherCoursesButtonLabel"} clickHandler={this.navigateToOtherCourses}/>
    },

    checkProgressReport: function () {
        if (!this.props.user.isK12Segment() || !Skilltron.model.User.isLearner(this.props.userContext)) {
            return "";
        }

        return <AppButton tooltipText="Progress Report"
                          buttonCls="top-bar-button pull-right progress-button"
                          buttonIconCls="icon-activities"
                          clickHandler={this.navigateToProgressView}/>
    },

    /*navigateToTeamsView: function () {
        Skilltron.app.AppHelper.navigateToUrl("/myteams/1");
    },*/

    navigateToProgressView: function () {
        Skilltron.app.AppHelper.navigateToUrl("/studentProgressReport");
    },

    navigateToOtherCourses: function () {
        Skilltron.app.AppHelper.navigateToUrl("/l/othercourses");
    },

    getApprovalWorkflowOptions: function (permittedUserContexts) {
        let approvalWorkflowOptions = [];
        if(permittedUserContexts.contains(Skilltron.app.AppHelper.UserContexts.LEARNER)) {
            approvalWorkflowOptions.push({
                ctrcls: "context-name-display learning-request",
                value: "learningRequest",
                displayValue: S.getLocaleText("approvalWorkflow.profileDropDownOptions.learningRequests"),
                iconCls: "learning-request-icon",
                newIcon: true
            })
        }
        approvalWorkflowOptions.push({
            ctrcls: "context-name-display request-to-approve",
            value: "requestToApprove",
            displayValue:S.getLocaleText("approvalWorkflow.profileDropDownOptions.requestToApprove"),
            iconCls: "request-to-approve",
            newIcon: true
        })
        return approvalWorkflowOptions;

    },

    displayProfileOptions: function () {
        var languageToLoad = Skilltron.app.AppHelper.retrieveUserLanguage();
        var logoConfig = LogoLoader.getLogoConfig();
        var selectedLang = this.props.user.userPreferredLanguage;
        const defaultLang = this.props.user.getDefaultLanguage();
        if (logoConfig.languages && logoConfig.languages.length > 0) {
            if (selectedLang !== languageToLoad) {
                selectedLang = languageToLoad;
            }
        }
        let noOfLanguages = logoConfig.languages === null ? Skilltron.app.AppHelper.getLanguageOptions().length
                            : logoConfig.languages.length;
        var permittedUserContexts = this.props.user.getPermittedUserContexts();
        var toShowWorkflowOption = this.props.user.getApprovalWorkflowConfig().isEnabled;

        var optionsItems = [
            {
                ctrCls: "context-name-display user-profile-option",
                value: "viewProfile",
                displayValue: S.getLocaleText("topBar.tooltipMessagess.profile"),
                iconCls: "icon-profile"
            },
            ...((toShowWorkflowOption)
                 ? this.getApprovalWorkflowOptions(permittedUserContexts)
                 : []),
            ...((Skilltron.model.User.isLearner(this.props.userContext)) ? 
                [{
                    ctrCls: "context-name-display eSignature",
                    value: "eSignature",
                    displayValue: S.getLocaleText("topBar.tooltipMessagess.eSignature"),
                    iconCls: "icon-eSignature"
                }] : []),
            ...(( noOfLanguages > 1)?
                [{
                    ctrCls: "context-name-display multi-language",
                    value: "changeLanguage",
                    displayValue: `${selectedLang ? selectedLang.toUpperCase() : defaultLang.toUpperCase()}${this.props.user.toCapturePreferredLanguage()?`  | ${S.getLocaleText("topBar.tooltipMessagess.change")}`:''}`,
                    iconCls: "icon-multi-language",
                    newIcon: true,
                    disabled: !this.props.user.toCapturePreferredLanguage()
                }] : []),
            {
                ctrCls: "context-name-display logout",
                value: "logout",
                displayValue: S.getLocaleText("topBar.tooltipMessagess.logout"),
                iconCls: "icon-logout"
            }
        ];




        if (permittedUserContexts.length > 1) {
            optionsItems.push({
                value: 0,
                displayValue: S.getLocaleText("topBar.switchToLabel"),
                iconCls: ""
            });

            for (let i = 0; i < permittedUserContexts.length; i++) {
                // excluding exisiting context
                if (this.props.userContext !== permittedUserContexts[i]) {
                    optionsItems.push({
                        ctrCls: "context-name-display",
                        value: permittedUserContexts[i],
                        displayValue: S.getLocaleText("topBar.userContext.View").format(this.userContextMap[permittedUserContexts[i]].label),
                        iconCls: this.userContextMap[permittedUserContexts[i]].iconCls
                    });
                }
            }
        }

        if (!this.props.user.isK12Segment()) {
            if (this.props.user.hasReportees()) {
                optionsItems.splice(1, 0, {
                    ctrCls: "context-name-display my-org-reports-option",
                    value: "myorgreports",
                    displayValue: S.getLocaleText("corpLandPageView.myPeopleAnalyticsTabText"),
                    iconCls: "icon-access-management"
                });
            }
            if (this.props.user.hasReportees()) {
                optionsItems.splice(1, 0, {
                    ctrCls: "context-name-display my-direct-reportees hide",
                    value: "mydirectreportees",
                    displayValue: S.getLocaleText("topBar.myDirectReporteesLabel"),
                    iconCls: "icon-peers"
                });
            }
            if (Skilltron.model.User.isLearner(this.props.userContext)) {
                optionsItems.splice(1, 0, {
                    ctrCls: "context-name-display completed-courses-option",
                    value: "completedcourses",
                    displayValue: S.getLocaleText("topBar.completedCoursesLabel"),
                    iconCls: "icon-modules-completed"
                });
            } else if (Skilltron.model.User.isTeacher(this.props.userContext)) {
                if (this.props.user.isLearningTeamsEnabled()) {
                    optionsItems.splice(1, 0, {
                        ctrCls: "context-name-display mylearningteams-option",
                        value: "mylearningteams",
                        displayValue: S.getLocaleText("corpLandPageView.myLearningTeamsTabText"),
                        iconCls: "icon-peers"
                    });
                }
            }
        }

        var optionRenderer = function (dropdownItem) {
            if (dropdownItem.value === 0) {
                return (
                    <div className="user-context-item separator">
                        <div className="item-text">{dropdownItem.displayValue}</div>
                    </div>);
            }
            return (
                <div className={"user-context-item " + (dropdownItem.ctrCls || "")}>
                    <AppIcon iconCls={dropdownItem.iconCls} isNewIcon={dropdownItem.newIcon}/>
                    <div className="item-text">{dropdownItem.displayValue}</div>
                </div>);
        };

        var displayRenderer = function () {
            return "";
        };

        var catchClickEvent = function (e) {
            e.stopPropagation();
        };

        return (
            <div onClick={catchClickEvent} className="user-profile-dropdown-container">
                <SelectControl name="form-field-name" className={""}
                               ref={"dropdownbox"} value={""} optionRenderer={optionRenderer}
                               valueRenderer={displayRenderer} searchable={false}
                               clearable={false} options={optionsItems}
                               onChange={this.triggerUserAction}/>
            </div>);
    },

    setApprovalRequestPage: function (pageToView) {
        this.setState({
            approverPageToView: pageToView
        })  
    },

    viewCompletedCourse: function () {
        sessionStorage.setItem(Skilltron.app.AppHelper.BrowserStorageItems.IS_COMPLETED_COURSES_LIST_DISPLAY, true);
        Skilltron.app.AppHelper.fire("corporateflow:displayLearnerCoursesList", Skilltron.model.ModuleCategoryStates.COMPLETED_MODULES);
    },

    viewMyPeopleAnalytics: function() {
        sessionStorage.setItem(
            Skilltron.app.AppHelper.BrowserStorageItems.USER_REQUESTED_PATH, Skilltron.app.AppHelper.getCurrentHashPath());
        Skilltron.app.AppHelper.navigateToUrl("/organizationalanalytics", false);
    },

    triggerUserAction: function (selectedOption) {
        if (selectedOption.value !== "logout") {
            this.clearCacheOnSkillMasterListScreens();
        }
        switch (selectedOption.value) {
            case "viewProfile":
                this.showUserProfile();
                break;
            case "logout":
                this.performLogout();
                break;
            case "eSignature":
                this.navigateToPendingeSignature();
                break;
            case 0:
                return;
            case "completedcourses":
                this.viewCompletedCourse();
                break;
            case "myorgreports":
                this.viewMyPeopleAnalytics();
                break;
            case "mylearningteams":
                sessionStorage.setItem(
                    Skilltron.app.AppHelper.BrowserStorageItems.USER_REQUESTED_PATH, Skilltron.app.AppHelper.getCurrentHashPath());
                Skilltron.app.AppHelper.navigateToUrl("/myLearningTeams", false);
                break;
            case "mydirectreportees":
                sessionStorage.setItem(
                    Skilltron.app.AppHelper.BrowserStorageItems.USER_REQUESTED_PATH, Skilltron.app.AppHelper.getCurrentHashPath());
                Skilltron.app.AppHelper.navigateToUrl("/l/landingpage/myDirectReportees/1", false);
                break;
            case "changeLanguage":
                this.props.onUpdateLanguage();
                break;
            case "learningRequest":
                this.setApprovalRequestPage(ApprovalWorkflowWidgetType.LEARNER);
                break;
            case "requestToApprove":
                this.setApprovalRequestPage(ApprovalWorkflowWidgetType.APPROVER);
                break;
            default:
                //context change triggered
                this.changeUserContext(selectedOption);
        }
        this.setState({});
    },

    renderApprovalPage: function () {
        if (this.state.approverPageToView)
            return <ApprovalWorkflowLearnerWidget user={this.props.user}
                                                userContext={this.props.userContext}
                openIframeByDefault={true}
                        selectedPage={this.state.approverPageToView}
                        onCloseApprovalWorkflow={this.hideApprovalPage}/>
    },

    hideApprovalPage: function() {
        this.setState({
            approverPageToView: ""
        })
    },

    renderMarketPlaceButton() {
        return (
            <AppButton
                buttonLabel={S.getLocaleText("topBar.marketplace")}
                tooltipText={S.getLocaleText("topBar.marketplace")}
                buttonCls="secondary-button marketplace-btn"
                clickHandler={() => Skilltron.app.AppHelper.navigateToUrl('/admin/marketplace')} />
        );
    },

    renderReportHubButton() {
        return (
            <SkilltronUI.util.Tooltip message={S.getLocaleText("topBar.tooltipMessagess.reportHub")} position={"bottom"} ctrCls={"tooltip-dark"} >
                <AppButton
                    buttonCls="top-bar-button pull-right"
                    buttonIconCls="reporthub-icon"
                    buttonIconCtrCls="report-hub-button"
                    isNewIcon={true}
                    clickHandler={() => Skilltron.app.AppHelper.navigateToUrl('/reportHub')} />
            </SkilltronUI.util.Tooltip>
        );
    },

    intializeAuth (){
        var url  = Skilltron.app.AppHelper.getSAMLAuthMicroServiceAPIUrl("bridge.html");
        var newWindow =window.open(url)
        var payload = {
            type : POST_MESSAGE_TYPE.INITIALIZE_SAML_AUTH_RESPONSE,
            payload:{
                accessToken: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken") || ""
            }

        }
        window.addEventListener('message', (e) => {
            if(e.data.type === POST_MESSAGE_TYPE.INITIALIZE_SAML_AUTH_REQUEST) {
                newWindow.postMessage(payload, e.origin);
            }
        })
    },

    renderSupportButton() {
        return (
                <SkilltronUI.util.Tooltip message={S.getLocaleText("topBar.support")} position={"bottom"} ctrCls={"tooltip-dark"} >
                    <AppButton
                        buttonCls="top-bar-button pull-right"
                        buttonIconCls="support-icon"
                        buttonIconCtrCls="support-button"
                        isNewIcon={true}
                        clickHandler ={this.intializeAuth}
                    />
                </SkilltronUI.util.Tooltip>

        )
    },
});

const mapStateToProps = (state) => {
    const { isImpersonatedUser, impersonatedTimerValue, impersonatedUsername } = state.impersonatedUserReducer;
    return { isImpersonatedUser, impersonatedTimerValue, impersonatedUsername }
}

const mapDispatchToProps = (dispatch, componentProps) => ({
    setRefreshProgram: (data) => dispatch(setRefreshProgram(data)),
    setRefreshSkill: (data) => dispatch(setRefreshSkill(data)),
    setRefreshModule: (data) => dispatch(setRefreshModule(data)),
    setCanShowTimer: (data) => dispatch(setCanShowTimer(data)),
    destroyCurrentSessionStore: () => dispatch(destroyCurrentSessionStore())
})

SkilltronUI.CollapsibleTopBar = connect(mapStateToProps, mapDispatchToProps)(withImpersonatedUserTimer(withMoreCustomMenu(CollapsibleTopBar)));
