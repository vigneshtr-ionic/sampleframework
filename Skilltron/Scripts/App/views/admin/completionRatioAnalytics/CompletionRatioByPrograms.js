import DisprzPrimaryButton from "../../../components/disprz-components/Button/DisprzPrimaryButton";
import TrainerNavigationHelper from "../../../helpers/Trainer/TrainerNavigationHelper";

Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.admin");

SkilltronUI.view.admin.CompletionRatioByPrograms = React.createClass({
    mixins: [SkilltronUI.mixin.DataFetchAndDisplayMixin, SkilltronUI.mixin.admin.CompletionDataExportHelperMixin, SkilltronUI.mixin.ProgressExportMixinForMicroService],

    propTypes: {
        ctrCls: React.PropTypes.string,
        user: React.PropTypes.object,
        skillId: React.PropTypes.number,
        isCompletionReport: React.PropTypes.bool
    },

    getDefaultProps: function () {
        return {
            ctrCls: "",
            skillId: 0,
            skillName: "",
            isCompletionReport: false
        };
    },

    getInitialState: function () {
        var userCombinedSelectedValues = Skilltron.activity.model.CompletionFunnelsDrilldownModel.getInitialCombinedSelectedValues(2);
        const fromTimePeriod = new Date(moment().subtract(90, "d")).toISOString();
        const toTimePeriod = new Date(moment.now()).toISOString();
        const userSelectedValues =  [
            {
                fromTimePeriod: fromTimePeriod
            },
            {
                toTimePeriod: toTimePeriod
            },
        ];
        const userFilteredValues = {
            timePeriodValues: {
                fromTimePeriod: fromTimePeriod,
                toTimePeriod: toTimePeriod
            }
        };
        return {
            drillDownForAnalyticsByPrograms: this.props.skillId > 0 ? 2 : 0, // 0 - default, 1 - drilldown1, 2 - drilldown2
            AnalyticsByProgramsDrilldownData: {programName: ""},
            CompletionRatioByPrograms: new Skilltron.activity.model.SkillLevelCompletionMetricsModel({
                completionRatioByPrograms: []
            }).getSkillLevelCompletionMetrics(),
            drillDownLevel2ProgramsAnalyticsData: {rowData: [], columnData: [], fieldData: {skillName: ''}},
            drilldownLevel2Data: [],
            userSelectedValues: this.props.skillId > 0 ? [] : userSelectedValues,
            userFilteredValues: this.props.skillId > 0 ? {} : userFilteredValues,
            userCombinedSelectedValues: userCombinedSelectedValues,
            isFilterChanged: true,
            isFetchedDataEmpty: false,
            drillDownProgramName: null,
            drillDownProgramId: null,
            isDataLoading: false,
            canShowData: this.props.skillId > 0,
            selectedProgramId: 0,
            selectedProgramName: "",
            showUdfSelectorPopup: false,
            preferredExportUdfFields: [],
            udfOptions: [],
            exportState: {},
        };
    },

    componentDidMount: function () {
        this.getPreferredExportUdfFields();
        const udfOptions = this.props.user.organizationalMetaDataFields?.map(x => ({
            id: x.fieldId,
            label: x.fieldName
        })) ?? [];
        this.setState({
            udfOptions: udfOptions,
            loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE
        });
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

    getCompletionRatioByPrograms: function () {
        var me = this,params={};
        var apiUrl = Skilltron.app.AppHelper.getAnalyticsMicroServiceAPIUrl("api/analytics/getCompletionRatioByPrograms");
        var userSelectedValues = this.state.userSelectedValues;
        params.includeInActiveUsers = true;
        if(this.state.drillDownForAnalyticsByPrograms === 1) {
            params.programId = this.state.drillDownProgramId;
        }
        if (this.state.isFilterChanged) {
            userSelectedValues = Skilltron.activity.model.CompletionFunnelsDrilldownModel.getUserSelectedValuesWithTimePeriod(userSelectedValues);
        }
         apiUrl=  "{0}?{1}".format(Skilltron.app.AppHelper.getAnalyticsMicroServiceAPIUrl("api/analytics/getCompletionRatioByPrograms"),Skilltron.activity.model.CompletionFunnelsDrilldownModel.getModuleAnalyticsQueryString(params, userSelectedValues));
        Logger.logInfo({
            dbPointer: me.props.user.dbPointer,
            logText: "Report loading",
            host: window.location.host,
            level: "INFO",
            logSender: "Completion Ratio Analytics",
            userAgentString: navigator.userAgent,
            userName: me.props.user.userName,
            additionalData: {
                serviceUrl: apiUrl,
                url: window.location.href,
                reportLevel: "By Program",
                reportPage: 1
            }
        })
        var startTime = new Date();
        var getRowData = new Heuristix.AjaxCaller({
            serviceUrl: apiUrl,
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            suppressEvents: true,
            headers: [{name: "Access-Token", value: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken")}],
            callback: function (data) {
                var response = JSON.parse(data), AnalyticsByProgramsDrilldownData,
                    isAnalyticsByProgramsDrilldownDataNotEmpty;
                var moduleAnalyticsData = new Skilltron.activity.model.SkillLevelCompletionMetricsModel({
                    onDrilldown: me.switchAnalyticsByprogramDrilldown,
                    onDrilldownLevel2: me.switchAnalyticsByProgramLevel2,
                    completionRatioByPrograms: response
                });
                if (me.state.drillDownProgramName) {
                    isAnalyticsByProgramsDrilldownDataNotEmpty = Object.keys(moduleAnalyticsData.getSkillLevelCompletionMetrics().drillDownTableData).length !== 0 && moduleAnalyticsData.getSkillLevelCompletionMetrics().drillDownTableData[me.state.drillDownProgramName]
                    AnalyticsByProgramsDrilldownData = isAnalyticsByProgramsDrilldownDataNotEmpty ? moduleAnalyticsData.getSkillLevelCompletionMetrics().drillDownTableData[me.state.drillDownProgramName].skills : [];
                }
                me.setState({
                    CompletionRatioByPrograms: moduleAnalyticsData.getSkillLevelCompletionMetrics(),
                    drillDownLevel2ProgramsAnalyticsData: {
                        rowData: [],
                        columnData: moduleAnalyticsData.getDrilldownLevel2TableHeaders(),
                        fieldData: {userName: ''}
                    },
                    AnalyticsByProgramsDrilldownData: me.state.drillDownProgramName && me.state.drillDownForAnalyticsByPrograms === 1 ? {
                        "analyticsDrillDownRows": AnalyticsByProgramsDrilldownData,
                        "programName": me.state.drillDownProgramName,
                        "programId": isAnalyticsByProgramsDrilldownDataNotEmpty ? moduleAnalyticsData.getSkillLevelCompletionMetrics().drillDownTableData[me.state.drillDownProgramName].programId : null
                    } : {},
                    isDataLoading: false,
                    loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE
                })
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
                        serviceUrl: apiUrl,
                        url: window.location.href,
                        reportLevel: "By Program",
                        reportPage: 1
                    }
                })
            }
        });
        getRowData.submitRequest();
    },

    triggerFilter: function (selections, udfSelectedValues, exportType = 0) {
        var me = this;
        var userFilteredValues = Skilltron.activity.model.CompletionFunnelsDrilldownModel.getUserFilteredValues(selections, udfSelectedValues);
        var userSelectedValues = Skilltron.app.AppHelper.getFilterValues(selections);
        var userCombinedSelectedValues = this.state.userCombinedSelectedValues;
        userCombinedSelectedValues[this.state.drillDownForAnalyticsByPrograms] = {
            "userFilteredValues": JSON.parse(JSON.stringify(userFilteredValues)),
            "userSelectedValues": JSON.parse(JSON.stringify(userSelectedValues))
        };
        var drilldownLevel2SkillId = this.props.skillId > 0 ? this.props.skillId : this.state.drilldownLevel2Data.skillId;

        const canShowData = this.isDateDiffWithInRange(userFilteredValues?.timePeriodValues?.fromTimePeriod, userFilteredValues?.timePeriodValues?.toTimePeriod);
        this.setState({
            isDataLoading: canShowData ? true : false,
            userSelectedValues: userSelectedValues,
            userFilteredValues: userFilteredValues,
            userCombinedSelectedValues: userCombinedSelectedValues,
            isFilterChanged: true,
            AnalyticsByProgramsDrilldownData: canShowData ? this.state.AnalyticsByProgramsDrilldownData : {
                "analyticsDrillDownRows": [],
                "programName": this.state.drillDownProgramName,
                "programId": this.state.CompletionRatioByPrograms.drillDownTableData[this.state.drillDownProgramName]?.programId
            },
            CompletionRatioByPrograms: canShowData ? this.state.CompletionRatioByPrograms : new Skilltron.activity.model.SkillLevelCompletionMetricsModel({
                completionRatioByPrograms: []
            }).getSkillLevelCompletionMetrics(),
            canShowData: canShowData,
        }, function () {
            if (this.state.drillDownForAnalyticsByPrograms !== 2 && exportType != 3) {
                if(!this.state.canShowData) {
                    this.exportExcelForMainReport(null, this.state.drillDownForAnalyticsByPrograms === 1, exportType);
                }
                else {
                    me.getCompletionRatioByPrograms();
                }
            } else {
                if(!this.state.canShowData) {
                    let exportTypeParam = exportType === 3 ? {programId: this.state.selectedProgramId} : {skillId: drilldownLevel2SkillId};
                    this.setState({ showUdfSelectorPopup: true, exportState: { meta: exportTypeParam }});
                }
            }
        })
    },

    onProgramSelected: function(programId, programName){
        this.setState({
            selectedProgramId: programId,
            selectedProgramName: programName,
            isFilterChanged: false
        });
    },

    isDateDiffWithInRange: function(fromTimePeriod, toTimePeriod) {
        if(this.props.skillId > 0) {
            return true;
        }
        const fromDate = moment(fromTimePeriod || moment("1990-01-01")).startOf("day");
        const toDate = moment(toTimePeriod || moment.now()).startOf("day");
        return toDate.diff(fromDate, "days") <= 90;
    },

    showFetchingMessage: function () {
        return <SkilltronUI.util.EmptyDataView
            displayMsg={S.getLocaleText("analyticsView.completionRatioAnalytics.exportForAllProgramsLabel")}
            iconCls="icon-skill-loading"/>;
    },

    showEmptyData: function () {

    },

    checkFetchedDataEmpty: function (isEmpty) {
        this.setState({
            isFetchedDataEmpty: isEmpty
        })
    },

    showData: function () {
        if (this.state.AnalyticsByProgramsDrilldownData.analyticsDrillDownRows) {
            var drilldownColumns = this.state.AnalyticsByProgramsDrilldownData.analyticsDrillDownRows.map(function (skillData) {
                var skillInfo = Object.assign({}, skillData);
                skillInfo['completionRatio'] = Math.round(skillInfo.completionRatio / skillInfo.moduleAudiencesCount);
                skillInfo['averageCompletionPercentage'] = Math.round(skillInfo.averageCompletionPercentage);
                return skillInfo;
            });
        }

        var drillDownView = null, exportSummaryForProgram = {}, exportSummaryForSkill = {}, exportSummaryForUsers = {},
            mainFilter = null, drilldownFilter = null, drilldownLevel2Filter = null;
        var exportTitleForProgram = S.getLocaleText("analyticsView.completionRatioAnalytics.excelReport.completionReportByPrograms");
        var exportTitleForSkill = S.getLocaleText("analyticsView.completionRatioAnalytics.excelReport.completionReportForSkill").format(this.state.AnalyticsByProgramsDrilldownData.programName);
        var exportTitleForUsers = S.getLocaleText("analyticsView.completionRatioAnalytics.excelReport.completionReportForUsersUnderSkill").format(this.state.drillDownLevel2ProgramsAnalyticsData.fieldData.skillName);

        exportSummaryForProgram[exportTitleForProgram] = "";
        exportSummaryForSkill[exportTitleForSkill] = "";
        exportSummaryForUsers[exportTitleForUsers] = "";

        if (this.state.drillDownForAnalyticsByPrograms === 0) {
            mainFilter = <SkilltronUI.util.UserSearchFilter key="comp-analytics-user-search-filter"
                                                            isSearchInProgress={this.state.isDataLoading}
                                                            onSearch={this.triggerFilter}
                                                            userFilteredValues={this.state.userFilteredValues}
                                                            isFilterChanged={this.state.isFilterChanged}
                                                            searchFilterLabel={S.getLocaleText("common.filterButton")}
                                                            isSearchFilterAsButton={true}
                                                            isTimePeriodFilterAllowed={true}
                                                            toIncludeFYFilter={true}
                                                            toIncludeTeamFilter = {true}
                                                            toIncludeUserStatusFilter = {true}
                                                            datePeriodTypeOptions={Skilltron.app.AppHelper.getCompletionDatePeriodType()}
                                                            checkShowDownloadReportLabel={(fromTimePeriod, toTimePeriod) => !this.isDateDiffWithInRange(fromTimePeriod, toTimePeriod)}
                                                            user={this.props.user}
                                                            toIncludeProgramFilter={true}
                                                            downloadButtonOptions={[S.getLocaleText("common.exportToExcel"), S.getLocaleText("analyticsView.completionRatioAnalytics.exportForAllProgramsLabel"), S.getLocaleText("quizView.quizAnalytics.exportDetailedReport")]}
                                                            onProgramSelected={this.onProgramSelected}
                                                        />;
        }
        if (this.state.drillDownForAnalyticsByPrograms === 1) {
            drilldownFilter = <SkilltronUI.util.UserSearchFilter key="comp-analytics-user-search-filter"
                                                                 isSearchInProgress={this.state.isDataLoading}
                                                                 onSearch={this.triggerFilter}
                                                                 searchFilterLabel={S.getLocaleText("common.filterButton")}
                                                                 userFilteredValues={this.state.userFilteredValues}
                                                                 isFilterChanged={this.state.isFilterChanged}
                                                                 isSearchFilterAsButton={true}
                                                                 isTimePeriodFilterAllowed={true}
                                                                 toIncludeFYFilter={true}
                                                                 toIncludeTeamFilter = {true}
                                                                 toIncludeUserStatusFilter = {true}
                                                                 datePeriodTypeOptions={Skilltron.app.AppHelper.getCompletionDatePeriodType()}
                                                                 checkShowDownloadReportLabel={(fromTimePeriod, toTimePeriod) => !this.isDateDiffWithInRange(fromTimePeriod, toTimePeriod)}
                                                                 user={this.props.user}/>;
            drillDownView = <SkilltronUI.util.SearchWidgetV2
                key={new Date().valueOf()}
                nonSelectable={true}
                columns={this.state.CompletionRatioByPrograms.drillDownTableHeaders}
                rowsData={drilldownColumns}
                identifierColumn="skillId"
                ctrCls={"col-lg-12 col-xs-12"}
                editable={false}
                deletable={false}
                searchable={false}
                sortColumn="displayName"
                sortOrder="asc"
                isProcessing={this.state.isDataLoading}
                pageSize={50}
                isPagingNeeded={true}
                includeUseButttonInMyChildren={true}
                hideBottomButtons={false}
                showBottomToast={true}
                emptyDataMessage={
                    !this.state.canShowData
                        ? S.getLocaleText("analyticsView.completionRatioAnalytics.filterTimePeriodLabel")
                        : ""
                 }
                bottomToastContent={this.props.completionRatioLastUpdatedMessage}
            />;
        }
        ;

        var drilldownLevel2View = null;
        var toRenderInSkillLevelAnalytics = this.props.skillId > 0;
        var drilldownLevel2SkillId = toRenderInSkillLevelAnalytics ? this.props.skillId : this.state.drilldownLevel2Data.skillId;
        if (this.state.drillDownForAnalyticsByPrograms === 2) {
            var queryParam = {
                fetchCount: 25,
                offset: ((this.state.currentPaginationIndex || 1) - 1) * 25,
                skillId: drilldownLevel2SkillId,
                fetchTotalCount: true,
                fetchUdfDetails: true,
                fetchModuleSpecificDetails: true,
                includeInActiveUsers: true
            };
            var logData = {
                logSender: "Completion Ratio Analytics",
                reportLevel: "By Programs",
                reportPage: 2
            }
            drilldownLevel2Filter = <SkilltronUI.util.UserSearchFilter key="comp-analytics-user-search-filter"
                                                                       isSearchInProgress={this.state.isDataLoading}
                                                                       onSearch={this.triggerFilter}
                                                                       searchFilterLabel={S.getLocaleText("analyticsView.completionRatioAnalytics.filterSearchLabel")}
                                                                       userFilteredValues={this.state.userFilteredValues}
                                                                       isFilterChanged={this.state.isFilterChanged}
                                                                       isSearchFilterAsButton={true}
                                                                       isTimePeriodFilterAllowed={true}
                                                                       toIncludeFYFilter={true}
                                                                       toIncludeTeamFilter={true}
                                                                       toIncludeUserStatusFilter={true}
                                                                       datePeriodTypeOptions={Skilltron.app.AppHelper.getCompletionDatePeriodType()}
                                                                       user={this.props.user}
                                                                       checkShowDownloadReportLabel={(fromTimePeriod, toTimePeriod) => !this.isDateDiffWithInRange(fromTimePeriod, toTimePeriod)}
                                                                       toIncludeVersionFilter={true}/>;
            drilldownLevel2View = <SkilltronUI.util.UserDataReport
                queryParams={queryParam}
                isSelfPaced={false}
                user={this.props.user}
                supportLog={true}
                logData={logData}
                isCompletionReport={this.props.isCompletionReport}
                onModuleClick={(moduleData, user, openInNewTab)=> TrainerNavigationHelper.navigateToTrainerModuleScreen(moduleData, user, openInNewTab)}
                userSelectedValues={this.state.userSelectedValues}
                onFetchUserModuleCompletions={this.checkFetchedDataEmpty}
                url={Skilltron.app.AppHelper.getAnalyticsMicroServiceAPIUrl("api/analytics/getLearnerModuleAnalytics")}
                showBottomToast={true}
                displayTime={Skilltron.app.AppHelper.includeTimeInDateField(this.props.user.applicationSettings)}
                isPIIDataSortable={!this.props.user.isPIIDataEncrypted()}
                canFetchData={this.state.canShowData}
                bottomToastContent={this.props.completionRatioLastUpdatedMessage}/>
        }

        var additionalColumns =
            {
                key: "userEmail",
                name: S.getLocaleText("common.userEmail")
            };
        var drilldown2Columns = this.state.drillDownLevel2ProgramsAnalyticsData.columnData.map(function (data) {
            return data
        });
        drilldown2Columns.unshift(additionalColumns);
        var logData = {
            logSender: "Completion Ratio Analytics",
            reportLevel: "By Programs",
            reportPage: 1
        }

        const fromTime = "{0}: {1}".format(S.getLocaleText("common.from"), this.state.userFilteredValues?.timePeriodValues?.fromTimePeriod ? moment(this.state.userFilteredValues?.timePeriodValues?.fromTimePeriod).format("ll") : S.getLocaleText("common.initialDate"));
        const toTime = "{0}: {1}".format(S.getLocaleText("common.to"), moment(this.state.userFilteredValues?.timePeriodValues?.toTimePeriod).format("ll"));

        const timePeriodRenderer = !toRenderInSkillLevelAnalytics && (
            <div className="completion-funnels">
                <div className="completion-funnel-header no-padding">
                    <div className={"completion-analytics-date-wrapper"}>
                        <span className="completion-analytics-summary">{fromTime}</span>
                        <span className="completion-analytics-summary">{toTime}</span>
                    </div>
                </div>
            </div>
        );
        const isLessthan90Days = this.isDateDiffWithInRange(this.state.userFilteredValues?.timePeriodValues?.fromTimePeriod, this.state.userFilteredValues?.timePeriodValues?.toTimePeriod);
        return (
            <div
                className={"completionFunnel-view {0}".format(toRenderInSkillLevelAnalytics ? "skill-level-analytics" : "")}>
                <div
                    className={"completion-funnel completion-analytics completion-ratio-by-udf drilldown-view-state-{0}".format(this.state.drillDownForAnalyticsByPrograms)}>
                    {!toRenderInSkillLevelAnalytics && <div
                        className="funnel-drilldown-view completion-tables completion-ratio-by-udf-table-ctr completion-funnels completion-analytics-view">
                        <div
                            className={"batch-analytics-title-ctr heading-ctr completion-funnel-header exclude-default-filters"}>
                            <AppIcon iconCls="icon-analytics"/>
                            <div className="session-analytics-title">
                                {S.getLocaleText("analyticsView.completionRatioAnalytics.CompletionRatioByProgramsView")}
                            </div>
                            {timePeriodRenderer}
                            {mainFilter}
                            <div className="multi-buttons-ctr">
                                <AppButton
                                    buttonLabel={
                                        this.state.isDownloading
                                            ? "common.exporting"
                                            : "common.exportToExcel"
                                    }
                                    buttonCls="session-analytics-export-btn"
                                    disabled={this.state.isDownloading || (this.state.CompletionRatioByPrograms.mainTableRows && this.state.CompletionRatioByPrograms.mainTableRows.length === 0)}
                                    clickHandler={this.exportExcelForMainReport}
                                    buttonIconCls="icon-download"
                                />
                            </div>
                        </div>
                        <div className={"completion-ratio-by-program"}>
                            <SkilltronUI.util.SearchWidgetV2
                                key={new Date().valueOf()}
                                nonSelectable={true}
                                rowsData={this.state.CompletionRatioByPrograms.mainTableRows}
                                columns={this.state.CompletionRatioByPrograms.mainTableHeaders}
                                identifierColumn="id"
                                ctrCls={"col-lg-12 col-xs-12"}
                                editable={false}
                                deletable={false}
                                searchable={false}
                                pageSize={50}
                                isPagingNeeded={true}
                                isProcessing={this.state.isDataLoading}
                                includeUseButttonInMyChildren={true}
                                hideBottomButtons={false}
                                sortColumn="programName"
                                sortOrder="asc"
                                showBottomToast={true}
                                emptyDataMessage={
                                    !this.state.canShowData
                                        ? isLessthan90Days
                                            ? S.getLocaleText("analyticsView.completionRatioAnalytics.filterTimePeriodLabelBeforeLoad")
                                            : S.getLocaleText("analyticsView.completionRatioAnalytics.filterTimePeriodLabel")
                                        : ""
                                 }
                                bottomToastContent={this.props.completionRatioLastUpdatedMessage}
                            />
                        </div>
                    </div>}

                    {!toRenderInSkillLevelAnalytics && <div
                        className="funnel-drilldown-view completion-ratio-analytics-by-programs completion-ratio-by-udf-table-ctr completion-analytics-view">
                        <div className={"batch-analytics-title-ctr heading-ctr exclude-default-filters"}>
                            <div className="heading-text-ctr">
                                <AppIcon iconCls="icon-analytics"/>
                                <div className="session-analytics-title"
                                     title={S.getLocaleText("analyticsView.completionRatioAnalytics.CompletionRatioByProgramsViewDrilldownHeading").format(this.state.AnalyticsByProgramsDrilldownData.programName)}>
                                    {S.getLocaleText("analyticsView.completionRatioAnalytics.CompletionRatioByProgramsViewDrilldownHeading").format(this.state.AnalyticsByProgramsDrilldownData.programName)}
                                </div>
                            </div>
                            <div className="multi-buttons-ctr right-btn">
                                {timePeriodRenderer}
                                {drilldownFilter}
                                <AppButton
                                    tooltipText={S.getLocaleText("analyticsView.completionRatioAnalytics.exportForAllProgramsLabel")}
                                    buttonLabel={S.getLocaleText("analyticsView.completionRatioAnalytics.exportForAllProgramsLabel")}
                                    buttonCls="session-analytics-export-btn "
                                    disabled={this.state.isDownloading}
                                    clickHandler={() => this.exportExcelForMainReport(null, false)}
                                    buttonIconCls="icon-download"
                                />
                                <AppButton
                                    tooltipText={S.getLocaleText("common.exportToExcel")}
                                    buttonLabel={S.getLocaleText("common.exportToExcel")}
                                    buttonCls="session-analytics-export-btn "
                                    disabled={this.state.isDownloading || (drilldownColumns && drilldownColumns.length === 0)}
                                    clickHandler={() => this.exportExcelForMainReport(null, true)}
                                    buttonIconCls="icon-download"
                                />
                                <AppButton
                                    buttonIconCls="icon-close-delete"
                                    buttonCls="batch-analytics-close-icon"
                                    clickHandler={this.toggleAnalyticsByprogramDrilldown.bind(null, 0)}
                                />
                            </div>
                        </div>
                        {drillDownView}
                    </div>}

                    <div
                        className="funnel-drilldown-view completion-ratio-analytics-by-programs completion-ratio-by-udf-table-ctr completion-analytics">
                        <div className={"batch-analytics-title-ctr heading-ctr completion-analytics-view"}>
                            {!toRenderInSkillLevelAnalytics && <div className="heading-text-ctr">
                                <AppIcon iconCls="icon-analytics"/>
                                <div className="session-analytics-title"
                                     title={S.getLocaleText("analyticsView.completionRatioAnalytics.completionDataForLabel").format(this.state.drilldownLevel2Data.skillName)}>
                                    {S.getLocaleText("analyticsView.completionRatioAnalytics.completionDataForLabel").format(this.state.drilldownLevel2Data.skillName)}
                                </div>
                            </div>}

                            <div className="multi-buttons-ctr right-btn">
                                {timePeriodRenderer}
                                {drilldownLevel2Filter}
                                {!toRenderInSkillLevelAnalytics && <AppButton
                                    tooltipText={S.getLocaleText("analyticsView.completionRatioAnalytics.exportAllDataForLabel").format(this.state.AnalyticsByProgramsDrilldownData.programName)}
                                    buttonLabel={S.getLocaleText("analyticsView.completionRatioAnalytics.exportAllDataForLabel").format(this.state.AnalyticsByProgramsDrilldownData.programName)}
                                    buttonCls="session-analytics-export-btn "
                                    disabled={this.state.isDownloading}
                                    clickHandler={() => this.setState({ showUdfSelectorPopup: true, exportState: { meta: {programId: this.state.AnalyticsByProgramsDrilldownData.programId}}})}
                                    buttonIconCls="icon-download"
                                />}
                                <AppButton
                                    tooltipText={S.getLocaleText("common.exportToExcel")}
                                    buttonLabel={S.getLocaleText("common.exportToExcel")}
                                    buttonCls="session-analytics-export-btn "
                                    disabled={this.state.isDownloading || this.state.isFetchedDataEmpty}
                                    clickHandler={() => this.setState({ showUdfSelectorPopup: true, exportState: { meta: { skillId: drilldownLevel2SkillId }}})}
                                    buttonIconCls="icon-download"
                                />
                                {!toRenderInSkillLevelAnalytics && <AppButton
                                    buttonIconCls="icon-close-delete"
                                    buttonCls="batch-analytics-close-icon"
                                    clickHandler={this.toggleAnalyticsByprogramDrilldown.bind(null, 1)}
                                />}
                            </div>
                        </div>
                        {drilldownLevel2View}
                    </div>

                </div>
                {
                    this.state.showUdfSelectorPopup && 
                    <SkilltronUI.view.admin.UdfPreferenceSelectorPopup
                        user={this.props.user}
                        isOpen={true}
                        udfOptions={this.state.udfOptions}
                        selectedUdfOptions={this.state.preferredExportUdfFields}
                        onApply={selectedUdfOptions => {
                            this.setState({showUdfSelectorPopup: false, preferredExportUdfFields: selectedUdfOptions}, () => {
                                this.exportDataForProgram(this.state.exportState.meta);
                            });
                        }}
                        onCancel={() =>this.setState({showUdfSelectorPopup: false, exportState: {}})}
                    />
                }
            </div>);
    },

    exportExcelForMainReport: function(e, includeProgramId, exportType = 0) {
        this.showExportDataPopup();

        var params = {}, reportName = S.getLocaleText("analyticsView.completionRatioAnalytics.excelReport.completionReportByPrograms");
        if(this.state.drillDownForAnalyticsByPrograms === 1 || exportType === 2) {
            reportName = S.getLocaleText("analyticsView.completionRatioAnalytics.excelReport.completionReportForAllSkills")
            if(includeProgramId) {
                params.programId = this.state.drillDownProgramId;
                reportName = S.getLocaleText("analyticsView.completionRatioAnalytics.excelReport.completionReportForSkill").format(this.state.AnalyticsByProgramsDrilldownData.programName);
            }
            params.isSkillLevel = true;
        }
        params.includeInActiveUsers = true;
        params.isReport = true;
        var userSelectedValues = Skilltron.activity.model.CompletionFunnelsDrilldownModel.getUserSelectedValuesWithTimePeriod(this.state.userSelectedValues);
        var urlWithParams = "{0}?{1}".format(Skilltron.app.AppHelper.getAnalyticsDotNet5MicroServiceAPIUrl("v1/admin/completion-ratio/by-programs/report/export"), Skilltron.activity.model.CompletionFunnelsDrilldownModel.getModuleAnalyticsQueryString(params, userSelectedValues));

        var exportRequest = new Heuristix.AjaxCaller({
            serviceUrl: urlWithParams,
            suppressEvents: true,
            headers: [{ name: "Access-Token", value: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken") }],
            parameterString: JSON.stringify({
                fileDetail: {
                    fileName: "CompletionRatioByLearningStreams-{0}.xlsx".format(Skilltron.app.SimpleFileHelper.getTimestampForFileExport()),
                    workSheetName: "CompletionRatioByLearningStreams",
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
    },

    switchAnalyticsByprogramDrilldown: function (programName, programId) {
        var AnalyticsByProgramsDrilldownData = this.state.CompletionRatioByPrograms.drillDownTableData[programName].skills;
        var userSelectedValues = JSON.parse(JSON.stringify(this.state.userSelectedValues));
        var userFilteredValues = JSON.parse(JSON.stringify(this.state.userFilteredValues));
        var userCombinedSelectedValues = this.state.userCombinedSelectedValues.filter(function (data, index) {
            return index === 0
        }); // Make sure allowing filter from main screen to all child
        this.toggleAnalyticsByprogramDrilldown(1);
        this.setState({
            AnalyticsByProgramsDrilldownData: {
                "analyticsDrillDownRows": [],
                "programName": programName,
                "programId": this.state.CompletionRatioByPrograms.drillDownTableData[programName].programId
            },
            drillDownProgramName: programName,
            drillDownProgramId: programId,
            userSelectedValues: userSelectedValues,
            userFilteredValues: userFilteredValues,
            userCombinedSelectedValues: userCombinedSelectedValues,
            canShowData: true,
        });
    },

    switchAnalyticsByProgramLevel2: function (skillObject) {
        var userSelectedValues = Skilltron.activity.model.CompletionFunnelsDrilldownModel.getUserSelectedValuesWithTimePeriod(this.state.userSelectedValues);
        var userFilteredValues = JSON.parse(JSON.stringify(this.state.userFilteredValues));
        this.setState({
            drilldownLevel2Data: skillObject,
            drillDownForAnalyticsByPrograms: 2,
            userSelectedValues: userSelectedValues,
            userFilteredValues: userFilteredValues,
            canShowData: true,
        })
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

    exportDataForProgram: function (data, e) {
        this.showExportDataPopup();

        var params = {};
        params.fetchUdfDetails = true;
        params.fetchManagerDetails = true;
        params.includeInActiveUsers = true;
        params.fetchModuleSpecificDetails = true;
        params.excludeTimeSpentColumn = true;
        params.isReport = true;
        params.timeZoneOffsetInMins = new Date().getTimezoneOffset();
        params.preferredExportUdfFields = JSON.stringify(this.state.preferredExportUdfFields || []);
        if (data.skillId) {
            params.skillId = data.skillId
        }
        if (data.programId) {
            params.programId = data.programId
        }
        var urlWithParams = "{0}?{1}".format(Skilltron.app.AppHelper.getAnalyticsDotNet5MicroServiceAPIUrl("completions/by-modules/report/export"),Skilltron.activity.model.CompletionFunnelsDrilldownModel.getModuleAnalyticsQueryString(params, this.state.userSelectedValues));
        var exportRequest = new Heuristix.AjaxCaller({
            serviceUrl: urlWithParams,
            suppressEvents: true,
            headers: [{ name: "Access-Token", value: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken") }],
            parameterString: JSON.stringify({
                fileDetail: {
                    fileName: "{0}-{1}.xlsx".format("Completion-Ratio-By-LearningStreams", Skilltron.app.SimpleFileHelper.getTimestampForFileExport()),
                    workSheetName: S.getLocaleText("analyticsView.completionRatioAnalytics.completionRaioWorkSheetName"),
                    fileDownloadType: 1,
                    reportName: S.getLocaleText("analyticsView.completionRatioAnalytics.excelReport.completionReportForUsersUnderSkill").format(data.skillId > 0 ? this.state.drillDownLevel2ProgramsAnalyticsData.fieldData.skillName || this.state.drilldownLevel2Data.skillName || this.props.skillName : this.state.AnalyticsByProgramsDrilldownData.programName || this.state.selectedProgramName)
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

    toggleAnalyticsByprogramDrilldown: function (viewState) {
        var userCombinedSelectedValues = this.state.userCombinedSelectedValues;
        var userSelectedValues = JSON.parse(JSON.stringify(this.state.userSelectedValues));
        var userFilteredValues = JSON.parse(JSON.stringify(this.state.userFilteredValues));
        if (userCombinedSelectedValues[viewState]) {
            userSelectedValues = userCombinedSelectedValues[viewState].userSelectedValues;
            userFilteredValues = userCombinedSelectedValues[viewState].userFilteredValues;
        }
        else if (userCombinedSelectedValues[viewState - 1]) {
            userSelectedValues = JSON.parse(JSON.stringify(userCombinedSelectedValues[viewState - 1].userSelectedValues));
            userFilteredValues = JSON.parse(JSON.stringify(userCombinedSelectedValues[viewState - 1].userFilteredValues));
        }
        this.setState({
            drillDownForAnalyticsByPrograms: viewState,
            isDataLoading: viewState !== 2,
            isFilterChanged: true,
            drillDownProgramName: viewState === 1 ? this.state.drillDownProgramName : null,
            userSelectedValues: userSelectedValues,
            userFilteredValues: userFilteredValues
        }, function () {
            if (viewState !== 2) {
                this.getCompletionRatioByPrograms();
            }
        });
    },
});
