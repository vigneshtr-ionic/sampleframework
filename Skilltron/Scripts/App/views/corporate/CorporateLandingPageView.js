import OjtHelper from "../../helpers/OjtHelper";
import {setRefreshProgram} from "../../redux/actions/program/ProgramActions"
import {connect} from "react-redux";
import {setRefreshSkill } from "../../redux/actions/skill/SkillActions";
import {setRefreshModule} from "../../redux/actions/module/ModuleActions";
import { getPendingRequestForUser } from './approvalWorkflow/ApprovalWorkflowEntityMappingHelper';
import { setLearningProgressWidgetData } from "../../redux/actions/learningProgressWidget/learningProgressWidgetAction";
import withLearnerLandingPage from "../../components/hoc/learnerLandingPage/withLearnerLandingPage";
import withUniqueId from "../../components/hoc/uniqueIdForComponents/withUniqueId";

Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.corporate");

const CorporateLandingPageView= React.createClass({
    mixins: [SkilltronUI.mixin.UIStateMixin, SkilltronUI.mixin.LogglyMixin],

    deferScrollStateRestore: false,

    propTypes: {
        user: React.PropTypes.object.isRequired,
        userContext: React.PropTypes.number,
        viewMode: React.PropTypes.number,
        openModuleExplorerPopup: React.PropTypes.bool,
        moduleId: React.PropTypes.number,
        evaluationId: React.PropTypes.number,
        evaluationRunId: React.PropTypes.number,
        evaluationCategory: React.PropTypes.number,
        ctrCls: React.PropTypes.string,
        tabView: React.PropTypes.number,
        fullScreenComponent: React.PropTypes.string,
        uiStateId: React.PropTypes.string,
        batchId: React.PropTypes.number
    },

    /*#region State - descriptions*/
    /*1 - My Journey*/
    /*2 - Explore*/
    /*3 - My Buzz*/
    /*#endregion ViewState*/

    getDefaultProps: function () {
        return {
            viewMode: 1,
            openModuleExplorerPopup: false,
            moduleId: 0,
            evaluationId: 0,
            evaluationRunId: 0,
            evaluationCategory: 0,
            ctrCls: "",
            tabView: 1, // For Direct reportees view
            fullScreenComponent: "",
            uiStateId: "learner-landing-page",
            batchId: 0 // Batch Invite
        };
    },

    getInitialState: function () {
        return {
            ojtTakeItem: null,
            ojtConductItem: null,
            isTeamsView: true,
            canRenderWidget: true
        }
    },

    componentDidMount: function () {
        if (!this.props.fullScreenComponent) {
            Heuristix.appEvents.bind("corporateflow:learnerLandingScroll", this.logScrollState);

            var me = this;
            this.props.makeActionCentreRequestCall();
            var logSender = "Survey and Evaluations Widget";
            var logInfo = {
                module: "LANDING PAGE",
                logSender: logSender,
                logText: logSender + " Loaded"
            }
            me.logInitialTime(me.props.user, logInfo);
          
        } else {
            // Do nothing
        }
        this.setLearningProgressTimeFilter()
    },

    setLearningProgressTimeFilter: function () { 
        try {
            if(!!this.props.selectedFilterValue) return;

            const options = Skilltron.app.AppHelper.getQuarterOptions() || [];
            const selectedValue = options[0]?.value || "lifetime";
            const timePeriod = Skilltron.app.AppHelper.getTimePeriodFromQuarter(selectedValue)
            this.props.setLearningProgressWidgetData({
                ...timePeriod,
                selectedFilterValue: selectedValue
            })
        } catch (err) {
            console.error("Error Setting timeperiod filter value for learning progress widget:", err)
        }
    },

    setCanRenderWidget: function (canRender) {
        this.setState({
            canRenderWidget: canRender
        });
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

    componentWillReceiveProps: function (nextProps) {
        var userOpensFullscreenComponent = Boolean(!this.props.fullScreenComponent && nextProps.fullScreenComponent),  // User navigating to View All
            userClosesFullscreenComponent = Boolean(this.props.fullScreenComponent && !nextProps.fullScreenComponent), // User navigating back from View All to all widgets view
            userOpensDifferentViewMode = this.props.viewMode === 1 && nextProps.viewMode > 1, // When user opens a screen like Teams View All or Org report
            userClosesDifferentViewMode = this.props.viewMode > 1 && nextProps.viewMode === 1; // coming back to All widgets from Teams page
        if (userOpensFullscreenComponent || userOpensDifferentViewMode) {
            Heuristix.appEvents.unbind("corporateflow:learnerLandingScroll", this.logScrollState);
            this.deferScrollStateRestore = false;
            this.getScrollState();
        } else if (userClosesFullscreenComponent || userClosesDifferentViewMode) {
            Heuristix.appEvents.bind("corporateflow:learnerLandingScroll", this.logScrollState);
            this.deferScrollStateRestore = true;
            this.resetUIStateFlag(); // So that after widgets view is rendered, UI State restore can kick in.
        }
    },

    componentWillUnmount: function () {
        Heuristix.appEvents.unbind("corporateflow:learnerLandingScroll", this.logScrollState);
        Skilltron.app.AppHelper.unbind("notification:showCoachingPopup", this.getMyCoachingDetails);
        if(sessionStorage.getItem(Skilltron.app.AppHelper.BrowserStorageItems.USER_REQUESTED_PATH)==="/t/trainerprogramsview/programs")
        {
        this.clearCacheOnSkillMasterListScreens()
        }
    },

    render: function () {
        if (this.props.viewMode === 1) {
            var isFullscreen = !!this.props.fullScreenComponent;
            const isLearnerLandingPage = Skilltron.app.AppHelper.getCurrentHashPath() == "/l/landingpage";
            const pageCtrCls = this.props.user.isNewLearnerLandingPageEnabled() && isLearnerLandingPage ? "view-new-page" : "";
            return <div className={`corporate-learner-landing-page ${pageCtrCls}`}>
                    {!isFullscreen && this.renderLeftPane()}
                    {this.renderNewJourneyView()}
                </div>
        } else {
            return this.renderBodyBasedOnOtherViewModes();
        }
    },

    renderNewJourneyView: function () {
        var isFullscreen = !!this.props.fullScreenComponent;
        var fullScreenCls = isFullscreen ? " fullscreen-view" : "";
        var ctrCls = this.props.ctrCls + fullScreenCls;
        var widgetsToDisplay = this.props.getWidgetsToDisplayBasedOnEntitlements();
        const allWidgets = this.props.getWidgetsToDisplayBasedOnEntitlements(true);
        if (isFullscreen && widgetsToDisplay.indexOf(this.props.fullScreenComponent) === -1) {
            widgetsToDisplay.push(this.props.fullScreenComponent);
        }
        var banners = this.props.user.getApplicableBannersForCurrentUser();
        const isNewLearnerLandingPageEnabled = this.props.user.isNewLearnerLandingPageEnabled();
        if(isNewLearnerLandingPageEnabled && !isFullscreen) {
            ctrCls += " with-leftpane "
            ctrCls += this.props.isLeftPaneExpanded? " left-pane-expanded" : " left-pane-collapse";
        }

        return (
            <div className={"corporate-learner-landing-page gr-full-width " + ctrCls} ref={"landingPage"}>
                {this.props.renderAcceptCoach()}
                {this.props.renderContestsPopup()}
                {!this.props.fullScreenComponent && banners.length > 0 ?
                    <SkilltronUI.view.corporate.LandingPageBannerView banners={banners} user={this.props.user}/> : ""}
                <SkilltronUI.view.corporate.MyJourneyView userContext={this.props.userContext}
                                                          key={this.props.batchId}
                                                          moduleId={this.props.moduleId}
                                                          batchId={this.props.batchId}
                                                          openModuleExplorerPopup={this.props.openModuleExplorerPopup}
                                                          user={this.props.user}
                                                          fullScreenComponent={this.props.fullScreenComponent}
                                                          widgetsToDisplay={widgetsToDisplay}
                                                          evaluationId={this.props.evaluationId}
                                                          viewState={this.props.tabViewState}
                                                          accordionState={this.props.accordionState}
                                                          pendingEvaluations={this.props.pendingEvaluations}
                                                          isPendingAssessmentAvailable={this.props.isPendingAssessmentAvailable}
                                                          ojtTakeItem={this.props.ojtTakeItem}
                                                          ojtConductItem={this.props.ojtConductItem}
                                                          pendingRequestForLearner={this.props.pendingRequestForLearner}
                                                          pendingRequestForApprover={this.props.pendingRequestForApprover}
                                                          allWidgets={allWidgets}
                                                          uiStateId={this.props.uiStateId}
                                                          canRenderWidget={this.state.canRenderWidget}
                                                          setCanRenderWidget={this.setCanRenderWidget}
                />
            </div>
        );
    },

    renderLeftPane: function () {
        const isNewLearnerLandingPageEnabled = this.props.user.isNewLearnerLandingPageEnabled();
        if(!isNewLearnerLandingPageEnabled) 
            return;

        return this.props.renderLeftMenu();
    },

    onMyPeopleAnalyicsBack() {
        sessionStorage.removeItem(Skilltron.app.AppHelper.BrowserStorageItems.MY_PEOPLE_ANALYTICS_FILTER)
     },

    renderBodyBasedOnOtherViewModes: function () {
        var toRender = "", topSection = null, ctrCls = this.props.ctrCls;
        switch (this.props.viewMode) {
            case 2:
                toRender = (
                    <div className="learner-exploration">
                        <div className="heading-text">
                            <div className="text-part-label">{S.getLocaleText("exploreView.searchHeading")}</div>
                            <div className="add-new-skills-btn-ctr">
                                <div className="add-new-skills-txt">Want to learn more ?</div>
                                <AppButton buttonCls="skill-change-link" clickHandler={this.navigateToMySkillsView}
                                           buttonLabel={S.getLocaleText("exploreView.skillSelectionChangeText")}/>
                            </div>
                        </div>
                        <SkilltronUI.view.exploration.ExploreView user={this.props.user}
                                                                  userContext={this.props.userContext}/>
                    </div>
                );
                break;
            // Case 3 is not possible - Buzz may no more be a route under corp landing page - COMMENTED OUT
            // User will go to Buzz from View All of Buzz Widget & trainer buzz will be from their screens
            /* case 3:
                toRender = (
                    <SkilltronUI.view.corporate.buzz.MyBuzzPostsListingView user={this.props.user}
                                                                            buzzType={this.props.buzzType}
                                                                            userContext={this.props.userContext}/>
                );
                break; */
            case 4:
                ctrCls += " open-full-screen";
                toRender = (
                    <SkilltronUI.view.teams.TeamsView ctrCls={"teams-view-ctr"}
                                                      user={this.props.user}
                                                      tabView={this.props.tabView}
                                                      userContext={this.props.userContext}
                                                      />
                );
                break;
            case 5: // My People Analytics
                ctrCls += " open-full-screen";
                topSection = (
                    <div className={"full-screen-header"}>
                        <SkilltronUI.util.BackNavigationControl ctrCls={"close-icon init-poisitioned-backbtn"}
                                                                onGoBackCallback={this.onMyPeopleAnalyicsBack}/>
                        <div
                            className={"header-title"}>{S.getLocaleText("corpLandPageView.myPeopleAnalyticsTabText")}</div>
                    </div>);
                toRender = (
                    <SkilltronUI.view.organizationalanalytics.OrgReportDashboard
                        ctrCls={"body-below-full-screen-header"}
                        user={this.props.user}
                        userContext={this.props.userContext}/>);
                break;
            case 6: // Learning Teams
                ctrCls += " open-full-screen";
                topSection = this.getTopSectionForTeams();
                toRender = (
                    <SkilltronUI.view.LearningTeamListingView
                        user={this.props.user}
                        ctrCls="teams-view team-listing body-below-full-screen-header"
                        userContext={this.props.userContext}
                    />
                );
                break;
            case 7: // Custom - this view not really used now.
                topSection = (
                    <div className={"full-screen-header"}>
                        <SkilltronUI.util.BackNavigationControl ctrCls={"close-icon init-poisitioned-backbtn"}/>
                        <div
                            className={"header-title"}>{"My Direct Reportees"}</div>
                    </div>);
                toRender = (
                    <SkilltronUI.view.teams.TeamsView user={this.props.user}
                                                      ctrCls={"teams-view-ctr team-listing body-below-full-screen-header"}
                                                      viewState={2}
                                                      tabView={this.props.tabView}
                                                      userContext={this.props.userContext}/>
                );
                break;
        }
        return (
            <div className={"corporate-learner-landing-page gr-full-width " + ctrCls}>
                {topSection}
                {toRender}
            </div>
        );
    },

    changeViewState: function (viewState) {
        this.setState({
            viewState: viewState
        })
    },

    navigateToMySkillsView: function () {
        Skilltron.app.AppHelper.navigateToUrl("/l/myskillslandingpage/1");
    },

    getTopSectionForTeams: function () {
        var topSection = "";
        var backBtn = <SkilltronUI.util.BackNavigationControl ctrCls={"init-poisitioned-backbtn"}/>;
        if (Skilltron.model.User.isLearner(this.props.userContext)) { // Learner and trainer using the same view on close takes to respective Landing Page
            topSection = (
                <div className={"full-screen-header bread-crumb"}>
                    {backBtn}
                    <div
                        className="source current element">{S.getLocaleText("corpLandPageView.myLearningTeamsTabText")}</div>
                </div>);
        } else {
            topSection = (
                <div className={"full-screen-header"}>
                    {backBtn}
                    <div
                        className={"header-title"}>{S.getLocaleText("corpLandPageView.myLearningTeamsTabText")}</div>
                </div>);
        }
        return topSection;
    },

    logScrollState: function (appScrollbar) {
        if (appScrollbar) {
            this.scrollState = {left: appScrollbar.getScrollLeft(), top: appScrollbar.getScrollTop()};
            this.props.getcurrentWidget();
            //console.log("SCROLL-LOG: " + JSON.stringify(this.scrollState));
        }
    },

    getScrollState: function () {
        if (this.scrollState && !this.props.fullScreenComponent) { // Persist only in non-fullscreen state. On View all page, we dont want this.
            Skilltron.app.AppHelper.persistUIState(this.props.uiStateId, this.scrollState);
            console.log("---- Saved State : " + JSON.stringify(this.scrollState));
        }
    },

    setScrollState: function (scrollState) {
        if (scrollState && !this.props.fullScreenComponent) { // Persist only in non-fullscreen state. On View all page, we dont want this.
            var restore = function () {
                Skilltron.app.AppHelper.fire("scrollbar:updateRootScrollbarPosition", scrollState);
                console.log("---- Restored State : " + JSON.stringify(scrollState));
            };
            if (this.deferScrollStateRestore === true) {
                setTimeout(restore, 500);
            } else {
                restore();
            }
        }
    }

});
const mapStateToProps = (state) => {
    const { selectedFilterValue } = state.learningProgressWidgetReducer;
    
    return { selectedFilterValue }
}

const mapDispatchToProps = (dispatch, componentProps) => ({
    setLearningProgressWidgetData: (data) =>  dispatch(setLearningProgressWidgetData(data)),
    setRefreshProgram: (data) => dispatch(setRefreshProgram(data)),
    setRefreshSkill: (data) => dispatch(setRefreshSkill(data)),
    setRefreshModule: (data) => dispatch(setRefreshModule(data)),
})
SkilltronUI.view.corporate.CorporateLandingPageView=connect(mapStateToProps, mapDispatchToProps)(withLearnerLandingPage(withUniqueId(CorporateLandingPageView, "corporate-landing-page-1745401230361")));
