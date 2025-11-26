Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.corporate.developmentjourney");

SkilltronUI.view.corporate.developmentjourney.CorpDevelopmentJourneyItem = React.createClass({
    mixins:[SkilltronUI.mixin.SessionPersisterMixin],
    propTypes:{
        user:React.PropTypes.object.isRequired,
        journeys:React.PropTypes.array.isRequired,
        onTriggerUpdate: React.PropTypes.func,
        onRendered: React.PropTypes.func,
        isSelfEnrollableJourneyAvailabe: React.PropTypes.bool,
        userContext: React.PropTypes.number,
        loadExternalPage: React.PropTypes.func,
        onUpdateEvaluationRunForJourney: React.PropTypes.func
    },

    getDefaultProps:function() {
        return {
            isSelfEnrollableJourneyAvailabe:false,
            onRendered: Utils.emptyFn,
            loadExternalPage: Utils.emptyFn,
            onUpdateEvaluationRunForJourney: Utils.emptyFn
        }
    },

    getInitialState: function () {
       return this.checkAndSetDefaultJourney(this.props.journeys);
    },

    checkAndSetDefaultJourney: function (journeys) {
        var sessionInitialState = this.getSessionInitialState(), currentJourney;
        if (sessionInitialState && sessionInitialState.currentJourney) {
            currentJourney =journeys.find(function (data) {
                return data.journeyId === sessionInitialState.currentJourney.journeyId
            });
        }
        if (!currentJourney && journeys.length > 0) { // For some reason if this journey is not found, may be unassigned from user
            var index = journeys.findIndex(function (item) {
                return item.isAdaptiveJourney();
            })
            currentJourney = index>= 0 ? journeys[index] : journeys[0];
        }
        return {
            currentJourney: currentJourney,
            key: new Date().valueOf(),
            headerKey: new Date().valueOf(),
            isExpandedView: false,
            showScoreCard: false
        }
    },

    getSessionStateVariableMap: function (){
        var map={};
        map[Skilltron.app.StaticDataHelper.LearnerViewCachedItems.journeyWidget]={
            "currentJourney": {}
        }
        return map;
    },

    componentWillReceiveProps: function (nextProps) {
        var me = this;
        if(this.props.journeys.length !== nextProps.journeys.length) {
            var initialState = this.checkAndSetDefaultJourney(nextProps.journeys);
            this.setState(initialState,function () {
                me.renderHeader();
            });

        }
    },

    componentDidMount: function () {
        this.renderHeader();
    },


    render:function() {
        if(this.props.journeys.length === 0){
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
        return this.renderTabbedJourneyView();
    },

    renderTabbedJourneyView: function () {
        return (<div className={"corp-journey-view"}>
            {this.state.currentJourney && this.state.currentJourney.journeyType === Skilltron.model.Journey.JourneyType.PERSONALIZED
                && !(this.state.currentJourney.completedPercentage == 100 && this.state.currentJourney.targetLearningHours == 0) ?
                <AppButton buttonLabel="common.exploreMoreSkills" buttonCls={"explore-more-btn"} clickHandler={this.goToExploreMore}/> : ""}
            <div className={"corp-journey-curve-view"}>
                <Scrollbars id={"corp-journey-curve"} onScrollFrame={this.updateVal}>
                    {this.renderJourneyCurve()}
                </Scrollbars>
            </div>
            {this.renderNavigationButtons()}
            {this.renderScoreCardForJourney()}
        </div>);
    },

    renderScoreCardForJourney: function(){
        return this.state.showScoreCard 
                ? <SkilltronUI.view.CorpJourneyScoreCard
                    journeyData = {this.state.currentJourney}
                    canViewScoreCard={true}
                    user={this.props.user}
                    scorecardId={this.state.currentJourney.scorecardId}
                    isLearnerView={true}
                    onCloseScoreCard={this.hideScoreCard}
                    />
                : ""
    },

    displayScoreCard: function(){
        this.setState({
            showScoreCard: true
        })
    },

    hideScoreCard: function(){
        this.setState({
            showScoreCard: false
        })
    },

    goToExploreMore: function () {
        Skilltron.app.AppHelper.navigateToUrl('/l/journey/exploreSkills/{0}'.format(this.state.currentJourney.journeyId))
    },

    setCurrentJourney: function (journey) {
        if(journey){
            var me = this;
            this.setState({
                currentJourney:journey,
                key:new Date().valueOf(),
                headerKey: new Date().valueOf(),
                isExpandedView: false
            },function () {
                me.renderHeader();
            })
        }
    },

    renderJourneyCurve: function () {
        if(this.state.currentJourney) {
            return (
                <SkilltronUI.view.corporate.developmentjourney.CorpDevelopmentAdaptiveJourneyModuleItem key={this.state.key}
                                                                                                        liveConfig={this.state.currentJourney.liveClassConfig}
                                                                                                        journeyData={this.state.currentJourney}
                                                                                                        onElementUpdate={this.setCurrentJourney.bind(null,this.state.currentJourney)}
                                                                                                        isExpandedView={this.state.isExpandedView}
                                                                                                        onTriggerUpdate={this.props.onTriggerUpdate}
                                                                                                        onExpansionChange={this.onExpansionChange}
                                                                                                        user={this.props.user}
                                                                                                        userContext={this.props.userContext}
                                                                                                        onUpdateEvaluationRunForJourney={this.props.onUpdateEvaluationRunForJourney}
                                                                                                        checkUserCompletionForEvaluation={this.props.checkUserCompletionForEvaluation}
                                                                                                        />);
        } else {
            return null;
        }
    },

    onExpansionChange: function (isExpandedView) {
        this.setState({
            isExpandedView: isExpandedView,
            key: new Date().valueOf()
        })
    },

    renderNavigationButtons: function () {
        var isPreviosDisabled = this.isPreviousDisabled();
        var isNextDisabled = this.isNextDisabled();
        return (
            <div className={"navigation-button-ctr"}>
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
    },

    isPreviousDisabled: function () {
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
    },

    isNextDisabled: function () {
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
    },

    updateVal: function () {
        this.forceUpdate()
    },

    startScroll: function (flag) { //true - scroll next, false - scroll previous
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
    },

    renderJourneyAnalytics: function () {

        var optionRenderer = function (dropdownItem) {
            return (
                <div className={"journey-item "}>
                    <div className="item-text">{dropdownItem.name}</div>
                    {dropdownItem.completedPercentage === 100 ?
                        <svg className={"rounded-tick"}>
                            <g>
                                <path d="M9.5,0A9.6,9.6,0,1,0,19,9.7V9.5A9.6,9.6,0,0,0,9.5,0Z" className={"tick"} />
                                <path d="M15.9,6.7,8.8,13.8a1.2,1.2,0,0,1-1.4,0L3.1,9.5a1.1,1.1,0,0,1,.2-1.4.9.9,0,0,1,1.2,0l3.6,3.6,6.4-6.4C15.4,4.4,16.7,5.8,15.9,6.7Z" transform="translate(0.2 0)" style={{"fill":"#fff"}}/>
                            </g>
                        </svg>: ""}
                </div>);
        };

        var displayRenderer = function (dropdownItem) {
            return (
                <div className={"journey-item-display "}>
                    <div className={"item-icon"}><AppIcon iconCls={"icon-journey"} isNewIcon={true}/></div>
                    <div className="item-text">{dropdownItem.name}</div>
                </div>);
        };

        var tabs =this.state.currentJourney ?
            <div className={"journey-selector"}>
                <SelectControl className="type-selector"
                               clearable={false}
                               searchable={false}
                               onChange={this.setCurrentJourney}
                               optionRenderer={optionRenderer}
                               valueRenderer={displayRenderer}
                               value={this.state.currentJourney}
                               options={this.props.journeys}/>
                {
                    this.state.currentJourney.description &&
                    <div className={"info-ctr"}>
                        <AppIcon isNewIcon={true} iconCls={"corp-info-icon"} ctrCls={"info-icon"}/>
                        <div className={"info-text"}>
                            <div className={"text"}>
                                {this.state.currentJourney.description}
                            </div>
                        </div>
                    </div>
                }
            </div> : "";
        
        var scoreCardButton = "";
        if(this.state.currentJourney && this.state.currentJourney.scorecardId != 0 && this.props.user.isJourneyScoreCardEnabled()){
            var scoreCardMeta = JSON.parse(this.state.currentJourney.scorecardMetaData);
            if(scoreCardMeta?.isPublished && scoreCardMeta?.isWebViewEnabled){
                scoreCardButton = <AppButton buttonLabel={S.getLocaleText("skillDetailedView.journey.scoreCardLabel")} clickHandler={this.displayScoreCard} buttonCls={"v2 secondary-button score-card-btn"}/>
            }
        }

        var exploreSelfEnrollBtn = <div className="explore-view-btn left-align-view">
                                    {this.props.isSelfEnrollableJourneyAvailabe && <AppButton buttonCls={"v2"} clickHandler={this.props.loadExternalPage} buttonLabel= {S.getLocaleText("ListingViewSkillDetails.tabs.exploreTabText")}/>}
                                    {scoreCardButton}
                                </div>;

        return <div className={"journey-tab-ctr"} key={this.state.headerKey}>
            {/* Display Progress for Journeys */}
            {this.state.currentJourney ? <div className={"journey-tabs"}>
                {tabs}
                {this.state.currentJourney ?
                    <div className={"users-progress"}>
                        <SkilltronUI.util.ProgressDisplayElement
                            key={this.state.key}
                            setCompletionAccents={false}
                            animationDuration={1400}
                            trailAccent={"accent"}
                            ctrCls={""}
                            progressElementType="Circle"
                            value={this.state.currentJourney.completedPercentage}
                            textValue={"{0}%".format(this.state.currentJourney.completedPercentage)}
                            identifier={"current"}
                            height={47} width={47} strokeWidth={8} />
                        <div className={"user-progress-label"}>{S.getLocaleText("skillDetailedView.journey.userCompletionLabel")}</div>
                    </div>:""}
                {(this.state.currentJourney && this.state.currentJourney.averageJourneyCompletion > 50) ?
                    <div className={"users-progress"}>
                        <SkilltronUI.util.ProgressDisplayElement
                            key={this.state.key + 2}
                            setCompletionAccents={false}
                            animationDuration={1400}
                            trailAccent="accent"
                            ctrCls={""}
                            progressElementType="Circle"
                            value={this.state.currentJourney.averageJourneyCompletion}
                            textValue={"{0}%".format(this.state.currentJourney.averageJourneyCompletion)}
                            identifier={"average"}
                            height={47} width={47} strokeWidth={8} />
                        <div className={"user-progress-label"}>{S.getLocaleText("skillDetailedView.journey.averageCompletionLabel")}</div>
                    </div> :""}
                {(this.state.currentJourney && (((this.state.currentJourney.completedUserCount / this.state.currentJourney.usersCount) *100) > 50)) ?
                    <div className={"users-progress"}>
                        <SkilltronUI.util.ProgressDisplayElement
                            key={this.state.key + 1}
                            setCompletionAccents={false}
                            animationDuration={1400}
                            trailAccent="accent"
                            ctrCls={""}
                            progressElementType="Circle"
                            value={(this.state.currentJourney.completedUserCount / this.state.currentJourney.usersCount) *100}
                            textValue={""}
                            identifier={"users"}
                            height={47} width={47} strokeWidth={8} />
                        <div className={"user-progress-label"}>
                            {S.getLocaleText("skillDetailedView.journey.usersCompletedCountLabel")
                                .format(this.state.currentJourney.completedUserCount,this.state.currentJourney.usersCount)}
                        </div>
                    </div>  :""}
                {exploreSelfEnrollBtn}
            </div> : <div className={"journey-tabs "}>
                {tabs} {exploreSelfEnrollBtn}</div>}
        </div>
    },

    renderHeader: function () {
        var otherItemsOnWidgetTopBar =[this.renderJourneyAnalytics()];
        this.props.onRendered(otherItemsOnWidgetTopBar);
    }

});
