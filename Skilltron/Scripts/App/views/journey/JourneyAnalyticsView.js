Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view");

SkilltronUI.view.JourneyAnalyticsView = React.createClass({
    propTypes: {
        user: React.PropTypes.object,
        journeyData: React.PropTypes.object
    },

    getInitialState: function () {
        return {
            journayAnalyticsData: [],
            isDownloading: false,
            currentTab: this.journeyAnalyticsTab.BY_ELEMENT,
            updateKey: new Date().valueOf(),
            canViewScoreCard: false,
            userIdToPreview: 0
        };
    },

    renderWithContent: function (content) {
        var tabbedComponent = <TabbedComponent tabs={this.getAnalyticsTabs()} onTabSelection={this.onTabSelection}
                                               ctrCls="top-tabbar new-tabs-container analytics-tabs"/>;
        return (<div className={"master-journeys-list journey-step"}>
            <div className={"user-selection-container col-xs-12"}>
                {tabbedComponent}
            </div>
            {content}
            {this.renderLearnerScorecard()}
        </div>);
    },

    renderLearnerScorecard: function(){
        return this.state.canViewScoreCard
            ? <SkilltronUI.view.CorpJourneyScoreCard
                    journeyData = {this.props.journeyData}
                    canViewScoreCard={true}
                    user={{userId: this.state.userIdToPreview}}
                    scorecardId={this.props.journeyData.scorecardId}
                    isLearnerView={true}
                    />
            : ""
    },

    onTabSelection: function (tabIndex, viewState) {
        this.setState({
            currentTab: viewState
        });
    },

    reloadAnalyticsView: function(){
        this.setState({
            updateKey: new Date().valueOf()
        })
    },

    render: function () {
        var contentToRender = null;
        switch (this.state.currentTab) {
            case this.journeyAnalyticsTab.BY_ELEMENT:
                contentToRender = <SkilltronUI.view.JourneyAnalyticsByModule journeyData={this.props.journeyData}
                                                                             user={this.props.user}/>;
                break;
            case this.journeyAnalyticsTab.BY_LEARNER:
                contentToRender = <SkilltronUI.view.JourneyAnalyticsByUser key = {this.state.updateKey}
                                                                           onRefresh = {this.reloadAnalyticsView}
                                                                           journeyData={this.props.journeyData}
                                                                           user={this.props.user}/>;
                break;
            case this.journeyAnalyticsTab.BY_ELEMENT_AND_LEARNER:
                contentToRender = <SkilltronUI.view.JourneyAnalyticsByUserModule journeyData={this.props.journeyData}
                                                                                 user={this.props.user}/>;
                break;
            case this.journeyAnalyticsTab.SCORECARD:
                contentToRender = <SkilltronUI.view.admin.ExternalPageView 
                                        pageUrl={Skilltron.app.AppHelper.getStandardJourneyWebUrl("#/journey-scorecard-analytics")}
                                        user={this.props.user} ref={"scorecardAnalytics"}
                                        ctrCls={"journey-scorecard-analytics"}
                                        onMessageReceive={this.reactToMessage}/>
                break;
        }
        return this.renderWithContent(contentToRender);
    },

    getAnalyticsTabs: function () {
        var scoreCardMeta = JSON.parse(this.props.journeyData.scorecardMetaData);
        var tabs =  [
            {
                ctrCls: "",
                iconCls: "",
                name: S.getLocaleText("skillDetailedView.journey.byElementLabel"),
                active: (this.state.currentTab === this.journeyAnalyticsTab.BY_ELEMENT),
                data: this.journeyAnalyticsTab.BY_ELEMENT
            },
            {
                ctrCls: "",
                iconCls: "",
                name: S.getLocaleText("skillDetailedView.journey.byLearnersLabel"),
                active: (this.state.currentTab === this.journeyAnalyticsTab.BY_LEARNER),
                data: this.journeyAnalyticsTab.BY_LEARNER
            },
            {
                ctrCls: "",
                iconCls: "",
                name: S.getLocaleText("skillDetailedView.journey.byElementsLearnersLabel"),
                active: (this.state.currentTab === this.journeyAnalyticsTab.BY_ELEMENT_AND_LEARNER),
                data: this.journeyAnalyticsTab.BY_ELEMENT_AND_LEARNER
            }
        ];
        
        if(this.props.user.isJourneyScoreCardEnabled() && this.props.journeyData.scorecardId && scoreCardMeta?.isPublished){
            tabs.push({
                ctrCls: "",
                iconCls: "",
                name: S.getLocaleText("skillDetailedView.journey.scoreCardLabel"),
                active: (this.state.currentTab === this.journeyAnalyticsTab.SCORECARD),
                data: this.journeyAnalyticsTab.SCORECARD
            })
        }
        return tabs;
    },

    reactToMessage: function(data){
        
        data = data || {};
        switch(data.type){
            case "journey-data-request":
                var reportViewFrame = this.refs.scorecardAnalytics;
                var msg = {};
                msg.accessToken = Skilltron.app.StaticDataHelper.getDataFromCache("accessToken");
                msg.skilltronAPIUrl = Skilltron.app.AppHelper.getServerUrl("");
                msg.frontlineenablementMicroServiceAPIUrl = Skilltron.app.AppHelper.getFrontlineenablementMicroServiceAPIUrl("");
                msg.skillOrientedLearningServiceAPIUrl = Skilltron.app.AppHelper.getSkillLearningServiceAPIUrl("");
                msg.analyticsDotNet5MicroServiceAPIUrl = Skilltron.app.AppHelper.getAnalyticsDotNet5MicroServiceAPIUrl("");
                msg.analyticsMicroServiceAPIUrl = Skilltron.app.AppHelper.getAnalyticsMicroServiceAPIUrl("");
                msg.languageKey = Skilltron.app.AppHelper.retrieveUserLanguage();
                msg.terminologyInfoString = JSON.stringify(Skilltron.app.TerminologyHelper.getAllTerminology());
                msg.themeColor = LogoLoader.getLogoConfig().themeColor;
                msg.logoIdentifier = LogoLoader.getLogoIdentifier();
                msg.journeyData = this.props.journeyData;
                msg.applicationSettings = JSON.stringify(this.props.user.applicationSettings)
                msg.user = {
                    userId:this.props.user.userId,
                    dbPointer:this.props.user.dbPointer,
                    userName:this.props.user.userName,
                    firstName:this.props.user.firstName,
                    lastName:this.props.user.lastName
                }
                if (reportViewFrame) {
                    reportViewFrame.sendMessage({
                        type: "journey-data-response",
                        msg: JSON.parse(JSON.stringify(msg))
                    });
                }
            break;
            case "can-preview-score-card":
                var scoreCardMsg = data.msg
                this.setState({
                    canViewScoreCard: scoreCardMsg.canViewScoreCard,
                    userIdToPreview: scoreCardMsg.userIdToPreview
                })
            break;
        }
    },

    journeyAnalyticsTab: {
        BY_ELEMENT: 1,
        BY_LEARNER: 2,
        BY_ELEMENT_AND_LEARNER: 3,
        SCORECARD: 4

    }


});