import { Component, PropTypes } from "react";
import {connect} from "react-redux";
import withLearnerLandingPage from "../../../components/hoc/learnerLandingPage/withLearnerLandingPage";
import DashboardBannnerView from "./DashboardBannnerView";
import DashboardQuickActions from "./DashboardQuickActions";
import DashboardLearningSections from "./DashboardLearningSections";
import LearningProgressWidget from "../learningProgressWidget/LearningProgressWidget";
import LearnerLandingPageHelper from "../../../helpers/Learner/LearnerLandingPageHelper";
import learnerLandingModuleExplorationPopup from "../../../components/hoc/learnerLandingModuleExploration/learnerLandingModuleExplorationPopup";
import { setLearningProgressWidgetData } from "../../../redux/actions/learningProgressWidget/learningProgressWidgetAction";
import withUniqueId from "../../../components/hoc/uniqueIdForComponents/withUniqueId";
import { FeatureFeedbackEventTypes } from "../../../model/enum/FeatureFeedbackEventTypes";
import CacheRefreshWrapper from "../../../components/cacheRefresh/CacheRefreshWrapper";
class LearnerDashboardView extends Component {

    constructor(props) {
        super(props);
        this.state = {
            onRenderedWidgetValue: {},
        }
        this.feedbackTimerTriger = null;
    }

    componentDidMount() {
        this.props.makeActionCentreRequestCall();
        this.setLearningProgressTimeFilter();
        if (this.props.openModuleExplorerPopup){
            var moduleId = this.props.moduleId;
            this.props.renderExplorerPopup(moduleId);
        }
        if(this.props.fullScreenComponent !== "")
            this.props.onMenuItemSelected(this.props.fullScreenComponent);
    }
    componentWillReceiveProps (nextProps) {
        if ((this.props.openModuleExplorerPopup || nextProps.openModuleExplorerPopup) && (nextProps.moduleId > 0 && nextProps.moduleId !== this.props.moduleId)) {
            var moduleId = (this.props.moduleId) ? this.props.moduleId : nextProps.moduleId;
            this.props.renderExplorerPopup(moduleId);
        }

        if(!this.props.canTriggerFeedbackForDashboard && nextProps.canTriggerFeedbackForDashboard) {            
            this.triggerFeedbackForDashboard();
        }
    }

    componentWillUnmount () {
        clearTimeout(this.feedbackTimerTriger)
    }

    triggerFeedbackForDashboard =() => {
        const isLearnerLandingPage = Skilltron.app.AppHelper.getCurrentHashPath() == "/l/landingpage";
        if(isLearnerLandingPage) {
            var events = JSON.parse(sessionStorage.getItem("user-events"));
            var currentEvent = events?.find(event => event.eventName === FeatureFeedbackEventTypes.LEARNER_LANDING_PAGE_EXPERIENCE.Event_Name);
            var hasUserReachedSkipLimit = currentEvent?.currentCount >= 5 && currentEvent?.isSkipped;
            var isFeedbackDelayMet = moment().diff(moment(currentEvent?.lastEventTimeStamp), 'days') >= 10 && !currentEvent?.isSkipped;

            if(!currentEvent) {
                this.feedbackTimerTriger = setTimeout(() => {
                    Skilltron.app.AppHelper.triggerFeatureFeedbackEvent("", FeatureFeedbackEventTypes.LEARNER_LANDING_PAGE_EXPERIENCE, null);    
                }, 90000)
            }
            else if(hasUserReachedSkipLimit || isFeedbackDelayMet) {
                this.feedbackTimerTriger = setTimeout(() => {
                    Skilltron.app.AppHelper.triggerFeatureFeedbackEvent("", FeatureFeedbackEventTypes.LEARNER_LANDING_PAGE_EXPERIENCE, null);    
                }, 30000)
            }
            else {
                Skilltron.app.AppHelper.triggerFeatureFeedbackEvent("", FeatureFeedbackEventTypes.LEARNER_LANDING_PAGE_EXPERIENCE, null);
            }
        }
    }

    renderBannerView = () => {
        const { user } = this.props;
        var banners = user.getApplicableBannersForCurrentUser();
        if(banners.length > 0)
            return <DashboardBannnerView user={user} banners={banners}/>
    }


