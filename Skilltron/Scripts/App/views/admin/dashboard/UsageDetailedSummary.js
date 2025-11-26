Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.admin");

SkilltronUI.view.admin.UsageDetailedSummary = React.createClass({
    mixins: [SkilltronUI.mixin.DataFetchAndDisplayMixin, SkilltronUI.mixin.ProgressExportMixinForMicroService],

    propTypes: {
        ctrCls: React.PropTypes.string,
        selectedReportPeriod: React.PropTypes.object,
        user: React.PropTypes.object
    },

    getDefaultProps: function () {
        return {
            ctrCls: "",
            pageSize: 50,
            user: {}
        };
    },

    getInitialState: function () {
        return {
            rowsData: [],
            columns: [],
            userSession: [],
            isDownloading: false,
            enableExportBtn: false,
            isDataLoading: false,
            currentPaginationIndex: 1,
            sortColumn: "",
            updateKey: new Date().valueOf(),
            sortOrder: Skilltron.model.SortOrder.ASC,
            totalCount: 0
        };
    },

    showEmptyData: Utils.emptyFn,

    handlePageIndexChange: function (index) {
        if (this.state.isDataLoading) {
            return;
        }
        this.setState({
            currentPaginationIndex: index || 1
        }, function () {
            this.getUsageAnanlytics(this.props.selectedReportPeriod);
        });
    },

    showData: function () {
        return (
            <div className={"analytics-widget-container " + this.props.ctrCls + " usage-detailed-summary"}>
                <SkilltronUI.util.SearchWidgetV2 key="user-usage-analytics"
                                               nonSelectable={true}
                                               rowsData={this.state.rowsData}
                                               columns={this.state.columns}
                                               identifierColumn="userId"
                                               ctrCls="completion-rates-list"
                                               hideBottomButtons={true}
                                               editable={false}
                                               deletable={false}
                                               searchable={false}
                                               sortColumn="userFullName"
                                               isPagingNeeded={true}
                                               onPageIndexChange={this.handlePageIndexChange}
                                               pagingType={Skilltron.model.PagingType.NUMBERED}
                                               isProcessing={this.state.isDataLoading}
                                               onSortChange={this.handleSortChange}
                                               serverSideSorting={true}
                                               serverSidePaging={true}
                                               totalCount={this.state.totalCount}
                                               currentPaginationIndex ={this.state.currentPaginationIndex}
                >
                    <div className="child-buttons">
                        <AppButton buttonLabel={S.getLocaleText("common.goBack")} buttonCls={"secondary-button"}
                                clickHandler={this.backToUsageAnalyticsLevel1} buttonIconCls="icon-back"/>
                        <AppButton buttonLabel={this.state.isDownloading ? "common.exporting" : "common.exportToExcel"}
                                clickHandler={this.onExportClick} buttonIconCls="icon-download"
                                disabled={this.state.isDownloading || !this.state.enableExportBtn || this.state.rowsData.length === 0}/>
                        {/*<AppButton key={4} buttonLabel={S.getLocaleText("admin.dashboardView.usageAnalytics.autoEmailButtonLabel")} clickHandler={this.autoEmailLoginDetails}  buttonIconCls="icon-join" />*/}
                    </div>
                </SkilltronUI.util.SearchWidgetV2>
            </div>
        );
    },

    showFetchingMessage: function () {
        var message = S.getLocaleText("admin.dashboardView.usageAnalytics.fetchingMessage"),
            containerCls = "analytics-widget-container fetching-message " + this.props.ctrCls + " usage-detailed-summary";
        return this.getCenteredMessageDisplay(containerCls, message, true);
    },

    componentDidMount: function () {
        this.getUsageAnanlytics(this.props.selectedReportPeriod);
    },

    componentWillReceiveProps:function(nextProps) {
        var isFromTimeEqual=nextProps.selectedReportPeriod.fromTime === this.props.selectedReportPeriod.fromTime;
        var isEndTimeEqual=nextProps.selectedReportPeriod.endTime === this.props.selectedReportPeriod.endTime;
        if(!isFromTimeEqual || !isEndTimeEqual){
            this.setState({
                currentPaginationIndex: 1
            }, function () {
                this.getUsageAnanlytics(nextProps.selectedReportPeriod);
            })
        }
    },

    getUsageAnanlyticsUrl: function(overrides,selectedReportPeriod){
        var url = Skilltron.app.AppHelper.getAnalyticsMicroServiceAPIUrl("api/analytics/GetLoginAnalyticsByUser");
        return "{0}?{1}".format(url, this.getUsageAnalyticsQueryString(overrides,selectedReportPeriod));
    },

    handleSortChange: function (column, sortOrder) {
        this.setState({
            sortColumn: column.key,
            sortOrder: sortOrder,
        }, function () {
            this.getUsageAnanlytics(this.props.selectedReportPeriod);
        });
    },

    getUsageAnalyticsQueryString: function (overrides,selectedReportPeriod) {
        overrides = overrides || {};
        var limit = this.props.pageSize,
            offset = ((this.state.currentPaginationIndex || 1) - 1) * limit,
            selectedReportPeriod = selectedReportPeriod,
            params = {
                fetchCount: limit,
                offset: offset,
                orderBy: this.state.sortColumn || "",
                orderByType: this.state.sortOrder || Skilltron.model.SortOrder.ASC,
                startTime: selectedReportPeriod.startTime.toJSON(),
                endTime: selectedReportPeriod.endTime.toJSON(),
                fetchTotalCount: true,
                timeZoneOffsetInMins: new Date().getTimezoneOffset()
            };

        params = Utils.extend(params, overrides);
        return Skilltron.app.AppHelper.getJoinQueryString(params);
    },

    getUsageAnanlytics: function(selectedReportPeriod){
        var me = this;
        var analyticsData = [];
        var urlWithParams = me.getUsageAnanlyticsUrl(null,selectedReportPeriod);
        this.setState({
            isDataLoading: true,
            enableExportBtn: false
        }, function(){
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
                    reportDetail: "Usage Detailed Summary",
                    reportLevel: 3,
                    pageNo: this.state.currentPaginationIndex || 1
                }
            })
            var startTime = new Date();
            var getUserCountData = new Heuristix.AjaxCaller({
                serviceUrl: urlWithParams,
                headers: [{ name: "Access-Token", value: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken") }],
                callType: Heuristix.AjaxCaller.MethodTypes.GET,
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
                        reportDetail: "Usage Detailed Summary",
                        reportLevel: 3
                    }
                })
                    analyticsData = JSON.parse(data);
                    var totalUserCount = 0;
                    if (analyticsData.length > 0) {
                        totalUserCount = analyticsData[0].totalCount || me.state.totalCount;
                    }
                    me.setState({
                        loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE,
                        isDataLoading: false,
                        rowsData: me.getRowsForTable(analyticsData),
                        totalCount: totalUserCount,
                        columns: me.getColumnsForTable(analyticsData),
                        enableExportBtn: true
                    });
                }
            });
            getUserCountData.submitRequest();
        });
    },

    getRowsForTable: function (allRows) {
        var rowsToAdd = allRows;
        var items = [];
        rowsToAdd.forEach(function (rowData, index) {
            var objectData = {};
            objectData.identifier = index;
            objectData.userFullName = rowData.userFullName;
            objectData.userName = rowData.userName;
            objectData.webcount = rowData.webcount;
            objectData.appcount = rowData.appcount;
            items.push(Object.assign(objectData, rowData));
        });
        return items;
    },


    getColumnsForTable: function (analyticsData = []) {
        var userDefinedFields = this.props.user.organizationalMetaDataFields;
        var isSortalble = !this.props.user.isPIIDataEncrypted();
        var defaultColumns = [
            {
                key: "userName",
                name: S.getLocaleText("admin.common.userName"),
                cls: "user-name-container break-long-text learner-type half-string-column",
                sortable: isSortalble,
                searchable: false,
                filterable: false,
                type: Skilltron.model.ColumnType.STRING
            },
            {
                key: "userFullName",
                name: S.getLocaleText("admin.common.userFullName"),
                cls: "user-full-name-container break-long-text learner-type half-string-column",
                sortable: isSortalble,
                searchable: false,
                filterable: false,
                type: Skilltron.model.ColumnType.STRING,
                renderer: function (data) {
                    return Skilltron.app.AppHelper.toTitleCase(data.userFullName)
                }
            },
            {
                key: "userStatus",
                name: S.getLocaleText("common.userStatus"),
                cls: "break-long-text user-name half-string-column",
                sortable: true,
                type: Skilltron.model.ColumnType.STRING
            },
            {
                key: "timeSpent",
                name: S.getLocaleText("admin.dashboardView.usageAnalytics.usageDetailedSummary.timeSpentColumnHeading"),
                cls: "large-number-column",
                sortable: false,
                searchable: false,
                filterable: false,
                type: Skilltron.model.ColumnType.NUMBER,
                renderer: function (data) {
                    return data.timeSpent === 0 ? '-' : Date.formatToHumanizedText(data.timeSpent * 60);
                }
            },
            {
                key: "lastLoginTime",
                name: S.getLocaleText("admin.dashboardView.usageAnalytics.usageDetailedSummary.lastLoginTimeColumnHeading"),
                cls: "date-column",
                sortable: true,
                searchable: false,
                filterable: false,
                type: Skilltron.model.ColumnType.DATE,
                renderer: function (data) {
                    return moment(data.lastLoginTime).format(Skilltron.app.StaticDataHelper.getReportDateFormat())
                }
            },
            {
                key: "webcount",
                name: S.getLocaleText("admin.dashboardView.usageAnalytics.usageDetailedSummary.webLoginsColumnHeading"),
                cls: "count-container text-center large-number-column",
                sortable: false,
                searchable: false,
                filterable: false,
                type: Skilltron.model.ColumnType.NUMBER,
                renderer: function (data) {
                    return (
                        data.webcount === 0 ? '-' : data.webcount);
                }
            },
            {
                key: "appcount",
                name: S.getLocaleText("admin.dashboardView.usageAnalytics.usageDetailedSummary.appLoginsColumnHeading"),
                cls: "count-container app-login-count-ctr text-center large-number-column",
                sortable: false,
                searchable: false,
                filterable: false,
                type: Skilltron.model.ColumnType.NUMBER,
                renderer: function (data) {
                    return (
                        data.appcount === 0 ? '-' : data.appcount);
                }
            }
        ];
        if (userDefinedFields && userDefinedFields.length > 0 && analyticsData.length> 0) {
            var udfColumns = Skilltron.app.UserDefinedFieldHelper.getUdfs(analyticsData[0], userDefinedFields, false)                            
            defaultColumns = defaultColumns.concat(udfColumns);
        }
        return defaultColumns;
    },

    onExportClick: function () {
        var request = Utils.extend({}), params = Utils.extend({});
        params.isReport = true;
        params.fetchCount = -1;
        params.offset = 0;
        params.orderBy = this.state.sortColumn.split("_") || [];
        params.orderByType = this.state.sortOrder || Skilltron.model.SortOrder.ASC;
        params.startTime = this.props.selectedReportPeriod.startTime.toJSON();
        params.endTime = this.props.selectedReportPeriod.endTime.toJSON();
        params.timeZoneOffsetInMins = new Date().getTimezoneOffset();
        request.urlWithParams = "{0}?{1}".format(Skilltron.app.AppHelper.getAnalyticsMicroServiceAPIUrl("api/analytics/DownloadLoginAnalyticsByUser"),Skilltron.app.AppHelper.getJoinQueryString(params));
        request.bodyParams = {"workSheetName":S.getLocaleText("admin.dashboardView.usageAnalytics.usageDetailedSummary.workSheetName"), "fileName": "{0}-{1}.xlsx".format("UsersLoginReport", Skilltron.app.SimpleFileHelper.getTimestampForFileExport())};
        var logData = {
            logSender: "Admin Dashboard",
            reportDetail: "Usage Detailed Summary",
            reportLevel: 3
        }
        this.getExcelExport(request, true, logData, this.props.user);
    },

    backToUsageAnalyticsLevel1: function () {
        this.changeViewType(Skilltron.model.AppViewTypes.AdminDashboardViewTypes.USAGE_SUMMARY);
    },

    changeViewType: function (viewMode) {
        Skilltron.app.AppHelper.navigateToUrl("/admin/{0}/{1}".format(Skilltron.model.AppViewTypes.AdminViewTypes.DASHBOARD,viewMode));
    }

});
