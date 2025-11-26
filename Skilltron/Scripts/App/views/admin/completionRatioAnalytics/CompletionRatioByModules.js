import DisprzPrimaryButton from "../../../components/disprz-components/Button/DisprzPrimaryButton";
import TrainerNavigationHelper from "../../../helpers/Trainer/TrainerNavigationHelper";

SkilltronUI.view.admin.CompletionRatioByModules = React.createClass({
    mixins: [ SkilltronUI.mixin.admin.CompletionDataExportHelperMixin, SkilltronUI.mixin.ProgressExportMixinForMicroService],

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
        return {
            takeCount:50,
            viewState:1, //1 - no modules selected, 2 - fetching, 3 - listing, 4 - modules selected but empty,
            isDataLoading: false,
            isFilterChanged: false,
            selectedModules:[],
            userSelectedValues: [],
            userFilteredValues: {},
            userSelectedData: null,
            showUdfSelectorPopup: false,
            preferredExportUdfFields: [],
            udfOptions: [],
        }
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

    rendereFetchingView: function () {
        return <SkilltronUI.util.EmptyDataView displayMsg={S.getLocaleText("analyticsView.completionRatioAnalytics.modules.retrieveAnalytics")}
                                               iconCls="icon-skill-loading" />;
    },

    rendereSelectModuleView: function () {
        return <SkilltronUI.util.EmptyDataView displayMsg={S.getLocaleText("analyticsView.completionRatioAnalytics.modules.searchSelectModules")}
                                               iconCls="icon-skill-loading" />;
    },

    renderListingView: function () {
        var queryParam = {
            fetchCount: 25,
            offset: ((this.state.currentPaginationIndex || 1) - 1) * 25,
            fetchTotalCount: true,
            fetchUdfDetails: true,
            fetchModuleSpecificDetails: true,
            includeInActiveUsers: true
        };
        return <SkilltronUI.util.UserDataReport
                queryParams={queryParam}
                isSelfPaced={false}
                userDefinedFields={this.props.userDefinedFields}
                userSelectedValues={this.state.userSelectedValues}
                onModuleClick={(moduleData, user, openInNewTab)=> TrainerNavigationHelper.navigateToTrainerModuleScreen(moduleData, user, openInNewTab)}
                user={this.props.user}
                supportLog={true}
                logData={{
                    logSender: "Completion Ratio Analytics",
                    reportLevel: "By Modules",
                    reportPage: 1
                }}
                userSelectedIds={this.state.userSelectedData}
                onFetchUserModuleCompletions={this.checkFetchedDataEmpty}
                displayTime={Skilltron.app.AppHelper.includeTimeInDateField(this.props.user.applicationSettings)}
                isPIIDataSortable={!this.props.user.isPIIDataEncrypted()}
                url={Skilltron.app.AppHelper.getAnalyticsMicroServiceAPIUrl("api/analytics/getLearnerModuleAnalytics")} />;
    },

    renderEmptyView: function () {
        return <SkilltronUI.util.EmptyDataView displayMsg={S.getLocaleText("analyticsView.completionRatioAnalytics.modules.noData")}/>;
    },

    render: function () {
        var mainFilter = <SkilltronUI.util.UserSearchFilter key={"completion-ration-by-user-defined"}
                                                        isSearchInProgress={this.state.isDataLoading}
                                                        onSearch={this.triggerFilter}
                                                        searchFilterLabel={S.getLocaleText("common.filterButton")}
                                                        isFilterChanged={this.state.isFilterChanged}
                                                        userFilteredValues={this.state.userFilteredValues}
                                                        isSearchFilterAsButton={true}
                                                        isTimePeriodFilterAllowed={true}
                                                        toIncludeUserStatusFilter={true}
                                                        datePeriodTypeOptions={Skilltron.app.AppHelper.getCompletionDatePeriodType()}
                                                        user={this.props.user}
                                                        toIncludeTeamFilter={true}
                                                        toIncludeVersionFilter={true}/>;
        var renderUI = "";
        var isButtonsDisabled = this.state.isDownloading ||  this.state.viewState === 1;
        switch(this.state.viewState)
        {
            case 1:
                renderUI = this.rendereSelectModuleView();
                break;
            case 2:
                renderUI = this.rendereFetchingView();
                break;
            case 3:
                renderUI = this.renderListingView();
                break;
            case 4:
                renderUI = this.renderEmptyView();
                break;
        }

        return (
            <div className={"completionFunnel-view"}>
                <div className={"completion-funnel completion-analytics completion-ratio-by-udf "}>
            <div className={"funnel-drilldown-view completion-tables completion-ratio-by-udf-table-ctr completion-funnels completion-analytics-view"}>
                    <div className={"batch-analytics-title-ctr heading-ctr completion-funnel-header exclude-default-filters"}>
                        <AppIcon iconCls="icon-analytics"/>
                        <div className="session-analytics-title">
                            <SkilltronUI.util.AutoSuggestSelector serviceUrl ={"api/module/getModulesForAnalytics"}
                                                                  keyToRender = {"moduleName"}
                                                                  requestType = {"POST"}
                                                                  uniqueKeyIdentifier= {"moduleId"}
                                                                  optionValueRenderer={this.optionValueRenderer}
                                                                  searchPlaceHolderMsg={S.getLocaleText("analyticsView.completionRatioAnalytics.modules.searchModule")}
                                                                  onSearch={this.searchModuleWiseDate}
                                                                    />
                        </div>
                        {!isButtonsDisabled ? mainFilter : ""}
                        <div className="multi-buttons-ctr">
                            <AppButton
                                buttonLabel={
                                    this.state.isDownloading
                                        ? "common.exporting"
                                        : "common.exportToExcel"
                                }
                                buttonCls="session-analytics-export-btn"
                                disabled={isButtonsDisabled || this.state.viewState === 4}
                                clickHandler={() => this.setState({ showUdfSelectorPopup: true })}
                                buttonIconCls="icon-download"
                            />
                        </div>
                    </div>
                    <div className={"content-ctr"} style={{height: "100%"}}>
                        {renderUI}
                    </div>
            </div></div>
            {
                this.state.showUdfSelectorPopup && 
                <SkilltronUI.view.admin.UdfPreferenceSelectorPopup
                    user={this.props.user}
                    isOpen={true}
                    udfOptions={this.state.udfOptions}
                    selectedUdfOptions={this.state.preferredExportUdfFields}
                    onApply={selectedUdfOptions => {
                        this.setState({showUdfSelectorPopup: false, preferredExportUdfFields: selectedUdfOptions}, () => {
                            this.exportExcelByModules();
                        });
                    }}
                    onCancel={() =>this.setState({showUdfSelectorPopup: false})}
                />
            }
            </div>)
    },

    optionValueRenderer: function (data) {
        return  <div className={"option-text"}>
                    {"{0} ({1})".format(data.moduleName,data.skillName)}
                </div>
    },

    checkFetchedDataEmpty: function (isEmpty) {
        if(isEmpty)
        {
            this.setState({
                viewState: 4
            })
        }

    },

    searchModuleWiseDate: function (selectedModules) {
        var selectedModuleIds  = selectedModules.map(function (module) {
           return  module.moduleId;
        });
        selectedModuleIds.sort();
        var userSelectedData = {
            moduleId: selectedModuleIds
        }
        var viewState = 3;
        if(selectedModules.length === 0)
        {
            userSelectedData = null;
            viewState = 1;
        }

        this.setState({
            selectedModules:selectedModules,
            userSelectedData:userSelectedData,
            viewState:viewState
        })
    },

    triggerFilter: function (selections, udfSelectedValues) {
        var userSelectedValues = Skilltron.app.AppHelper.getFilterValues(selections);
        var userFilteredValues = Skilltron.activity.model.CompletionFunnelsDrilldownModel.getUserFilteredValues(selections, udfSelectedValues);
        this.setState({
            isDataLoading: true,
            userSelectedValues: userSelectedValues,
            userFilteredValues: userFilteredValues,
            isFilterChanged: true,
            viewState: 3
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

    exportExcelByModules: function () {
        this.showExportDataPopup();

        var params = {};
        params.fetchUdfDetails = true;
        params.fetchCompletionDetails = true;
        params.fetchModuleSpecificDetails = true;
        params.fetchManagerDetails = true;
        params.isReport = true;
        params.includeInActiveUsers = true;
        params.timeZoneOffsetInMins = new Date().getTimezoneOffset();
        params.preferredExportUdfFields = JSON.stringify(this.state.preferredExportUdfFields || []);
        params.excludeTimeSpentColumn = true;

        var paramString = "";
        if(this.state.userSelectedData)
        {
            var keysArray = Object.keys(this.state.userSelectedData);
            var userSelectedDataArray = [];
            keysArray.forEach(function (key) {
                var dataset = this.state.userSelectedData[key];
                var keyWiseSelectedData = dataset.map(function (data) {
                    return "{0}={1}".format(key,data);
                });
                userSelectedDataArray = userSelectedDataArray.concat(keyWiseSelectedData);
            },this);
            paramString = userSelectedDataArray.join('&');
        }

        var urlWithParams = "{0}?{1}&{2}".format(Skilltron.app.AppHelper.getAnalyticsDotNet5MicroServiceAPIUrl("completions/by-modules/report/export"),Skilltron.activity.model.CompletionFunnelsDrilldownModel.getModuleAnalyticsQueryString(params, this.state.userSelectedValues), paramString);

        var exportRequest = new Heuristix.AjaxCaller({
            serviceUrl: urlWithParams,
            suppressEvents: true,
            headers: [{ name: "Access-Token", value: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken") }],
            parameterString: JSON.stringify({
                fileDetail: {
                    fileName: "{0}-{1}.xlsx".format("CompletionRatioBy{0}".format(S.getLocaleText("common.modules")), Skilltron.app.SimpleFileHelper.getTimestampForFileExport()),
                    workSheetName: S.getLocaleText("analyticsView.completionRatioAnalytics.completionRaioDetailsWorkSheetName"),
                    fileDownloadType: 1,
                    reportName: S.getLocaleText("analyticsView.completionRatioAnalytics.completionDataByModules")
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
