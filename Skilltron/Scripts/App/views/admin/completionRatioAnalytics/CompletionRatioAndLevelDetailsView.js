import DisprzPrimaryButton from "../../../components/disprz-components/Button/DisprzPrimaryButton";
import DisprzDialogBox from "../../../components/disprz-components/DialogBox/DisprzDialogBox";
import TrainerNavigationHelper from "../../../helpers/Trainer/TrainerNavigationHelper";

Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.admin");

SkilltronUI.view.admin.CompletionRatioAndLevelDetailsView = React.createClass({
    mixins: [SkilltronUI.mixin.DataFetchAndDisplayMixin, SkilltronUI.mixin.admin.CompletionDataExportHelperMixin, SkilltronUI.mixin.ProgressExportMixinForMicroService],

    propTypes: {
        ctrCls: React.PropTypes.string,
        user: React.PropTypes.object,
        userDefinedFields: React.PropTypes.array
    },

    getDefaultProps: function () {
        return {
            ctrCls: ""
        };
    },

    getInitialState: function () {
        var userCombinedSelectedValues = Skilltron.activity.model.CompletionFunnelsDrilldownModel.getInitialCombinedSelectedValues(1);
        const fromTimePeriod = new Date(moment().subtract(90, "d")).toISOString();
        const toTimePeriod = new Date(moment.now()).toISOString();
        return {
            completionRatioData: null,
            completionLevelData: null,
            completionFunnelsData: null,
            moduleTypeOptions: [],
            drillDownForFunnels: true,
            enableExportButton: true,
            isFiltering: false,
            completionFunnelDrilldownData: { moduleName: "", breakdownCategoryName: "" },
            userSelectedValues: [
                {
                    fromTimePeriod: fromTimePeriod
                },
                {
                    toTimePeriod: toTimePeriod
                },
                {
                    moduleTypeValue: 0
                }
            ],
            userFilteredValues: {
                timePeriodValues: {
                    fromTimePeriod: fromTimePeriod,
                    toTimePeriod: toTimePeriod
                },
                moduleTypeValue: 0
            },
            userCombinedSelectedValues: userCombinedSelectedValues,
            isFilterChanged: true,
            isFetchedDataEmpty: false,
            canShowData: true,
            showUdfSelectorPopup: false,
            preferredExportUdfFields: [],
            udfOptions: [],
            exportState: {}
        };
    },

    componentDidMount: function () {
        this.getPreferredExportUdfFields();
        const udfOptions = this.props.user.organizationalMetaDataFields?.map(x => ({
            id: x.fieldId,
            label: x.fieldName
        })) ?? [];
        this.setState({
            udfOptions: udfOptions
        });
        this.getCompletionFunnelData();
    },

    getPreferredExportUdfFields: function() {
        var me = this;
        var getPreferredExportUdfFieldsOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getAnalyticsDotNet5MicroServiceAPIUrl("users/preferred-export-udf-fields"),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            headers: [{ name: "Access-Token", value: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken") }],
            callback: function (response) {
                me.setState({
                    preferredExportUdfFields: JSON.parse(response)
                });
            }
        });
        getPreferredExportUdfFieldsOperation.submitRequest();
    },

    getCompletionFunnelData: function (isFunnelViewFilter) {
        var me = this;
        var me = this,params={};
        params.includeInActiveUsers = true;
        params.showMoocAggregators = true;
        this.setState({
            loadingState: isFunnelViewFilter ? SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE : SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING,
            isFiltering: !!isFunnelViewFilter
        });
        var userSelectedValues = this.state.userSelectedValues;
        if (this.state.isFilterChanged) {
            userSelectedValues = Skilltron.activity.model.CompletionFunnelsDrilldownModel.getUserSelectedValuesWithTimePeriod(userSelectedValues);
        }
        var urlWithParams = "{0}?{1}".format(Skilltron.app.AppHelper.getAnalyticsMicroServiceAPIUrl("api/analytics/getModuleCompletionAnalytics"), Skilltron.activity.model.CompletionFunnelsDrilldownModel.getModuleAnalyticsQueryString(params, userSelectedValues));
        Logger.logInfo({
            dbPointer: me.props.user.dbPointer,
            logText: "Report loading",
            host: window.location.host,
            level: "INFO",
            logSender: "Completion Ratio Analytics",
            userAgentString: navigator.userAgent,
            userName: me.props.user.userName,
            additionalData: {
                serviceUrl: urlWithParams,
                url: window.location.href,
                reportLevel: "Dashboard",
                reportPage: 1
            }
        })
        var startTime = new Date();
        var getRowData = new Heuristix.AjaxCaller({
            serviceUrl: urlWithParams,
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            headers: [{ name: "Access-Token", value: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken") }],
            suppressEvents: true,
            callback: function (data) {
                var response = JSON.parse(data);
                var endTime = new Date();
                Logger.logInfo({
                    dbPointer: me.props.user.dbPointer,
                    logText: "Report loaded",
                    host: window.location.host,
                    level: "INFO",
                    logSender: "Completion Ratio Analytics",
                    userAgentString: navigator.userAgent,
                    userName: me.props.user.userName,
                    timeTaken: Math.round(((endTime - startTime) / 1000) % 60 * 10) / 10,
                    additionalData: {
                        serviceUrl: urlWithParams,
                        url: window.location.href,
                        reportLevel: "Dashboard",
                        reportPage: 1
                    }
                })
                Object.keys(response.completionLevelSummary).forEach(function (breakdown) {
                    var category = response.completionLevelSummary[breakdown];
                    response.modulesCountByType.forEach(function (moduleInfo) {
                        var moduleInBreakdown = category.find(function (categoryBreakdown) {
                            return (categoryBreakdown.moduleType === moduleInfo.moduleType &&
                                categoryBreakdown.moocPartnerId === moduleInfo.moocPartnerId)
                        });

                        if (!moduleInBreakdown) {
                            category.push({
                                moduleAssignments: 0,
                                moduleType: moduleInfo.moduleType,
                                moocCourseProviderName: moduleInfo.moocCourseProviderName,
                                moocPartnerId: moduleInfo.moocPartnerId,
                                weightedAverage: 0
                            });
                        }
                    });
                }); // just to neutralize the data by adding all modules to category breakdowns in response object

                if (response.availableMoocPartners.length !== 0) {
                    if (Object.keys(response).length > 0) {

                        var moduleAnalyticsData = new Skilltron.activity.model.ModuleCompletionMetricsModel(response);
                        var completionFunnelsData = moduleAnalyticsData.getCompletionLevelBreakdownsByModuleType();
                        var moduleTypeOptions = me.state.moduleTypeOptions.length > 0 
                                ? me.state.moduleTypeOptions : [{
                                    value: 0,
                                    label: S.getLocaleText("common.all")
                                }].concat(completionFunnelsData.columnLabels.map(x => ({
                                    value: "{0}-{1}-{2}".format(x.moduleType, x.moocPartnerId, x.aggregatorId),
                                    label: x.labelName
                                })));
                        me.setState({
                            completionLevelData: moduleAnalyticsData.getCompletionLevelsByModuleType(),
                            completionRatioData: moduleAnalyticsData.getCompletionRatiosByModuleType(),
                            completionFunnelsData: completionFunnelsData,
                            moduleTypeOptions: moduleTypeOptions,
                            loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE,
                            isFiltering: false
                        });

                    } else {
                        me.setState({
                            loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_BUT_EMPTY
                        });
                    }
                } else {
                    me.setState({
                        loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_BUT_EMPTY
                    });
                }
            }
        });
        getRowData.submitRequest();
    },

    getCompletionFunnelDataForMoocAggregator: function (moocAggregatorId, applyUserSelectedFilter, fileDownloadType) {
        if(!moocAggregatorId) {
            if(!this.state.canShowData) {
                var moduleAnalyticsData = new Skilltron.activity.model.ModuleCompletionMetricsModel({
                    "modulesCountByType": [],
                    "completionLevelSummary": {
                        "category1": [],
                        "category2": [],
                        "category3": []
                    },
                    "availableMoocPartners": []
                });
                var completionFunnelsData = moduleAnalyticsData.getCompletionLevelBreakdownsByModuleType();
                this.setState({
                    completionFunnelsData: completionFunnelsData
                });
                
                if(fileDownloadType === 1) {
                    this.exportFunnelDetail();
                } else if(fileDownloadType === 2 || fileDownloadType === 3) {
                    this.setState({showUdfSelectorPopup: true, exportState: {state: "export", meta: { breakdownCategory: this.state.breakdownCategory, moduleType: this.state.moduleType, partnerId: this.state.moocPartnerId ? this.state.moocPartnerId : 0, fileDownloadType: fileDownloadType === 2 ? 2 : 1 }}});
                }
            } else {
                this.getCompletionFunnelData(true);
            }
            return Promise.resolve();
        }
        if(!this.state.canShowData) {
            var moduleAnalyticsData = new Skilltron.activity.model.ModuleCompletionMetricsModel({
                "modulesCountByType": [],
                "completionLevelSummary": {
                    "category1": [],
                    "category2": [],
                    "category3": []
                },
                "availableMoocPartners": []
            });
            if(fileDownloadType === 1) {
                this.exportFunnelDetail(moocAggregatorId);
            } else if(fileDownloadType === 2 || fileDownloadType === 3) {
                this.setState({showUdfSelectorPopup: true, exportState: {state: "export", meta: { breakdownCategory: this.state.breakdownCategory, moduleType: this.state.moduleType, partnerId:  moocAggregatorId ? moocAggregatorId : this.state.moocPartnerId ? this.state.moocPartnerId : 0, fileDownloadType: fileDownloadType === 2 ? 2 : 1 }}});
            }
            return Promise.resolve({
                completionFunnelsData: moduleAnalyticsData.getCompletionLevelBreakdownsByModuleType()
            });
        }

        var me = this,params={};
        params.includeInActiveUsers = true;
        params.moocAggregatorId = moocAggregatorId;
        var userSelectedValues = applyUserSelectedFilter ? this.state.userSelectedValues : [];
        if (this.state.isFilterChanged) {
            userSelectedValues = Skilltron.activity.model.CompletionFunnelsDrilldownModel.getUserSelectedValuesWithTimePeriod(userSelectedValues);
        }
        var urlWithParams = "{0}?{1}".format(Skilltron.app.AppHelper.getAnalyticsMicroServiceAPIUrl("api/analytics/getModuleCompletionAnalytics"), Skilltron.activity.model.CompletionFunnelsDrilldownModel.getModuleAnalyticsQueryString(params, userSelectedValues));
        return new Promise(function(resolve, reject) {
            var getRowData = new Heuristix.AjaxCaller({
                serviceUrl: urlWithParams,
                callType: Heuristix.AjaxCaller.MethodTypes.GET,
                headers: [{ name: "Access-Token", value: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken") }],
                suppressEvents: true,
                callback: function (data) {
                    var response = JSON.parse(data);
                    Object.keys(response.completionLevelSummary).forEach(function (breakdown) {
                        var category = response.completionLevelSummary[breakdown];
                        response.modulesCountByType.forEach(function (moduleInfo) {
                            var moduleInBreakdown = category.find(function (categoryBreakdown) {
                                return (categoryBreakdown.moduleType === moduleInfo.moduleType &&
                                    categoryBreakdown.moocPartnerId === moduleInfo.moocPartnerId)
                            });
    
                            if (!moduleInBreakdown) {
                                category.push({
                                    moduleAssignments: 0,
                                    moduleType: moduleInfo.moduleType,
                                    moocCourseProviderName: moduleInfo.moocCourseProviderName,
                                    moocPartnerId: moduleInfo.moocPartnerId,
                                    weightedAverage: 0
                                });
                            }
                        });
                    });
    
                    var moduleAnalyticsData = new Skilltron.activity.model.ModuleCompletionMetricsModel(response);
                    var completionLevelData = moduleAnalyticsData.getCompletionLevelsByModuleType();
                    var completionRatioData = moduleAnalyticsData.getCompletionRatiosByModuleType();
                    var completionFunnelsData = moduleAnalyticsData.getCompletionLevelBreakdownsByModuleType();
                    var moocAggregatorAnalytics = {
                        completionLevelData: completionLevelData,
                        completionRatioData: completionRatioData,
                        completionFunnelsData: completionFunnelsData
                    };
                    resolve(moocAggregatorAnalytics)
                }
            });
            getRowData.submitRequest();
        });
    },

    showFetchingMessage: function () {
        return <SkilltronUI.util.EmptyDataView displayMsg={S.getLocaleText("analyticsView.completionRatioAnalytics.retrievingCompletionAnalyticsMsg")}
            iconCls="icon-modules" />;
    },

    showEmptyData: function () {
        return (
            <div className="admin-feedback completion-ratio-empty-dashboard">
                <SkilltronUI.util.EmptyDataView
                    displayMsg={S.getLocaleText("analyticsView.completionRatioAnalytics.completionAnalyticsAvailableMsg")}
                    iconCls="icon-feedback"
                    ctrCls={"student-analytics-ctr text-center " + this.props.ctrCls}
                />
            </div>
        );
    },

    showData: function () {
        return (
            <Scrollbars className="text-center tab-analytics-ctr ">
                <div className={"admin-feedback completion-funnels " + this.props.ctrCls}>
                    <div className="completion-funnel-header text-left"> 
                        <div className="completion-ration-alert dashboard">
                            <AppIcon iconCls="icon-alert"/>
                            <div className="completion-ration-alert-text">{this.props.completionRatioLastUpdatedMessage}</div>
                        </div>
                    </div>
                </div>
                {this.renderCompletionFunnels()}
                {
                    this.state.showUdfSelectorPopup && 
                    <SkilltronUI.view.admin.UdfPreferenceSelectorPopup
                        user={this.props.user}
                        isOpen={true}
                        udfOptions={this.state.udfOptions}
                        selectedUdfOptions={this.state.preferredExportUdfFields}
                        onApply={selectedUdfOptions => {
                            this.setState({showUdfSelectorPopup: false, preferredExportUdfFields: selectedUdfOptions}, () => {
                                if(this.state.exportState.state === "export") {
                                    this.exportDrilldownData(this.state.exportState.meta);
                                } else if(this.refs.comletionFunnels.state.exportState.state === "funnel-export"){
                                    this.refs.comletionFunnels.exportExcel(this.refs.comletionFunnels.state.exportState.meta, this.state.preferredExportUdfFields);
                                } else if(this.refs.comletionFunnels.state.exportState.state === "detailed-export") {
                                    this.refs.comletionFunnels.exportDetailedReports(this.refs.comletionFunnels.state.exportState.meta, this.state.preferredExportUdfFields);
                                }
                            });
                        }}
                        onCancel={() =>this.setState({showUdfSelectorPopup: false, exportState: {}})}
                    />
                }
            </Scrollbars>
        );
    },

    assignFilterSelection: function (selections, udfSelectedValues, fileDownloadType, aggregatorId, callBack) {
        this.triggerFilter(selections, udfSelectedValues, fileDownloadType, true, aggregatorId, callBack);
    },

    isDateDiffWithInRange: function(fromTimePeriod, toTimePeriod) {
        const fromDate = moment(fromTimePeriod || moment("1990-01-01")).startOf("day");
        const toDate = moment(toTimePeriod || moment.now()).startOf("day");
        return toDate.diff(fromDate, "days") <= 90;
    },

    triggerFilter: function (selections, udfSelectedValues, fileDownloadType, isFunnelViewFilter, aggregatorId, callBack) {
        var me = this, userSelectedValues = Skilltron.app.AppHelper.getFilterValues(selections);
        var userFilteredValues = Skilltron.activity.model.CompletionFunnelsDrilldownModel.getUserFilteredValues(selections, udfSelectedValues);
        if(fileDownloadType === null && aggregatorId === null) {
            userFilteredValues.moduleTypeValue = 0;
            userSelectedValues[userSelectedValues.findIndex(x => x.moduleTypeValue) > -1 ? userSelectedValues.findIndex(x => x.moduleTypeValue) : userSelectedValues.length] = { moduleTypeValue: 0 };
        }
        var userCombinedSelectedValues = this.state.userCombinedSelectedValues;
        if (this.state.drillDownForFunnels) {
            userCombinedSelectedValues["drillDownForFunnels"] = { "userFilteredValues": JSON.parse(JSON.stringify(userFilteredValues)), "userSelectedValues": JSON.parse(JSON.stringify(userSelectedValues)) };
        }

        const canShowData = this.isDateDiffWithInRange(userFilteredValues?.timePeriodValues?.fromTimePeriod, userFilteredValues?.timePeriodValues?.toTimePeriod);
        var moduleAnalyticsData = new Skilltron.activity.model.ModuleCompletionMetricsModel({
            "modulesCountByType": [],
            "completionLevelSummary": {
                "category1": [],
                "category2": [],
                "category3": []
            },
            "availableMoocPartners": []
        });
        var completionFunnelsData = moduleAnalyticsData.getCompletionLevelBreakdownsByModuleType();
                           
        this.setState({
            isDataLoading: canShowData ? true : false,
            userSelectedValues: userSelectedValues,
            userFilteredValues: userFilteredValues,
            userCombinedSelectedValues: userCombinedSelectedValues,
            isFilterChanged: true,
            canShowData: canShowData,
            completionFunnelsData: !this.state.drillDownForFunnels || canShowData || (aggregatorId > 0) ? this.state.completionFunnelsData : completionFunnelsData
        }, function () {
            if(!canShowData) {
                if(this.state.drillDownForFunnels) {
                    if(callBack) {
                        callBack();
                    } else {
                        this.exportFunnelDetail(aggregatorId);
                    }
                } else {
                    this.setState({showUdfSelectorPopup: true, exportState: {state: "export", meta: { breakdownCategory: this.state.breakdownCategory, moduleType: this.state.moduleType, partnerId: this.state.moocPartnerId ? this.state.moocPartnerId : 0, fileDownloadType: 1 }}});
                }
            } else  {
                if(callBack) {
                    callBack();
                } else if (this.state.drillDownForFunnels) {
                    me.getCompletionFunnelData(isFunnelViewFilter);
                }
            }
        })
    },

    checkFetchedDataEmpty: function (isEmpty) {
        this.setState({
            isFetchedDataEmpty: isEmpty
        })
    },

    showUdfSelectionPopup: function() {
        this.setState({
            showUdfSelectorPopup: true
        });
    },

    renderCompletionFunnels: function () {
        var drillDownView = null, drillDownFilter = null;

        const fromTime = "{0}: {1}".format(S.getLocaleText("common.from"), this.state.userFilteredValues?.timePeriodValues?.fromTimePeriod ? moment(this.state.userFilteredValues?.timePeriodValues?.fromTimePeriod).format("ll") : S.getLocaleText("common.initialDate"));
        const toTime = "{0}: {1}".format(S.getLocaleText("common.to"), moment(this.state.userFilteredValues?.timePeriodValues?.toTimePeriod).format("ll"));
        const timePeriodRenderer = (
            <div className="completion-funnels">
                <div className="completion-funnel-header no-padding">
                    <div className={"completion-analytics-date-wrapper"}>
                        <span className="completion-analytics-summary">{fromTime}</span>
                        <span className="completion-analytics-summary">{toTime}</span>
                    </div>
                </div>
            </div>
        );

        if (!this.state.drillDownForFunnels) {
            drillDownFilter = <SkilltronUI.util.UserSearchFilter key="comp-analytics-user-search-filter"
                isSearchInProgress={this.state.isDataLoading}
                onSearch={this.triggerFilter}
                userFilteredValues={this.state.userFilteredValues}
                isFilterChanged={this.state.isFilterChanged}
                isTimePeriodFilterAllowed={true}
                datePeriodTypeOptions={Skilltron.app.AppHelper.getCompletionDatePeriodType()}
                searchFilterLabel={S.getLocaleText("analyticsView.completionRatioAnalytics.filterSearchLabel")}
                isSearchFilterAsButton={true}
                toIncludeFYFilter={true}
                toIncludeTeamFilter = {true}
                toIncludeUserStatusFilter = {true}
                user={this.props.user} 
                checkShowDownloadReportLabel={(fromTimePeriod, toTimePeriod) => !this.isDateDiffWithInRange(fromTimePeriod, toTimePeriod)}
                toIncludeVersionFilter={this.state.moduleType === Skilltron.model.skill.SkillModule.ModuleTypes.SELFPACED}/>;
            var queryParam = {
                fetchCount: 25,
                offset: ((this.state.currentPaginationIndex || 1) - 1) * 25,
                moduleType: this.state.moduleType,
                fetchTotalCount: true,
                fetchUdfDetails: true,
                fetchModuleSpecificDetails: true,
                includeInActiveUsers: true
            };
            switch (this.state.breakdownCategory) {
                case 1:
                    queryParam.notStarted = true;
                    break;
                case 2:
                    queryParam.inProgress = true;
                    break;
                case 3:
                    queryParam.isComplete = true;
                    break;
            }
            if (this.state.moduleType === Skilltron.model.skill.SkillModule.ModuleTypes.SELFPACED) {
                queryParam.fetchAssesmentDetail = true;
                queryParam.fetchActivityAnalytics = true;
            }
            if (this.state.moocPartnerId) {
                queryParam.partnerId = this.state.moocPartnerId;
            }
            drillDownView = (<SkilltronUI.util.UserDataReport
                queryParams={queryParam}
                isSelfPaced={this.state.moduleType === Skilltron.model.skill.SkillModule.ModuleTypes.SELFPACED}
                url={Skilltron.app.AppHelper.getAnalyticsMicroServiceAPIUrl("api/analytics/getLearnerModuleAnalytics")}
                userSelectedValues={this.state.userSelectedValues}
                onModuleClick={(moduleData, user, openInNewTab)=> TrainerNavigationHelper.navigateToTrainerModuleScreen(moduleData, user, openInNewTab)}
                userDefinedFields={this.props.userDefinedFields}
                onFetchUserModuleCompletions={this.checkFetchedDataEmpty}
                user={this.props.user}
                displayTime={Skilltron.app.AppHelper.includeTimeInDateField(this.props.user.applicationSettings)}
                isPIIDataSortable={!this.props.user.isPIIDataEncrypted()}
                supportLog={true}
                canFetchData={this.state.canShowData}
                logData={{
                    logSender: "Completion Ratio Analytics",
                    reportLevel: "Dashboard",
                    reportPage: 2
                }}
                />)
        }


        return (
            <div className={"completionFunnel-view sticky-tabs-dashboard-view completion-analytics"}>
                <div
                    className={"completion-funnel completion-analytics-view " + (this.state.drillDownForFunnels ? "funnel-view" : "funnel-drilldown")}>
                    <SkilltronUI.view.admin.CompletionFunnels
                        ref="comletionFunnels"
                        columnLabels={this.state.completionFunnelsData.columnLabels}
                        completedColumn={true}
                        percentageBreakupCount={4}
                        ctrCls="funnel-table-ctr"
                        onClick={this.getFunnelDrilldownInfo}
                        onTriggerFilter={this.assignFilterSelection}
                        onExport={this.exportFunnelDetail}
                        user={this.props.user}
                        drillDownForFunnels={this.state.drillDownForFunnels}
                        isFiltering={this.state.isFiltering}
                        userSelectedValues={this.state.userSelectedValues}
                        userFilteredValues={this.state.userFilteredValues}
                        isFilterChanged={this.state.isFilterChanged}
                        onMoocAggregatorExpand={this.getCompletionFunnelDataForMoocAggregator}
                        showExcelDownloadPopup={this.showExportDataPopup}
                        canShowData={this.state.canShowData}
                        moduleTypeOptions={this.state.moduleTypeOptions}
                        preferredExportUdfFields={this.state.preferredExportUdfFields}
                        showUdfSelectionPopup={this.showUdfSelectionPopup}
                        analyticsInfo={this.state.completionFunnelsData.analyticsInfo} />

                    <div className="funnel-drilldown-view">
                        <div className={"batch-analytics-title-ctr"}>
                            <AppIcon iconCls="icon-analytics" />
                            <div className="session-analytics-title">
                                {S.getLocaleText("analyticsView.completionRatioAnalytics.CompletionFunnelsDrilldownHeading").format(this.state.completionFunnelDrilldownData.moduleName, this.state.completionFunnelDrilldownData.breakdownCategoryName)}
                            </div>
                            {timePeriodRenderer}
                            {drillDownFilter}
                            <AppButton
                                buttonLabel={
                                    this.state.isDownloading
                                        ? "common.exporting"
                                        : "common.exportToExcel"
                                }
                                buttonCls="session-analytics-export-btn "
                                disabled={this.state.isDownloading || this.state.isFetchedDataEmpty}
                                clickHandler={() => this.setState({showUdfSelectorPopup: true, exportState: {state: "export", meta: { breakdownCategory: this.state.breakdownCategory, moduleType: this.state.moduleType, partnerId: this.state.moocPartnerId ? this.state.moocPartnerId : 0, fileDownloadType: 1 }}})}
                                buttonIconCls="icon-download"
                            />
                            <AppButton
                                buttonIconCls="icon-close-delete"
                                buttonCls="batch-analytics-close-icon"
                                clickHandler={this.switchFunnelDrilldown}
                            />
                        </div>
                        {drillDownView}
                    </div>

                </div>
            </div>);
    },

    getFunnelDrilldownInfo: function (moduleType, breakdownCategory, cellValue, moocPartnerId, moduleName) {
        if (cellValue !== 0) {
            var moduleTypesAndNames = this.state.completionFunnelsData.columnLabels, breakdownCategoryName;
            if(!moduleName) {
                moduleTypesAndNames.forEach(function (type) {
                    if (moduleType === type.moduleType && moocPartnerId === type.moocPartnerId) {
                        moduleName = type.labelName
                    }
                });
            }

            if (breakdownCategory === 1) {
                breakdownCategoryName = S.getLocaleText("analyticsView.completionRatioAnalytics.notStartedCategoryLabel")
            } else if (breakdownCategory === 2) {
                breakdownCategoryName = S.getLocaleText("analyticsView.completionRatioAnalytics.inProgressCategoryLabel")
            } else if (breakdownCategory === 3) {
                breakdownCategoryName = S.getLocaleText("analyticsView.completionRatioAnalytics.completedLabel")
            }
            var userSelectedValues = Skilltron.activity.model.CompletionFunnelsDrilldownModel.getUserSelectedValuesWithTimePeriod(this.state.userSelectedValues);
            this.setState({
                drillDownForFunnels: false,
                moduleType: moduleType,
                moocPartnerId: moocPartnerId,
                breakdownCategory: breakdownCategory,
                completionFunnelDrilldownData: { moduleName: moduleName, breakdownCategoryName: breakdownCategoryName },
                userSelectedValues: userSelectedValues
            });
        }
    },

    switchFunnelDrilldown: function () {
        var userCombinedSelectedValues = this.state.userCombinedSelectedValues;
        var userSelectedValues = JSON.parse(JSON.stringify(this.state.userSelectedValues));
        var userFilteredValues = JSON.parse(JSON.stringify(this.state.userFilteredValues));
        var userCombinedSelectedValuesDrillDown = userCombinedSelectedValues["drillDownForFunnels"];
        if (userCombinedSelectedValuesDrillDown) {
            userSelectedValues = JSON.parse(JSON.stringify(userCombinedSelectedValuesDrillDown.userSelectedValues));
            userFilteredValues = JSON.parse(JSON.stringify(userCombinedSelectedValuesDrillDown.userFilteredValues));
        }
        const canShowData = this.isDateDiffWithInRange(userFilteredValues?.timePeriodValues?.fromTimePeriod, userFilteredValues?.timePeriodValues?.toTimePeriod);
        var moduleAnalyticsData = new Skilltron.activity.model.ModuleCompletionMetricsModel({
            "modulesCountByType": [],
            "completionLevelSummary": {
                "category1": [],
                "category2": [],
                "category3": []
            },
            "availableMoocPartners": []
        });
        var completionFunnelsData = moduleAnalyticsData.getCompletionLevelBreakdownsByModuleType();
        
        this.setState({
            isDataLoading: canShowData ? true : false,
            drillDownForFunnels: !this.state.drillDownForFunnels,
            isFilterChanged: true,
            userSelectedValues: userSelectedValues,
            userFilteredValues: userFilteredValues,
            canShowData: canShowData,
            completionFunnelsData: canShowData || this.refs.comletionFunnels.state.aggregatorId > 0 ? this.state.completionFunnelsData : completionFunnelsData
        }, function () {
            if(this.refs.comletionFunnels.state.aggregatorId > 0) {
                this.refs.comletionFunnels.toggleMoocAggregator(this.refs.comletionFunnels.state.aggregatorId, -1);
            }
            else if(canShowData) {
                this.getCompletionFunnelData(true);
            }
        });
    },

    showExportDataPopup: function () {
        Skilltron.app.AppHelper.fire("dialogbox:show", {
            ctrCls: "report-hub-dialog-box",
            bodyCtrCls: "dialog-box-body",
            children: (
                <div className="dialog-box-content">
                    <AppIcon iconCls="report-icon-2" isNewIcon={true} />
                    <div className="dialog-title">
                    {S.getLocaleText('analyticsView.exportReportConfirmationPopup.generateReport')}
                    </div>
                    <p className='dialog-box-description'>
                        <span dangerouslySetInnerHTML={{__html: S.getLocaleText('analyticsView.exportReportConfirmationPopup.description')}} />
                    </p>
                    <DisprzPrimaryButton
                        uniqueId={1700115983079}
                        label={S.getLocaleText('analyticsView.exportReportConfirmationPopup.gotoReportHub')}
                        onClick={() => {
                            // params.navigateToAdminLanding && params.navigateToAdminLanding();
                            Skilltron.app.AppHelper.fire("dialogbox:hide");
                            window.open("{0}/#!{1}".format(window.location.origin, "/reportHub"));
                        }}
                    />
                </div>
            ),
            onDismissDialogBox: () => Skilltron.app.AppHelper.fire("dialogbox:hide"),
            isDismissable: true,
            canShowHeaderCloseButton: true,
        });
    },
    
    exportDrilldownData: function (data) {
        this.showExportDataPopup();
        this.setState({exportState: {}});

        var key = "", fileSuffix = "";
        var status = "";
        var request = Utils.extend({}), params = Utils.extend({});
        params.fetchUdfDetails = true;
        params.fetchAssesmentDetail = true;
        params.fetchModuleSpecificDetails = true;
        params.excludeTimeSpentColumn = true;
        params.fetchManagerDetails = true;
        params.isReport = true;
        params.includeInActiveUsers = true;
        params.timeZoneOffsetInMins = new Date().getTimezoneOffset();
        params.preferredExportUdfFields = JSON.stringify(this.state.preferredExportUdfFields || []);

        const moduleTypeValue = this.state.userSelectedValues.find(x => !!x.moduleTypeValue)?.moduleTypeValue;
        if (moduleTypeValue) {
            data.moduleType = parseInt(moduleTypeValue.split("-")[0]);

            const partnerId = parseInt(moduleTypeValue.split("-")[1]);
            if(partnerId > 0) {
                data.partnerId = partnerId;
            }
        }


        var reportName = S.getLocaleText("analyticsView.completionRatioAnalytics.excelReport.completionRatioAudienceReportName");
        var statusName = "";

        if (data.moduleType) {
            params.moduleType = data.moduleType
        }
        params.moduleType = params.moduleType ?? 0;
        if (data.partnerId && data.partnerId > 0) {
            params.partnerId = data.partnerId
        }
        params.partnerId = params.partnerId ?? 0;
        if (data.breakdownCategory) {
            switch (data.breakdownCategory) {
                case 1:
                    params.notStarted = true;
                    status = "completed";
                    statusName = S.getLocaleText("common.notstarted");
                    break;
                case 2:
                    params.inProgress = true;
                    status = "inprogress";
                    statusName = S.getLocaleText("common.inprogress");
                    break;
                case 3:
                    params.isComplete = true;
                    status = "completed";
                    statusName = S.getLocaleText("common.completed");
                    break;
            }

            if(this.state.completionFunnelDrilldownData.moduleName) {
                reportName = S.getLocaleText("analyticsView.completionRatioAnalytics.excelReport.completionRatioAudienceProgressReportName").format(statusName, this.state.completionFunnelDrilldownData.moduleName);
            }
        }
        switch (data.moduleType) {
            case Skilltron.model.skill.SkillModule.ModuleTypes.SELFPACED:
                key = S.getLocaleText("analyticsView.completionRatioAnalytics.excelReport.completionReportForSelfPacedModules");
                fileSuffix = Skilltron.app.TerminologyHelper.curateTerms("{term_selfpaced_module_n}") + " " + status;
                break;
            case Skilltron.model.skill.SkillModule.ModuleTypes.LIVE:
                key = S.getLocaleText("analyticsView.completionRatioAnalytics.excelReport.completionReportForLiveModules");
                fileSuffix = Skilltron.app.TerminologyHelper.curateTerms("{term_live_module_n}") + " " + status;
                break;
            case Skilltron.model.skill.SkillModule.ModuleTypes.MOOC:
                key = S.getLocaleText("analyticsView.completionRatioAnalytics.excelReport.completionReportForMoocModules");
                fileSuffix = Skilltron.app.TerminologyHelper.curateTerms("{term_mooc_module_n}") + " " + status;
                break;
            case Skilltron.model.skill.SkillModule.ModuleTypes.CLASSROOM:
                key = S.getLocaleText("analyticsView.completionRatioAnalytics.excelReport.completionReportForClassRoomModules");
                fileSuffix = Skilltron.app.TerminologyHelper.curateTerms("{term_classroom_module_n}") + " " + status;
                params.fetchIltDetails = true;
                break;
            default:
                key = S.getLocaleText("analyticsView.completionRatioAnalytics.excelReport.completionReportForStatus").format(data.status);
                fileSuffix = data.status ?? S.getLocaleText("common.all");
                break;
        }

        var urlWithParams = "{0}?{1}".format(Skilltron.app.AppHelper.getAnalyticsDotNet5MicroServiceAPIUrl("completions/by-modules/report/export"),Skilltron.activity.model.CompletionFunnelsDrilldownModel.getModuleAnalyticsQueryString(params, this.state.userSelectedValues));

        var exportRequest = new Heuristix.AjaxCaller({
            serviceUrl: urlWithParams,
            suppressEvents: true,
            headers: [{ name: "Access-Token", value: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken") }],
            parameterString: JSON.stringify({
                fileDetail: {
                    fileName: "{0}-{1}.{2}".format("completion-report-{0}".format(fileSuffix.toLowerCase().split(' ').join('_')), Skilltron.app.SimpleFileHelper.getTimestampForFileExport(), (data.fileDownloadType || 1) === 1 ? "xlsx" : "csv"),
                    workSheetName: S.getLocaleText("analyticsView.completionRatioAnalytics.completionRaioWorkSheetName"),
                    fileDownloadType: data.fileDownloadType || 1,
                    reportName: reportName
                },
                udfFilters: this.state.userSelectedValues.filter(x => x.fieldId > 0).map(field => ({
                    "udfFieldId": field.fieldId,
                    "udfFieldLabel": field.fieldName,
                    "udfFieldValues": field.fieldValuesWithNames.map(value => ({
                        "value": value.value,
                        "label": value.label,
                    }))
                }))
            }), 
            callType: Heuristix.AjaxCaller.MethodTypes.POST,
        });
        exportRequest.submitRequest();
    },

    exportFunnelDetail: function (moocAggregatorId) {
        this.showExportDataPopup();

        var params = {}, userSelectedValues = this.state.userSelectedValues;
        params.includeInActiveUsers = true;

        const moduleTypeValue = userSelectedValues.find(x => !!x.moduleTypeValue)?.moduleTypeValue;
        if (moduleTypeValue) {
            params.moduleType = parseInt(moduleTypeValue.split("-")[0]);

            const partnerId = parseInt(moduleTypeValue.split("-")[1]);
            const moocAggregatorId = parseInt(moduleTypeValue.split("-")[2]);
            if(partnerId > 0 && partnerId === moocAggregatorId) {
                params.moocAggregatorId = moocAggregatorId;
            } else {
                params.partnerId = partnerId;
            }
        }

        if(moocAggregatorId > 0) {
            params.moocAggregatorId = moocAggregatorId;
        } else {
            params.showMoocAggregators = true;
        }
        params.isReport = true;
        if (this.state.isFilterChanged) {
            userSelectedValues = Skilltron.activity.model.CompletionFunnelsDrilldownModel.getUserSelectedValuesWithTimePeriod(userSelectedValues);
        }
        var urlWithParams = "{0}?{1}".format(Skilltron.app.AppHelper.getAnalyticsDotNet5MicroServiceAPIUrl("v1/completions/module-types/report/export"), Skilltron.activity.model.CompletionFunnelsDrilldownModel.getModuleAnalyticsQueryString(params, userSelectedValues));

        var exportRequest = new Heuristix.AjaxCaller({
            serviceUrl: urlWithParams,
            suppressEvents: true,
            headers: [{ name: "Access-Token", value: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken") }],
            parameterString: JSON.stringify({
                fileDetail: {
                    fileName: "CompletionFunnelData-{0}.xlsx".format(Skilltron.app.SimpleFileHelper.getTimestampForFileExport()),
                    workSheetName: S.getLocaleText("analyticsView.completionRatioAnalytics.funnelDataWorkSheetName"),
                    fileDownloadType: 1,
                    reportName: "Completion funnel report"
                },
                udfFilters: this.state.userSelectedValues.filter(x => x.fieldId > 0).map(field => ({
                    "udfFieldId": field.fieldId,
                    "udfFieldLabel": field.fieldName,
                    "udfFieldValues": field.fieldValuesWithNames.map(value => ({
                        "value": value.value,
                        "label": value.label,
                    }))
                }))
            }), 
            callType: Heuristix.AjaxCaller.MethodTypes.POST,
        });
        exportRequest.submitRequest();
    }

});
