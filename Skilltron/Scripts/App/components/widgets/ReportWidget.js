Skilltron.app.AppHelper.reactNamespace("SkilltronUI.util")

SkilltronUI.util.ReportWidget = React.createClass({
    mixins: [SkilltronUI.mixin.DataFetchAndDisplayMixin],
    propTypes: {
        url:React.PropTypes.string,
        user: React.PropTypes.object,
        userSelectedValues: React.PropTypes.array,
        queryParams:React.PropTypes.any,
        onReportDataFetch:React.PropTypes.func,
        analyticsColumns: React.PropTypes.array,
    },
    getDefaultProps: function () {
        return{
            userSelectedValues: [],
            analyticsColumns: []
        }
    },
    getInitialState: function () {
        return{
            currentPaginationIndex:1,
            totalUserCount:0,
            sortColumn:"",
            sortOrder:Skilltron.model.SortOrder.ASC,
            pageSize:this.props.queryParams.fetchCount,
            updateKey: new Date().valueOf(),
            reportData: []
        }
    },
    componentDidMount: function () {
        this.getReport();
    },
    componentWillReceiveProps: function (nextProps) {
        var isNotEqualProps = !Skilltron.app.AppHelper.areObjectsEqual(nextProps.userSelectedValues, this.props.userSelectedValues);
        if(isNotEqualProps) {
            this.setState({
                isDataLoading: true
            }, function () {
                this.getReport()
            })
        }
    },

    showFetchingMessage: function () {
        return <SkilltronUI.util.EmptyDataView displayMsg={S.getLocaleText("common.Analytics.fetchingMsg")}
                                               iconCls="icon-modules" />;
    },

    showEmptyData: function () {
        return (
            <div className="admin-feedback full-height">
                <SkilltronUI.util.EmptyDataView
                    displayMsg={S.getLocaleText("common.Analytics.emptyDataMsg")}
                    iconCls="icon-feedback"
                    ctrCls={"student-analytics-ctr white-bg text-center " + this.props.ctrCls}
                />
            </div>
        );
    },

    showData:function () {
        return (<div className={"module-analytics"}>
            <SkilltronUI.util.SearchWidgetV2 key={this.state.updateKey}
                                             nonSelectable={true}
                                             rowsData={this.state.reportData}
                                             currentPaginationIndex ={this.state.currentPaginationIndex}
                                             totalCount={this.state.totalUserCount}
                                             columns={this.props.analyticsColumns}
                                             identifierColumn="keyId"
                                             ctrCls={"col-xs-12 no-padding "}
                                             editable={false}
                                             hideBottomButtons={true}
                                             deletable={false}
                                             searchable={false}
                                             pageLoadingState={this.state.loadingState}
                                             isPagingNeeded={true}
                                             onPageIndexChange={this.handlePageIndexChange}
                                             pagingType={Skilltron.model.PagingType.NUMBERED}
                                             isProcessing={this.state.isDataLoading}
                                             onSortChange={this.handleSortChange}
                                             serverSideSorting={true}
                                             serverSidePaging={true}
                                             pageSize={this.state.pageSize}
                                             sortColumn={this.state.sortColumn}
                                             sortOrder={this.state.sortOrder} />
        </div>)
    },
    handleSortChange: function (column, sortOrder) {
        this.setState({
            sortColumn: column.key,
            sortOrder: sortOrder,
            isDataLoading: true
        }, function () {
            this.getReport();
        });
    },
    handlePageIndexChange: function (index) {
        if (this.state.isDataLoading) {
            return;
        }
        var me = this;
        this.setState({
            currentPaginationIndex: index || 1,
            isDataLoading: true
        }, function () {
            me.getReport();
        });
    },
    setKeyIndex: function (report) {
        return report.forEach(function (data, index) {
            data["keyId"] = index;
            return data;
        });
    },
    getReport:function (filterUrl) {
        var me =this;
        var params = this.props.queryParams;
        params.offset = ((this.state.currentPaginationIndex || 1) - 1) * 25;
        params.orderBy = this.state.sortColumn || "";
        params.orderByType = this.state.sortOrder || Skilltron.model.SortOrder.ASC;
        params.timezoneOffsetInMins = new Date().getTimezoneOffset();
        Object.keys(params).forEach(function (param) {
            if (param === "fetchTotalCount" || param === "fetchTotalUserCount") {
                params[param] = this.state.currentPaginationIndex === 1;
            }
        }, this);
        var urlWithParams = "{0}?{1}".format(filterUrl ? filterUrl : this.props.url, Skilltron.activity.model.CompletionFunnelsDrilldownModel.getModuleAnalyticsQueryString(params, this.props.userSelectedValues));

        if(this.props.supportLog){
            Logger.logInfo({
                dbPointer: me.props.user.dbPointer,
                logText: "Report loading",
                host: window.location.host,
                level: "INFO",
                logSender: me.props.logData.logSender,
                userAgentString: navigator.userAgent,
                userName: me.props.user.userName,
                additionalData: {
                    serviceUrl: urlWithParams,
                    url: window.location.href,
                    reportLevel: me.props.logData.reportLevel,
                    reportPage: me.props.logData.reportPage,
                    pageNo: (params.offset / 25) + 1
                }
            })
            var startTime = new Date();
        }

        var getUserDetailRequest = new Heuristix.AjaxCaller({
            serviceUrl:  urlWithParams,
            headers: [{ name: "Access-Token", value: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken") }],
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (data) {
                if(me.props.supportLog){
                    var endTime = new Date();
                    Logger.logInfo({
                        dbPointer: me.props.user.dbPointer,
                        logText: "Report loaded",
                        host: window.location.host,
                        level: "INFO",
                        logSender: me.props.logData.logSender,
                        userAgentString: navigator.userAgent,
                        userName: me.props.user.userName,
                        timeTaken: Math.round(((endTime - startTime) / 1000) % 60 * 10) / 10,
                        additionalData: {
                            serviceUrl: urlWithParams,
                            url: window.location.href,
                            reportLevel: me.props.logData.reportLevel,
                            reportPage: me.props.logData.reportPage,
                            pageNo: (params.offset / 25) + 1
                        }
                    })
                }
                var report = JSON.parse(data), totalUserCount = me.state.totalUserCount;
                var fetchedReport = report.list ? report.list : report;
                if (fetchedReport.length > 0 && me.state.currentPaginationIndex === 1) {
                    totalUserCount = report.totalUserCount ? report.totalUserCount : report[0].totalCount;
                }
                me.setKeyIndex(fetchedReport);
                me.setState({
                    reportData: fetchedReport,
                    totalUserCount: totalUserCount,
                    updateKey: new Date().valueOf(),
                    isDataLoading: false,
                    isLearnerAnalytics: report.list && report.totalUserCount,
                    loadingState:SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE
                }, function () {
                    me.props.onReportDataFetch(fetchedReport, fetchedReport && fetchedReport.length === 0);
                })
            }
        });
        getUserDetailRequest.submitRequest();
    }
});
