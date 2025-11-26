import { Component, PropTypes } from "react";
import { ApprovalWorkflowWidgetType } from "../model/enum/ApprovalWorkflowEnum";
import withUniqueId from "./hoc/uniqueIdForComponents/withUniqueId";
class CollapsibleLearnerTopBar extends Component {
    
    constructor(props) {
        super(props);

        this.state = {
            canShowProfileDropDown: false
        }
    }

    refreshLearnerLandingPage = () => {
        const isLearnerLandingPage = Skilltron.app.AppHelper.getCurrentHashPath() == "/l/landingpage";
        if(isLearnerLandingPage) 
            this.onBackToTop();
        else {
            this.navigateToLearnerLandingPage();
            setTimeout(() => {
                this.onBackToTop()
            }, 500);
        }
    }

    navigateToLearnerLandingPage = () => {
        Skilltron.app.AppHelper.navigateToUrl("/l/landingpage");
    }

    onBackToTop = () => {
        const scrollValue = { top: 1 };
        var scrollbar = document.getElementById("main-scrollbar");
        scrollbar?.classList.add("on-scroll-top");
        Skilltron.app.AppHelper.fire("scrollbar:updateRootScrollbarPosition", scrollValue);
        scrollbar?.classList.remove("on-scroll-top");
        Skilltron.app.AppHelper.fire("corporateFlow:updateCurrentWidget", "homeWidget");
    }

    renderClientLogo = () => {
        var logoConfig = LogoLoader.getLogoConfig();
        var topLogoStyle = this.props.isBannerBg && logoConfig.bnwTopLogo ? {} : {
            backgroundColor: logoConfig.bgColor
        };
        const isLearnerLandingPage = Skilltron.app.AppHelper.getCurrentHashPath() == "/l/landingpage"
        return <div className={`learner-client-logo ${(isLearnerLandingPage || this.props.userContext === 2) ? "landing-page" : "with-back"}`} style={topLogoStyle}
                         onClick={this.refreshLearnerLandingPage}
                         data-dz-unique-id={"learner-client-logo-1743685480163"}>
                        <img src={logoConfig.toplogoSmall}/>
                    </div>
    }

    getModuleSearchControl = () => {
        var isCerebroSearchEnabled = this.props.user.isCerebroSearchEnabled();
        var moduleSearchCls = this.props.user.toDisplayExploreTab() ? "" : "invisible";
        if(isCerebroSearchEnabled) {
            return <SkilltronUI.view.exploration.ModuleSearchControlV2
                                            ctrCls={"module-search-form hidden-xs " + moduleSearchCls}
                                            user={this.props.user}
                                            userContext={this.props.userContext}
                                            key={this.props.searchText}
                                            searchText={this.props.searchText}
                                            onSearchComplete={this.props.displaySearchResultsV2}
                                        />
        }
        return <SkilltronUI.view.exploration.ModuleSearchControl
                                            ctrCls={"module-search-form hidden-xs " + moduleSearchCls}
                                            user={this.props.user}
                                            userContext={this.props.userContext}
                                            onSearchComplete={this.props.displaySearchResults}
                                            onSearchClear={this.props.clearSearchResults}
                                            searchText={this.props.searchText}
                                            skillIdFilter={this.props.skillIdFilter}
                                            selectedDefaultFilters={this.props.selectedDefaultFilters}
                                            toRenderAsLearnerSearchWidget={this.props.toRenderAsLearnerSearchWidget}
                                            isLearnerLandingPage={this.props.isLearnerLandingPage}
                                            key={"{0}-{1}".format(searchTxtKey, this.props.skillIdFilter)}
                                        />
    }

    renderNotificationItem = () => {
        const { notificationsCount } = this.props;
        if(!notificationsCount) return;
        const notificationCountText = notificationsCount > 5 ? "5+" : notificationsCount;
        return <div className="notification-count">{notificationCountText}</div>
    }
    renderMenuItems = (item) => {
        const { key, iconCls, onMenuSelect, titleKey, uniqueId } = item;
        const title = S.getLocaleText(`learnerLanding.topBar.${titleKey}`);
        const isNotification = key == "notification";
        return (<SkilltronUI.util.Tooltip message={title} position={"bottom"} ctrCls={"menu-items"}>
                <div key={key} onClick={onMenuSelect} className="top-bar-menu-item" data-dz-unique-id={uniqueId}>
                    <AppIcon isNewIcon={true} iconCls={iconCls} />
                    {isNotification && this.renderNotificationItem()}
                </div>
                </SkilltronUI.util.Tooltip>)
    }

