Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view");

SkilltronUI.view.TeamUserListingWidget = React.createClass({
    mixins: [SkilltronUI.mixin.DataFetchAndDisplayMixin],
    propTypes: {
        url:React.PropTypes.string,
        user: React.PropTypes.object,
        queryParams:React.PropTypes.any,
        analyticsColumns: React.PropTypes.array,
        onRowChecked: React.PropTypes.func,
        onRowSelection: React.PropTypes.func,
        onFetchAllRecordsForSelection: React.PropTypes.func,
        onReportDataFetch: React.PropTypes.func,
        rowsData: React.PropTypes.array,
        onDelete: React.PropTypes.func,
        clearSelectedUsers:React.PropTypes.func,
        onAddUsersClick:React.PropTypes.func,
        onImportUsers: React.PropTypes.func,
        onImportFileSelection: React.PropTypes.func,
        allowMultiSelect: React.PropTypes.bool,
        isDeletable: React.PropTypes.bool

    },
    getDefaultProps: function () {
        return{
            queryParams:{},
            analyticsColumns: [],
            onRowChecked:Utils.emptyFn,
            onRowSelection:Utils.emptyFn,
            onReportDataFetch:Utils.emptyFn,
            clearSelectedUsers:Utils.emptyFn,
            onFetchAllRecordsForSelection: Utils.emptyFn,
            onDelete: Utils.emptyFn,
            onAddUsersClick: Utils.emptyFn,
            onImportUsers:Utils.emptyFn,
            onImportFileSelection:Utils.emptyFn,
            rowsData:[],
            allowMultiSelect:true,
            isDeletable: true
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
            updateKey: new Date().valueOf(),
            isDataLoading:true
        }
    },
    componentDidMount: function () {
        this.getReport();
    },

    showFetchingMessage: function () {
        return <SkilltronUI.util.EmptyDataView 
                    displayMsg={S.getLocaleText("learningTeams.fetchingUsersLabel")}
                    imageUrl={"Images/teams/emptyusers.svg"}
                    ctrCls="empty-user-list single-view"
                    iconCls="" />;
    },

    showEmptyData: function () {
        const {queryParams,onAddUsersClick,ctrCls,onImportFileSelection,onImportUsers,isDeletable} = this.props;
        const isSearchApplicable = queryParams?.searchText !== "";
        return (
                <SkilltronUI.util.EmptyDataView
                    displayMsg={ isSearchApplicable ? S.getLocaleText("learningTeams.noUsersFoundLabel") : S.getLocaleText("learningTeams.noMembersLabel")}
                    displayAddBtn={!isSearchApplicable && isDeletable}
                    displayImportBtn={!isSearchApplicable && isDeletable}
                    onAdd={onAddUsersClick}
                    btnLabel={"learningTeams.form.addBtnLabel"}
                    imageUrl={"Images/teams/emptyusers.svg"}
                    iconCls=""
                    ctrCls={"empty-user-list single-view" + ctrCls}
                    promptForExcelImport={onImportFileSelection}
                    onImport={onImportUsers}
                    importBtnLbl={S.getLocaleText("learningTeams.form.importBtnLabel")}
                    toolTipLabel={S.getLocaleText("learningTeams.form.downloadImportTemplate")}
                />
        );
    },

    showData:function () {
        return (
            <SkilltronUI.util.SearchWidgetV2 key={this.state.updateKey}
                                             nonSelectable={!this.props.allowMultiSelect}
                                             rowsData={this.props.rowsData}
                                             currentPaginationIndex ={this.state.currentPaginationIndex}
                                             totalCount={this.state.totalUserCount}
                                             columns={this.props.analyticsColumns}
                                             identifierColumn="userId"
                                             ctrCls={"col-xs-12 no-padding "}
                                             editable={false}
                                             hideBottomButtons={true}
                                             deletable={this.props.isDeletable}
                                             searchable={false}
                                             pageLoadingState={this.state.loadingState}
                                             isPagingNeeded={true}
                                             onPageIndexChange={this.handlePageIndexChange}
                                             pagingType={Skilltron.model.PagingType.NUMBERED}
                                             isProcessing={this.state.isDataLoading}
                                             onRowChecked={this.props.onRowChecked}
                                             onSortChange={this.handleSortChange}
                                             serverSideSorting={true}
                                             serverSidePaging={true}
                                             onFetchAllRecordsForSelection={this.props.onFetchAllRecordsForSelection}
                                             onClearAllSelection={this.props.clearSelectedUsers}
                                             onDelete={this.props.onDelete}
                                             pageSize={this.state.pageSize}
                                             sortColumn={this.state.sortColumn}
                                             sortOrder={this.state.sortOrder}
                                             allowMultiSelect={this.props.allowMultiSelect} >
            </SkilltronUI.util.SearchWidgetV2>)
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
                if (report.teamMemberCount > 0 && me.state.currentPaginationIndex === 1) {
                    totalUserCount = report.teamMemberCount ;
                }
                me.setKeyIndex(report.teamMembers);
                me.setState({
                    reportData: report.teamMembers,
                    totalUserCount: totalUserCount,
                    isDataLoading: false,
                    loadingState:totalUserCount > 0 ? SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE : SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_BUT_EMPTY
                }, function () {
                    me.props.onReportDataFetch(report.teamMembers, report && report.teamMembers && report.teamMembers.length === 0);
                })
            }
        });
        getUserDetailRequest.submitRequest();
    }
});
