Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.admin");

SkilltronUI.view.admin.SkillRankingDetails = React.createClass({
    mixins: [SkilltronUI.mixin.DataFetchAndDisplayMixin],

    propTypes: {
        ctrCls: React.PropTypes.string,
        reportPeriodObject:React.PropTypes.object,
        onDataLoadComplete: React.PropTypes.func
    },

    getDefaultProps: function () {
        return {
            ctrCls: "",
            reportPeriodObject:null,
            onDataLoadComplete: Utils.emptyFn
        };
    },
    

    getSkillRankingDataForCurrentDateRange:function(reportPeriodObject){
        var me = this;
        var fromDate=moment(reportPeriodObject.startTime).toISOString();
        var toDate=moment(reportPeriodObject.endTime).toISOString();
        var urlWithParams = Skilltron.app.AppHelper.getAnalyticsDotNet5MicroServiceAPIUrl("admin/ranking/analytics?startTime={0}&endTime={1}".format(fromDate, toDate));
        Logger.logInfo({
            dbPointer: me.props.user.dbPointer,
            logText: "Report loading",
            host: window.location.host,
            level: "INFO",
            logSender: "Admin Dashboard",
            userAgentString: navigator.userAgent,
            userName: me.props.user.userName,
            additionalData: {
                url: window.location.href,
                serviceUrl: urlWithParams,
                reportDetail: "Skill Ranking Details",
                reportLevel: 1
            }
        })
        var startTime = new Date();
        var getSkillRankingData = new Heuristix.AjaxCaller({
            serviceUrl: urlWithParams,
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            headers: [{ name: "Access-Token", value: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken") }],
            callback: function (data) {
                var endTime = new Date();
                Logger.logInfo({
                    dbPointer: me.props.user.dbPointer,
                    logText: "Report loaded",
                    host: window.location.host,
                    level: "INFO",
                    logSender: "Admin Dashboard",
                    userAgentString: navigator.userAgent,
                    userName: me.props.user.userName,
                    timeTaken: Math.round(((endTime - startTime) / 1000) % 60 * 10) / 10,
                    additionalData: {
                        url: window.location.href,
                        serviceUrl: urlWithParams,
                        reportDetail: "Skill Ranking Details",
                        reportLevel: 1
                    }
                })
                var analyticdata = JSON.parse(data);

                // top skills by content
                var topSkillsByContent = analyticdata.byContent.map(function (item) {
                    return new Skilltron.model.analytics.RankingModelItem(item);
                });
                // top skills by audience
                var topSkillsByAudience = analyticdata.byAudience.map(function (item) {
                    return new Skilltron.model.analytics.RankingModelItem(item);
                });
                // top skills by engagement
                var topSkillsByEngagement = analyticdata.byEngagement.map(function (item) {
                    return new Skilltron.model.analytics.RankingModelItem(item);
                });

                me.setState({
                    loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE,
                    topSkillsByContent: topSkillsByContent,
                    topSkillsByAudience: topSkillsByAudience,
                    topSkillsByEngagement: topSkillsByEngagement,
                }, function () {
                    me.props.onDataLoadComplete();
                });
            }
        });
        getSkillRankingData.submitRequest();
    },

    componentDidMount: function () {
        this.getSkillRankingDataForCurrentDateRange(this.props.reportPeriodObject);
    },

    componentWillReceiveProps:function(nextProps) {
        var isFromTimeEqual=nextProps.reportPeriodObject.fromTime === this.props.reportPeriodObject.fromTime;
        var isEndTimeEqual=nextProps.reportPeriodObject.endTime === this.props.reportPeriodObject.endTime;
        if(!isFromTimeEqual || !isEndTimeEqual){
            this.getSkillRankingDataForCurrentDateRange(nextProps.reportPeriodObject);
        }
    },
    

    showEmptyData: Utils.emptyFn,

    showData: function () {
        return (
            <div className={"analytics-widget-container " + this.props.ctrCls}>
                <div className="panel-title">{S.getLocaleText("admin.dashboardView.skillRanking.heading")}</div>
                <SkilltronUI.util.AnalyticsRankingWidget title={S.getLocaleText("admin.dashboardView.skillRanking.rankingWidgetTitle.byContent")}
                                                         labelName={S.getLocaleText("common.modules")}
                                                         notes={S.getLocaleText("admin.dashboardView.skillRanking.byContentNotes")}
                                                         clsName="content-ranking skill-rankings col-md-6"
                                                         items={this.state.topSkillsByContent}/>
                <SkilltronUI.util.AnalyticsRankingWidget title={S.getLocaleText("admin.dashboardView.skillRanking.rankingWidgetTitle.byAudience")}
                                                         labelName={S.getLocaleText("common.learners")}
                                                         notes={S.getLocaleText("admin.dashboardView.skillRanking.byAudienceNotes")}
                                                         clsName="audience-ranking skill-rankings col-md-6"
                                                         items={this.state.topSkillsByAudience}/>
                <SkilltronUI.util.AnalyticsRankingWidget title={S.getLocaleText("admin.dashboardView.skillRanking.rankingWidgetTitle.byEngagement")}
                                                         labelName={S.getLocaleText("admin.dashboardView.skillRanking.byEngagementLabelName")}
                                                         clsName="engagement-ranking skill-rankings col-md-6"
                                                         notes={S.getLocaleText("admin.dashboardView.skillRanking.byEngagementNotes")}
                                                         noDataMessage={S.getLocaleText("admin.dashboardView.skillRanking.emptyDataMsg")}
                                                         items={this.state.topSkillsByEngagement}/>
                <div className="bottom-separator"> </div>
            </div>);
    },

    showFetchingMessage: function () {
        var message = S.getLocaleText("admin.dashboardView.skillRanking.fetchingMessage"),
            containerCls = "analytics-widget-container fetching-message " + this.props.ctrCls;
        return this.getCenteredMessageDisplay(containerCls, message, true);
    }
});
