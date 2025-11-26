Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.admin");

SkilltronUI.view.admin.ActiveUserSummaryByRoleView = React.createClass({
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
            sortOrder: Skilltron.model.SortOrder.ASC
        };
    },

    componentDidMount: function () {
        this.getActiveUsageAnalytics(this.props.selectedReportPeriod);
    },

    showEmptyData: Utils.emptyFn,

    handlePageIndexChange: function (index) {
        if (this.state.isDataLoading) {
            return;
        }
        this.setState({
            currentPaginationIndex: index || 1
        }, function () {
            this.getActiveUsageAnalytics(this.props.selectedReportPeriod);
        });
    },

    showData: function () {
            return (
                <div className={"analytics-widget-container " + this.props.ctrCls + " usage-detailed-summary"}>
                    <SkilltronUI.util.SearchWidgetV2 key="user-usage-analytics"
                                                nonSelectable={true}
                                                title={S.getLocaleText("admin.dashboardView.usageAnalytics.usageDetailedSummary.tableTitle")}
                                                rowsData={this.state.rowsData}
                                                columns={this.getColumnsForTable()}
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
                                    clickHandler={this.exportActiveSummaryReport} buttonIconCls="icon-download"
                                    disabled={this.state.isDownloading || !this.state.enableExportBtn}/>
                        </div>
                    </SkilltronUI.util.SearchWidgetV2>
                </div>
            );
    },

    showFetchingMessage: function () {
        var message = S.getLocaleText("admin.dashboardView.userCountsMetric.fetchingMessage"),
            containerCls = "analytics-widget-container fetching-message " + this.props.ctrCls + " usage-detailed-summary";
        return this.getCenteredMessageDisplay(containerCls, message, true);
    },

    componentWillReceiveProps:function(nextProps) {
        var isFromTimeEqual=nextProps.selectedReportPeriod.fromTime === this.props.selectedReportPeriod.fromTime;
        var isEndTimeEqual=nextProps.selectedReportPeriod.endTime === this.props.selectedReportPeriod.endTime;
        if(!isFromTimeEqual || !isEndTimeEqual){
            this.getActiveUsageAnalytics(nextProps.selectedReportPeriod);
        }
    },

    getActiveUsageAnalyticsUrl: function(overrides,selectedReportPeriod){
        var url = Skilltron.app.AppHelper.getAnalyticsDotNet5MicroServiceAPIUrl("admin/activeUsers");
        return "{0}?{1}".format(url, this.getUsageAnalyticsQueryString(overrides,selectedReportPeriod));
    },

    handleSortChange: function (column, sortOrder) {
        var me = this;
        this.setState({
            sortColumn: column.key,
            sortOrder: sortOrder,
        }, function () {
            me.getActiveUsageAnalytics(this.props.selectedReportPeriod);
        });
    },

    getUsageAnalyticsQueryString: function (overrides,selectedReportPeriod) {
        overrides = overrides || {};
        var limit = this.props.pageSize,
            offset = ((this.state.currentPaginationIndex || 1) - 1) * limit,
            selectedReportPeriod = selectedReportPeriod,
            params = {
                limit: limit,
                offset: offset,
                sortBy: this.state.sortColumn || "",
                order: this.state.sortOrder || Skilltron.model.SortOrder.ASC,
                startTime: selectedReportPeriod.startTime.toJSON(),
                endTime: selectedReportPeriod.endTime.toJSON()
            };

        params = Utils.extend(params, overrides);
        var queryString = Object
            .keys(params)
            .reduce(function (r, k) {
                if (typeof params[k] !== "undefined") {
                    r.push("{0}={1}".format(k, params[k]))
                }
                return r;
            }, [])
            .join('&');
        return queryString;
    },

    getActiveUsageAnalytics: function(selectedReportPeriod){
        var me = this;
        var analyticsData = [];
        var urlWithParams = me.getActiveUsageAnalyticsUrl(null,selectedReportPeriod);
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
                    reportDetail: "Active User Summary",
                    reportLevel: 2,
                    pageNo: me.state.currentPaginationIndex || 1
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
                            reportDetail: "Active User Summary",
                            reportLevel: 2,
                            pageNo: me.state.currentPaginationIndex || 1
                        }
                    })
                    analyticsData = JSON.parse(data);
                    me.setState({
                        loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE,
                        isDataLoading: false,
                        rowsData: me.getRowsForTable(analyticsData.result.items),
                        totalCount: analyticsData.result.totalCount,
                        enableExportBtn:true
                    });
                }
            });
            getUserCountData.submitRequest();
        });
    },

    exportActiveSummaryReport: function () {
        var request = Utils.extend({});
        request.summary ={};
        request.timezoneOffsetInMins = new Date().getTimezoneOffset();
        var workSheetName = S.getLocaleText("admin.appLevelRoles.rolesView.workSheetName");
        var fileName = "{0}-{1}.xlsx".format("ActiveUsersWithRoleSummary", Skilltron.app.SimpleFileHelper.getTimestampForFileExport());
        request.excelColumns = this.getExcelColumns();
        request.limit = -1;
        request.offset = 0;
        request.sortBy = this.state.sortColumn.split("_") || [];
        request.order = this.state.sortOrder || Skilltron.model.SortOrder.ASC;
        request.startTime = this.props.selectedReportPeriod.startTime.toJSON();
        request.endTime = this.props.selectedReportPeriod.endTime.toJSON();
        request.bodyParams = {"workSheetName":workSheetName, "fileName": fileName};
        request.urlWithParams = "{0}?{1}".format(Skilltron.app.AppHelper.getAnalyticsDotNet5MicroServiceAPIUrl("admin/activeUsers/report"), this.getUsageAnalyticsQueryString(null,this.props.selectedReportPeriod));
        var logData = {
            logSender: "Admin Dashboard",
            reportDetail: "Active User Summary",
            reportLevel: 2
        }
        this.getExcelExport(request, true, logData, this.props.user);
    },

    getExcelColumns: function () {
        var excelColumns = [
            {
                fieldName:"roleName",
                fieldDisplayName:S.getLocaleText("admin.appLevelRoles.rolesView.roleNameColumnHeading"),
            },
            {
                fieldName: "userName",
                fieldDisplayName: S.getLocaleText("common.userName")
            },
            {
                fieldName: "userFullName",
                fieldDisplayName: S.getLocaleText("common.userFullName")
            },
            {
                fieldName: "userStatus",
                fieldDisplayName: S.getLocaleText("common.userStatus")
            },
            {
                fieldName: "timeSpent",
                fieldDisplayName: S.getLocaleText("admin.appLevelRoles.rolesView.timeSpentColumnHeading")
            }
        ];
        this.props.user.organizationalMetaDataFields.forEach(function (field) {
            excelColumns.push({
                fieldName: field.fieldName,
                fieldDisplayName: field.fieldName
            });
        });

        return excelColumns;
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


    getColumnsForTable: function () {
        var isSortalble = !this.props.user.isPIIDataEncrypted();

        const {organizationalMetaDataFields=[]}= this.props.user;
        var defaultColumns = [
            {
                key:"roleName",
                name:S.getLocaleText("admin.appLevelRoles.rolesView.roleNameColumnHeading"),
                cls: "user-name-container break-long-text learner-type half-string-column",
                sortable: isSortalble,
                searchable: false,
                filterable: false,
                type: Skilltron.model.ColumnType.STRING
            },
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
                name: S.getLocaleText("admin.appLevelRoles.rolesView.timeSpentColumnHeading"),
                cls: "large-number-column",
                sortable: true,
                searchable: false,
                filterable: false,
                type: Skilltron.model.ColumnType.NUMBER,
                renderer: function (data) {
                    return data.timeSpent === 0 ? '-' : Date.formatToHumanizedText(data.timeSpent * 60);
                }
            }
        ];
        if (this.state.rowsData.length > 0 && organizationalMetaDataFields.length>0) {
            const udfColumns = Skilltron.app.UserDefinedFieldHelper.getUdfs(this.state.rowsData[0], organizationalMetaDataFields, true, "added-columns-container")
            defaultColumns = defaultColumns.concat(udfColumns)
        }
        return defaultColumns;
    },


    backToUsageAnalyticsLevel1: function () {
        Skilltron.app.AppHelper.navigateToUrl("/admin/{0}/{1}".format(Skilltron.model.AppViewTypes.AdminViewTypes.DASHBOARD,Skilltron.model.AppViewTypes.AdminDashboardViewTypes.DEFAULT));
    }


});
