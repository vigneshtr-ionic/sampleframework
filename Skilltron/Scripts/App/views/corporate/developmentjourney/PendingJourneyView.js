import { Component, PropTypes } from "react";
import JourneyItemProgressView from "./JourneyItemProgressView";
import JourneyElementsLinks from "./JourneyElementsLinks";
import JourneyItemProgressViewForDashbaord from "./JourneyItemProgressViewForDashbaord";
import withUniqueId from "../../../components/hoc/uniqueIdForComponents/withUniqueId";

class PendingJourneyView extends Component {
    constructor(props) {
        super(props);

        this.state = {
            selectedJourneyId: 0,
            showScoreCard: false
        }
    }

    componentDidMount() {
        this.setOnRenderJourney();

        if(this.props.selectedJourneyId > 0) {
            this.setState({
                selectedJourneyId: this.props.selectedJourneyId
            }, () => {
                this.props.getJourneyData(this.state.selectedJourneyId, this.setOnRenderJourney);
            })
        }
        else if(this.state.selectedJourneyId == 0 && this.props.selectedJourneyId == 0) {
            this.setState({
                selectedJourneyId: this.props.journeys?.[0]?.journeyId || 0
            }, () => {
                this.props.getJourneyData(this.state.selectedJourneyId, this.setOnRenderJourney);
            })
        }
    }

    displayScoreCard = () => {
        this.setState({
            showScoreCard: true
        })
    }

    hideScoreCard = () => {
        this.setState({
            showScoreCard: false
        })
    }

    renderViewAllButton = () => {
        return <AppButton clickHandler={() => Skilltron.app.AppHelper.navigateToUrl("/l/landingpage/fullscreen/developmentPlan")}
                    buttonLabel="common.viewAllButton"
                    buttonCls={"view-all-btn cta-button"}
                />
    }
    renderScoreCardbutton = () => {
        const selectedJourney = this.props.journeys.find(j => j.journeyId == this.state.selectedJourneyId);
        if(selectedJourney && selectedJourney.scorecardId != 0 && this.props.user.isJourneyScoreCardEnabled()){
            var scoreCardMeta = JSON.parse(selectedJourney.scorecardMetaData);
            if(scoreCardMeta?.isPublished && scoreCardMeta?.isWebViewEnabled) {
                return <AppButton buttonLabel={S.getLocaleText("skillDetailedView.journey.analyticsView.scorecardPreviewLabel")} clickHandler={this.displayScoreCard} buttonCls={"secondary-button score-card-btn"}/>
            }
        }
        return "";
        
    }

    

    setOnRenderJourney = () => {
        if(this.props.showOnlyPendingJourney) {
            var additionalButtons = [this.renderViewAllButton()];
            if(this.props.isSelfEnrollableJourneyAvailabe) additionalButtons.unshift(this.props.renderExploreBtn());
            additionalButtons.unshift(this.renderScoreCardbutton())
            
            this.props.onRendered(additionalButtons)
        }
    }

    onJourneySelect = (journeyId) => {
        this.setState({
            selectedJourneyId: journeyId 
        }, () => {
            const selectedJourney = this.props.journeys.find(j => j.journeyId == journeyId);
            if(this.props.isPendingViewInFullScreen)
                Skilltron.app.AppHelper.replaceUrl("/l/landingpage/fullscreen/developmentPlan/pending/{0}".format(journeyId), true);
            if(selectedJourney && !selectedJourney.isDataFetched) {
                this.props.getJourneyData(this.state.selectedJourneyId, this.setOnRenderJourney);
            }
            else {
                this.setOnRenderJourney();
            }
        })
    }

    getJourneyListForProgress = (isRenderInDashboard = false) => {
        const { journeys, user } = this.props;
        const RenderComponent = isRenderInDashboard ? JourneyItemProgressViewForDashbaord : JourneyItemProgressView;
        return journeys.map(journey => {
            return (
                <RenderComponent key={journey.journeyId} 
                                        user={user}
                                        isJourneySelected={journey.journeyId == this.state.selectedJourneyId}
                                        onJourneySelect={this.onJourneySelect} 
                                        journey={journey}/>
            )
        } )
    }

