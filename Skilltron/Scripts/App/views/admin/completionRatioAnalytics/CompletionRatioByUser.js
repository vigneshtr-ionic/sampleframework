import TrainerNavigationHelper from "../../../helpers/Trainer/TrainerNavigationHelper";
import DisprzPrimaryButton from "../../../components/disprz-components/Button/DisprzPrimaryButton";

Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.admin");

SkilltronUI.view.admin.CompletionRatioByUser = React.createClass({
    mixins: [SkilltronUI.mixin.admin.CompletionDataExportHelperMixin, SkilltronUI.mixin.ProgressExportMixinForMicroService],

    propTypes: {
        ctrCls: React.PropTypes.string,
        user: React.PropTypes.object,
        skillId: React.PropTypes.number,
        showClearFilterAlert: React.PropTypes.bool
    },

    getDefaultProps: function () {
        return {
            ctrCls: "",
            skillId: 0,
            showClearFilterAlert: true
        };
    },

    getInitialState: function () {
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
            drillDownForAnalyticsByUser: 0, // 0 - default, 1 - drilldown1
            udfAnalyticsData: {UDFselected: "", UDFvalueSelected: "", userName: ""},
            drilldownData: [],
            drilldownUserData: [],
            userSelectedValues: this.props.skillId > 0 ? [] : userSelectedValues,
            userFilteredValues: this.props.skillId > 0 ? {} : userFilteredValues,
            isFetchedDataEmpty: false,
            isFilterChanged: true,
            uploadedUsers: [],
            canShowData: this.props.skillId > 0,
            showUdfSelectorPopup: false,
            preferredExportUdfFields: [],
            udfOptions: [],
            exportState: {}
        };
    },

    componentDidMount: function() {
        this.getPreferredExportUdfFields();
        const udfOptions = this.props.user.organizationalMetaDataFields?.map(x => ({
            id: x.fieldId,
            label: x.fieldName
        })) ?? [];
        this.setState({
            udfOptions: udfOptions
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

    triggerFilter: function (selections, udfSelectedValues, exportType) {
        var userSelectedValues = Skilltron.app.AppHelper.getFilterValues(selections);
        var userFilteredValues = Skilltron.activity.model.CompletionFunnelsDrilldownModel.getUserFilteredValues(selections, udfSelectedValues);
        let isDrillDownExport = exportType === 2 ? true : false;
        const canShowData = this.isDateDiffWithInRange(userFilteredValues?.timePeriodValues?.fromTimePeriod, userFilteredValues?.timePeriodValues?.toTimePeriod);
        this.setState({
            isDataLoading: true,
            userSelectedValues: userSelectedValues,
            userFilteredValues: userFilteredValues,
            canShowData: canShowData,
        }, function() {
            if(!this.state.canShowData) {
                this.setState({
                    showUdfSelectorPopup: true, 
                    exportState: {state: "by-learner-summary-export", meta: isDrillDownExport}
                });
            }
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

    handleExport: function() {
        switch(this.state.exportState.state) {
            case "by-learner-summary-export":
                this.exportExcel(this.state.exportState.meta);
                break;
            case "by-learner-detailed-export":
                this.exportExcelByUser(this.state.exportState.meta); 
                break;
        }
    },

    checkFetchedDataEmpty: function (isEmpty) {
        this.setState({
            isFetchedDataEmpty: isEmpty
        })
    },

    renderDefaultFilter() {
        if (this.state.drillDownForAnalyticsByUser === 0) {
            let searchFilterLabel = this.state.uploadedUsers.length > 0 ? S.getLocaleText("widgets.userSelectionWidget.clearSearchViaUpload") :
                S.getLocaleText("analyticsView.completionRatioAnalytics.filterSearchLabel")
            return <SkilltronUI.util.UserSearchFilter key={"completion-ration-by-user-defined-drilldown"}
                                                      isSearchInProgress={this.state.isDataLoading}
                                                      onSearch={this.triggerFilter}
                                                      searchFilterLabel={searchFilterLabel}
                                                      isFilterChanged={this.state.isFilterChanged}
                                                      userFilteredValues={this.state.userFilteredValues}
                                                      isSearchFilterAsButton={true}
                                                      isTimePeriodFilterAllowed={true}
                                                      datePeriodTypeOptions={Skilltron.app.AppHelper.getCompletionDatePeriodType()}
                                                      user={this.props.user}
                                                      showSearchViaUpload={true}
                                                      uploadedUsers={this.state.uploadedUsers}
                                                      onUploadedUsers={this.onUploadedUsers}
                                                      onClearSearchViaUpload={this.onClearSearchViaUpload}
                                                      toIncludeFYFilter={true}
                                                      toIncludeTeamFilter = {true}
                                                      toIncludeUserStatusFilter = {true}
                                                      checkShowDownloadReportLabel={(fromTimePeriod, toTimePeriod) => !this.isDateDiffWithInRange(fromTimePeriod, toTimePeriod)}
                                                      showClearFilterAlert={this.props.showClearFilterAlert}
                                                      downloadButtonOptions={[S.getLocaleText("common.exportToExcel"), S.getLocaleText("quizView.quizAnalytics.exportDetailedReport")]}
                                                    />;
        }
    },

    onUploadedUsers(users, selections, udfSelectedValues, exportType) {
        const userSelectedValues = this.props.showClearFilterAlert ? this.state.userSelectedValues : Skilltron.app.AppHelper.getFilterValues(selections);
        const userFilteredValues = this.props.showClearFilterAlert ? this.state.userFilteredValues : Skilltron.activity.model.CompletionFunnelsDrilldownModel.getUserFilteredValues(selections, udfSelectedValues);
        const canShowData = this.isDateDiffWithInRange(userFilteredValues?.timePeriodValues?.fromTimePeriod, userFilteredValues?.timePeriodValues?.toTimePeriod);
        let isDrillDownExport = exportType === 2 ? true : false;
        this.setState({
            uploadedUsers: users,
            isDataLoading: true,
            userSelectedValues,
            userFilteredValues,
            canShowData: canShowData
        }, function() {
            if(!this.state.canShowData) {
                this.setState({
                    showUdfSelectorPopup: true, 
                    exportState: {state: "by-learner-summary-export", meta: isDrillDownExport}
                });
            }
        })
    },

    onClearSearchViaUpload() {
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
        this.setState({
            uploadedUsers: [],
            userSelectedValues: this.props.showClearFilterAlert ? this.state.userFilteredValues : userSelectedValues,
            userFilteredValues: this.props.showClearFilterAlert ? this.state.userFilteredValues : userFilteredValues,
            isDataLoading: true,
        })
    },

    render: function () {
        var queryParam = {
            fetchCount: 25,
            offset: ((this.state.currentPaginationIndex || 1) - 1) * 25,
            fetchUdfDetails: true,
            fetchTotalUserCount: true,
            fetchCompletionDetails: true,
            includeInActiveUsers: true
        };
        var toRenderInSkillLevelAnalytics = this.props.skillId > 0;
        if (toRenderInSkillLevelAnalytics) {
            queryParam.skillId = this.props.skillId
        }
        var defaultView = <SkilltronUI.util.UserDataReport
            queryParams={queryParam}
            isSelfPaced={false}
            isReportByUser={true}
            onUserClick={toRenderInSkillLevelAnalytics ? null : this.switchAnalyticsByUserLevel}
            user={this.props.user}
            canFetchData={this.state.canShowData}
            supportLog={true}
            logData={{
                logSender: "Completion Ratio Analytics",
                reportLevel: "By Learner",
                reportPage: 2
            }}
            userSelectedValues={this.state.userSelectedValues}
            userIds={this.state.uploadedUsers}
            isSearchFilterAsButton={true}
            onFetchUserModuleCompletions={this.checkFetchedDataEmpty}
            url={Skilltron.app.AppHelper.getAnalyticsMicroServiceAPIUrl("api/analytics/getLearnerAnalytics")}
            displayTime={Skilltron.app.AppHelper.includeTimeInDateField(this.props.user.applicationSettings)}
            isPIIDataSortable={!this.props.user.isPIIDataEncrypted()}
            showBottomToast={true}
            bottomToastContent={this.props.completionRatioLastUpdatedMessage}/>

        var drilldownLevel2View = null;
        if (this.state.drillDownForAnalyticsByUser === 1) {
            var queryParam = {
                fetchCount: 25,
                offset: ((this.state.currentPaginationIndex || 1) - 1) * 25,
                userId: this.state.drilldownUserData["dbId"],
                fetchTotalCount: true,
                fetchUdfDetails: true,
                fetchModuleSpecificDetails: true,
                includeInActiveUsers: true
            };
            drilldownLevel2View = <SkilltronUI.util.UserDataReport
                queryParams={queryParam}
                isSelfPaced={false}
                userSelectedValues={this.state.userSelectedValues}
                onModuleClick={(moduleData, user, openInNewTab)=> TrainerNavigationHelper.navigateToTrainerModuleScreen(moduleData, user, openInNewTab)}
                user={this.props.user}
                supportLog={true}
                logData={{
                    logSender: "Completion Ratio Analytics",
                    reportLevel: "By Learner",
                    reportPage: 1
                }}
                onFetchUserModuleCompletions={this.checkFetchedDataEmpty}
                displayTime={Skilltron.app.AppHelper.includeTimeInDateField(this.props.user.applicationSettings)}
                isPIIDataSortable={!this.props.user.isPIIDataEncrypted()}
                url={Skilltron.app.AppHelper.getAnalyticsMicroServiceAPIUrl("api/analytics/getLearnerModuleAnalytics")}
                showBottomToast={true}
                bottomToastContent={this.props.completionRatioLastUpdatedMessage}/>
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

        return (
            <div
                className={"completionFunnel-view completion-ration-by-udfs-ctr {0}".format(toRenderInSkillLevelAnalytics ? "skill-level-analytics" : "")}>
                <div
                    className={"completion-funnel completion-analytics completion-ratio-by-udf drilldown-view-state-{0}".format(this.state.drillDownForAnalyticsByUser)}>

                    <div
                        className="funnel-drilldown-view completion-ratio-by-udf-table-ctr completion-ratio-analytics-by-programs completion-analytics">
                        <div className={"batch-analytics-title-ctr heading-ctr completion-analytics-view"}>
                            {!toRenderInSkillLevelAnalytics && <div className="heading-text-ctr">
                                <AppIcon iconCls="icon-analytics"/>
                                <div className="session-analytics-title"
                                     title={S.getLocaleText("analyticsView.completionRatioAnalytics.completionDataforAllUsers")}>
                                    {S.getLocaleText("analyticsView.completionRatioAnalytics.completionDataforAllUsers")}
                                </div>
                            </div>}

                            <div className="multi-buttons-ctr right-btn">
                                {timePeriodRenderer}
                                {this.renderDefaultFilter()}
                                <AppButton
                                    buttonLabel={S.getLocaleText("common.exportToExcel")}
                                    tooltipText={S.getLocaleText("common.exportToExcel")}
                                    buttonCls="session-analytics-export-btn "
                                    disabled={this.state.isDownloading || this.state.isFetchedDataEmpty || !this.state.canShowData}
                                    clickHandler={() => this.setState({showUdfSelectorPopup: true, exportState: {state: "by-learner-summary-export", meta: false}})}
                                    buttonIconCls="icon-download"
                                />
                            </div>
                        </div>
                        {defaultView}
                    </div>

                    {!toRenderInSkillLevelAnalytics && <div
                        className="funnel-drilldown-view completion-ratio-by-udf-table-ctr completion-ratio-analytics-by-programs completion-analytics">
                        <div className={"batch-analytics-title-ctr heading-ctr completion-analytics-view"}>
                            <div className="heading-text-ctr">
                                <AppIcon iconCls="icon-analytics"/>
                                <div className="session-analytics-title"
                                     title={S.getLocaleText("analyticsView.completionRatioAnalytics.completionDataForLabel").format(this.state.udfAnalyticsData.userName)}>
                                    {S.getLocaleText("analyticsView.completionRatioAnalytics.completionDataForLabel").format(this.state.udfAnalyticsData.userName)}
                                </div>
                            </div>

                            <div className="multi-buttons-ctr right-btn">
                                {timePeriodRenderer}
                                <AppButton
                                    buttonLabel={S.getLocaleText("analyticsView.completionRatioAnalytics.exportAllDataByUserLabel")}
                                    tooltipText={S.getLocaleText("analyticsView.completionRatioAnalytics.exportAllDataByUserLabel")}
                                    buttonCls="session-analytics-export-btn "
                                    disabled={this.state.isDownloading}
                                    clickHandler={() => this.setState({showUdfSelectorPopup: true, exportState: {state: "by-learner-summary-export", meta: true}})}
                                    buttonIconCls="icon-domulti-buttons-ctrwnload"
                                />
                                <AppButton
                                    buttonLabel={S.getLocaleText("common.exportToExcel")}
                                    tooltipText={S.getLocaleText("common.exportToExcel")}
                                    buttonCls="session-analytics-export-btn "
                                    disabled={this.state.isDownloading}
                                    clickHandler={() => this.setState({showUdfSelectorPopup: true, exportState: {state: "by-learner-detailed-export", meta:{userId: this.state.drilldownUserData["dbId"], displayName: this.state.drilldownUserData["userName"]}}})}
                                    buttonIconCls="icon-download"
                                />
                                <AppButton
                                    buttonIconCls="icon-close-delete"
                                    buttonCls="batch-analytics-close-icon"
                                    clickHandler={this.toggleAnalyticsByUDFDrilldown.bind(null, 0)}
                                />
                            </div>
                        </div>
                        {drilldownLevel2View}
                    </div>}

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
                                this.handleExport();
                            });
                        }}
                        onCancel={() =>this.setState({showUdfSelectorPopup: false, exportState: {}})}
                    />
                }
            </div>
        );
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

    exportExcel: function (toDownloadConsolidatedData) {
        this.showExportDataPopup();

        var downloadAnalyticsUrl = toDownloadConsolidatedData === true ? "completions/by-modules/report/export" : "completions/by-learners/report/export";
        var params = Utils.extend({});
        params.fetchUdfDetails = true;
        params.fetchManagerDetails = true;
        params.fetchCompletionDetails = true;
        params.isReport = true;
        params.includeInActiveUsers = true;
        params.timeZoneOffsetInMins = new Date().getTimezoneOffset();
        params.preferredExportUdfFields = JSON.stringify(this.state.preferredExportUdfFields || []);
        if (this.props.skillId > 0) {
            params.skillId = this.props.skillId;
        }

        const userIds = this.state.uploadedUsers.reduce((userIds, userId) => `${userIds}&uId=${userId}`, '')
        var urlWithParams = "{0}?{1}{2}".format(Skilltron.app.AppHelper.getAnalyticsDotNet5MicroServiceAPIUrl(downloadAnalyticsUrl), Skilltron.activity.model.CompletionFunnelsDrilldownModel.getModuleAnalyticsQueryString(params, this.state.userSelectedValues), userIds);
        var exportRequest = new Heuristix.AjaxCaller({
            serviceUrl: urlWithParams,
            suppressEvents: true,
            headers: [{ name: "Access-Token", value: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken") }],
            parameterString: JSON.stringify({
                fileDetail: {
                    fileName: "CompletionRatioByMetaData-{0}.xlsx".format(Skilltron.app.SimpleFileHelper.getTimestampForFileExport()),
                    workSheetName: S.getLocaleText("analyticsView.completionRatioAnalytics.excelReport.completionAnalyticsForAllUsers"),
                    fileDownloadType: 1,
                    reportName: toDownloadConsolidatedData === true ? "Completion ratio consolidated analytics for all users" : "Completion ratio analytics for all users"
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

    exportExcelByUser: function (data, e) {
        this.showExportDataPopup();

        var params = Utils.extend({});
        if (data.userId) {
            params.userId = data.userId;
        }
        params.fetchUdfDetails = true;
        params.fetchCompletionDetails = true;
        params.fetchModuleSpecificDetails = true;
        params.isReport = true;
        params.includeInActiveUsers = true;
        params.fetchManagerDetails = true;
        params.timeZoneOffsetInMins = new Date().getTimezoneOffset();
        params.preferredExportUdfFields = JSON.stringify(this.state.preferredExportUdfFields || []);
        params.excludeTimeSpentColumn = true;
        var urlWithParams = "{0}?{1}".format(Skilltron.app.AppHelper.getAnalyticsDotNet5MicroServiceAPIUrl("completions/by-modules/report/export"), Skilltron.activity.model.CompletionFunnelsDrilldownModel.getModuleAnalyticsQueryString(params, this.state.userSelectedValues));
        var exportRequest = new Heuristix.AjaxCaller({
            serviceUrl: urlWithParams,
            suppressEvents: true,
            headers: [{ name: "Access-Token", value: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken") }],
            parameterString: JSON.stringify({
                fileDetail: {
                    fileName: "CompletionRatioByMetaData-{0}.xlsx".format(Skilltron.app.SimpleFileHelper.getTimestampForFileExport()),
                    workSheetName: "Data for {0}".format(this.state.udfAnalyticsData.userName),
                    fileDownloadType: 1,
                    reportName: S.getLocaleText("analyticsView.completionRatioAnalytics.excelReport.completionRatioForUserReportName").format(data.displayName?.trim() || '')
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

    switchAnalyticsByUserLevel: function (userObject) {
        var udfAnalyticsData = this.state.udfAnalyticsData;
        udfAnalyticsData.userName = userObject["userName"];
        this.setState({
            drilldownUserData: userObject,
            drillDownForAnalyticsByUser: 1
        });
    },

    toggleAnalyticsByUDFDrilldown: function (viewState) {
        this.setState({
            drillDownForAnalyticsByUser: viewState,
            isFilterChanged: true
        });
    }

});
