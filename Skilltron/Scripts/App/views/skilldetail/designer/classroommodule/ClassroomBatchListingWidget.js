Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.skilldetail");

SkilltronUI.view.skilldetail.ClassroomBatchListingWidget = React.createClass({
    mixins: [SkilltronUI.mixin.DataFetchAndDisplayMixin],
    propTypes: {
        url:React.PropTypes.string,
        user: React.PropTypes.object,
        queryParams:React.PropTypes.any,
        analyticsColumns: React.PropTypes.array,
        onRowChecked: React.PropTypes.func,
        onRowSelection: React.PropTypes.func,
        onReportDataFetch: React.PropTypes.func,
        rowsData: React.PropTypes.array,
        renderBatchButtons:React.PropTypes.array,
        clearSelectedBatches:React.PropTypes.func,
        allowMultiSelect:React.PropTypes.bool

    },
    getDefaultProps: function () {
        return{
            queryParams:{},
            analyticsColumns: [],
            onRowChecked:Utils.emptyFn,
            onRowSelection:Utils.emptyFn,
            onReportDataFetch:Utils.emptyFn,
            clearSelectedBatches:Utils.emptyFn,
            renderBatchButtons:[],
            rowsData:[],
            allowMultiSelect:true
        }
    },
    getInitialState: function () {
        return{
            currentPaginationIndex:1,
            totalUserCount:0,
            sortColumn:"",
            sortOrder:Skilltron.model.SortOrder.ASC,
            pageSize:this.props.queryParams.limit,
            reportData: [],
            updateKey: new Date().valueOf()
        }
    },
    componentDidMount: function () {
        this.getReport();
    },

    showFetchingMessage: function () {
        return <SkilltronUI.util.EmptyDataView displayMsg={S.getLocaleText("courseManagementView.batchDetails.fetchingBatches")}
                                               iconCls="icon-module2" />;
    },

    showEmptyData: function () {
        return (
                <SkilltronUI.util.EmptyDataView
                    displayMsg={S.getLocaleText("courseManagementView.batchDetails.noBatchesLabel")}
                    iconCls="icon-module2"
                    ctrCls={"student-analytics-ctr white-bg text-center " + this.props.ctrCls}
                />
        );
    },

    showData:function () {
        return (<div className={"batch-analytics"}>
            <SkilltronUI.util.SearchWidgetV2 key={this.state.updateKey}
                                             nonSelectable={false}
                                             rowsData={this.props.rowsData}
                                             currentPaginationIndex ={this.state.currentPaginationIndex}
                                             totalCount={this.state.totalUserCount}
                                             columns={this.props.analyticsColumns}
                                             identifierColumn="batchId"
                                             ctrCls={"col-xs-12 no-padding "}
                                             editable={false}
                                             hideBottomButtons={true}
                                             onRowChecked={this.props.onRowChecked}
                                             onRowSelection={this.props.onRowSelection}
                                             deletable={false}
                                             searchable={false}
                                             pageLoadingState={this.state.loadingState}
                                             isPagingNeeded={true}
                                             onPageIndexChange={this.handlePageIndexChange}
                                             pagingType={Skilltron.model.PagingType.NUMBERED}
                                             isProcessing={this.state.isDataLoading}
                                             onSortChange={this.handleSortChange}
                                             serverSideSorting={true}
                                             onClearAllSelection={this.props.clearSelectedBatches}
                                             pageSize={this.state.pageSize}
                                             sortColumn={this.state.sortColumn}
                                             sortOrder={this.state.sortOrder}
                                             allowMultiSelect={this.props.allowMultiSelect} >
                <div className="btn-container">{this.props.renderBatchButtons}</div>
            </SkilltronUI.util.SearchWidgetV2>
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
            data["keyId"] = index+new Date().valueOf();
            return data;
        });
    },
    getReport:function (filterUrl) {
        var me =this;
        var params = this.props.queryParams;
        params.offset = ((this.state.currentPaginationIndex || 1) - 1) * params.limit;
        params.orderBy = this.state.sortColumn || "";
        params.orderByType = this.state.sortOrder || Skilltron.model.SortOrder.ASC;
        Object.keys(params).forEach(function (param) {
            if (param === "fetchTotalCount" || param === "fetchTotalUserCount") {
                params[param] = this.state.currentPaginationIndex === 1;
            }
        }, this);
        var urlWithParams = "{0}?{1}".format(filterUrl ? filterUrl : this.props.url, Skilltron.app.AppHelper.getJoinQueryString(params));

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
                if (report.totalBatchCount > 0 && me.state.currentPaginationIndex === 1) {
                    totalUserCount = report.totalBatchCount ;
                }
                me.setKeyIndex(report.moduleBatch);
                me.setState({
                    reportData: report.moduleBatch,
                    totalUserCount: totalUserCount,
                    updateKey: new Date().valueOf(),
                    isDataLoading: false,
                    loadingState:SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE
                }, function () {
                    me.props.onReportDataFetch(report.moduleBatch, report && report.moduleBatch && report.moduleBatch.length === 0);
                })
            }
        });
        getUserDetailRequest.submitRequest();
    }
});
