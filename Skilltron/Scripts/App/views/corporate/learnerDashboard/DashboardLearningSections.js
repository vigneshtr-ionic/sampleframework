import { Component, PropTypes } from "react";
import LearnerLandingPageHelper from "../../../helpers/Learner/LearnerLandingPageHelper";
import withUniqueId from "../../../components/hoc/uniqueIdForComponents/withUniqueId";

class DashboardLearningSections extends Component {
    constructor(props) {
        super(props);
        this.state = {
            viewState: "pendingCourses",  
        }
        const allWidgets = this.props.getWidgetsToDisplayBasedOnEntitlements();
        this.AllowedLearningSection = allWidgets.filter(widget => this.AllowedLearningSection.contains(widget));
    }

    AllowedLearningSection = ["pendingCourses", "categorizedSkillsView", "developmentPlan", "contentCollection" ];

    componentDidMount() {
        const viewState = this.AllowedLearningSection?.length > 1 ? this.AllowedLearningSection[0] : "";

        if(sessionStorage.getItem('tabViewStateForDashboardview') == 'developmentPlan'){
            const section = document.getElementById("dashboard-learning-section");
            if (section) {
             section.scrollIntoView({ behavior: "smooth" });
            }
        }
        var viewStateToRedirect = sessionStorage.getItem('tabViewStateForDashboardview') ?? viewState;
        this.setState({
            viewState: viewStateToRedirect
        },() => {
            sessionStorage.removeItem('tabViewStateForDashboardview');
        })
    }

    getTabsForLearningSections = () => {
        const allowedWidgets = this.AllowedLearningSection;
        const { user } = this.props;
        const { viewState } = this.state;
        return allowedWidgets.map(widget => {
            return {
                name: LearnerLandingPageHelper.getWidgetTitle(user, widget),
                active: viewState == widget,
                data: widget,
                tabUniqueId: `learning-sections-1743697341589-${widget}`
            }
        })
    }


    renderWidget = () => {
        const { viewState } = this.state;
        const { user } = this.props;
        const selectedWidget = Skilltron.model.CorporateWidgetIdentifiers[viewState];
        return <selectedWidget.componentClass 
                    key={viewState} 
                    ref={viewState}
                    user={user}
                    userContext={Skilltron.app.AppHelper.UserContexts.LEARNER}
                    onRendered={(onRender) => this.props.onRendered(viewState, onRender)}
                    isDashboardView={true}/>
    }
    
    onTabSelection = (_, viewState) => {
        this.setState({viewState: viewState});
    }

    checkAndRenderViewAllButton = () => {
        const { viewState } = this.state;
        const { navigateToFullScreenOfWidget, onRenderedWidgetValue } = this.props;
        const canShowViewAll = onRenderedWidgetValue[viewState]?.showViewAll;
        const isSelfEnrollableJourneyAvailabe = onRenderedWidgetValue[viewState]?.isSelfEnrollableJourneyAvailabe; 
        const loadExternalPage = onRenderedWidgetValue[viewState]?.loadExternalPage;
        
        if (canShowViewAll) {
            return (
                <div className="widget-view-all dashboard-view-all" data-dz-unique-id={"dashboard-learning-section-1743608313375"}>
                <AppButton
                    clickHandler={() => navigateToFullScreenOfWidget(viewState)}
                    buttonLabel="common.viewAllButton"
                    buttonCls={"view-all-btn cta-button"}
                />
                {viewState === "developmentPlan" && isSelfEnrollableJourneyAvailabe && (
                    <AppButton
                        buttonCls="v2" 
                        clickHandler={loadExternalPage}
                        buttonLabel="ListingViewSkillDetails.tabs.exploreTabText"
                    />
                )}
                </div>
            );
        }

    }    


    render() {
        const { viewState } = this.state;
        const widgetCtrCls = Skilltron.model.CorporateWidgetIdentifiers[viewState].widgetCtrCls;
        const isProgramIncludedInSkillWidget = viewState == "categorizedSkillsView" 
                                                ? this.refs?.[viewState]?.refs?.wrappedInstance?.doProgramCategoriesExist()
                                                : ""
        return (
            <div className="dashboard-learning-sections corporate-learner-landing-page" id="dashboard-learning-section">
                <TabbedComponent tabs={this.getTabsForLearningSections()} onTabSelection={this.onTabSelection} ctrCls={"new-tabs-container"} uniqueId={"learning-section-1743608002782"}/>
                <div className={`dashboard-widget-view widget-container ${widgetCtrCls} ${isProgramIncludedInSkillWidget ? "with-program-categories" : ""}`} data-dz-unique-id={"dashboard-widget-view-1743607431390"}>
                    {this.renderWidget()}
                    {this.checkAndRenderViewAllButton()}
                </div>
                
            </div>
        )
    }
}

DashboardLearningSections.propTypes = {
    user: PropTypes.object.isRequired,
    getWidgetsToDisplayBasedOnEntitlements: PropTypes.func,
    onRendered: PropTypes.func,
    onRenderedWidgetValue: PropTypes.object,
    navigateToFullScreenOfWidget: PropTypes.func
}

DashboardLearningSections.defaultProps = {
    getWidgetsToDisplayBasedOnEntitlements: Utils.emptyFn,
    onRendered: Utils.emptyFn,
    onRenderedWidgetValue: {},
    navigateToFullScreenOfWidget: Utils.emptyFn
}

export default withUniqueId(DashboardLearningSections, "dashbaord-learning-sections-1743606603871");