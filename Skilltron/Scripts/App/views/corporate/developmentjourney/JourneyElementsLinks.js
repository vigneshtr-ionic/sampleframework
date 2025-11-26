import { Component, PropTypes } from "react";
import withUniqueId from "../../../components/hoc/uniqueIdForComponents/withUniqueId";

class JourneyElementsLinks extends Component {
    constructor(props) {
        super(props);
        this.state = {
            updateKey: new Date().valueOf()
        }
    }

    renderNavigationButtons = () => {
        var isPreviosDisabled = this.isPreviousDisabled();
        var isNextDisabled = this.isNextDisabled();
        return (
            <div className={"navigation-button-ctr"} data-dz-unique-id={`${this.getUniqueId()}-journey-navigation`}>
                <AppButton buttonCls={"left-button navigation-btn {0}".format(!isPreviosDisabled?"btn-enabled":"")} buttonLabel=""
                           buttonIconCls="icon-next-resp"
                           isNewIcon={true}
                           disabled={isPreviosDisabled}
                           clickHandler={this.startScroll.bind(null,false)}/>
                <AppButton buttonCls={"right-button navigation-btn {0}".format(!isNextDisabled?"btn-enabled":"")} buttonLabel=""
                           buttonIconCls="icon-next-resp"
                           isNewIcon={true}
                           disabled={isNextDisabled}
                           clickHandler={this.startScroll.bind(null,true)}/>
            </div>
        )
    }

    isPreviousDisabled = () => {
        var parentElement = $("#corp-journey-curve");
        if (parentElement) {
            var scrollLeft = $("#corp-journey-curve").children(":first").scrollLeft();
            var isReachedEndScroll = Skilltron.app.AppHelper.isRtl() ? scrollLeft < 0 : scrollLeft > 0;
            
            if(isReachedEndScroll) {
                return false;
            } else{
                return true
            }
        }
    }

    isNextDisabled = () => {
        var parentElement = $("#corp-journey-curve");
        if (parentElement) {
            var element = $(parentElement)["0"];
            if(element) {
                var scrollLeft = $("#corp-journey-curve").children(":first").scrollLeft();
                var width= element.clientWidth;
                var scrollWidth= $("#corp-journey-curve").children(":first").get(0).scrollWidth;
                var isReachedEndScroll = Skilltron.app.AppHelper.isRtl() ? width - scrollLeft >= scrollWidth : width + scrollLeft >= scrollWidth;
                if(isReachedEndScroll) {
                    return true;
                } else {
                    return false;
                }
            }

        }
        return true;
    }

    updateVal = () => {
        this.forceUpdate()
    }

    startScroll = (flag) => {
        var parentElement = $("#corp-journey-curve");
        if(parentElement) {
            $("#corp-journey-curve").children(":first").stop();
            var scrollLeft = $("#corp-journey-curve").children(":first").scrollLeft();
            if(flag) {
                scrollLeft = Skilltron.app.AppHelper.isRtl() ? scrollLeft - 400 : scrollLeft + 400;
            } else {
                scrollLeft = Skilltron.app.AppHelper.isRtl() ? scrollLeft + 400 : scrollLeft - 400;
                scrollLeft = scrollLeft >0 ?scrollLeft:0;
            }
            $("#corp-journey-curve").children(":first").animate({
                scrollLeft: scrollLeft
            }, 200,"linear");
        }
    }

    updateElementLocally = () => {
        this.setState({
            updateKey: new Date().valueOf()
        }, () => {
            this.props.onElementUpdate()
        });
    }

    goToExploreMore = () => {
        Skilltron.app.AppHelper.navigateToUrl('/l/journey/exploreSkills/{0}'.format(this.props.journey.journeyId))
    }

    renderExploreSkill = () => {
        return this.props.journey.isAdaptiveJourney() && !(this.props.journey.completedPercentage == 100 && this.props.journey.targetLearningHours == 0) 
            ? <AppButton buttonLabel="common.exploreMoreSkills" buttonCls={"explore-more-cls secondary-button"}
                   clickHandler={this.goToExploreMore}/> 
            : "";
    }

    getUniqueId = () => {
        return `journey-element-links-1743655693347-${this.props.journey.journeyId}`
    }

    render() {
        const { journey, onJourneySelect, userContext, user, isRenderInDashboard, onTriggerUpdate } = this.props;
        return (
            <div className="journey-elements-links" key={this.state.updateKey}>
                <div className="link-header">
                    <div className="journey-name" data-dz-unique-id={`${this.getUniqueId()}-journey-name`}>{journey.name}</div>
                    {!isRenderInDashboard && <div className="journey-tag" data-dz-unique-id={`${this.getUniqueId()}-journey-tag`}>{journey.getTagForJourneyType()}</div>}
                    {this.renderExploreSkill()}
                </div>
                <div className="journey-link-items" >
                    <Scrollbars id={"corp-journey-curve"} onScrollFrame={this.updateVal}>
                        <SkilltronUI.view.corporate.developmentjourney.CorpDevelopmentAdaptiveJourneyModuleItem key={journey.journeyId}
                                                                                                        liveConfig={journey.liveClassConfig}
                                                                                                        journeyData={journey}
                                                                                                        onElementUpdate={this.updateElementLocally}
                                                                                                        isExpandedView={true}
                                                                                                        isLearningItemsLoaded={true}
                                                                                                        onTriggerUpdate={onTriggerUpdate}
                                                                                                        user={user}
                                                                                                        userContext={userContext}
                                                                                                        isDashboardView={true}
                                                                                                        onUpdateEvaluationRunForJourney={this.props.onUpdateEvaluationRunForJourney}
                                                                                                        checkUserCompletionForEvaluation={this.props.checkUserCompletionForEvaluation}
                                                                                                        /> 
                    </Scrollbars>
                </div>
                {this.renderNavigationButtons()}
            </div>
        )
    }
}


JourneyElementsLinks.propTypes = {
    user: PropTypes.object.isRequired,
    journey: PropTypes.object,
    onJourneySelect: PropTypes.func,
    userContext: PropTypes.number,
    isRenderInDashboard: PropTypes.bool,
    onTriggerUpdate: PropTypes.func,
    checkUserCompletionForEvaluation: PropTypes.func,
    onUpdateEvaluationRunForJourney: PropTypes.func
}

JourneyElementsLinks.defaultProps = {
    journey: {},
    onJourneySelect: Utils.emptyFn,
    isRenderInDashboard: false,
    onTriggerUpdate: Utils.emptyFn,
    checkUserCompletionForEvaluation: Utils.emptyFn,
    onUpdateEvaluationRunForJourney: Utils.emptyFn
}

export default withUniqueId(JourneyElementsLinks);