    renderTopBarTileOptions = () => {
        const isSupportEnabled = this.props.user.getSupportButtonVisibility(this.props.userContext);
        const isContentLibraryEnabled = this.props.user.toDisplayExploreTab();

        const { navigateToModuleExploration, intializeAuthForSupport, navigateToTrainingCalendar, onPlatformQRClick, toggleNotificationDisplay } = this.props

        const menuOptions = [
            ...(isContentLibraryEnabled ? [{key: "content-library", iconCls:"top-bar-content-library", titleKey: "contentLibrary", onMenuSelect: navigateToModuleExploration,  uniqueId: "content-library-1743685892531"}] : []),
            ...(isSupportEnabled ? [{key: "support", iconCls:"top-bar-support", titleKey: "support", onMenuSelect: intializeAuthForSupport,  uniqueId: "support-1743685892532" }]: []),
            {key: "calendar", iconCls:"top-bar-calendar", titleKey: "calendar", onMenuSelect: navigateToTrainingCalendar, uniqueId: "calander-1743685892533"},
            {key: "qr-scan", iconCls:"top-bar-qr-scan", titleKey: "QRCode", onMenuSelect: onPlatformQRClick, uniqueId: "qr-code-1743685892534"},
            {key: "notification", iconCls:"top-bar-notification", titleKey: "notification", onMenuSelect: toggleNotificationDisplay, uniqueId: "notification-1743685892535"}
        ]
        return <div className="top-bar-tile-options" data-dz-unique-id={"top-bar-tile-options-1743685712564"}>
            {menuOptions.map(options => this.renderMenuItems(options))}
        </div>
    }
    
    toogleUserProfile = () => {
        this.setState({
            canShowProfileDropDown: !this.state.canShowProfileDropDown
        })
    }

    renderUserDetails = () => {
        return <div className="user-profile-details" data-dz-unique-id={"user-profile-details-1743688020254"}>
             {this.props.user.userImage === '' ?
                        <div className="user-thumbnail">
                            <div className="user-alias-name" data-dz-unique-id={"user-alias-name-1743688020255"}>
                                {Skilltron.model.User.getProfileAlias(this.props.user.getFullName())}
                            </div>
                        </div> :
                        <SkilltronUI.util.SlickImage ctrCls=" user-thumbnail "
                                                     imageUrl={this.props.user.getThumbnailUrl()}
                                                     uniqueId={1743688020256}/>
                    }
                <div className={"user-fullname"} data-dz-unique-id={"user-full-name-1743688020257"}>{this.props.user.getFullName()}</div>
        </div>
    }

    renderprofileOptionBlock = (details) => {
        const { onItemSelect, itemName, iconCls, uniqueId} = details;
        const onItemAction = () => {
            if(uniqueId != "logout-1743688020260")
                this.props.clearCacheOnSkillMasterListScreens();
            
            this.toogleUserProfile();
            onItemSelect()
        }
        return <div className={`profile-item `} onClick={onItemAction} data-dz-unique-id={`profile-item-${uniqueId}`}>
                <AppIcon isNewIcon={true} iconCls={iconCls} ctrCls={"profile-item-icon"}/>
                <div>{itemName}</div>
        </div>
    }


