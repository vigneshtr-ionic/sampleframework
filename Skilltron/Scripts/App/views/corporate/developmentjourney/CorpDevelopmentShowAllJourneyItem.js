Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.corporate.developmentjourney");

SkilltronUI.view.corporate.developmentjourney.CorpDevelopmentShowAllJourneyItem = React.createClass({
    // mixins: [SkilltronUI.mixin.DataFetchAndDisplayMixin],
    propTypes: {
        user: React.PropTypes.object.isRequired,
        journeyData: React.PropTypes.object.isRequired,
        liveClassConfig: React.PropTypes.object,
        canUserAddIdap: React.PropTypes.func,
        onElementUpdate: React.PropTypes.func,
        toggleAccordion: React.PropTypes.func,
        onTriggerUpdate: React.PropTypes.func,
        onUnEnrollJourney: React.PropTypes.func,
        onEnrollJourney: React.PropTypes.func,
        isJourneyNotEnrolled: React.PropTypes.bool,
        onUpdateEvaluationRunForJourney: React.PropTypes.func
    },
    getDefaultProps: function () {
        return {
            liveClassConfig: null,
            canUserAddIdap: Utils.emptyFn,
            onElementUpdate: Utils.emptyFn,
            onTriggerUpdate: Utils.emptyFn,
            onUnEnrollJourney: Utils.emptyFn,
            onEnrollJourney: Utils.emptyFn,
            isJourneyNotEnrolled: false,
            onUpdateEvaluationRunForJourney: Utils.emptyFn
        }
    },
    getInitialState: function () {
        return {
            isExpandedView: false,
            showScoreCard: false,
            isOpenJourneyCompletionModal: false
        }
    },
    render: function () {
        return this.renderJourneyDetail();
    },

    renderScoreCardForJourney: function () {
        return this.state.showScoreCard
            ? <SkilltronUI.view.CorpJourneyScoreCard
                journeyData={this.props.journeyData}
                canViewScoreCard={true}
                user={this.props.user}
                scorecardId={this.props.journeyData.scorecardId}
                isLearnerView={true}
                onCloseScoreCard={this.hideScoreCard}
            />
            : ""
    },

    displayScoreCard: function (e) {
        e.preventDefault();
        e.stopPropagation();

        this.setState({
            showScoreCard: true
        })
    },

    hideScoreCard: function () {
        this.setState({
            showScoreCard: false
        })
    },

    renderJourneyDetail: function () {
        var toReturn = <div className={"development-journey-module-listing new-Listing-ctr"}>
            <SkilltronUI.view.corporate.developmentjourney.CorpDevelopmentAdaptiveJourneyModuleItem
                key={this.props.journeyData.journeyId}
                liveConfig={this.props.liveClassConfig}
                journeyData={this.props.journeyData}
                isExpandedView={this.state.isExpandedView || (this.props.isDashboardView)}
                onExpansionChange={this.onExpansionChange}
                onTriggerUpdate={this.props.onTriggerUpdate}
                user={this.props.user}
                isViewAllScreen={true}
                canLockAllModules={this.props.isJourneyNotEnrolled}
                onUpdateEvaluationRunForJourney={this.props.onUpdateEvaluationRunForJourney}
                currentOpenJourney={this.props.accordionState}
                userContext={this.props.userContext}
                isDashboardView={this.props.isDashboardView}/>
        </div>;
        var isAdaptiveJourney = this.props.journeyData.isAdaptiveJourney() || this.props.journeyData.isDripJourney();

        var exploreBtn = this.props.journeyData.isAdaptiveJourney() && !(this.props.journeyData.completedPercentage == 100 && this.props.journeyData.targetLearningHours == 0) ?
            <AppButton buttonLabel="common.exploreMoreSkills" buttonCls={"explore-more-cls"}
                       clickHandler={this.goToExploreMore}/> : "";

        var unenrollBtn = this.props.journeyData.enrollmentType === 2 && this.props.accordionState === this.props.journeyData.journeyId && this.props.journeyData.completedPercentage !== 100
            ? <AppButton buttonLabel={S.getLocaleText("skillDetailedView.journey.unEnrollBtn")}
                         buttonCls={"secondary-button un-enroll-btn"}
                         clickHandler={this.props.onUnEnrollJourney.bind(null, this.props.journeyData.journeyId)}/>
            : "";
        var enrollBtn = this.props.isJourneyNotEnrolled
            ? <AppButton buttonLabel={S.getLocaleText("skillDetailedView.journey.enrollBtn")} buttonCls={"enroll-btn"}
                         clickHandler={this.props.onEnrollJourney.bind(null, this.props.journeyData.journeyId)}/>
            : "";
        var accordionIcon = <AppIcon iconCls="icon-next-resp" isNewIcon={true}
                                     ctrCls={"accordion-icon-next {0}".format(this.props.accordionState === this.props.journeyData.journeyId ? "open" : "")}/>;
        var journeyDescription = this.props.journeyData.getDescription();

        var scoreCardButton = "";
        if (this.props.journeyData.scorecardId != 0 && this.props.user.isJourneyScoreCardEnabled()) {
            var scoreCardMeta = JSON.parse(this.props.journeyData.scorecardMetaData);
            if (scoreCardMeta?.isPublished && scoreCardMeta?.isWebViewEnabled) {
                scoreCardButton = <AppButton buttonLabel={S.getLocaleText("skillDetailedView.journey.scoreCardLabel")}
                                             clickHandler={this.displayScoreCard}
                                             buttonCls={"v2 secondary-button score-card-btn"}/>
            }
        }
        const ctrCls = this.props.isDashboardView && !this.props.journeyData.isAdaptiveJourney() ? " view-all-journey-for-dashboard" : ""

        return (
            <div className={"development-journey-container"+ ctrCls}>
                <div className="journey-header-container"
                     onClick={this.props.toggleAccordion.bind(this, this.props.journeyData.journeyId)}>
                    <div className="journey-info">
                        <div className="journey-name"
                             title={this.props.journeyData.getName()}>{this.props.journeyData.getName()}</div>
                        {this.getJourneyType()}
                        {!this.props.journeyData.isAdaptiveJourney() && <SkilltronUI.util.CopyToClipBoard
                            sharableLinkUrl={Skilltron.app.AppHelper.getServerUrl("api/myJourney/getSharableLinkForJourney/{0}".format(this.props.journeyData.journeyId))}/>}
                    </div>
                    {scoreCardButton}
                    {!this.props.isJourneyNotEnrolled && this.getJourneyStatus()}
                    {accordionIcon}
                    {this.renderScoreCardForJourney()}
                </div>
                <div
                    className={"journey-container {0}".format(this.props.accordionState === this.props.journeyData.journeyId ? "open" : "close")}>
                    {journeyDescription &&
                        <div title={journeyDescription} className="journey-description">{journeyDescription}</div>}
                    {unenrollBtn}
                    {enrollBtn}
                    {exploreBtn}
                    <Scrollbars id={"all-corp-journey"}
                                className={"development-journey-module-listing-scrollbar {0}".format(isAdaptiveJourney ? "adaptive-journey" : "")}>
                        {toReturn}
                    </Scrollbars>
                    {this.renderTypeFormEmbedWidget()}
                </div>
                {this.state.isOpenJourneyCompletionModal && this.renderJourneyCompletionPointsModal()}
            </div>
        );
    },

    getJourneyStatus: function () {
        var journeyStatus = "", journeyStatusCls = "", me = this;
        let personalizedLearningItems = this.props.journeyData.personalizedLearningItems;
        let isCompleted = this.props.journeyData.completedPercentage === 100 || personalizedLearningItems.completedPercentage === 100;
        if (this.props.journeyData.isAdaptiveJourney()) {
            if (isCompleted) {
                journeyStatus = S.getLocaleText("skillDetailedView.journey.completed");
                journeyStatusCls = "completed";
            } else if (this.props.journeyData.completedPercentage > 0 && this.props.journeyData.completedPercentage < 100) {
                journeyStatus = S.getLocaleText("skillDetailedView.journey.inProgress");
                journeyStatusCls = "in-progress";
            } else {
                journeyStatus = S.getLocaleText("skillDetailedView.journey.notStarted");
                journeyStatusCls = "not-started";
            }
            // if(!journeyStatus) {
            //     journeyData.artifacts.forEach(function(artifact) {
            //         if(me.isInProgress(artifact))
            //         journeyStatus = S.getLocaleText("skillDetailedView.journey.inProgress");
            //         journeyStatusCls = "in-progress";
            //     });
            // }
            // if(!journeyStatus) {
            //     journeyData.modules.forEach(function(module) {
            //         if(me.isInProgress(module) && module.currUserCompletion > 0)
            //         journeyStatus = S.getLocaleText("skillDetailedView.journey.inProgress");
            //         journeyStatusCls = "in-progress";
            //     });
            // }
            // if(!journeyStatus) {
            //     journeyStatus = S.getLocaleText("skillDetailedView.journey.notStarted");
            //     journeyStatusCls = "not-started";
            // }
        } else {
            var currentUserCompletion = this.props.journeyData.completedPercentage;
            var journeyData = this.props.journeyData.journeyElements;
            // completed
            if (currentUserCompletion === 100) {
                journeyStatus = S.getLocaleText("skillDetailedView.journey.completed");
                journeyStatusCls = "completed";
            } else {
                if (this.props.journeyData.journeyStatus === Skilltron.model.Journey.JourneyStatus.IN_PROGRESS || currentUserCompletion > 0) {
                    journeyStatus = S.getLocaleText("skillDetailedView.journey.inProgress");
                    journeyStatusCls = "in-progress";
                }
                else {
                    journeyStatus = S.getLocaleText("skillDetailedView.journey.notStarted");
                    journeyStatusCls = "not-started";
                }
            }
        }

        return (
            <div className={"journey-status-container"}>
                <div className={"journey-status {0}".format(journeyStatusCls)}>{journeyStatus}</div>
                {this.renderCompletionPoints(isCompleted)}
            </div>
        );
    },

    renderCompletionPoints: function (isCompleted) {
        const {points = 0} = this.props.journeyData
        const pointsText = points > 1 ? "leaderboardPtsText" : "leaderboardPtText"
        if (isCompleted && points > 0) {
            return <div className={"points-container"} onClick={this.openJourneyCompletionModal}>
                <img className="points-img" src="Images/illustrations/star.svg"/>
                <div className={"points-label"}>
                    {`${points}${S.getLocaleText(`corpLandPageView.${pointsText}`).toLowerCase()}`}
                </div>
            </div>
        }
        return <div className={"points-container"}/>
    },

    renderJourneyCompletionPointsModal: function () {
        const journeyData = this.props.journeyData;
        journeyData.journeyName = this.props.journeyData.getName();
        return <div className={"full-app-overlay"}>
            <SkilltronUI.view.corporate.developmentjourney.JourneyCompletionPointsModal
                journey={journeyData}
                onClose={this.onCloseJourneyCompletionModal}/>
        </div>
    },


    openJourneyCompletionModal: function (e) {
        e.preventDefault();
        e.stopPropagation();
        this.setState({
            isOpenJourneyCompletionModal: true
        })
    },

    onCloseJourneyCompletionModal: function () {
        this.setState({
            isOpenJourneyCompletionModal: false
        })
    },

    onExpansionChange: function (isExpandedView) {
        this.setState({
            isExpandedView: isExpandedView,
        })
    },

    goToExploreMore: function () {
        Skilltron.app.AppHelper.navigateToUrl('/l/journey/exploreSkills/{0}'.format(this.props.journeyData.journeyId))
    },

    isInProgress: function (item) {
        return (item.completionPercentage > 0 && item.completionPercentage !== 100)
    },

    getJourneyType: function () {
        var isStandardJourney = !this.props.journeyData.isAdaptiveJourney();
        var isAssignedAllAtOnce = this.props.journeyData.toAssignModulesAtOnce();
        var isRigidJourney = this.props.journeyData.isRigidJourney();
        var isDripJourney = this.props.journeyData.isDripJourney();
        var primaryTag = "", secondaryTag = "";
        if (isStandardJourney) {
            primaryTag = S.getLocaleText("skillDetailedView.journey.standardJourney");
            S.getLocaleText("skillDetailedView.journey.adaptiveJourney");
            if (isAssignedAllAtOnce) {
                secondaryTag = S.getLocaleText("skillDetailedView.journey.settings.assignallheading");
            } else if (isRigidJourney) {
                secondaryTag = S.getLocaleText("skillDetailedView.journey.rigidJourney");
            } else if (isDripJourney) {
                secondaryTag = S.getLocaleText("skillDetailedView.journey.dripJourney");
            } else {
                secondaryTag = S.getLocaleText("skillDetailedView.journey.flexibleJourney");
            }
        } else {
            primaryTag = S.getLocaleText("skillDetailedView.journey.adaptiveJourneyLabel");
        }

        return (
            <div className="journey-tags">
                <div className="primary-tag">{primaryTag}</div>
                {secondaryTag && <div className="secondary-tag">{secondaryTag}</div>}
            </div>
        );
    },

    closeSurveyForm: function () {
        var typeFormRef = this.refs.typeformEmbed;
        if (typeFormRef) {
            typeFormRef.typeform.close();
            this.setState({});
        }
    },

    renderTypeFormEmbedWidget: function () {
        var toRender = "";
        if (this.props.journeyData.canRenderSurvey()) {
            toRender = <TypeformEmbed
                popup
                autoOpen={false}
                autoClose={1}
                url={this.props.journeyData.userSurveyUrl}
                hideHeaders
                hideFooter
                ref={"typeformEmbed"}
                style={{top: 100}}
                onSubmit={this.onTypeFormSubmit}
            />
        }
        return toRender;
    },

    onTypeFormSubmit: function () {
        var journeyUserMeta = {
            "webhookResponse": "submitted"
        };
        this.props.journeyData.setUserJourneyMetaData(JSON.stringify(journeyUserMeta));
        this.closeSurveyForm();
    },

    navigateToJourney: function () {
        Skilltron.app.AppHelper.navigateToUrl("/learnerjourney/{0}/{1}".format(this.props.journeyData.journeyId, (this.props.journeyData.isJourneyApproved()) ? 3 : 1));
    }

});
