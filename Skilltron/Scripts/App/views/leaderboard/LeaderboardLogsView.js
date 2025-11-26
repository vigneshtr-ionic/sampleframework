Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.leaderboard");

SkilltronUI.view.leaderboard.LeaderboardLogsView=React.createClass({
    // mixins: [SkilltronUI.mixin.DataFetchAndDisplayMixin],
    propTypes:{
        user:React.PropTypes.object,
        userContext:React.PropTypes.number,
        onClose:React.PropTypes.func,
        ctrCls:React.PropTypes.string,
        currentUserData:React.PropTypes.object,
        leaderboardLogTabs:React.PropTypes.object.isRequired,
        defaultTab:React.PropTypes.number.isRequired
    },
    getDefaultProps:function(){
        return {
            onClose:Utils.emptyFn,
            ctrCls:"",
            currentUserData:null
        };
    },
    getInitialState:function(){
        return {
            activeTab:this.props.defaultTab,
            pointsTableDefinitions: []
        }
    },
    componentDidMount:function(){
        var me = this;
        Skilltron.app.StaticDataHelper.getLeaderboardPointDefinitions().then(function (pointsTableDefinitions) {
            me.setState({
                pointsTableDefinitions: pointsTableDefinitions
            })
        });
    },

    render:function(){
        var tabs=this.getTabsToRenderBasedOnData();
        return (
            <div className="leaderboard-logs-container">
                <div className="close-btn-container">
                    <AppButton buttonCls="leaderboard-logs-close-btn" clickHandler={this.onLeaderboardLogsClose} buttonIconCls="corp-close-icon" isNewIcon />
                </div>
                <TabbedComponent ctrCls="new-tabs-container" tabs={tabs} onTabSelection={this.onTabSelection} />
                {this.renderCurrentTabContent()}
            </div>
        );
    },

    getTabsToRenderBasedOnData:function(){
        var currentUserData=this.props.currentUserData;
        var tabs=[
            {
                ctrCls: "rulebook",
                name: S.getLocaleText("corpLandPageView.leaderBoardRulebook"),
                active: (this.state.activeTab === this.props.leaderboardLogTabs.RULEBOOK),
                data: this.props.leaderboardLogTabs.RULEBOOK
            }
        ];
        if(currentUserData && currentUserData.userScore>0){
            tabs.unshift({
                ctrCls: "my-points",
                name: S.getLocaleText("corpLandPageView.leaderboardMyPoints"),
                active: (this.state.activeTab === this.props.leaderboardLogTabs.MY_POINTS),
                data: this.props.leaderboardLogTabs.MY_POINTS
            });
        }
        return tabs;
    },
    onLeaderboardLogsClose:function(){
        this.props.onClose();
    },
    onTabSelection: function(selectedTab){
        this.setState({activeTab: selectedTab});
    },
    renderCurrentTabContent: function(){
        switch(this.state.activeTab){
            case this.props.leaderboardLogTabs.MY_POINTS:
                return this.renderMyPointsView();
            case this.props.leaderboardLogTabs.RULEBOOK:
                return this.renderRuleBookView();
        }
    },
    renderMyPointsView: function(){
        return (
            <SkilltronUI.util.UserLeaderboardLogsView
                user={this.props.user}
                key="my-points-view"
                userId={this.props.user.userId}
            />
        );
    },
    renderRuleBookView: function (){
        var leaderBoardConfig = this.props.user.getLeaderboardConfiguration();
        var pointsTable = leaderBoardConfig.pointsTable, rulebookCards = [];

        var categorizedLeaderBoardConfig = this.state.pointsTableDefinitions.groupBy(function (data) {
            return data.category;
        });

        categorizedLeaderBoardConfig.forEach(function (result, i) {
            result.values.forEach(function (rule, index) {
                if (pointsTable[rule.eventName] === 0) {
                    return;
                }
                var isPercentageValue = (rule.eventName === "liveClassParticipationPercentage" || rule.eventName === "replayParticipationPercentage");
                rulebookCards.push({
                    ctrCls: rule.eventName,
                    name: Skilltron.app.TerminologyHelper.curateTerms(rule.description),
                    description: "",
                    points: pointsTable[rule.eventName] || '-',
                    key:"{0}-{1}".format(i, index),
                    isPercentageValue: isPercentageValue
                });
            }, this);
        }, this);
        return (
            <SkilltronUI.util.UserLeaderboardLogsView
                user={this.props.user}
                key="rule-book-view"
                pointCardsData={rulebookCards}
            />
        );
    }
});
