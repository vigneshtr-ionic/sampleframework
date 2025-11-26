Skilltron.app.AppHelper.reactNamespace("SkilltronUI.util");

SkilltronUI.util.UserLeaderboardLogsView = React.createClass({

    propTypes: {
        user: React.PropTypes.object,
        ctrCls: React.PropTypes.string,
        userId: React.PropTypes.number,
        pointCardsData: React.PropTypes.array
    },

    getDefaultProps: function () {
        return {
            ctrCls: "",
            pointCardsData: []
        };
    },

    offset: 0,
    fetchCount: 10,

    getInitialState: function () {
        return {
            leaderboardLogs: [],
            totalLogsCount: 0,
            isFetchingMore: false
        }
    },

    componentDidMount: function () {
        if (this.props.userId) {
            this.getLeaderboardLogsForMyPoints(this.props.userId);
        }
    },

    render: function () {
        var onScrollHandler = this.props.userId ? this.onScrollHandler : Utils.emptyFn;
        return (
            <Scrollbars className="leaderboard-log-scrollbar" onScrollFrame={onScrollHandler}>
                {this.renderMyPointsView()}
            </Scrollbars>
        );
    },

    renderMyPointsView: function () {
        var myPointCards = [];
        if (this.props.pointCardsData && this.props.pointCardsData.length > 0) {
            var pointsData = this.props.pointCardsData;
            myPointCards = pointsData.map(function (log, index) {
                return this.renderLeaderboardLogCard({
                    ctrCls: log.ctrCls,
                    name: log.name,
                    description: log.description,
                    points: log.points,
                    key: index,
                    isPercentageValue: log.isPercentageValue
                });
            }, this);
        } else {
            var leaderboardLogs = this.state.leaderboardLogs;
            myPointCards = leaderboardLogs.map(function (log, index) {
                return this.renderLeaderboardLogCard({
                    ctrCls: log.eventIdentifier,
                    name: log.getEventDescriptionText(),
                    description: log.getDateCompletedText(),
                    points: log.pointsEarned,
                    key: index,
                    isPercentageValue: false
                });
            }, this);
        }
        if (myPointCards.length > 0 || this.state.isFetchingMore) {
            return (
                <div className={"leaderboard-log-section {0}".format(this.props.ctrCls)}>
                    {myPointCards}
                    {this.state.isFetchingMore && <SkilltronUI.util.LoadingMore
                        loadingText={this.offset === 0 ? S.getLocaleText("common.loading") : S.getLocaleText("common.loadingMore")}/>}
                </div>
            );
        } else {
            return (<SkilltronUI.util.EmptyDataView
                displayMsg={S.getLocaleText("admin.leaderboardpointsreport.noDataMessage")}/>);
        }
    },

    getFormattedPlainText: function (text) {
        if (text) {
            return Skilltron.model.quiz.QuizQuestion.getQuestionAsText(text);
        }
        return text;
    },

    renderLeaderboardLogCard: function (data) {
        var pointsText = data.points !== '-' ? "{0} {1}".format(data.points, data.isPercentageValue === true ? "%" : S.getLocaleText(`corpLandPageView.${data.points > 1 ? "leaderboardPtsText" : "leaderboardPtText"}`)) : data.points;
        return (
            <div className={"leaderboard-log-card {0}".format(data.ctrCls)} key={data.key}>
                <div className="log-details-container">
                    <div className="log-details">
                        {data.name && <div className="name" title={this.getFormattedPlainText(data.name)}
                                           dangerouslySetInnerHTML={{__html: data.name}}/>}
                        {data.description && <div className="description">{data.description}</div>}
                    </div>
                    <div className="points-container">{pointsText}</div>
                </div>
            </div>
        );
    },

    canFetchMoreLogs: function () {
        var fetchedLogsLength = this.state.leaderboardLogs.length;
        return !this.state.isFetchingMore && (fetchedLogsLength === 0 || fetchedLogsLength < this.state.totalLogsCount);
    },

    onScrollHandler: function (scrollFrame) {
        var scrollTop = scrollFrame.scrollTop;
        if (scrollTop > 0.9 && this.canFetchMoreLogs()) {
            this.getLeaderboardLogsForMyPoints(this.props.userId);
        }
    },

    getQueryString: function (userId) {
        var queryParams = {
            fetchCount: this.fetchCount,
            offset: this.offset,
            userId: userId,
            timezoneOffsetInMins: new Date().getTimezoneOffset()
        };
        return "?{0}".format(Skilltron.app.AppHelper.getJoinQueryString(queryParams));
    },

    getLeaderboardLogsForMyPoints: function (userId) {
        var me = this;
        this.setState({
            isFetchingMore: true
        });
        var urlWithParams = Skilltron.app.AppHelper.getAnalyticsMicroServiceAPIUrl("api/analytics/getLeaderboardLog{0}".format(me.getQueryString(userId)));
        Logger.logInfo({
            dbPointer: me.props.user.dbPointer,
            logText: "Report loading",
            host: window.location.host,
            level: "INFO",
            logSender: "Leaderboard Points Report",
            userAgentString: navigator.userAgent,
            userName: me.props.user.userName,
            additionalData: {
                url: window.location.href,
                serviceUrl: urlWithParams,
                reportDetail: "By Learner",
                reportLevel: 2
            }
        })
        var startTime = new Date();
        var getLeaderboardLogs = new Heuristix.AjaxCaller({
            serviceUrl: urlWithParams,
            headers: [{name: "Access-Token", value: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken")}],
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (response) {
                var endTime = new Date();
                Logger.logInfo({
                    dbPointer: me.props.user.dbPointer,
                    logText: "Report loading",
                    host: window.location.host,
                    level: "INFO",
                    logSender: "Leaderboard Points Report",
                    userAgentString: navigator.userAgent,
                    userName: me.props.user.userName,
                    timeTaken: Math.round(((endTime - startTime) / 1000) % 60 * 10) / 10,
                    additionalData: {
                        url: window.location.href,
                        serviceUrl: urlWithParams,
                        reportDetail: "By Learner",
                        reportLevel: 2
                    }
                })
                var data = JSON.parse(response);
                var leaderboardLogs = data.map(function (log) {
                    return new Skilltron.model.LeaderboardLog(log);
                });

                var totalLogsCount = me.state.totalLogsCount || (data[0] && data[0].totalCount) || 0;
                me.setState({
                    leaderboardLogs: me.state.leaderboardLogs.concat(leaderboardLogs),
                    totalLogsCount: totalLogsCount,
                    isFetchingMore: false
                });
                me.offset += data.length;
            }
        });
        getLeaderboardLogs.submitRequest();
    }
});
