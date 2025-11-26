Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.admin");

SkilltronUI.view.admin.CategorisedLoginCounts = React.createClass({
    mixins: [SkilltronUI.mixin.DataFetchAndDisplayMixin],

    categorisedLoginChart: null,

    propTypes: {
        ctrCls: React.PropTypes.string,
        selectedReportPeriod: React.PropTypes.object
    },

    getDefaultProps: function () {
        return {
            ctrCls: ""
        };
    },

    getInitialState: function () {
        return {
            analyticsData: []
        };
    },

    componentWillReceiveProps: function (nextProps) {
        var isFromTimeEqual = nextProps.selectedReportPeriod.fromTime === this.props.selectedReportPeriod.fromTime;
        var isEndTimeEqual = nextProps.selectedReportPeriod.endTime === this.props.selectedReportPeriod.endTime;
        if (!isFromTimeEqual || !isEndTimeEqual) {
            this.fetchCategorisedLogin(nextProps.selectedReportPeriod);
        }
    },

    componentDidMount: function () {
        this.fetchCategorisedLogin(this.props.selectedReportPeriod);
    },

    componentWillUnmount: function () {
        if (this.categorisedLoginChart) {
            this.categorisedLoginChart.destroy();
        }
    },

    showFetchingMessage: function () {
        var message = S.getLocaleText("admin.dashboardView.usageAnalytics.fetchingMessage"),
            containerCls = "analytics-widget-container fetching-message " + this.props.ctrCls + " usage-summary-container";
        return this.getCenteredMessageDisplay(containerCls, message, true);
    },

    showData: function () {
        var totalNoOfLogins = this.state.totalLogins;
        return (
            <div className={"analytics-widget-container " + this.props.ctrCls + " categorised-login-container"}>
                <div className="categorised-login-container">
                    <div className="chartContainer" ref="usagechartContainer"/>
                    <div className="text-center">
                        {S.getLocaleText("admin.dashboardView.usageAnalytics.categorisedLoginCounts.totalLoginsPercent").format(totalNoOfLogins)}
                    </div>
                </div>
                <div className="button-container text-center">
                    <AppButton key={1} buttonLabel={S.getLocaleText("common.showMore")}
                               clickHandler={this.showUsageAnalyticsLevel1}
                               buttonIconCls="icon-more"/>
                </div>
            </div>);
    },

    showEmptyData: Utils.emptyFn,

    initializeCategorisedLoginUsageChart(usageAnalytics, totalCount) {
        const chartEl = ReactDOM.findDOMNode(this.refs.usagechartContainer);
        const themelist = new Skilltron.model.ThemeList();
        const currentTheme = themelist.getCurrentTheme();
        const {App, Web, Both} = usageAnalytics.reduce((result, item) => ({...result, [item.source]: item.count}), {
            App: 0,
            Web: 0,
            Both: 0
        })
        const chartPoint = [
            {
                name: S.getLocaleText("admin.dashboardView.usageAnalytics.categorisedLoginCounts.categoryWeb"),
                y: Number(((Web / totalCount) * 100).toFixed(1)),
                color: currentTheme["themeNeutral2"] || "#0fb6ff"
            },
            {
                name: S.getLocaleText("admin.dashboardView.usageAnalytics.categorisedLoginCounts.categoryApp"),
                y: Number(((App / totalCount) * 100).toFixed(1)),
                color: currentTheme["themeNeutral4"] || "#30C8CA"
            },
            {
                name: S.getLocaleText("admin.dashboardView.usageAnalytics.categorisedLoginCounts.categoryBoth"),
                y: Number(((Both / totalCount) * 100).toFixed(1)),
                color: currentTheme["themeNeutral6"] || "#a94973"
            }
        ];

        return new Highcharts.Chart({
            chart: {
                plotBackgroundColor: null,
                plotBorderWidth: null,
                plotShadow: false,
                type: 'pie',
                renderTo: chartEl,
                backgroundColor: null,
                style: {
                    fontFamily: 'inherit'
                }
            },
            exporting: {enabled: false},
            credits: {enabled: false},
            title: {
                text: ''
            },
            tooltip: {
                enabled: false
            },
            legend: {
                itemStyle: {
                    fontWeight: 'bold',
                    fontSize: "12px"
                },
                itemHiddenStyle: {
                    "text-decoration": "none",
                    "color": "rgba(0,0,0,.3)"
                },
            },
            plotOptions: {
                series: {
                    states: {
                        inactive: { opacity: 1 }
                    }
                },
                pie: {
                    allowPointSelect: true,
                    cursor: 'pointer',
                    dataLabels: {
                        enabled: true,
                        distance: 25,
                        format: "{y}%",
                        color: '#FFFFFF',
                        allowOverlap: true,
                        style: {
                            textShadow: false
                        },
                        filter: {
                            property: 'percentage',
                            operator: '>',
                            value: 0
                        }
                    },
                    showInLegend: true
                }
            },
            series: [{
                colorByPoint: true,
                data: chartPoint
            }]
        });
    },

    fetchCategorisedLogin: function (selectedReportPeriod) {
        if (this.categorisedLoginChart) {
            if (typeof this.categorisedLoginChart.destroy === "function") {
                this.categorisedLoginChart.destroy();
            }
            this.categorisedLoginChart = null;
        }
        var me = this;
        var urlWithParams = Skilltron.app.AppHelper.getAnalyticsDotNet5MicroServiceAPIUrl("admin/v1/usage/analytics?startTime={0}&endTime={1}".format(selectedReportPeriod.startTime.toISOString(), selectedReportPeriod.endTime.toISOString()));
        this.setState({
            loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING
        });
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
                reportDetail: "Categorised Login Count",
                reportLevel: 1
            }
        })
        var startTime = new Date();
        var getUserCountData = new Heuristix.AjaxCaller({
            serviceUrl: urlWithParams,
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            headers: [{name: "Access-Token", value: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken")}],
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
                        reportDetail: "Categorised Login Count",
                        reportLevel: 1
                    }
                })
                const completeAnalyticsData = JSON.parse(data);
                const totalCount = completeAnalyticsData.reduce((total, source) => total + source.count, 0);
                me.setState({
                    loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE,
                    totalLogins: totalCount
                });
                me.categorisedLoginChart = me.initializeCategorisedLoginUsageChart(completeAnalyticsData, totalCount);
            }
        });
        getUserCountData.submitRequest();
    },

    showUsageAnalyticsLevel1: function () {
        this.changeViewType(Skilltron.model.AppViewTypes.AdminDashboardViewTypes.USAGE_SUMMARY);
    },

    exportSelectedLoginDetails: function () {
        return null;
    },

    autoEmailLoginDetails: function () {
        return null;
    },

    changeViewType: function (viewMode) {
        Skilltron.app.AppHelper.navigateToUrl("/admin/{0}/{1}".format(Skilltron.model.AppViewTypes.AdminViewTypes.DASHBOARD, viewMode));
    }

});