    renderScoreCardForJourney = () => {
        
        if(this.state.showScoreCard){
            const selectedJourney = this.props.journeys.find(j => j.journeyId == this.state.selectedJourneyId);
            return <SkilltronUI.view.CorpJourneyScoreCard
                journeyData = {selectedJourney}
                canViewScoreCard={true}
                user={this.props.user}
                scorecardId={selectedJourney.scorecardId}
                isLearnerView={true}
                onCloseScoreCard={this.hideScoreCard}
                />
        }           
    }

    renderJourneyListingForPending = () => {
        return <div className="pending-journey-listing">
            <SkilltronUI.util.HorizontalScroller ctrCls={"journey-listing-progress-scroll"}>
                <div className="journey-listing-progress">
                    {this.getJourneyListForProgress()}
                </div>
            </SkilltronUI.util.HorizontalScroller>
        </div>
    }

    renderJourneyListingForDashbaord = () => {
        return <div className="pending-journey-listing-dashboard">
                <div className="journey-listing-progress">
                    {this.getJourneyListForProgress(true)}
                </div>
        </div>
    }

    renderEmptyView = () => {
        return <div className="pending-journeys-completed">
                    <div className="explore-icon-container">
                        <img className="journey-completed-image" src='Images/journey_widget/PendingJourneysCompleted.gif' alt={S.getLocaleText("skillDetailedView.journey.pendingJourneysCompleted")} />
                    </div>
                    <div className="explore-msg-container">
                        <div className="explore-head">{S.getLocaleText("skillDetailedView.journey.NoJouneysInProgress")}</div>
                        <div className="explore-description">{S.getLocaleText("skillDetailedView.journey.NoJouneysInProgressDesc")}</div>
                    </div>
                </div>
    }

    render() {
        const { user, journeys, userContext, isRenderInDashboard } = this.props;
        if(journeys.length == 0) {
            return this.renderEmptyView();
        }
        const selectedJourney = journeys.find(j => j.journeyId == this.state.selectedJourneyId) || journeys?.[0];
        
        return (
            <div className={`pending-journey-view ${this.props.isRenderInDashboard ? 'render-in-dashboard' : ''}`}>
                {
                    this.props.isRenderInDashboard 
                    ? this.renderJourneyListingForDashbaord()
                    : this.renderJourneyListingForPending()
                }
                <JourneyElementsLinks user={user} 
                                    userContext={userContext}
                                    journey={selectedJourney} 
                                    onJourneySelect={this.onJourneySelect} 
                                    isRenderInDashboard={isRenderInDashboard}
                                    onTriggerUpdate={this.props.getJourneyData}
                                    checkUserCompletionForEvaluation={this.props.checkUserCompletionForEvaluation}
                                    onUpdateEvaluationRunForJourney={this.props.onUpdateEvaluationRunForJourney}
                                    onElementUpdate={this.props.onElementUpdate}
                                    />
                {this.renderScoreCardForJourney()}
            </div>
        )
    }
}

PendingJourneyView.propTypes = {
    user: PropTypes.object.isRequired,
    userContext: PropTypes.number,
    journeys: PropTypes.array,
    isSelfEnrollableJourneyAvailabe: PropTypes.bool,
    onRendered: PropTypes.func,
    selectedJourneyId: PropTypes.number,
    isPendingViewInFullScreen: PropTypes.bool,
    renderExploreBtn: PropTypes.func,
    showOnlyPendingJourney: PropTypes.bool,
    isRenderInDashboard: PropTypes.bool,
    checkUserCompletionForEvaluation: PropTypes.func,
    onUpdateEvaluationRunForJourney: PropTypes.func
}

PendingJourneyView.defaultProps = {
    journeys: [],
    isSelfEnrollableJourneyAvailabe: false,
    onRendered: Utils.emptyFn,
    selectedJourneyId: 0,
    isPendingViewInFullScreen: false,
    renderExploreBtn: Utils.emptyFn,
    showOnlyPendingJourney: false,
    isRenderInDashboard: false,
    checkUserCompletionForEvaluation: Utils.emptyFn,
    onUpdateEvaluationRunForJourney: Utils.emptyFn
}

export default withUniqueId(PendingJourneyView, "pending-journey-view-1743655693344");