    renderQuickAction = () => {
        const { user } = this.props;
        return <DashboardQuickActions user={user}
                    getWidgetsToDisplayBasedOnEntitlements={this.props.getWidgetsToDisplayBasedOnEntitlements}
                    navigateToFullScreenOfWidget={this.navigateToFullScreenOfWidget}
                    getMyPendingEvaluations={this.props.getMyPendingEvaluations}
                    makeActionCentreRequestCall={this.props.makeActionCentreRequestCall}
                    onMenuItemSelected={this.props.onMenuItemSelected}
                    hasPendingActions={this.hasPendingActions}           
                />
    }


    onRendered = (widgetKey, onRender) => {
        var { onRenderedWidgetValue } = this.state;
        onRenderedWidgetValue[widgetKey] = onRender;

        this.setState({
            onRenderedWidgetValue: onRenderedWidgetValue
        })
    }

    renderAdditionalItems = (additionalItems) => {
        if (additionalItems.length > 0) {
            return additionalItems.map(function (item) {
                return item;
            });
        } else {
            return "";
        }
    }


    navigateToFullScreenOfWidget = (selectedFullScreenWidget) => {
        Skilltron.app.AppHelper.setLatestViewedWidget(selectedFullScreenWidget);
        this.props.onMenuItemSelected(selectedFullScreenWidget);
        Skilltron.app.AppHelper.navigateToUrl("/l/landingpage/fullscreen/{0}".format(selectedFullScreenWidget));
    }

    renderLearningSection = () =>{
        const { user, getWidgetsToDisplayBasedOnEntitlements } = this.props;
        const { onRenderedWidgetValue } = this.state;
        return <DashboardLearningSections user={user} 
                    getWidgetsToDisplayBasedOnEntitlements={getWidgetsToDisplayBasedOnEntitlements}
                    onRendered={this.onRendered}
                    onRenderedWidgetValue={onRenderedWidgetValue}
                    navigateToFullScreenOfWidget={this.navigateToFullScreenOfWidget}/>
    }

    setLearningProgressTimeFilter = () => { 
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
    }

    renderWidgetInFullScreen = () => {
        const { fullScreenComponent, getWidgetsToDisplayBasedOnEntitlements, user, isLeftPaneExpanded, key, showOnlyPendingJourney } = this.props;
        const canShowWidget = getWidgetsToDisplayBasedOnEntitlements().contains(fullScreenComponent);
        const rightPaneCtrCls = isLeftPaneExpanded? " left-pane-expanded" : " left-pane-collapse";
        if(canShowWidget) {
            const selectedWidget = Skilltron.model.CorporateWidgetIdentifiers[fullScreenComponent];
            if (selectedWidget.componentClass === "LearningProgressWidget"){
                const widgetTitle = LearnerLandingPageHelper.getWidgetTitle(user, fullScreenComponent);
                return <CacheRefreshWrapper ctrCls={rightPaneCtrCls} widgetTitle={''} componentId={Skilltron.model.CorporateWidgetKeys.LEARNING_PROGRESS} user={user}>
                    <div className={`dashboard-right-pane widget-container ${selectedWidget.widgetCtrCls} ${rightPaneCtrCls}`}>
                    <div className="dashboard-header-container">
                        <div className="dashboard-view-label">
                            {widgetTitle}
                            <div className="additional-header-items-container">
                                {this.renderAdditionalItems(this.state.onRenderedWidgetValue[fullScreenComponent]?.additionalItemsForHeaderToRender ?? [])}
                            </div>
                        </div>
                        <div className="button-container additional-items-container">
                            {this.renderAdditionalItems(this.state.onRenderedWidgetValue[fullScreenComponent]?.additionalItemsToRender ?? [])}
                        </div>
                    </div>
                    <LearningProgressWidget
                        user={user}
                        onRendered={(onRender) => this.onRendered(fullScreenComponent, onRender)}
                        isDashboardView={true}
                        userContext={Skilltron.app.AppHelper.UserContexts.LEARNER}
                        />
                </div>
                </CacheRefreshWrapper>
                
            }
            else if (fullScreenComponent === "creatorEconomy") {
                return <div className={`dashboard-right-pane widget-container ${selectedWidget.widgetCtrCls} ${rightPaneCtrCls}`}>
                    <SkilltronUI.view.corporate.CreatorEconomy.FullScreenView
                        user={user}
                        userContext={Skilltron.app.AppHelper.UserContexts.LEARNER}
                        baseName={"/l/landingpage/fullscreen"}
                        isDashboardView={true}/>
                </div>
            }
            else{
                const widgetKey = fullScreenComponent == "developmentPlan" 
                                ? showOnlyPendingJourney ? "developmentPlan-pending": "developmentPlan"
                                : fullScreenComponent;
                return <div className={`dashboard-right-pane widget-container ${selectedWidget.widgetCtrCls} ${rightPaneCtrCls}`}>
                    <div className="dashboard-header-container">
                        <div className="dashboard-view-label">
                            {LearnerLandingPageHelper.getWidgetTitle(user, fullScreenComponent)}
                            <div className="additional-header-items-container">
                                {this.renderAdditionalItems(this.state.onRenderedWidgetValue[fullScreenComponent]?.additionalItemsForHeaderToRender ?? [])}
                            </div>
                        </div>
                        <div className="button-container additional-items-container">
                        {this.renderAdditionalItems(
                            this.state.onRenderedWidgetValue[fullScreenComponent]?.additionalItemsToRender ??
                            this.state.onRenderedWidgetValue[fullScreenComponent]?.fullscreenAdditionalItems ??
                            []
                        )}
                        </div>
                    </div>
                    <selectedWidget.componentClass 
                        key={widgetKey} 
                        user={user}
                        onRendered={(onRender) => this.onRendered(fullScreenComponent, onRender)}
                        isDashboardView={true}
                        isFullScreen={true}
                        pendingEvaluations={this.props.pendingEvaluations}
                        userContext={Skilltron.app.AppHelper.UserContexts.LEARNER}
                        ojtTakeItem={this.props.ojtTakeItem}
                        ojtConductItem={this.props.ojtConductItem}
                        pendingRequestForApprover={this.props.pendingRequestForApprover}
                        pendingRequestForLearner={this.props.pendingRequestForLearner}
                        isActionCentreDataFetched={this.props.isActionCentreDataFetched}
                        showOnlyPendingJourney={showOnlyPendingJourney}
                        accordionState={this.props.selectedJourney || 0}
                        isPendingAssessmentAvailable={this.props.isPendingAssessmentAvailable}
                        tabViewState={this.props.tabViewState}
                        viewMode={this.props.viewMode}
                        />
            

                    </div>
            }
        }
    }

