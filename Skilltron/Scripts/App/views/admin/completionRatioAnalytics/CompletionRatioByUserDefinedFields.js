import DisprzPrimaryButton from "../../../components/disprz-components/Button/DisprzPrimaryButton";
import TrainerNavigationHelper from "../../../helpers/Trainer/TrainerNavigationHelper";

Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.admin");

SkilltronUI.view.admin.CompletionRatioByUserDefinedFields = React.createClass({
    mixins: [SkilltronUI.mixin.DataFetchAndDisplayMixin, SkilltronUI.mixin.admin.CompletionDataExportHelperMixin, SkilltronUI.mixin.ProgressExportMixinForMicroService],

    propTypes: {
        ctrCls: React.PropTypes.string,
        userDefinedFields: React.PropTypes.array,
        user: React.PropTypes.object
    },

    getDefaultProps: function () {
        return {
            ctrCls: ""
        };
    },

    getInitialState: function () {
        var userCombinedSelectedValues = Skilltron.activity.model.CompletionFunnelsDrilldownModel.getInitialCombinedSelectedValues(2);
        const fromTimePeriod = new Date(moment().subtract(90, "d")).toISOString();
        const toTimePeriod = new Date(moment.now()).toISOString();
        return {
            updatingUDFReport: false,
            drillDownForAnalyticsByUDF: 0, // 0 - default, 1 - drilldown1, 2 - drilldown2
            drillDownUDFAnalyticsData: null,
            drillDownLevel2UDFAnalyticsData: [],
            UDFModuleConpletionMetrics: [],
            UDFItemId:0,
            currentUDFselected: {},
            udfAnalyticsData: {UDFselected: "", UDFvalueSelected: "", userName: ""},
            userUdfFieldsForUsers: [],
            drilldownData: [],
            drilldownLevel2Data: [],
            userSelectedValues: [
                {
                    fromTimePeriod: fromTimePeriod
                },
                {
                    toTimePeriod: toTimePeriod
                },
            ],
            userCombinedSelectedValues: userCombinedSelectedValues,
            userFilteredValues: {
                timePeriodValues: {
                    fromTimePeriod: fromTimePeriod,
                    toTimePeriod: toTimePeriod
                }
            },
            isFilterChanged: true,
            isFetchedDataEmpty: false,
            canShowData: true,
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
            loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE,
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

    getCompletionRatioByUserDefinedFields: function (fieldId) {
        this.setState({
            updatingUDFReport: true
        });

        var me = this;
        var params = {}, userSelectedValues = this.state.userSelectedValues;
        params.forFieldId = fieldId ? fieldId : this.state.currentUDFselected.fieldId;
        params.includeInActiveUsers = true;
        if (this.state.isFilterChanged) {
            userSelectedValues = Skilltron.activity.model.CompletionFunnelsDrilldownModel.getUserSelectedValuesWithTimePeriod(userSelectedValues);
        }
        var urlWithParams = "{0}?{1}".format(Skilltron.app.AppHelper.getAnalyticsMicroServiceAPIUrl("api/analytics/getCompletionRatioForUserDefinedField"), Skilltron.activity.model.CompletionFunnelsDrilldownModel.getModuleAnalyticsQueryString(params, userSelectedValues));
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
                reportLevel: "By Learner Attributes",
                reportPage: 1
            }
        })
        var startTime = new Date();
        var getRowData = new Heuristix.AjaxCaller({
            serviceUrl: urlWithParams,
            suppressEvents: true,
            headers: [{ name: "Access-Token", value: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken") }],
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (data) {
                var response = JSON.parse(data);
                me.setState({
                    UDFModuleConpletionMetrics: response.map(function (data, index) {
                        data['avgCompletionPercentage'] = Math.round(data['avgCompletionPercentage']);
                        data['completionRatio'] = Math.round(data['completionRatio']);
                        data['id'] = index;
                        return data;
                    }),
                    currentUDFselected: fieldId ? me.props.userDefinedFields.find(function (fieldData) {
                        return fieldData.fieldId === fieldId
                    }) : me.state.currentUDFselected,
                    loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE,
                    updatingUDFReport: false,
                    // isDataLoading: false,
                    // isFilterChanged: false,
                });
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
                        reportLevel: "By Learner Attributes",
                        reportPage: 1
                    }
                })
            }
        });
        getRowData.submitRequest();
    },

    triggerFilter: function (selections, udfSelectedValues) {
        var me = this;
        var userFilteredValues = Skilltron.activity.model.CompletionFunnelsDrilldownModel.getUserFilteredValues(selections, udfSelectedValues);
        var userSelectedValues = Skilltron.app.AppHelper.getFilterValues(selections);
        var userCombinedSelectedValues = this.state.userCombinedSelectedValues;
        userCombinedSelectedValues[this.state.drillDownForAnalyticsByUDF] = {"userFilteredValues":JSON.parse(JSON.stringify(userFilteredValues)), "userSelectedValues": JSON.parse(JSON.stringify(userSelectedValues))};

        const canShowData = this.isDateDiffWithInRange(userFilteredValues?.timePeriodValues?.fromTimePeriod, userFilteredValues?.timePeriodValues?.toTimePeriod);
        this.setState({
            isDataLoading: canShowData ? true : false,
            userSelectedValues: userSelectedValues,
            userFilteredValues: userFilteredValues,
            userCombinedSelectedValues: userCombinedSelectedValues,
            isFilterChanged: true,
            UDFModuleConpletionMetrics: canShowData ? this.state.UDFModuleConpletionMetrics : [],
            canShowData: canShowData,
        }, function () {
            if (me.state.drillDownForAnalyticsByUDF === 0) {
                if(!me.state.canShowData) {
                    this.exportExcelForMainReport();
                }
                else {
                    me.getCompletionRatioByUserDefinedFields();
                }
            } 
            else if(me.state.drillDownForAnalyticsByUDF === 1 && !me.state.canShowData) {
                this.setState({ 
                    showUdfSelectorPopup: true, 
                    exportState: { state: "by-learner-export", meta: parseInt(this.state.drilldownData.udfId) === 0 ? "" : this.state.drilldownData.udfId }
                });
            }
        })
    },

    showFetchingMessage: function () {
        return <SkilltronUI.util.EmptyDataView displayMsg={S.getLocaleText("analyticsView.completionRatioAnalytics.retrievingAnalyticsByUserAttributesMsg")}
                                               iconCls="icon-access-management" />;
    },

    showEmptyData: function () {

    },

    checkFetchedDataEmpty: function (isEmpty) {
        this.setState({
            isFetchedDataEmpty: isEmpty
        })
    },

    isDateDiffWithInRange: function(fromTimePeriod, toTimePeriod) {
        const fromDate = moment(fromTimePeriod || moment("1990-01-01")).startOf("day");
        const toDate = moment(toTimePeriod || moment.now()).startOf("day");
        return toDate.diff(fromDate, "days") <= 90;
    },

    showData: function () {
        var drillDownView = null, fieldName = this.state.currentUDFselected.fieldName, mainFilter = null, drilldownFilter = null;
        var exportTitleForUser = S.getLocaleText("analyticsView.completionRatioAnalytics.excelReport.completionAnalyticsForUser").format(this.state.udfAnalyticsData.userName);
        var exportTitleForUserAttribute =  S.getLocaleText("analyticsView.completionRatioAnalytics.excelReport.completionReportByUserAttributes").format(fieldName);
        var exportSummaryForCompletionRatio = {},exportSummaryForDrillDown = {};
        exportSummaryForCompletionRatio[exportTitleForUserAttribute] = "";

        exportSummaryForDrillDown[exportTitleForUser] = "";
        exportSummaryForDrillDown[fieldName] = this.state.udfAnalyticsData.UDFvalueSelected;
        if (this.state.drillDownForAnalyticsByUDF === 0) {
            mainFilter = <SkilltronUI.util.UserSearchFilter key={"completion-ration-by-user-defined"}
                                                            udfsToExclude={[this.state.currentUDFselected.fieldId]}
                                                            isSearchInProgress={this.state.isDataLoading}
                                                            onSearch={this.triggerFilter}
                                                            searchFilterLabel={S.getLocaleText("common.filterButton")}
                                                            isFilterChanged={this.state.isFilterChanged}
                                                            userFilteredValues={this.state.userFilteredValues}
                                                            isSearchFilterAsButton={true}
                                                            isTimePeriodFilterAllowed={true}
                                                            toIncludeFYFilter={true}
                                                            toIncludeTeamFilter ={true}
                                                            toIncludeUserStatusFilter = {true}
                                                            datePeriodTypeOptions={Skilltron.app.AppHelper.getCompletionDatePeriodType()}
                                                            isFilterBtnDisabled={!this.state.currentUDFselected.fieldId}
                                                            checkShowDownloadReportLabel={(fromTimePeriod, toTimePeriod) => !this.isDateDiffWithInRange(fromTimePeriod, toTimePeriod)}
                                                            user={this.props.user} />;
        }
        if (this.state.drillDownForAnalyticsByUDF === 1) {
            drilldownFilter = <SkilltronUI.util.UserSearchFilter key={"completion-ration-by-user-defined-drilldown"}
                                                                 isSearchInProgress={this.state.isDataLoading}
                                                                 onSearch={this.triggerFilter}
                                                                 searchFilterLabel={S.getLocaleText("analyticsView.completionRatioAnalytics.filterSearchLabel")}
                                                                 isFilterChanged={this.state.isFilterChanged}
                                                                 isSearchFilterAsButton={true}
                                                                 userFilteredValues={this.state.userFilteredValues}
                                                                 isTimePeriodFilterAllowed={true}
                                                                 toIncludeFYFilter={true}
                                                                 toIncludeTeamFilter = {true}
                                                                 toIncludeUserStatusFilter = {true}
                                                                 datePeriodTypeOptions={Skilltron.app.AppHelper.getCompletionDatePeriodType()}
                                                                 checkShowDownloadReportLabel={(fromTimePeriod, toTimePeriod) => !this.isDateDiffWithInRange(fromTimePeriod, toTimePeriod)}
                                                                 user={this.props.user} />;
            var queryParam ={
                fetchCount: 25,
                offset: ((this.state.currentPaginationIndex || 1) - 1) * 25,
                fieldId: this.state.currentUDFselected.fieldId,
                fetchUdfDetails: true,
                fetchTotalUserCount: true,
                fetchCompletionDetails: true,
                fieldValue: parseInt(this.state.drilldownData.udfId) === 0 ? "" : this.state.drilldownData.udfId,
                includeInActiveUsers: true

            };
            var logData = {
                logSender: "Completion Ratio Analytics",
                reportLevel: "By Learner Attributes",
                reportPage: 2
            }
            drillDownView = <SkilltronUI.util.UserDataReport
                queryParams={queryParam}
                isSelfPaced={false}
                isReportByUserAttribute={true}
                onUserClick={this.switchAnalyticsByUDFLevel2}
                userDefinedFields={this.props.userDefinedFields}
                user={this.props.user}
                supportLog={true}
                logData={logData}
                userSelectedValues={this.state.userSelectedValues}
                onFetchUserModuleCompletions={this.checkFetchedDataEmpty}
                url={Skilltron.app.AppHelper.getAnalyticsMicroServiceAPIUrl("api/analytics/getLearnerAnalytics")}
                displayTime={Skilltron.app.AppHelper.includeTimeInDateField(this.props.user.applicationSettings)}
                isPIIDataSortable={!this.props.user.isPIIDataEncrypted()}
                showBottomToast={true}
                canFetchData={this.state.canShowData}
                bottomToastContent={this.props.completionRatioLastUpdatedMessage} />
        }

        var drilldownLevel2View = null;
        if (this.state.drillDownForAnalyticsByUDF === 2) {
            var logData = {
                logSender: "Completion Ratio Analytics",
                reportLevel: "By Learner Attributes",
                reportPage: 2
            }
            var queryParam ={
                fetchCount: 25,
                offset: ((this.state.currentPaginationIndex || 1) - 1) * 25,
                userId: this.state.drilldownLevel2Data["dbId"],
                fetchTotalCount: true,
                fetchUdfDetails: true,
                fetchModuleSpecificDetails: true,
                includeInActiveUsers: true
            };
            drilldownLevel2View = <SkilltronUI.util.UserDataReport
                queryParams={queryParam}
                isSelfPaced={false}
                userDefinedFields={this.props.userDefinedFields}
                onModuleClick={(moduleData, user, openInNewTab)=> TrainerNavigationHelper.navigateToTrainerModuleScreen(moduleData, user, openInNewTab)}
                userSelectedValues={this.state.userSelectedValues}
                user={this.props.user}
                supportLog={true}
                displayTime={Skilltron.app.AppHelper.includeTimeInDateField(this.props.user.applicationSettings)}
                isPIIDataSortable={!this.props.user.isPIIDataEncrypted()}
                logData={logData}
                onFetchUserModuleCompletions={this.checkFetchedDataEmpty}
                url={Skilltron.app.AppHelper.getAnalyticsMicroServiceAPIUrl("api/analytics/getLearnerModuleAnalytics")} />
        }
        var loadingMask = null;
        if (this.state.updatingUDFReport) {
            loadingMask = (
                <div className="loading-mask">
                    <div className="loading-expanding-circles-dark"/>
                    <div>{S.getLocaleText("analyticsView.completionRatioAnalytics.updatingAnalyticsMsg")}</div>
                </div>);
        }

        var rowData = this.state.UDFModuleConpletionMetrics.map(function (udfData) {
            udfData['udfName'] = udfData['udfName'] === null ? '' : udfData['udfName'];
            return udfData;
        });

        var logData = {
            logSender: "Completion Ratio Analytics",
            reportLevel: "By Learner Attributes",
            reportPage: 1
        }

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
        return (
            <div className={"completionFunnel-view completion-ration-by-udfs-ctr"}>
                <div
                    className={"completion-funnel completion-analytics completion-ratio-by-udf drilldown-view-state-{0}".format(this.state.drillDownForAnalyticsByUDF)}>
                    <div className="funnel-drilldown-view completion-tables completion-ratio-by-udf-table-ctr completion-funnels completion-analytics-view">
                        <div className={"batch-analytics-title-ctr completion-funnel-header exclude-default-filters"}>
                            <AppIcon iconCls="icon-analytics"/>
                            <div className="session-analytics-title">
                                {S.getLocaleText("analyticsView.completionRatioAnalytics.CompletionRatioByUDFHeading")}
                                <SkilltronUI.util.Dropdown items={this.props.userDefinedFields} ctrCls={"udf-fields-dropdown"}
                                                           onSelect={this.changeUDFSelection} valueProperty="fieldName" defaultItemIndex={null} 
                                                           placeholder={S.getLocaleText("analyticsView.completionRatioAnalytics.selectUdfLabel")}/>
                            </div>
                            {timePeriodRenderer}
                            {mainFilter}
                            <AppButton
                                buttonLabel={
                                    this.state.isDownloading
                                        ? "common.exporting"
                                        : "common.exportToExcel"
                                }
                                buttonCls="session-analytics-export-btn"
                                disabled={this.state.isDownloading || (this.state.UDFModuleConpletionMetrics && this.state.UDFModuleConpletionMetrics.length === 0)}
                                clickHandler={() => this.exportExcelForMainReport()}
                                buttonIconCls="icon-download"
                            />
                        </div>
                        {loadingMask}
                        {
                            !!this.state.currentUDFselected.fieldId
                                ?   <SkilltronUI.util.SearchWidget 
                                        key={new Date().valueOf()}
                                        nonSelectable={true}
                                        columns={this.getUDFMainTableHeaders()}
                                        rowsData={rowData}
                                        identifierColumn="id"
                                        ctrCls={"col-lg-12 col-xs-12"}
                                        editable={false}
                                        deletable={false}
                                        searchable={false}
                                        pageSize={50}
                                        isPagingNeeded={true}
                                        includeUseButttonInMyChildren={true}
                                        hideBottomButtons={false}
                                        sortColumn="udfName"
                                        sortOrder="asc"
                                        showBottomToast={true}
                                        emptyDataMessage={
                                            this.state.updatingUDFReport ? " " :
                                            this.state.canShowData ? "" :
                                            S.getLocaleText("analyticsView.completionRatioAnalytics.filterTimePeriodLabel")
                                         }
                                        bottomToastContent={this.props.completionRatioLastUpdatedMessage}
                                    />
                                :   <SkilltronUI.util.EmptyDataView 
                                        displayMsg={S.getLocaleText("analyticsView.completionRatioAnalytics.selectUdfDropdownLabel")}
                                        iconCls="icon-skill-loading" 
                                    />
                        }
                    </div>

                    <div className="funnel-drilldown-view completion-ratio-by-udf-table-ctr completion-ratio-analytics-by-programs completion-analytics">
                        <div className={"batch-analytics-title-ctr heading-ctr completion-analytics-view"}>
                            <div className="heading-text-ctr">
                                <AppIcon iconCls="icon-analytics"/>
                                <div className="session-analytics-title" title={S.getLocaleText("analyticsView.completionRatioAnalytics.CompletionRatioByUDF").format(this.state.udfAnalyticsData.UDFselected, this.state.udfAnalyticsData.UDFvalueSelected)}>
                                    {S.getLocaleText("analyticsView.completionRatioAnalytics.CompletionRatioByUDF").format(this.state.udfAnalyticsData.UDFselected, this.state.udfAnalyticsData.UDFvalueSelected)}
                                </div>
                            </div>

                            <div className="multi-buttons-ctr right-btn">
                                {timePeriodRenderer}
                                {drilldownFilter}
                                <AppButton
                                    buttonLabel={S.getLocaleText("analyticsView.completionRatioAnalytics.exportAllDataByLabel").format(this.state.currentUDFselected.fieldName )}
                                    tooltipText={S.getLocaleText("analyticsView.completionRatioAnalytics.exportAllDataByLabel").format(this.state.currentUDFselected.fieldName )}
                                    buttonCls="session-analytics-export-btn "
                                    disabled={this.state.isDownloading}
                                    clickHandler={() => this.setState({ showUdfSelectorPopup: true, exportState: { state: "by-learner-export", meta: null }})}
                                    buttonIconCls="icon-download"
                                />
                                <AppButton
                                    buttonLabel={S.getLocaleText("common.exportToExcel")}
                                    tooltipText={S.getLocaleText("common.exportToExcel")}
                                    buttonCls="session-analytics-export-btn "
                                    disabled={this.state.isDownloading || this.state.isFetchedDataEmpty}
                                    clickHandler={() => this.setState({ showUdfSelectorPopup: true, exportState: { state: "by-learner-export", meta: parseInt(this.state.drilldownData.udfId) === 0 ? "" : this.state.drilldownData.udfId }})}
                                    buttonIconCls="icon-download"
                                />
                                <AppButton
                                    buttonIconCls="icon-close-delete"
                                    buttonCls="batch-analytics-close-icon"
                                    clickHandler={this.toggleAnalyticsByUDFDrilldown.bind(null, 0)}
                                />
                            </div>
                        </div>
                        {drillDownView}
                    </div>

                    <div className="funnel-drilldown-view completion-ratio-by-udf-table-ctr completion-ratio-analytics-by-programs completion-analytics">
                        <div className={"batch-analytics-title-ctr heading-ctr completion-analytics-view"}>
                            <div className="heading-text-ctr">
                                <AppIcon iconCls="icon-analytics"/>
                                <div className="session-analytics-title" title={S.getLocaleText("analyticsView.completionRatioAnalytics.completionDataForLabel").format(this.state.udfAnalyticsData.userName)}>
                                    {S.getLocaleText("analyticsView.completionRatioAnalytics.completionDataForLabel").format(this.state.udfAnalyticsData.userName)}
                                </div>
                            </div>

                            <div className="multi-buttons-ctr right-btn">
                                {timePeriodRenderer}
                                <AppButton
                                    buttonLabel={S.getLocaleText("analyticsView.completionRatioAnalytics.exportAllDataByLabel").format(this.state.udfAnalyticsData.UDFvalueSelected)}
                                    tooltipText={S.getLocaleText("analyticsView.completionRatioAnalytics.exportAllDataByLabel").format(this.state.udfAnalyticsData.UDFvalueSelected)}
                                    buttonCls="session-analytics-export-btn "
                                    disabled={this.state.isDownloading}
                                    clickHandler={() => this.setState({ showUdfSelectorPopup: true, exportState: { state: "by-module-export", meta:  {fieldId:this.state.currentUDFselected.fieldId, fieldValue:this.state.drilldownData.udfId } }})}
                                    buttonIconCls="icon-domulti-buttons-ctrwnload"
                                />
                                <AppButton
                                    buttonLabel={S.getLocaleText("common.exportToExcel")}
                                    tooltipText={S.getLocaleText("common.exportToExcel")}
                                    buttonCls="session-analytics-export-btn "
                                    disabled={this.state.isDownloading}
                                    clickHandler={() => this.setState({ showUdfSelectorPopup: true, exportState: { state: "by-module-export", meta: {userId: this.state.drilldownLevel2Data["dbId"]} }})}
                                    buttonIconCls="icon-download"
                                />
                                <AppButton
                                    buttonIconCls="icon-close-delete"
                                    buttonCls="batch-analytics-close-icon"
                                    clickHandler={this.toggleAnalyticsByUDFDrilldown.bind(null, 1)}
                                />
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
                                this.state.exportState.state === "by-learner-export"
                                    ? this.exportExcelByUDFField(this.state.exportState.meta)
                                    : this.exportExcelByUDFValue(this.state.exportState.meta)
                            });
                        }}
                        onCancel={() =>this.setState({showUdfSelectorPopup: false, exportState: {}})}
                    />
                }
            </div>);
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

    exportExcelForMainReport: function(e, fieldId) {
        var currentUDFselected = fieldId ? this.props.userDefinedFields.find(function (fieldData) {
            return fieldData.fieldId === fieldId
        }) : this.state.currentUDFselected;
        this.setState({
            currentUDFselected: currentUDFselected
        }, () => this.showExportDataPopup());

        var fieldName = currentUDFselected.fieldName;

        var params = {}, userSelectedValues = this.state.userSelectedValues;
        params.forFieldId = fieldId ? fieldId : this.state.currentUDFselected.fieldId;
        params.includeInActiveUsers = true;
        params.isReport = true;
        if (this.state.isFilterChanged) {
            userSelectedValues = Skilltron.activity.model.CompletionFunnelsDrilldownModel.getUserSelectedValuesWithTimePeriod(userSelectedValues);
        }
        var urlWithParams = "{0}?{1}".format(Skilltron.app.AppHelper.getAnalyticsDotNet5MicroServiceAPIUrl("v1/admin/completion-ratio/user-defined-fields/report/export"), Skilltron.activity.model.CompletionFunnelsDrilldownModel.getModuleAnalyticsQueryString(params, userSelectedValues));

        var exportRequest = new Heuristix.AjaxCaller({
            serviceUrl: urlWithParams,
            suppressEvents: true,
            headers: [{ name: "Access-Token", value: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken") }],
            parameterString: JSON.stringify({
                fileDetail: {
                    fileName: "CompletionRatioByMetaData-{0}.xlsx".format(Skilltron.app.SimpleFileHelper.getTimestampForFileExport()),
                    workSheetName: S.getLocaleText("analyticsView.completionRatioAnalytics.excelReport.completionReportByUserAttributes").format(fieldName),
                    fileDownloadType: 1,
                    reportName: "Completion report by User Attributes"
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

    exportExcelByUDFField:function(fieldValue){
        var fieldName = this.state.currentUDFselected.fieldName;

        this.showExportDataPopup();

        var params = {};
        if (fieldValue || fieldValue === "") { // for user defined field Value (empty)
            params.fieldId = this.state.currentUDFselected.fieldId;
            params.fieldValue = fieldValue;
        }
        params.fetchUdfDetails = true;
        params.fetchCompletionDetails = true;
        params.fetchManagerDetails = true;
        params.includeInActiveUsers = true;
        params.isReport = true;
        params.fetchAssesmentDetail = true;
        params.fetchAssesmentDetailJSON = true;
        params.timeZoneOffsetInMins = new Date().getTimezoneOffset();
        params.preferredExportUdfFields = JSON.stringify(this.state.preferredExportUdfFields || []);
        var urlWithParams = "{0}?{1}".format(Skilltron.app.AppHelper.getAnalyticsDotNet5MicroServiceAPIUrl("completions/by-learners/report/export"),Skilltron.activity.model.CompletionFunnelsDrilldownModel.getModuleAnalyticsQueryString(params, this.state.userSelectedValues));

        var exportRequest = new Heuristix.AjaxCaller({
            serviceUrl: urlWithParams,
            suppressEvents: true,
            headers: [{ name: "Access-Token", value: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken") }],
            parameterString: JSON.stringify({
                fileDetail: {
                    fileName: "CompletionRatioByMetaData-{0}.xlsx".format(Skilltron.app.SimpleFileHelper.getTimestampForFileExport()),
                    workSheetName: S.getLocaleText("analyticsView.completionRatioAnalytics.excelReport.completionReportByUserAttributes").format(fieldName),
                    fileDownloadType: 1,
                    reportName: "Completion report for {0} by User Attributes {1}".format(S.getLocaleText("common.learners"), fieldValue || fieldValue === "" ? "" : "- {0}".format(fieldName))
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

    exportExcelByUDFValue:function(data,e){
        this.showExportDataPopup();
        
        var params = Utils.extend({});
        if (data.fieldId) {
            params.fieldId = data.fieldId;
        }
        if (data.fieldValue) {
            params.fieldValue = data.fieldValue;
        }
        if (data.userId) {
            params.userId = data.userId;
        }
        params.fetchUdfDetails = true;
        params.fetchManagerDetails = true;
        params.fetchCompletionDetails = true;
        params.fetchModuleSpecificDetails = true;
        params.excludeTimeSpentColumn = true;
        params.includeInActiveUsers = true;
        params.isReport = true;
        params.timeZoneOffsetInMins = new Date().getTimezoneOffset();
        params.preferredExportUdfFields = JSON.stringify(this.state.preferredExportUdfFields || []);
        var urlWithParams = "{0}?{1}".format(Skilltron.app.AppHelper.getAnalyticsDotNet5MicroServiceAPIUrl("completions/by-modules/report/export"),Skilltron.activity.model.CompletionFunnelsDrilldownModel.getModuleAnalyticsQueryString(params, this.state.userSelectedValues));

        var exportRequest = new Heuristix.AjaxCaller({
            serviceUrl: urlWithParams,
            suppressEvents: true,
            headers: [{ name: "Access-Token", value: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken") }],
            parameterString: JSON.stringify({
                fileDetail: {
                    fileName: "CompletionRatioByMetaData-{0}.xlsx".format(Skilltron.app.SimpleFileHelper.getTimestampForFileExport()),
                    workSheetName: data.userId ? "Data for {0}".format(this.state.udfAnalyticsData.userName) : S.getLocaleText("analyticsView.completionRatioAnalytics.excelReport.completionAnalyticsForAllUsers"),
                    fileDownloadType: 1,
                    reportName: "Completion report for {0} {1} by User Attributes".format(S.getLocaleText("common.learner"), S.getLocaleText("common.modules"))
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
    getUDFMainTableHeaders: function () {
        var me = this;
        var defaultColumns = [
            {
                key: "udfName",
                name: this.state.currentUDFselected.fieldName,
                cls: "col-sm-4 col-xs-4 align-left",
                sortable: true,
                searchable: false,
                filterable: false,
                type: Skilltron.model.ColumnType.STRING,
                isClickable: function () {
                    return true;
                },
                onClick: function (data) {
                    me.getDrilldownByUDFAnalyticsData(data);
                }
            },
            {
                key: "learnersCount",
                name: S.getLocaleText("analyticsView.completionRatioAnalytics.learnerCount"),
                cls: "col-sm-2 col-xs-2 text-center",
                sortable: true,
                searchable: false,
                filterable: false,
                type: Skilltron.model.ColumnType.NUMBER
            },
            {
                key: "coursesCount",
                name: S.getLocaleText("analyticsView.completionRatioAnalytics.modulesCountLabel"),
                cls: "col-sm-2 col-xs-2 text-center",
                sortable: true,
                searchable: false,
                filterable: false,
                type: Skilltron.model.ColumnType.NUMBER
            },
            {
                key: "completionRatio",
                name: S.getLocaleText("analyticsView.completionRatioAnalytics.CompletionRatio"),
                cls: "col-sm-2 col-xs-2",
                sortable: true,
                searchable: false,
                filterable: false,
                type: Skilltron.model.ColumnType.NUMBER,
                renderer: function (data) {
                    return (<SkilltronUI.util.ProgressDisplayElement setCompletionAccents={true}
                                                                     animationDuration={1400} trailAccent="accent1"
                                                                     progressElementType="Circle" height={50}
                                                                     width={50} strokeWidth={10}
                                                                     value={Math.round(data.completionRatio)}
                                                                     identifier={"completionRatio-UDF-for{0}".format(data.id)}/>)
                }
            },
        ];

        return defaultColumns;
    },

    changeUDFSelection: function (fieldData) {
        if (this.state.currentUDFselected.fieldId !== fieldData.fieldId) {
            this.state.canShowData ? this.getCompletionRatioByUserDefinedFields(fieldData.fieldId) : this.exportExcelForMainReport(null, fieldData.fieldId);
        }
    },

    getDrilldownTableHeaders: function (addConfiguredUDFColumns) {
        var me = this;
        var defaultColumns = [
            {
                key: "userDisplayName",
                name: S.getLocaleText("common.userFullName"),
                cls: "col-sm-3 col-xs-3 half-string-column",
                sortable: false,
                searchable: false,
                filterable: false,
                type: Skilltron.model.ColumnType.STRING,
                renderer: function (data) {
                    return Skilltron.app.AppHelper.toTitleCase(data.userDisplayName)
                },
                isClickable: function () {
                    return true
                },
                onClick: function (data) {
                    me.switchAnalyticsByUDFLevel2(data);
                }
            },
            {
                key: "userName",
                name: S.getLocaleText("common.userName"),
                cls: "col-sm-3 col-xs-3 half-string-column",
                sortable: false,
                searchable: false,
                filterable: false,
                type: Skilltron.model.ColumnType.STRING
            },
            {
                key: "coursesCount",
                name: S.getLocaleText("analyticsView.completionRatioAnalytics.moduleCount"),
                cls: "col-sm-3 col-xs-3",
                sortable: false,
                searchable: false,
                filterable: false,
                type: Skilltron.model.ColumnType.NUMBER
            },
            {
                key: "completionRatio",
                name: S.getLocaleText("analyticsView.completionRatioAnalytics.CompletionRatio"),
                cls: "col-sm-3 col-xs-3 half-string-column",
                sortable: false,
                searchable: false,
                filterable: false,
                type: Skilltron.model.ColumnType.STRING,
                renderer: function (data) {
                    return (<SkilltronUI.util.ProgressDisplayElement setCompletionAccents={true}
                                                                     animationDuration={1400} trailAccent="accent1"
                                                                     progressElementType="Circle" height={50}
                                                                     width={50} strokeWidth={10}
                                                                     value={Math.round(data.completionRatio)}
                                                                     identifier={"completionRatio-drilldown-UDF-for{0}".format(data.id)}/>);
                }
            },
            {
                key: "avgCompletionPercentage",
                name: S.getLocaleText("analyticsView.completionRatioAnalytics.CompletionLevel"),
                cls: "col-sm-3 col-xs-3 half-string-column",
                sortable: false,
                searchable: false,
                filterable: false,
                type: Skilltron.model.ColumnType.STRING,
                renderer: function (data) {
                    return (<SkilltronUI.util.ProgressDisplayElement setCompletionAccents={true}
                                                                     animationDuration={1400} trailAccent="accent1"
                                                                     progressElementType="Circle" height={50}
                                                                     width={50} strokeWidth={10}
                                                                     value={Math.round(data.avgCompletionPercentage)}
                                                                     identifier={"completionLevel-drilldown-UDF-for{0}".format(data.id)}/>);
                }
            }
        ];

        var udfColumns = [];
        Skilltron.model.User.getUserSearchWidgetConfig().forEach(function (udfColumn) {
            if (udfColumn.key !== 'userFullName' && udfColumn.key !== 'userName') {
                udfColumns.push(udfColumn);
            }
        });

        if (addConfiguredUDFColumns) {
            var columns = defaultColumns.concat(udfColumns);
        }

        return addConfiguredUDFColumns ? columns : defaultColumns;
    },

    switchAnalyticsByUDFLevel2: function (userObject) {
        var userSelectedValues = Skilltron.activity.model.CompletionFunnelsDrilldownModel.getUserSelectedValuesWithTimePeriod(this.state.userSelectedValues);
        var userFilteredValues = JSON.parse(JSON.stringify(this.state.userFilteredValues));
        var userCombinedSelectedValues = this.state.userCombinedSelectedValues;
        userCombinedSelectedValues[this.state.drillDownForAnalyticsByUDF] = {"userFilteredValues":JSON.parse(JSON.stringify(userFilteredValues)), "userSelectedValues": JSON.parse(JSON.stringify(userSelectedValues))};
        var udfAnalyticsData = this.state.udfAnalyticsData;
        udfAnalyticsData.userName = userObject["userName"];
        this.setState({
            drilldownLevel2Data: userObject,
            drillDownForAnalyticsByUDF: 2,
            userSelectedValues: userSelectedValues,
            userFilteredValues: userFilteredValues,
            userCombinedSelectedValues: userCombinedSelectedValues,
        });
    },

    toggleAnalyticsByUDFDrilldown: function (viewState) {
        var userCombinedSelectedValues = this.state.userCombinedSelectedValues;
        var userSelectedValues = userCombinedSelectedValues[viewState] ? userCombinedSelectedValues[viewState].userSelectedValues : JSON.parse(JSON.stringify(this.state.userSelectedValues));
        var userFilteredValues = userCombinedSelectedValues[viewState] ? userCombinedSelectedValues[viewState].userFilteredValues : JSON.parse(JSON.stringify(this.state.userFilteredValues));
        this.setState({
            drillDownForAnalyticsByUDF: viewState,
            isFilterChanged: true,
            userSelectedValues: userSelectedValues,
            userFilteredValues: userFilteredValues
        },function () {
            if (viewState === 0) {
                this.getCompletionRatioByUserDefinedFields();
            }
        });
    },

    getDrilldownByUDFAnalyticsData: function (udfData) {
        var udfAnalyticsData = this.state.udfAnalyticsData;
        var userCombinedSelectedValues = this.state.userCombinedSelectedValues;
        userCombinedSelectedValues[this.state.drillDownForAnalyticsByUDF] = {"userFilteredValues":JSON.parse(JSON.stringify(this.state.userFilteredValues)), "userSelectedValues": JSON.parse(JSON.stringify(this.state.userSelectedValues))};
        udfAnalyticsData.UDFselected = this.state.currentUDFselected.fieldName;
        udfAnalyticsData.UDFvalueSelected = udfData.udfName === "" ? "(empty)" : udfData.udfName;
        var userSelectedValues = Skilltron.activity.model.CompletionFunnelsDrilldownModel.getUserSelectedValuesWithTimePeriod(this.state.userSelectedValues);
        this.setState({
            userUdfFieldsForUsers: [],
            drillDownForAnalyticsByUDF: 1,
            drilldownData: udfData,
            userSelectedValues: userSelectedValues,
            userCombinedSelectedValues: userCombinedSelectedValues
        });
    },


    getDrilldownLevel2TableHeaders: function () {
        var defaultColumns = [
            {
                key: "skillName",
                name: S.getLocaleText("common.skill"),
                cls: "col-sm-2 col-xs-2 align-left",
                sortable: true,
                searchable: false,
                filterable: false,
                type: Skilltron.model.ColumnType.STRING
            },
            {
                key: "moduleName",
                name: S.getLocaleText("common.module"),
                cls: "col-sm-2 col-xs-2 align-left",
                sortable: true,
                searchable: false,
                filterable: false,
                type: Skilltron.model.ColumnType.STRING
            },
            {
                key: "moduleTypeName",
                name: S.getLocaleText("analyticsView.completionRatioAnalytics.moduleTypeLabel"),
                cls: "col-sm-2 col-xs-2 align-left half-string-column",
                sortable: true,
                searchable: false,
                filterable: false,
                type: Skilltron.model.ColumnType.STRING
            },
            {
                key: "completionLevel",
                name: S.getLocaleText("analyticsView.completionRatioAnalytics.CompletionLevel"),
                cls: "col-sm-2 col-xs-2 align-left half-string-column",
                sortable: true,
                searchable: false,
                filterable: false,
                type: Skilltron.model.ColumnType.STRING,
                renderer: function (data) {
                    return (<SkilltronUI.util.ProgressDisplayElement setCompletionAccents={true}
                                                                     animationDuration={1400} trailAccent="accent1"
                                                                     progressElementType="Circle" height={50}
                                                                     width={50} strokeWidth={10}
                                                                     value={Math.round(data.completionLevel)}
                                                                     identifier={"completionRatio-UDF-for{0}".format(data.moduleId)}/>)
                }
            },
            {
                key: "enrolledOn",
                name: S.getLocaleText("analyticsView.completionRatioAnalytics.enrolledOnLabel"),
                cls: "col-sm-2 col-xs-2 align-left",
                sortable: true,
                searchable: false,
                filterable: false,
                type: Skilltron.model.ColumnType.DATE
            },
            {
                key: "completedOn",
                name: S.getLocaleText("analyticsView.completionRatioAnalytics.completedOnLabel"),
                cls: "col-sm-2 col-xs-2 align-left",
                sortable: true,
                searchable: false,
                filterable: false,
                type: Skilltron.model.ColumnType.DATE
            },
            {
                key: "assessments",
                name: S.getLocaleText("analyticsView.completionRatioAnalytics.assessmentsLabel"),
                cls: "col-sm-3 col-xs-3 student-name-ctr course-name-ctr row-padding",
                sortable: true,
                searchable: false,
                filterable: false,
                type: Skilltron.model.ColumnType.VISUAL_NUMBER
            },
            {
                key: "assessmentPercentage",
                name: S.getLocaleText("analyticsView.completionRatioAnalytics.assessmentPercentageLabel"),
                cls: "col-sm-1 col-xs-1 student-name-ctr course-name-ctr row-padding number-expanded-column text-center",
                sortable: true,
                searchable: false,
                filterable: false,
                type: Skilltron.model.ColumnType.NUMBER,
                renderer: function(data){
                    return (
                        (data.assessments === 0 || data.assessmentPercentage === '-') ? '-' : <SkilltronUI.util.ProgressDisplayElement
                            height={50} width={50}
                            value={Math.round(Number(data.assessmentPercentage.split('%')[0]))}
                            progressElementType="Circle"
                            ctrCls="org-report-percent"
                            setCompletionAccents={true}
                            identifier={"assesment-score-percent-{0}".format(data.moduleId)}
                        />
                    );
                }
            },
            {
                key: "assessmentResult",
                name: S.getLocaleText("analyticsView.completionRatioAnalytics.assessmentResultLabel"),
                cls: "col-sm-1 col-xs-1 student-name-ctr course-name-ctr row-padding half-string-column text-center",
                sortable: true,
                searchable: false,
                filterable: false,
                type: Skilltron.model.ColumnType.STRING,
                renderer: function (data) {
                    var assessmentResult;
                    switch (data.assessmentResult) {
                        case "Pass":
                            assessmentResult = (<AppIcon ctrCls={"action"}  iconCls={"icon-correct"} />);
                            break;
                        case "Fail":
                            assessmentResult = (<AppIcon ctrCls={"secondary-button"}  iconCls={"icon-wrong"} />);
                            break;
                        default:
                            assessmentResult = data.assessmentResult;
                            break;
                    }
                    return (assessmentResult)
                }
            }

        ];

        return defaultColumns;
    },

});