    displayProfileOptions = () => {
        const toShowWorkflowOption = this.props.user.getApprovalWorkflowConfig().isEnabled;
        const permittedUserContexts = this.props.user.getPermittedUserContexts();
        const canShowLearningRequest = permittedUserContexts.contains(Skilltron.app.AppHelper.UserContexts.LEARNER)
        const isLearner = Skilltron.model.User.isLearner(this.props.userContext);
        const hasReportees = this.props.user.hasReportees();
        var logoConfig = LogoLoader.getLogoConfig();
        let noOfLanguages = logoConfig.languages === null ? Skilltron.app.AppHelper.getLanguageOptions().length 
                            : logoConfig.languages.length;
        
        const { navigateToUserProfile, viewApprovalRequestPage, viewCompletedCourse, viewMyPeopleAnalytics, performLogout, onUpdateLanguage, changeUserContext, navigateToPendingeSignature } = this.props;

        const viewLearningRequest = () => viewApprovalRequestPage(ApprovalWorkflowWidgetType.LEARNER);
        const viewRequestToApprove = () => viewApprovalRequestPage(ApprovalWorkflowWidgetType.APPROVER);
        const logOutUser = (e) => performLogout();
        const switchToTrainer = () => changeUserContext({value: Skilltron.app.AppHelper.UserContexts.SKILLMASTER});
        const switchToAdmin = () => changeUserContext({value: Skilltron.app.AppHelper.UserContexts.ADMINISTRATOR});
        const selectedLang = this.props.user.userPreferredLanguage;
        const defaultLang = this.props.user.getDefaultLanguage();
        const currnetLanguage = selectedLang ? selectedLang.toUpperCase() : defaultLang.toUpperCase()
        
        return <div className="profile-options" onBlur={this.closeProfileMenu} data-dz-unique-id={"profile-options-1743687975361"}>
            {this.renderUserDetails()}
            <div className="seperate-profile"/>
            {this.renderprofileOptionBlock({itemName: S.getLocaleText("topBar.tooltipMessagess.profile"), onItemSelect : navigateToUserProfile, iconCls: "profile-menu-my-profile", uniqueId: "profile-1743688020269"})}
            {isLearner && this.renderprofileOptionBlock({itemName: S.getLocaleText("topBar.completedCoursesLabel"), onItemSelect : viewCompletedCourse, iconCls: "profile-menu-completed-modules", uniqueId: "completed-modules-1743688020268"})}
            {hasReportees && this.renderprofileOptionBlock({itemName: S.getLocaleText("corpLandPageView.myPeopleAnalyticsTabText"), onItemSelect : viewMyPeopleAnalytics, iconCls: "profile-menu-my-people", uniqueId: "my-people-1743688020267"})}
            {toShowWorkflowOption && canShowLearningRequest && 
                this.renderprofileOptionBlock({itemName: S.getLocaleText("approvalWorkflow.profileDropDownOptions.learningRequests"), onItemSelect : viewLearningRequest, iconCls: "profile-menu-learning-request", uniqueId: "request-1743688020266"})}
            {toShowWorkflowOption && 
                this.renderprofileOptionBlock({itemName: S.getLocaleText("approvalWorkflow.profileDropDownOptions.requestToApprove"), onItemSelect : viewRequestToApprove, iconCls: "profile-menu-request-approve", uniqueId: "approve-1743688020265"})}
              {isLearner && this.renderprofileOptionBlock({itemName: S.getLocaleText("topBar.tooltipMessagess.eSignature"), onItemSelect : navigateToPendingeSignature, iconCls: "profile-menu-eSignature", uniqueId: "esign-1743688020264"})} 
            <div className="seperate-profile"/>
            {
                permittedUserContexts.map(permittedUserContext => {
                    if(permittedUserContext != this.props.userContext){
                        switch(permittedUserContext) {
                            case Skilltron.app.AppHelper.UserContexts.ADMINISTRATOR: 
                                return this.renderprofileOptionBlock({itemName: S.getLocaleText("learnerLanding.topBar.switchToAdmin"), onItemSelect : switchToAdmin, iconCls: "profile-menu-switch", uniqueId: "admin-switch-1743688020263"})
                            case Skilltron.app.AppHelper.UserContexts.SKILLMASTER:
                                return this.renderprofileOptionBlock({itemName: S.getLocaleText("learnerLanding.topBar.switchToTrainer"), onItemSelect : switchToTrainer, iconCls: "profile-menu-switch", uniqueId: "trainer-switch-1743688020262"})
                        }
                    }
                }).filter(x => x)
            }
            {permittedUserContexts.length > 1 ? <div className="seperate-profile"/> : ''}
            {noOfLanguages > 1 && this.renderprofileOptionBlock({itemName: S.getLocaleText("learnerLanding.topBar.language").format(currnetLanguage), onItemSelect : onUpdateLanguage, iconCls: "profile-menu-language", uniqueId: "language-1743688020261"})}
            {this.renderprofileOptionBlock({itemName: S.getLocaleText("topBar.tooltipMessagess.logout"), onItemSelect : logOutUser, iconCls: "profile-menu-logout", uniqueId: "logout-1743688020260"})}
            
        </div>
    }

