Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.admin");

SkilltronUI.view.admin.TimeSpentReportAnalyticsViewer = React.createClass({
    mixins: [SkilltronUI.mixin.admin.CompletionDataExportHelperMixin, SkilltronUI.mixin.ProgressExportMixinForMicroService],

    propTypes: {
        ctrCls: React.PropTypes.string,
        user: React.PropTypes.object,
        analyticsUrl: React.PropTypes.string,
        downloadAnalyticsUrl: React.PropTypes.string,
        toFetchDetailedAnalytics: React.PropTypes.bool,
        providers: React.PropTypes.array
    },

    getDefaultProps: function () {
        return {
            ctrCls: "",
            analyticsUrl: "",
            downloadAnalyticsUrl: "",
            toFetchDetailedAnalytics: false
        };
    },

    getInitialState: function () {
        var defaultSelectedTimePeriod = {
            fromTimePeriod: moment().subtract(30, 'days'),
            toTimePeriod: moment()
        };
        var userFilteredValues = Skilltron.activity.model.CompletionFunnelsDrilldownModel.getUserFilteredValues(defaultSelectedTimePeriod, []);
        return {
            udfAnalyticsData: {UDFselected: "", UDFvalueSelected: "", userName: ""},
            userSelectedValues: [],
            userFilteredValues: userFilteredValues,
            isFetchedDataEmpty: false,
            isFilterChanged: false,
            isDataLoading: false,
            reportData: [],
            isFilterCleared: false
        };
    },

    triggerFilter: function (selections, udfSelectedValues) {
        var userSelectedValues = this.state.isFilterCleared ? [] : Skilltron.app.AppHelper.getFilterValues(selections);
        var userFilteredValues = Skilltron.activity.model.CompletionFunnelsDrilldownModel.getUserFilteredValues(selections, udfSelectedValues);
        this.setState({
            isDataLoading: true,
            userSelectedValues: userSelectedValues,
            userFilteredValues: userFilteredValues,
            isFilterCleared: false
        })
    },

    reportDataFetch: function (fetchedReport, isEmpty) {
        this.setState({
            reportData: fetchedReport,
            isFetchedDataEmpty: isEmpty
        })
    },

    renderDefaultFilter: function () {
        var additionalUserFilters = [{
            type: "list",
            key: "userStatus",
            label: S.getLocaleText("widgets.userSelectionWidget.userStatus"),
            multiSelect: false,
            options: Skilltron.model.User.getUserStatusOptions(true) // Including Guest users
        }];
        if (this.props.toFetchDetailedAnalytics) {
            additionalUserFilters = additionalUserFilters.concat([
                {
                    type: "list",
                    key: "moduleType",
                    label: S.getLocaleText("common.Analytics.moduleType"),
                    multiSelect: false,
                    options: Skilltron.model.skill.SkillModule.getModuleTypeOptionsForReporting(this.props.user.isArtifactSearchEnabled())
                },
                {
                    type: "list",
                    key: "activityType",
                    label: S.getLocaleText("common.Analytics.activityType"),
                    multiSelect: false,
                    options: Skilltron.model.Activity.getActivityTypeOptionsForReporting(this.props.user.isGo1Enabled())
                },
                {
                    type: "list",
                    key: "provider",
                    label: S.getLocaleText("common.Analytics.provider"),
                    multiSelect: false,
                    options: this.props.providers
                        .filter(function (provider) {
                            return provider.partnerId < 50000 || provider.partnerId >= 60000
                        })
                        .map(function (provider) {
                            return {
                                label: provider.partnerName,
                                value: provider.partnerId
                            };
                        })
                }
            ])
        }
        return <SkilltronUI.util.UserSearchFilter key={"completion-ration-by-user-defined-drilldown"}
                                                  isSearchInProgress={this.state.isDataLoading}
                                                  onSearch={this.triggerFilter}
                                                  onClearSearch={this.clearSearch}
                                                  additionalUserFilters={additionalUserFilters}
                                                  searchFilterLabel={S.getLocaleText("analyticsView.completionRatioAnalytics.filterSearchLabel")}
                                                  isFilterChanged={this.state.isFilterChanged}
                                                  userFilteredValues={this.state.userFilteredValues}
                                                  isSearchFilterAsButton={true}
                                                  isTimePeriodFilterAllowed={true}
                                                  toIncludeTimeSelection={false}
                                                  toolTipText={{
                                                      header: S.getLocaleText("timeSpentAnalytics.tooltipHeader"),
                                                      msgText: S.getLocaleText("timeSpentAnalytics.tooltipText")
                                                  }}
                                                  user={this.props.user}/>;
    },

    clearSearch: function () {
        var userFilteredValues = this.state.userFilteredValues;
        userFilteredValues.timePeriodValues.toTimePeriod = new Date(moment()).toISOString();
        userFilteredValues.timePeriodValues.fromTimePeriod = new Date(moment().subtract(30, 'days')).toISOString();
        this.setState({
            userFilteredValues: userFilteredValues,
            isFilterCleared: true,
            isFilterChanged: true
        })
    },

    getAnalyticsColumns: function () {
        var isSortalble = !this.props.user.isPIIDataEncrypted();
        var columns = [{
            key: "userName",
            name: S.getLocaleText("common.Analytics.userName"),
            cls: "break-long-text half-string-column",
            sortable: isSortalble,
            type: Skilltron.model.ColumnType.STRING,
            renderer: function(data) {
                return Skilltron.app.AppHelper.toTitleCase(data.userName)
            }
        },
            {
                key: "userId",
                name: S.getLocaleText("common.Analytics.userId"),
                cls: "break-long-text half-string-column",
                sortable: isSortalble,
                type: Skilltron.model.ColumnType.STRING
            },
            {
                key: "userStatus",
                name: S.getLocaleText("common.Analytics.userStatus"),
                cls: "text-ellipsis username-field half-string-column",
                sortable: true,
                searchable: false,
                filterable: false,
                type: Skilltron.model.ColumnType.STRING
            },
            {
                key: "email",
                name: S.getLocaleText("common.Analytics.email"),
                cls: "raw-column-data half-string-column break-long-text",
                sortable: isSortalble,
                searchable: true,
                filterable: false
            }
        ];
        if (!this.props.toFetchDetailedAnalytics) {
            columns = columns.concat([
                {
                    key: "totalTimeSpent",
                    name: S.getLocaleText("common.Analytics.totalTimeSpent"),
                    cls: "break-long-text half-string-column",
                    sortable: false,
                    type: Skilltron.model.ColumnType.NUMBER
                },
                {
                    key: "timeSpentSP",
                    name: S.getLocaleText("common.Analytics.timeSpentSP"),
                    cls: "break-long-text large-number-column",
                    sortable: false,
                    type: Skilltron.model.ColumnType.NUMBER
                },
                {
                    key: "timeSpentMooc",
                    name: S.getLocaleText("common.Analytics.timeSpentMooc"),
                    cls: "break-long-text large-number-column",
                    sortable: false,
                    type: Skilltron.model.ColumnType.NUMBER
                },
                {
                    key: "timeSpentILTPrePostReads",
                    name: S.getLocaleText("common.Analytics.timeSpentILTPrePostReads"),
                    cls: "break-long-text large-number-column",
                    sortable: false,
                    type: Skilltron.model.ColumnType.NUMBER
                },
                {
                    key: "timeSpentPhysicalILT",
                    name: S.getLocaleText("common.Analytics.timeSpentILTPhysical"),
                    cls: "break-long-text large-number-column",
                    sortable: false,
                    type: Skilltron.model.ColumnType.NUMBER
                },
                {
                    key: "timeSpentVirtualILT",
                    name: S.getLocaleText("common.Analytics.timeSpentILTVirtual"),
                    cls: "break-long-text large-number-column",
                    sortable: false,
                    type: Skilltron.model.ColumnType.NUMBER
                },
                {
                    key: "timeSpentLive",
                    name: S.getLocaleText("common.Analytics.timeSpentLive"),
                    cls: "break-long-text large-number-column",
                    sortable: false,
                    type: Skilltron.model.ColumnType.NUMBER
                }
            ]);
            if (this.props.user.isGo1Enabled()) {
                columns = columns.concat([
                    {
                        key: "timeSpentGo1",
                        name: S.getLocaleText("common.Analytics.timeSpentGo1"),
                        cls: "break-long-text large-number-column",
                        sortable: false,
                        type: Skilltron.model.ColumnType.NUMBER
                    }
                ]);
            }
            if (this.props.user.isArtifactSearchEnabled()) {
                columns = columns.concat([
                    {
                        key: "timeSpentArtifacts",
                        name: S.getLocaleText("common.Analytics.timeSpentArtifacts"),
                        cls: "break-long-text large-number-column",
                        sortable: false,
                        type: Skilltron.model.ColumnType.NUMBER
                    }
                ]);
            }
        } else {
            columns = columns.concat([
                {
                    key: "moduleName",
                    name: S.getLocaleText("common.Analytics.moduleName"),
                    cls: "break-long-text half-string-column",
                    sortable: false,
                    type: Skilltron.model.ColumnType.STRING
                },
                {
                    key: "moduleType",
                    name: S.getLocaleText("common.Analytics.moduleType"),
                    cls: "break-long-text half-string-column",
                    sortable: false,
                    type: Skilltron.model.ColumnType.STRING
                },
                {
                    key: "provider",
                    name: S.getLocaleText("common.Analytics.provider"),
                    cls: "break-long-text half-string-column",
                    sortable: false,
                    type: Skilltron.model.ColumnType.STRING
                },
                {
                    key: "activityName",
                    name: S.getLocaleText("common.Analytics.activityName"),
                    cls: "break-long-text half-string-column",
                    sortable: false,
                    type: Skilltron.model.ColumnType.STRING
                },
                {
                    key: "activityType",
                    name: S.getLocaleText("common.Analytics.activityType"),
                    cls: "break-long-text half-string-column",
                    sortable: false,
                    type: Skilltron.model.ColumnType.STRING
                },
                {
                    key: "activityStatus",
                    name: S.getLocaleText("common.Analytics.activityStatus"),
                    cls: "break-long-text half-string-column",
                    sortable: false,
                    type: Skilltron.model.ColumnType.STRING
                },
                {
                    key: "duration",
                    name: S.getLocaleText("common.Analytics.duration"),
                    cls: "break-long-text half-string-column",
                    sortable: false,
                    type: Skilltron.model.ColumnType.NUMBER
                },
                {
                    key: "timeSpent",
                    name: S.getLocaleText("common.Analytics.totalTimeSpent"),
                    cls: "break-long-text half-string-column",
                    sortable: false,
                    type: Skilltron.model.ColumnType.NUMBER,
                    renderer: function (data) {
                        return data.timeSpent < 1 && data.timeSpent > 0 ? S.getLocaleText("common.Analytics.lessThan1MinLbl") : data.timeSpent
                    }
                },
                {
                    key: "enrolledOn",
                    name: S.getLocaleText("common.Analytics.enrolledOn"),
                    cls: "break-long-text half-string-column",
                    sortable: false,
                    type: Skilltron.model.ColumnType.DATE_TIME,
                    renderer: function (data) {
                        if (data["enrolledOn"] && data["enrolledOn"] !== "-") {
                            return moment(data["enrolledOn"]).format("MMM Do, YYYY [at] H:mm");
                        } else {
                            return "-";
                        }
                    }
                },
                {
                    key: "completedOn",
                    name: S.getLocaleText("common.Analytics.completedOn"),
                    cls: "break-long-text half-string-column",
                    sortable: false,
                    type: Skilltron.model.ColumnType.DATE_TIME,
                    renderer: function (data) {
                        if (data["completedOn"] && data["completedOn"] !== "-") {
                            return moment(data["completedOn"]).format("MMM Do, YYYY [at] H:mm");
                        } else {
                            return "-";
                        }
                    }
                },
                {
                    key: "language",
                    name: S.getLocaleText("common.Analytics.language"),
                    cls: "break-long-text half-string-column",
                    sortable: false,
                    type: Skilltron.model.ColumnType.STRING
                }
            ]);
        }

        if (this.state.reportData?.length > 0) {
            const udfColumns = Skilltron.app.UserDefinedFieldHelper.getUdfs(this.state.reportData[0], this.props.user.organizationalMetaDataFields, false)
            columns = columns.concat(udfColumns)
        }

        return columns;
    },

    render: function () {
        var isTimeFilterExists = this.state.userSelectedValues.find(function (value) {
            return value.hasOwnProperty("fromTimePeriod") || value.hasOwnProperty("toTimePeriod")
        });
        var queryParam = {
            fetchCount: 25,
            offset: ((this.state.currentPaginationIndex || 1) - 1) * 25,
            includeTotalCount: true,
            timezoneOffsetInMins: new Date().getTimezoneOffset()
        };
        if (!isTimeFilterExists) { // default
            queryParam.fromTimePeriod = new Date(moment().subtract(30, 'days')).toISOString();
            queryParam.toTimePeriod = new Date(moment()).toISOString();
        }
        var defaultView = <SkilltronUI.util.ReportWidget
            queryParams={queryParam}
            user={this.props.user}
            supportLog={true}
            logData={{
                logSender: "Time Spent Report",
                reportLevel: this.props.toFetchDetailedAnalytics ? "Time Spent Detailed Report" : "Time Spent Summary Report",
                reportPage: 1
            }}
            userSelectedValues={this.state.userSelectedValues}
            isSearchFilterAsButton={true}
            analyticsColumns={this.getAnalyticsColumns()}
            onReportDataFetch={this.reportDataFetch}
            url={this.props.analyticsUrl}/>

        return (
            <div
                className={"completionFunnel-view completion-ration-by-udfs-ctr report-analytics-view {0}".format(this.props.toFetchDetailedAnalytics ? "detailed-analytics" : "")}>
                <div
                    className={"completion-funnel completion-analytics completion-ratio-by-udf"}>

                    <div
                        className="funnel-drilldown-view completion-ratio-by-udf-table-ctr completion-ratio-analytics-by-programs completion-analytics">
                        <div className={"batch-analytics-title-ctr heading-ctr completion-analytics-view"}>

                            <div className="multi-buttons-ctr right-btn">
                                {this.renderDefaultFilter()}
                                <AppButton
                                    buttonLabel={S.getLocaleText("common.exportToExcel")}
                                    tooltipText={S.getLocaleText("common.exportToExcel")}
                                    buttonCls="session-analytics-export-btn "
                                    disabled={this.state.isDownloading || this.state.isFetchedDataEmpty}
                                    clickHandler={this.exportExcel.bind(null, false)}
                                    buttonIconCls="icon-download"
                                />
                            </div>
                        </div>
                        {defaultView}
                    </div>

                </div>
            </div>
        );
    },

    exportExcel: function () {
        var request = Utils.extend({}), params = Utils.extend({}), summary = {};
        var exportTitle = this.props.toFetchDetailedAnalytics ? S.getLocaleText("timeSpentAnalytics.export.detailsReportTitle") : S.getLocaleText("timeSpentAnalytics.export.summaryReportTitle");
        var fileName = this.props.toFetchDetailedAnalytics ? "time-spent-details" : "time-spent-summary";
        var logData = {
            logSender: "Time Spent Report",
            reportLevel: this.props.toFetchDetailedAnalytics ? "Time Spent Detailed Report" : "Time Spent Summary Report",
            reportPage: 1
        };
        summary[exportTitle] = "";
        params.fetchUdfDetails = true;
        params.fetchCompletionDetails = true;
        params.isReport = true;
        params.timeZoneOffsetInMins = new Date().getTimezoneOffset();
        request.urlWithParams = "{0}?{1}".format(this.props.downloadAnalyticsUrl, Skilltron.activity.model.CompletionFunnelsDrilldownModel.getModuleAnalyticsQueryString(params, this.state.userSelectedValues));
        request.bodyParams = {
            "workSheetName": S.getLocaleText("timeSpentAnalytics.export.workSheetName"),
            "fileName": "{0}-{1}.xlsx".format(fileName, Skilltron.app.SimpleFileHelper.getTimestampForFileExport()),
            "summary": summary
        };
        this.getExcelExport(request, true, logData, this.props.user);
    }

});
