Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.admin");

SkilltronUI.view.admin.UserActivityTrend = React.createClass({
    mixins: [SkilltronUI.mixin.DataFetchAndDisplayMixin],

    usageChart: null,

    propTypes: {
        ctrCls: React.PropTypes.string,
        reportPeriodObject:React.PropTypes.object,
        onDataLoadComplete:React.PropTypes.func
    },

    getDefaultProps: function () {
        return {
            ctrCls: "",
            reportDays: 7,
            reportPeriodObject:null,
            onDataLoadComplete:Utils.emptyFn
        };
    },

    getInitialState: function () {
        return {
            updateKey: new Date().valueOf(),
            fetchingData: false,
            userActivityMetrics:[]
        };
    },

    componentDidMount: function () {
        this.fetchLoginMetricSummary(this.props.reportPeriodObject);
    },

    componentWillReceiveProps:function(nextProps) {
        var isFromTimeEqual=nextProps.reportPeriodObject.fromTime === this.props.reportPeriodObject.fromTime;
        var isEndTimeEqual=nextProps.reportPeriodObject.endTime === this.props.reportPeriodObject.endTime;
        if(!isFromTimeEqual || !isEndTimeEqual){
            this.fetchLoginMetricSummary(nextProps.reportPeriodObject);
        }
    },
    

    componentWillUnmount: function () {
        if (this.usageChart != null) {
            this.usageChart.destroy();
        }
    },

    showEmptyData: Utils.emptyFn,

    showData: function () {
        var loadingCls = (this.state.fetchingData) ? "" : "hide";
        var chartCls = (this.state.fetchingData) ? " hide" : "";
        return (
            <div className={"analytics-widget-container " + this.props.ctrCls}>
                <div className="chart-title panel-title">{S.getLocaleText("admin.dashboardView.userActivityTrend.title")}</div>
                <div className="activityTrendContainer" key={this.state.updateKey}>
                    {this.getCenteredMessageDisplay("analytics-widget-container fetching-message " + loadingCls, S.getLocaleText("admin.dashboardView.userActivityTrend.fetchingMessage"), true)}
                    <div className={"chartContainer " + chartCls} ref="usagechartContainer"/>
                </div>
                <div className="bottom-separator"/>
            </div>
        );
    },

    initializeLoginMetricChart: function () {
        var chartEl = ReactDOM.findDOMNode(this.refs.usagechartContainer);
        var series = this.state.userActivityMetrics.map(function (roleUsers) {
            var dataPoints = roleUsers.metrics.map(function (item) {
                var date = new Date(item.loginDate);
                return [Date.UTC(date.getFullYear(), date.getMonth(), date.getDate()), item.loginUserCount];
            });
            return {
                name: roleUsers.roleName,
                data: dataPoints,
                marker: {
                    enabled: true,
                    symbol: 'circle',
                    radius: 5
                }
            }
        });

        return new Highcharts.Chart({
            colors: ["#c9a0be", "#5a85a8", "#b2d7c5", "#dbaa9b", "#9a7bb8", "#d587a5"],
            chart: {
                type: 'line',
                renderTo: chartEl,
                backgroundColor: null,
                style: {
                    fontFamily: 'inherit'
                }
            },
            tooltip: {
                useHTML: true,
                xDateFormat: "%A, %b %e, %Y"
            },
            title: {
                text: ''
            },
            xAxis: {
                type: 'datetime',
                dateTimeLabelFormats: {
                    month: '%e. %b',
                    year: '%b'
                },
                labels: {
                    enabled: false,
                    useHTML: true
                },
                lineColor: "#ccd6eb",
                tickColor: "#ccd6eb",
                reversed: Skilltron.app.AppHelper.isRtl()
            },
            yAxis: {
                min: 0,
                title: '',
                allowDecimals: false,
                opposite: Skilltron.app.AppHelper.isRtl()
            },
            exporting: {enabled: false},
            credits: {enabled: false},
            plotOptions: {
                line: {
                    fillOpacity: 0.25,
                    marker: {
                        radius: 2
                    },
                    lineWidth: 1,
                    states: {
                        hover: {
                            lineWidth: 1
                        }
                    },
                    threshold: null
                },
                series: {
                    states: {
                        inactive: { opacity: 1 }
                    }
                }
            },
            legend: {
                layout: 'horizontal',
                verticalAlign: 'bottom',
                rtl: Skilltron.app.AppHelper.isRtl(),
                floating: false,
                itemStyle: {
                    color: '#333',
                    fontWeight: "bold",
                    fontSize: "12px"
                },
                useHTML: true,
                itemHiddenStyle: {
                    "text-decoration": "none",
                    "color": "rgba(0,0,0,.3)"
                }
            },
            series: series
        });
    },

    getReportListItems: function () {
        var dropdownItems = [
            {
                value: 7,
                display: S.getLocaleText("admin.dashboardView.userActivityTrend.dropdownItemSevenDays")
            },
            {
                value: 15,
                display: S.getLocaleText("admin.dashboardView.userActivityTrend.dropdownItemFortnightDays")
            },
            {
                value: 30,
                display: S.getLocaleText("admin.dashboardView.userActivityTrend.dropdownItemThirtyDays")
            }
        ];
        return dropdownItems;
    },

    showFetchingMessage: function () {
        var message = S.getLocaleText("admin.dashboardView.userActivityTrend.fetchingMessage"),
            containerCls = "analytics-widget-container fetching-message " + this.props.ctrCls;
        return this.getCenteredMessageDisplay(containerCls, message, true);
    },


    fetchLoginMetricSummary: function (reportPeriodObject) {
        this.setState({
            fetchingData: true
        }, function () {
            var me = this;
            var urlWithParams = Skilltron.app.AppHelper.getAnalyticsDotNet5MicroServiceAPIUrl("admin/activeUsers/analytics?startTime={0}&endTime={1}".format(this.props.reportPeriodObject.startTime.toISOString(), this.props.reportPeriodObject.endTime.toISOString()));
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
                    reportDetail: "User Activity Trend",
                    reportLevel: 1
                }
            })
            var startTime = new Date();
            var getLoginMetricSummary = new Heuristix.AjaxCaller({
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
                            reportDetail: "User Activity Trend",
                            reportLevel: 1
                        }
                    })
                    var analyticdata = JSON.parse(data);
                    me.setState({
                        loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE,
                        userActivityMetrics: analyticdata,
                        fetchingData: false
                    }, function () {
                        me.props.onDataLoadComplete();
                    });

                    me.usageChart = me.initializeLoginMetricChart();
                }
            });
            getLoginMetricSummary.submitRequest();
        });
    }
});