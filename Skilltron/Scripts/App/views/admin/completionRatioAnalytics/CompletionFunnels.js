Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.admin");

SkilltronUI.view.admin.CompletionFunnels = React.createClass({
    mixins: [SkilltronUI.mixin.ProgressExportMixinForMicroService],
    propTypes: {
        onClick: React.PropTypes.func,
        onTriggerFilter: React.PropTypes.func,
        analyticsInfo: React.PropTypes.object,
        percentageBreakupCount: React.PropTypes.number,
        completedColumn: React.PropTypes.bool,
        columnLabels: React.PropTypes.array,
        userSelectedValues: React.PropTypes.array,
        userFilteredValues: React.PropTypes.object,
        ctrCls: React.PropTypes.string,
        onExport: React.PropTypes.func,
        showExportButton: React.PropTypes.bool,
        isFilterChanged: React.PropTypes.bool,
        drillDownForFunnels: React.PropTypes.bool,
        onMoocAggregatorExpand: React.PropTypes.func,
        showExcelDownloadPopup: React.PropTypes.func,
        canShowData: React.PropTypes.bool,
        preferredExportUdfFields: React.PropTypes.array,
        showUdfSelectionPopup: React.PropTypes.func,
    },

    getInitialState: function () {
        var analyticsInfo = this.getAnalyticsInfo();
        return {
            analyticsInfo: analyticsInfo,
            moduleTypeOptions: this.props.moduleTypeOptions,
            isFiltering: false,
            userSelectedValues: [],
            isFetchedDataEmpty: this.checkFetchedDataEmpty(analyticsInfo),
            isFilterChanged: false,
            showExportOptions: false,
            aggregatorId: null,
            analyticsInfoForAggregator: [],
            moduleTypeOptionsForAggregator: [],
            completionFunnelsDataForAggregator: {},
            exportState: {},
        };
    },

    checkFetchedDataEmpty: function (analyticsInfo) {
        var fetchedAnalyticsData = analyticsInfo.filter(function(cell){
            return cell.cellFullValue !== 0
        });
        return fetchedAnalyticsData.length === 0;
    },

    componentDidMount: function () {
        this.setState({
            userSelectedValues: this.props.userSelectedValues,
        });
    },

    componentWillReceiveProps: function (nextProps) {
        if(nextProps && nextProps.analyticsInfo && nextProps.drillDownForFunnels) {
            var analyticsInfo = this.getAnalyticsInfo(nextProps);
            this.setState({
                isFiltering: nextProps.isFiltering,
                analyticsInfo: analyticsInfo,
                moduleTypeOptions: nextProps.moduleTypeOptions,
                userSelectedValues: nextProps.userSelectedValues,
                isFilterChanged: nextProps.isFilterChanged,
                isFetchedDataEmpty: this.checkFetchedDataEmpty(this.state.aggregatorId > 0 ? this.state.analyticsInfoForAggregator : analyticsInfo),
            })
        }
    },

    getAnalyticsInfo: function (nextProps) {
        var analyticsInfo = [];
        var columnLabels = nextProps ? nextProps.columnLabels : this.props.columnLabels;
        var completionFunnelData = nextProps ? nextProps.analyticsInfo : this.props.analyticsInfo;
        for(var i = 0; i < columnLabels.length; i++){
            analyticsInfo.push({})
        }
        analyticsInfo.forEach(function (data, index) {
            var cellFullValue, notStarted, inProgress, completed, notStartedParam1, notStartedParam2, notStartedParam3, notStartedMoocPartnerId,
                inProgressParam1, inProgressParam2, inProgressParam3, inProgressMoocPartnerId, completedParam1, completedParam2, completedParam3, completedMoocPartnerId, notStartedUsers, inProgressUsers, completedUsers;
            Object.keys(completionFunnelData).forEach(function (breakDown, categoryIndex) {
                switch (categoryIndex){
                    case 0:
                        cellFullValue = completionFunnelData[breakDown][index].cellFullValue;
                        notStarted = this.getCourseProgress(Number(completionFunnelData[breakDown][index].cellValue), Number(completionFunnelData[breakDown][index].cellFullValue));
                        notStartedParam1 = completionFunnelData[breakDown][index].param1;
                        notStartedParam2 = completionFunnelData[breakDown][index].param2;
                        notStartedParam3 = completionFunnelData[breakDown][index].param3;
                        notStartedMoocPartnerId = completionFunnelData[breakDown][index].moocPartnerId;
                        notStartedUsers = completionFunnelData[breakDown][index].cellValue;
                        break;
                    case 1:
                        inProgress = this.getCourseProgress(Number(completionFunnelData[breakDown][index].cellValue), Number(completionFunnelData[breakDown][index].cellFullValue));
                        inProgressParam1 = completionFunnelData[breakDown][index].param1;
                        inProgressParam2 = completionFunnelData[breakDown][index].param2;
                        inProgressParam3 = completionFunnelData[breakDown][index].param3;
                        inProgressMoocPartnerId = completionFunnelData[breakDown][index].moocPartnerId;
                        inProgressUsers = completionFunnelData[breakDown][index].cellValue;
                        break;
                    case 2:
                        completed = this.getCourseProgress(Number(completionFunnelData[breakDown][index].cellValue), Number(completionFunnelData[breakDown][index].cellFullValue));
                        completedParam1 = completionFunnelData[breakDown][index].param1;
                        completedParam2 = completionFunnelData[breakDown][index].param2;
                        completedParam3 = completionFunnelData[breakDown][index].param3;
                        completedMoocPartnerId = completionFunnelData[breakDown][index].moocPartnerId;
                        completedUsers = completionFunnelData[breakDown][index].cellValue;
                        break;
                }
            }, this);
            data["cellFullValue"] = cellFullValue;
            data["funnelIndex"] = index;
            data["learnerProgress"] = {
                "notStarted": {
                    "value": notStarted,
                    "param1": notStartedParam1,
                    "param2": notStartedParam2,
                    "param3": notStartedParam3,
                    "moocPartnerId": notStartedMoocPartnerId,
                    "users": notStartedUsers
                },
                "inProgress": {
                    "value": inProgress,
                    "param1": inProgressParam1,
                    "param2": inProgressParam2,
                    "param3": inProgressParam3,
                    "moocPartnerId": inProgressMoocPartnerId,
                    "users": inProgressUsers
                },
                "completed": {
                    "value": completed,
                    "param1": completedParam1,
                    "param2": completedParam2,
                    "param3": completedParam3,
                    "moocPartnerId": completedMoocPartnerId,
                    "users": completedUsers
                }
            };
            data["moduleProviderName"] = columnLabels[index].labelName;
            data["moduleCount"] = columnLabels[index].moduleCount;
            data["enrolledModuleCount"] = columnLabels[index].enrolledModuleCount;
            data["moduleType"] = columnLabels[index].moduleType;
            data["moocPartnerId"] = columnLabels[index].moocPartnerId;
            data["aggregatorId"] = columnLabels[index].aggregatorId;
        }, this);
        return analyticsInfo;
    },

    isDateDiffWithInRange: function(fromTimePeriod, toTimePeriod) {
        const fromDate = moment(fromTimePeriod || moment("1990-01-01")).startOf("day");
        const toDate = moment(toTimePeriod || moment.now()).startOf("day");
        return toDate.diff(fromDate, "days") <= 90;
    },

    renderDrilldownFilter: function () {
        var drillDownFilter = null;
        if (this.props.drillDownForFunnels) {
            const moduleTypeOptions = this.state.aggregatorId > 0 ? this.state.moduleTypeOptionsForAggregator : this.state.moduleTypeOptions;
            drillDownFilter = <SkilltronUI.util.UserSearchFilter key={"completion-ration-by-user-defined"}
                                                                 currentUDFselected={this.state.currentUDFselected}
                                                                 isSearchInProgress={this.state.isDataLoading}
                                                                 onSearch={(selections, udfSelectedValues, selectFileDownloadType) => this.props.onTriggerFilter(selections, udfSelectedValues, selectFileDownloadType, this.state.aggregatorId, this.toggleMoocAggregator.bind(null, this.state.aggregatorId, selectFileDownloadType))}
                                                                 isFilterChanged={this.props.isFilterChanged}
                                                                 userFilteredValues={this.props.userFilteredValues}
                                                                 searchFilterLabel={S.getLocaleText("common.filterButton")}
                                                                 isSearchFilterAsButton={true}
                                                                 isTimePeriodFilterAllowed={true}
                                                                 toIncludeFYFilter={true}
                                                                 toIncludeTeamFilter = {true}
                                                                 toIncludeUserStatusFilter = {true}
                                                                 datePeriodTypeOptions={Skilltron.app.AppHelper.getCompletionDatePeriodType()}
                                                                 moduleTypeOptions={moduleTypeOptions}
                                                                 downloadButtonOptions={[S.getLocaleText("common.exportToExcel"), S.getLocaleText("common.exportToExcelAsCSV"), S.getLocaleText("common.exportToExcelAsXlsx")]}
                                                                 checkShowDownloadReportLabel={(fromTimePeriod, toTimePeriod) => !this.isDateDiffWithInRange(fromTimePeriod, toTimePeriod)}
                                                                 user={this.props.user} />;
        }
        return drillDownFilter;
    },

    toggleExportOptions: function () {
        this.setState({
            showExportOptions:!this.state.showExportOptions
        });
    },

    closeExportOptions: function () {
        this.setState({
            showExportOptions:false
        });
    },

    getExportOptions: function () {
        return (
            <ul className={"options-list list-group template-options"}>
                <li key="1" className="option-item list-group-item" onClick={() => this.setState({ exportState: { state: "detailed-export", meta: false }}, () => this.props.showUdfSelectionPopup())} >
                    <AppIcon ctrCls="option-icon" iconCls="corp-download-icon" /><span className="option-label">{S.getLocaleText("analyticsView.completionRatioAnalytics.exportAsXLSXLabel")} </span>
                </li>
                <li key="2" className="option-item list-group-item" onClick={() => this.setState({ exportState: { state: "detailed-export", meta: true }}, () => this.props.showUdfSelectionPopup())} >
                    <AppIcon ctrCls="option-icon" iconCls="corp-download-icon" /><span className="option-label">{S.getLocaleText("analyticsView.completionRatioAnalytics.exportAsCSVLabel")}</span>
                </li>
            </ul>
        )
    },

    render: function () {
        var me = this;
        var isAggregatorViewVisible = this.state.aggregatorId > 0;
        var breadCrumbRenderer = [<div 
            className={"bread-crumb {0} {1}".format(isAggregatorViewVisible ? "" : "active", isAggregatorViewVisible ? "" : "non-clickable")}
            onClick={me.toggleMoocAggregator.bind(null, null)}
        >
            {S.getLocaleText("common.modules")}
        </div>];

        const fromTime = "{0}: {1}".format(S.getLocaleText("common.from"), this.props.userFilteredValues?.timePeriodValues?.fromTimePeriod ? moment(this.props.userFilteredValues?.timePeriodValues?.fromTimePeriod).format("ll") : S.getLocaleText("common.initialDate"));
        const toTime = "{0}: {1}".format(S.getLocaleText("common.to"), moment(this.props.userFilteredValues?.timePeriodValues?.toTimePeriod).format("ll"));
        const timePeriodRenderer = (
            <div className={"text-left"}>
                <span className="completion-analytics-summary">{fromTime}</span>
                <span className="completion-analytics-summary">{toTime}</span>
            </div>
        );
        
        if(isAggregatorViewVisible) {
            var aggregatorId = this.state.aggregatorId;
            var aggregatorName = this.props.columnLabels.find(x => x.moocPartnerId === aggregatorId)?.labelName;
            breadCrumbRenderer.push(<AppIcon iconCls="icon-right-arrow"/>);
            breadCrumbRenderer.push(<div className={"bread-crumb {0} {1}".format("active", "")}> {aggregatorName} </div>);
        }

        var isDisabled = this.state.isDownloading || (this.state.isFetchedDataEmpty && this.props.canShowData);
        var exportOptionContainerCls = this.state.showExportOptions ? 'is-open' : '';
        exportOptionContainerCls += isDisabled ? 'read-only' : '';
        var funnelView = (
            <div className={"admin-feedback full-height completion-analytics completion-funnels " + this.props.ctrCls}>
                <div className="completion-funnel-header completion-analytics-view">
                    {timePeriodRenderer}
                    <div className="export-btn-ctr exclude-default-filters">
                        {this.renderDrilldownFilter()}
                        <AppButton
                            buttonLabel={S.getLocaleText("common.exportToExcel")}
                            buttonCls="session-analytics-export-btn"
                            disabled={isDisabled}
                            clickHandler={() => this.props.onExport(this.state.aggregatorId)}
                            buttonIconCls="icon-download"
                        />

                        <div className={"export-options-container options-button-container corp-template-options-container Select {0}".format(exportOptionContainerCls)} onClick={isDisabled ? Utils.emptyFn : this.toggleExportOptions} onBlur={this.closeExportOptions} tabIndex={0}>
                            <div className="export-group-item">
                                {S.getLocaleText("analyticsView.completionRatioAnalytics.exportDetailedReportLabel")}
                                <div className={"Select-arrow-zone"}><span className={"Select-arrow"} /></div>
                            </div>
                            {this.state.showExportOptions ? this.getExportOptions() : ""}
                        </div>
                    </div>
                </div>
                <div className={"completion-funnel-search-header"}>
                    <div className="bread-crumb-container">
                        {breadCrumbRenderer}
                    </div>
                    <div className={"completion-report-header"}>
                        <div className={"not-started funnel-breakdowns"}>
                            <span title={S.getLocaleText("analyticsView.completionRatioAnalytics.downloadNotStartedUsersLabel")}>
                                <AppButton buttonLabel={S.getLocaleText("analyticsView.completionRatioAnalytics.notStartedReportLabel")}
                                            disabled={isDisabled}
                                            buttonCls={"cta-button"}
                                            clickHandler={this.exportExcel.bind(this, {breakdownCategory:1, status:"not started"}, this.props.preferredExportUdfFields)} />
                            </span>
                        </div>
                        <div className={"in-progress funnel-breakdowns"}>
                            <span title={S.getLocaleText("analyticsView.completionRatioAnalytics.downloadInProgressUsersLabel")}>
                                <AppButton buttonLabel={S.getLocaleText("analyticsView.completionRatioAnalytics.inProgressReportLabel")}
                                            disabled={isDisabled}
                                            buttonCls={"cta-button"}
                                            clickHandler={this.exportExcel.bind(this, {breakdownCategory:2, status:"in progress"}, this.props.preferredExportUdfFields)} />
                            </span>
                        </div>
                        <div className={"completed funnel-breakdowns"}>
                            <span title={S.getLocaleText("analyticsView.completionRatioAnalytics.downloadCompletedUsersLabel")}>
                                <AppButton buttonLabel={S.getLocaleText("analyticsView.completionRatioAnalytics.completedReportLabel")}
                                            disabled={isDisabled}
                                            buttonCls={"cta-button"}
                                            clickHandler={this.exportExcel.bind(this, {breakdownCategory:3, status:"completed"}, this.props.preferredExportUdfFields)} />
                            </span>
                        </div>
                    </div>

                </div>
                <div className="full-height tables-ctr">
                    <SkilltronUI.util.SearchWidgetV2 key={"completion-funnel-data-{0}".format(this.state.isFiltering ? new Date().valueOf() : "")}
                        nonSelectable={true}
                        isProcessing={this.state.isFiltering}
                        rowsData={this.state.aggregatorId > 0 ? this.state.analyticsInfoForAggregator : this.state.analyticsInfo}
                        columns={this.getFunnelColumns()}
                        identifierColumn={"funnelIndex"}
                        ctrCls={"completion-funnel-container aggregator-container full-height"}
                        editable={false}
                        deletable={false}
                        searchable={false}
                        emptyDataMessage={
                            !this.isDateDiffWithInRange(this.state.userSelectedValues.fromTimePeriod, this.state.userSelectedValues.toTimePeriod) 
                                ? S.getLocaleText("analyticsView.completionRatioAnalytics.filterTimePeriodLabel")
                                : ""
                         }
                        hideBottomButtons={true} />
                </div>
            </div>
        );

        return funnelView;
    },

    toggleMoocAggregator: function(aggregatorId, fileDownloadType) {
        this.setState({
            isFiltering: true,
        });
        this.props.onMoocAggregatorExpand(aggregatorId, true, fileDownloadType || 1).then(moocAggregatorAnalytics => {
            var columnLabels = moocAggregatorAnalytics?.completionFunnelsData?.columnLabels || [];
            var analyticsInfo = moocAggregatorAnalytics?.completionFunnelsData?.analyticsInfo;
            var analyticsInfoForAggregator = aggregatorId > 0 
                ? this.getAnalyticsInfo({columnLabels:columnLabels, analyticsInfo:analyticsInfo})
                : [];
                var moduleTypeOptions = !(aggregatorId > 0) || this.state.moduleTypeOptionsForAggregator.length > 0 
                ? this.state.moduleTypeOptionsForAggregator : [{
                    value: 0,
                    label: S.getLocaleText("common.all")
                }].concat(columnLabels.map(x => ({
                    value: "{0}-{1}-{2}".format(x.moduleType, x.moocPartnerId, x.aggregatorId),
                    label: x.labelName
                })));
            this.setState({
                analyticsInfoForAggregator: analyticsInfoForAggregator,
                moduleTypeOptionsForAggregator: moduleTypeOptions,
                completionFunnelsDataForAggregator: moocAggregatorAnalytics?.completionFunnelsData,
                aggregatorId: aggregatorId,
                isFiltering: !(aggregatorId > 0) && this.props.canShowData,
                isFetchedDataEmpty: aggregatorId > 0 ? this.checkFetchedDataEmpty(analyticsInfoForAggregator) : this.state.isFetchedDataEmpty
            });
        });
    },

    getFunnelColumns: function () {
        var me = this;
        var columns = [
            {
                key: "moduleProviderName",
                name: S.getLocaleText("analyticsView.completionRatioAnalytics.moduleTypeLabel"),
                cls: "align-left half-string-column",
                sortable: true,
                searchable: false,
                filterable: false,
                type: Skilltron.model.ColumnType.STRING,
                renderer: function (module) {
                    var canRenderViewBreakdown = module.aggregatorId > 0 && module.moocPartnerId === module.aggregatorId;
                    return (<div>
                        <p>{module.moduleProviderName}</p>
                        {canRenderViewBreakdown && 
                        <span className="underline" onClick={me.toggleMoocAggregator.bind(null, module.aggregatorId)}>
                            <a>{S.getLocaleText("analyticsView.completionRatioAnalytics.viewBreakdownText")}</a>
                        </span>}
                    </div>);
                }
            },
            {
                key: "learnerProgress",
                name: S.getLocaleText("analyticsView.completionRatioAnalytics.learnerProgressLevelLabel"),
                cls: "align-center text-center",
                sortable: false,
                searchable: false,
                filterable: false,
                type: Skilltron.model.ColumnType.STRING,
                renderer: function (module) {
                    return me.renderLearnerProgress(module);
                }
            },
            {
                key: "moduleCount",
                name: S.getLocaleText("analyticsView.completionRatioAnalytics.totalModulesLabel"),
                cls: "align-center large-number-column",
                sortable: true,
                searchable: false,
                filterable: false,
                type: Skilltron.model.ColumnType.NUMBER
            },
            {
                key: "enrolledModuleCount",
                name: S.getLocaleText("analyticsView.completionRatioAnalytics.totalEnrolledModulesLabel"),
                cls: "align-center large-number-column",
                sortable: true,
                searchable: false,
                filterable: false,
                type: Skilltron.model.ColumnType.NUMBER
            },
            {
                key: "cellFullValue",
                name: S.getLocaleText("analyticsView.completionRatioAnalytics.moduleEnrollmentsLabel"),
                cls: "align-center large-number-column",
                sortable: true,
                searchable: false,
                filterable: false,
                type: Skilltron.model.ColumnType.NUMBER
            },
            {
                key: "moduleType",
                name: "",
                cls: "align-center",
                sortable: true,
                searchable: false,
                filterable: false,
                type: Skilltron.model.ColumnType.NUMBER,
                renderer: function (data) {
                    return (<AppButton disabled={me.state.isDownloading || !data.cellFullValue}
                                       clickHandler={() => me.setState({ exportState: { state: "funnel-export", meta: {moduleType:data.moduleType, moocPartnerId:data.moocPartnerId, moduleProviderName: data.moduleProviderName} }}, () => me.props.showUdfSelectionPopup())}
                                       buttonCls={"download-icon"}
                                       buttonIconCls={"icon-download"} />)
                }
            }
        ];
        return columns;
    },

    renderLearnerProgress: function (module) {
        var notStartedLearnerProgress = module.learnerProgress.notStarted;
        var inProgressLearnerProgress = module.learnerProgress.inProgress;
        var completedLearnerProgress = module.learnerProgress.completed;
        var isNoCompletionsYet = notStartedLearnerProgress.users === 0 && inProgressLearnerProgress.users === 0 && completedLearnerProgress.users === 0;
        var renderLearnerProgress = (<div className={"learner-progress"}>
            <span className={"not-started"}
                  style={{width: "{0}%".format(notStartedLearnerProgress.value !==0 && notStartedLearnerProgress.value < 1 ? 1 : notStartedLearnerProgress.value)}}
                  title={S.getLocaleText("analyticsView.completionRatioAnalytics.notStartedAnalysisLabel").format(notStartedLearnerProgress.value.toFixed(2), notStartedLearnerProgress.users)}
                  onClick={this.props.onClick.bind(null, notStartedLearnerProgress.param1, notStartedLearnerProgress.param2, notStartedLearnerProgress.param3, notStartedLearnerProgress.moocPartnerId, module.moduleProviderName)} />
            <span className={"in-progress"}
                  style={{width: "{0}%".format(inProgressLearnerProgress.value !==0 && inProgressLearnerProgress.value < 1 ? 1 : inProgressLearnerProgress.value)}}
                  title={S.getLocaleText("analyticsView.completionRatioAnalytics.inProgressAnalysisLabel").format(inProgressLearnerProgress.value.toFixed(2), inProgressLearnerProgress.users)}
                  onClick={this.props.onClick.bind(null, inProgressLearnerProgress.param1, inProgressLearnerProgress.param2, inProgressLearnerProgress.param3, inProgressLearnerProgress.moocPartnerId, module.moduleProviderName)} />
            <span className={"completed"}
                  style={{width: "{0}%".format(completedLearnerProgress.value !==0 && completedLearnerProgress.value < 1 ? 1 : completedLearnerProgress.value)}}
                  title={S.getLocaleText("analyticsView.completionRatioAnalytics.completedAnalysisLabel").format(completedLearnerProgress.value.toFixed(2), completedLearnerProgress.users)}
                  onClick={this.props.onClick.bind(null, completedLearnerProgress.param1, completedLearnerProgress.param2, completedLearnerProgress.param3, completedLearnerProgress.moocPartnerId, module.moduleProviderName)} />
        </div>);
        return isNoCompletionsYet ? S.getLocaleText("analyticsView.completionRatioAnalytics.noEnrollmentsLabel") : renderLearnerProgress;
    },

    getCourseProgress: function (value, total) {
        var calcValue;
        total !== 0 ? (calcValue = (value / (total)) * 100) : calcValue = 0;
        return calcValue;
    },

    exportDetailedReports:function(toExportAsCSV, preferredExportUdfFields){
        this.props.showExcelDownloadPopup && this.props.showExcelDownloadPopup();
        this.setState({exportState: {}});
        
        var params = Utils.extend({});

        const moduleTypeValue = this.state.userSelectedValues.find(x => !!x.moduleTypeValue)?.moduleTypeValue;
        if (moduleTypeValue) {
            params.moduleType = parseInt(moduleTypeValue.split("-")[0]);

            const partnerId = parseInt(moduleTypeValue.split("-")[1]);
            if(partnerId > 0) {
                params.partnerId = partnerId;
            }
        }

        params.fetchUdfDetails = true;
        params.fetchAssesmentDetail = true;
        params.fetchActivityAnalytics = true;
        params.fetchModuleSpecificDetails = true;
        params.fetchManagerDetails = true;
        params.isReport = true;
        params.includeInActiveUsers = true;
        params.moduleType = 0;
        params.partnerId = params.partnerId ?? Number(this.state.aggregatorId || 0);
        params.timeZoneOffsetInMins = new Date().getTimezoneOffset();
        params.excludeTimeSpentColumn = true;
        params.preferredExportUdfFields = JSON.stringify(preferredExportUdfFields || []);
        if(this.state.userSelectedValues.find(x => !!x.moduleStatus)?.moduleStatus)
        {
            let moduleStatus = this.state.userSelectedValues.find(x => !!x.moduleStatus)?.moduleStatus;
            switch (moduleStatus) {
                case 1:
                    params.notStarted = true;
                    break;
                case 2:
                    params.inProgress = true;
                    break;
                case 3:
                    params.isComplete = true;
                    break;
            }

        }
        var urlWithParams = "{0}?{1}".format(Skilltron.app.AppHelper.getAnalyticsDotNet5MicroServiceAPIUrl("completions/by-modules/report/export"),Skilltron.activity.model.CompletionFunnelsDrilldownModel.getModuleAnalyticsQueryString(params, this.state.userSelectedValues));

        var exportRequest = new Heuristix.AjaxCaller({
            serviceUrl: urlWithParams,
            suppressEvents: true,
            headers: [{ name: "Access-Token", value: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken") }],
            parameterString: JSON.stringify({
                fileDetail: {
                    fileName: "completion-detailed-report-{0}.{1}".format(Skilltron.app.SimpleFileHelper.getTimestampForFileExport(), toExportAsCSV === true ? "csv" : "xlsx"),
                    workSheetName: S.getLocaleText("analyticsView.completionRatioAnalytics.completionDetailedWorkSheetName"),
                    fileDownloadType: toExportAsCSV === true ? 2 : 1,
                    reportName: "Completion ratio detailed report"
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

    exportExcel:function (data, preferredExportUdfFields) {
        this.props.showExcelDownloadPopup && this.props.showExcelDownloadPopup();
        this.setState({exportState: {}});

        var key ="", fileSuffix = "", request = Utils.extend({}), params = Utils.extend({});
        switch (data.moduleType) {
            case Skilltron.model.skill.SkillModule.ModuleTypes.SELFPACED:
                key = S.getLocaleText("analyticsView.completionRatioAnalytics.excelReport.completionReportForSelfPacedModules");
                fileSuffix = Skilltron.app.TerminologyHelper.curateTerms("{term_selfpaced_module_n}");
                break;
            case Skilltron.model.skill.SkillModule.ModuleTypes.LIVE:
                key = S.getLocaleText("analyticsView.completionRatioAnalytics.excelReport.completionReportForLiveModules");
                fileSuffix = Skilltron.app.TerminologyHelper.curateTerms("{term_live_module_n}");
                break;
            case Skilltron.model.skill.SkillModule.ModuleTypes.MOOC:
                key = S.getLocaleText("analyticsView.completionRatioAnalytics.excelReport.completionReportForMoocModules");
                fileSuffix = Skilltron.app.TerminologyHelper.curateTerms("{term_mooc_module_n}");
                break;
            case Skilltron.model.skill.SkillModule.ModuleTypes.CLASSROOM:
                key = S.getLocaleText("analyticsView.completionRatioAnalytics.excelReport.completionReportForClassRoomModules");
                fileSuffix = Skilltron.app.TerminologyHelper.curateTerms("{term_classroom_module_n}");
                params.fetchIltDetails = true;
                break;
            default:
                key = S.getLocaleText("analyticsView.completionRatioAnalytics.excelReport.completionReportForStatus").format(data.status);
                fileSuffix = data.status;
                break;
        }

        const moduleTypeValue = this.state.userSelectedValues.find(x => !!x.moduleTypeValue)?.moduleTypeValue;
        if (moduleTypeValue && data.breakdownCategory) {
            data.moduleType = parseInt(moduleTypeValue.split("-")[0]);

            const partnerId = parseInt(moduleTypeValue.split("-")[1]);
            if(partnerId > 0) {
                data.moocPartnerId = partnerId;
            }
        }

        params.fetchUdfDetails = true;
        params.fetchAssesmentDetail = true;
        params.fetchModuleSpecificDetails = true;
        params.fetchManagerDetails = true;
        params.isReport = true;
        params.includeInActiveUsers = true;
        params.timeZoneOffsetInMins = new Date().getTimezoneOffset();
        params.excludeTimeSpentColumn = true;
        params.preferredExportUdfFields = JSON.stringify(preferredExportUdfFields || []);
        var reportName = "Completion ratio detailed report";
        
        if (data.moduleType) {
            params.moduleType = data.moduleType
            reportName = "Completion ratio detailed report for {0}".format(data.moduleProviderName);
        }
        if (data.moocPartnerId && data.moocPartnerId > 0) {
            params.partnerId = data.moocPartnerId;
            reportName = data.moduleProviderName ? "Completion ratio detailed report for {0}".format(data.moduleProviderName) : "Completion ratio detailed report";
        } else {
            var aggregatorName = this.props.columnLabels.find(x => x.moocPartnerId === this.state.aggregatorId)?.labelName;
            if(aggregatorName) {
                reportName = "Completion ratio detailed report for {0}".format(aggregatorName);
            }
            params.partnerId = Number(this.state.aggregatorId || 0);
        }
        params.moduleType = params.moduleType ?? 0;
        if (data.breakdownCategory) {
            switch (data.breakdownCategory) {
                case 1:
                    params.notStarted = true;
                    reportName = "Completion ratio not started audience detailed report";
                    break;
                case 2:
                    params.inProgress = true;
                    reportName = "Completion ratio inprogress audience detailed report";
                    break;
                case 3:
                    params.isComplete = true;
                    reportName = "Completion ratio completed audience detailed report";
                    break;
            }
        }

        var urlWithParams = "{0}?{1}".format(Skilltron.app.AppHelper.getAnalyticsDotNet5MicroServiceAPIUrl("completions/by-modules/report/export"),Skilltron.activity.model.CompletionFunnelsDrilldownModel.getModuleAnalyticsQueryString(params, this.state.userSelectedValues));

        var exportRequest = new Heuristix.AjaxCaller({
            serviceUrl: urlWithParams,
            suppressEvents: true,
            headers: [{ name: "Access-Token", value: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken") }],
            parameterString: JSON.stringify({
                fileDetail: {
                    fileName: "{0}-{1}.xlsx".format("completion-report-{0}".format(fileSuffix.toLowerCase().split(' ').join('_')), Skilltron.app.SimpleFileHelper.getTimestampForFileExport()),
                    workSheetName: S.getLocaleText("analyticsView.completionRatioAnalytics.completionRaioWorkSheetName"),
                    fileDownloadType: 1,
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
    }
});
