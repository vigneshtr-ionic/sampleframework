Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.admin");

SkilltronUI.view.admin.UserCountsMetric = React.createClass({
    mixins: [SkilltronUI.mixin.DataFetchAndDisplayMixin],

    learnersKnob: null,
    skillMasterKnob: null,

    propTypes: {
        ctrCls: React.PropTypes.string,
        reportPeriodObject: React.PropTypes.object,
        onDataLoadComplete: React.PropTypes.func
    },

    getDefaultProps: function () {
        return {
            ctrCls: "",
            onDataLoadComplete: Utils.emptyFn
        };
    },

    getInitialState: function () {
        return {
            userMetricsProgressBar: [],
            userCountMetrics: null
        };
    },

    componentDidMount: function () {
        var me = this;
        var urlWithParams = Skilltron.app.AppHelper.getAnalyticsDotNet5MicroServiceAPIUrl("admin/role/usercounts?startTime={0}&endTime={1}".format(this.props.reportPeriodObject.startTime.toISOString(), this.props.reportPeriodObject.endTime.toISOString()));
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
                reportDetail: "Usage Count",
                reportLevel: 1
            }
        })
        var startTime = new Date();
        var getUserCountData = new Heuristix.AjaxCaller({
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
                        reportDetail: "Usage Count",
                        reportLevel: 2
                    }
                })
                var analyticdata = JSON.parse(data);
                me.setState({
                    loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE,
                    userCountMetrics: analyticdata
                }, function () {
                    me.props.onDataLoadComplete();
                });
            }
        });
        getUserCountData.submitRequest();
    },
    componentWillUnmount: function () {

        this.state.userMetricsProgressBar.forEach(function (userMetricProgressBar) {
            if (userMetricProgressBar) {
                userMetricProgressBar.destroy();
            }
        });
    },

    showEmptyData: Utils.emptyFn,

    showData: function () {
        var colors = ["#c9a0be", "#5a85a8", "#b2d7c5", "#dbaa9b", "#9a7bb8", "#d587a5"];
        var knobContainer = this.state.userCountMetrics.map(function (userMetrics, index) {
            return (
                <div className="knobtile user-knob col-xs-12 col-sm-4 col-md-3"
                     key={"usage_knob_{0}".format(index)}>
                    <SkilltronUI.util.ScalarDisplay displayValue={userMetrics.roleName}
                                                    clsName={this.getIconClsNameByContextId(userMetrics.contextId)}/>
                    <SkilltronUI.view.admin.KnobWidget totalCount={userMetrics.totalUsersCount}
                                                       activeCount={userMetrics.activeUsersCount}
                                                       id={"user_count_progress_{0}".format(index)}
                                                       radialColor={colors[index % colors.length]}/>
                </div>);
        }, this);

        return (
            <div className={"analytics-widget-container " + this.props.ctrCls}>
                <div className="panel-title">{S.getLocaleText("admin.dashboardView.userCountsMetric.title")}</div>
                <div className="knob-container row">
                    {knobContainer}
                </div>
                <div className="bottom-separator"/>
                <div className="more-btn-ctr full-width">
                    <AppButton ctrCls="more-btn" buttonLabel={S.getLocaleText("common.showMore")} clickHandler={this.navigateToDetailedView} />
                </div>
            </div>
        );
    },

    navigateToDetailedView:function(){
        Skilltron.app.AppHelper.navigateToUrl("/admin/{0}/{1}".format(Skilltron.model.AppViewTypes.AdminViewTypes.DASHBOARD,Skilltron.model.AppViewTypes.AdminDashboardViewTypes.ACTIVE_USER_SUMMARY_BY_ROLE),true);
    },

    getIconClsNameByContextId: function (contextId) {
        switch (contextId) {
            case Skilltron.app.AppHelper.UserContexts.SKILLMASTER:
            case Skilltron.app.AppHelper.UserContexts.TEACHER:
                return "icon-skill-master";
            case Skilltron.app.AppHelper.UserContexts.LEARNER:
            case Skilltron.app.AppHelper.UserContexts.STUDENT:
                return "icon-learner";
            case Skilltron.app.AppHelper.UserContexts.ADMINISTRATOR:
            case Skilltron.app.AppHelper.UserContexts.K12ADMINISTRATOR:
            case Skilltron.app.AppHelper.UserContexts.PARENT:
                return "icon-administrator";
        }
    },

    showFetchingMessage: function () {
        var message = S.getLocaleText("admin.dashboardView.userCountsMetric.fetchingMessage"),
            containerCls = "analytics-widget-container fetching-message " + this.props.ctrCls;
        return this.getCenteredMessageDisplay(containerCls, message, true);
    }
});