    hasPendingActions = () => {
        const { pendingEvaluations, ojtTakeItem, ojtConductItem, pendingRequestForApprover, pendingRequestForLearner, isPendingAssessmentAvailable} = this.props;
        return (ojtTakeItem?.count > 0 ||ojtConductItem?.count > 0 ||  pendingEvaluations.length > 0 || pendingRequestForApprover 
                    || pendingRequestForLearner || isPendingAssessmentAvailable)
    }

    renderRightPane = () => {
        const { isLeftPaneExpanded, fullScreenComponent } = this.props;
        const rightPaneCtrCls = isLeftPaneExpanded? " left-pane-expanded" : " left-pane-collapse";
        if(fullScreenComponent) {
            if(fullScreenComponent == "categorizedSkillsView") {
                return <div className="corporate-learner-landing-page widget-full-screen">
                    <div className="my-journey-view-container">
                        {this.renderWidgetInFullScreen()}
                    </div>
                </div>
            }
            return <div className="corporate-learner-landing-page fullscreen-view">
                {this.renderWidgetInFullScreen()}
            </div>
        }
        return (<div className={`dashboard-right-pane ${rightPaneCtrCls}`}>
                    <Scrollbars>
                        <div className="dashboard-right-pane-items">
                            {this.renderBannerView()}
                            {this.renderQuickAction()}
                            {this.renderLearningSection()}
                        </div>
                    </Scrollbars>
                </div>)            
    }
    
    
    render() {
        return (
            <div className="corporate-learner-dashboard-page" >
                {this.props.renderLeftMenu()}
                {this.renderRightPane()}
                {this.props.renderContestsPopup()}
                {this.props.renderAcceptCoach()}
            </div>
        )
    }

}

LearnerDashboardView.propTypes = {
    user: PropTypes.object.isRequired,
    fullScreenComponent: PropTypes.string,
    showOnlyPendingJourney: PropTypes.bool
}

LearnerDashboardView.defaultProps = {
    fullScreenComponent: "",
    showOnlyPendingJourney: false
}

const mapStateToProps = (state) => {
    const { selectedFilterValue } = state.learningProgressWidgetReducer;
    
    return { selectedFilterValue }
}

const mapDispatchToProps = (dispatch, componentProps) => ({
    setLearningProgressWidgetData: (data) =>  dispatch(setLearningProgressWidgetData(data)),
})

export default connect(mapStateToProps, mapDispatchToProps)(learnerLandingModuleExplorationPopup(withLearnerLandingPage(withUniqueId(LearnerDashboardView))));