    renderProfileMenu = () => {
        const { canShowProfileDropDown } = this.state;

        return <div onClick={this.toogleUserProfile} className="profile-menu" data-dz-unique-id={"profile-menu-1743686258084"}>
                {this.props.user.userImage === '' ?
                        <div className="user-thumbnail clickable">
                            <div className="" data-dz-unique-id={"profile-menu-alias-1743686258085"}>
                                {Skilltron.model.User.getProfileAlias(this.props.user.getFullName())}
                            </div>
                        </div> :
                        <SkilltronUI.util.SlickImage ctrCls="user-thumbnail clickable"
                                                     imageUrl={this.props.user.getThumbnailUrl()}
                                                     uniqueId={"1743686925394"}/>
                    }
                <AppIcon iconCls={"profile-menu-expand"} isNewIcon={true} ctrCls={`profile-menu-icon ${canShowProfileDropDown ? 'expanded' : ''}`}/>
        </div>
    }

    renderTopBarMenuOptions = () => {
        return <div className={"top-bar-menu-items"} data-dz-unique-id={"top-bar-menu-items-1743685649129"}>
            {this.getModuleSearchControl()}
            {this.renderTopBarTileOptions()}
            {this.renderProfileMenu()}
        </div>
    }

    render() {   
        return (
            <div className={"collapsible-learner-top-bar "}>
                {this.renderClientLogo()}
                {this.renderTopBarMenuOptions()}
                {this.state.canShowProfileDropDown && this.displayProfileOptions()}
                {this.state.canShowProfileDropDown && <div className="profile-view-overlay" onClick={this.toogleUserProfile}/>}
            </div>
        )
    }
}

export default withUniqueId(CollapsibleLearnerTopBar, "collapsible-learner-top-bar-1743607299499");

CollapsibleLearnerTopBar.propTypes = {
    user: PropTypes.object.isRequired,
    userContext: PropTypes.number.isRequired,
    searchText: PropTypes.string,
    displaySearchResultsV2: PropTypes.func,
    displaySearchResults: PropTypes.func,
    clearSearchResults: PropTypes.func,
    skillIdFilter: PropTypes.number,
    selectedDefaultFilters: PropTypes.array,
    toRenderAsLearnerSearchWidget: PropTypes.bool,
    isLearnerLandingPage: PropTypes.bool,
    intializeAuthForSupport: PropTypes.func,
    navigateToModuleExploration: PropTypes.func,
    navigateToTrainingCalendar: PropTypes.func,
    onPlatformQRClick: PropTypes.func,
    toggleNotificationDisplay: PropTypes.func,
    navigateToUserProfile: PropTypes.func,
    viewApprovalRequestPage: PropTypes.func,
    viewCompletedCourse: PropTypes.func,
    viewMyPeopleAnalytics: PropTypes.func,
    performLogout: PropTypes.func,
    onUpdateLanguage: PropTypes.func,
    changeUserContext: PropTypes.func,
    notificationsCount: PropTypes.number,
    clearCacheOnSkillMasterListScreens: PropTypes.func
}

CollapsibleLearnerTopBar.defaultProps = {
    searchText: "",
    displaySearchResultsV2: Utils.emptyFn,
    displaySearchResults: Utils.emptyFn,
    clearSearchResults: Utils.emptyFn,
    skillIdFilter: 0,
    selectedDefaultFilters: [],
    toRenderAsLearnerSearchWidget: false,
    isLearnerLandingPage: false,
    intializeAuthForSupport: Utils.emptyFn,
    navigateToModuleExploration: Utils.emptyFn,
    navigateToTrainingCalendar: Utils.emptyFn,
    onPlatformQRClick: Utils.emptyFn,
    toggleNotificationDisplay: Utils.emptyFn,
    navigateToUserProfile: Utils.emptyFn,
    viewApprovalRequestPage: Utils.emptyFn,
    viewCompletedCourse: Utils.emptyFn,
    viewMyPeopleAnalytics: Utils.emptyFn,
    performLogout: Utils.emptyFn,
    onUpdateLanguage: Utils.emptyFn,
    changeUserContext: Utils.emptyFn,
    notificationsCount: 0,
    clearCacheOnSkillMasterListScreens: Utils.emptyFn
}