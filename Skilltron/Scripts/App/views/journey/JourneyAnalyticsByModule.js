Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view");

SkilltronUI.view.JourneyAnalyticsByModule = React.createClass({
    mixins: [SkilltronUI.mixin.DataFetchAndDisplayMixin, SkilltronUI.mixin.ProgressExportMixinForMicroService],

    propTypes: {
        user: React.PropTypes.object,
        journeyData: React.PropTypes.object
    },

    getInitialState: function () {
        return {
            journayAnalyticsData: null,
            totalCount: 0,
            currentPaginationIndex: 0,
            isDataLoading: false,
            pageLoadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING,
            pageSize: 20,
            skipCount: 0,
            includeInActiveUsers: true
        }
    },

    componentDidMount: function () {
        this.getAnalyticsData();
    },

    showEmptyData: function () {
        return <SkilltronUI.util.EmptyDataView ctrCls={"empty-journey-analytics " + this.props.ctrCls}
                                               displayMsg={S.getLocaleText("skillDetailedView.journey.analyticsView.emptyDataMsg")}
                                               iconCls="icon-buzz-bubbles"/>;
    },

    showFetchingMessage: function () {
        return <SkilltronUI.util.EmptyDataView ctrCls={"empty-journey-analytics " + this.props.ctrCls}
                                               displayMsg={S.getLocaleText("skillDetailedView.journey.analyticsView.fetchingAnalyticsLabel")}
                                               iconCls="icon-buzz-bubbles"/>;
    },

    showData: function () {
        var columns = [
            {
                key: "elementName",
                name: S.getLocaleText("skillDetailedView.journey.analyticsView.elementNameLabel"),
                cls: "",
                sortable: true,
                searchable: false,
                filterable: false,
                type: Skilltron.model.ColumnType.STRING
            },
            {
                key: "elementType",
                name: S.getLocaleText("skillDetailedView.journey.analyticsView.elementTypeLabel"),
                cls: "",
                sortable: true,
                searchable: false,
                filterable: false,
                type: Skilltron.model.ColumnType.STRING
            },
            {
                key: "elementUpdatedOn",
                name: S.getLocaleText("skillDetailedView.journey.analyticsView.elementUpdatedOnLabel"),
                cls: "",
                sortable: true,
                searchable: false,
                filterable: false,
                type: Skilltron.model.ColumnType.DATE,
                renderer: function (data) {
                    return data.elementUpdatedOn ? moment(data.elementUpdatedOn).format(Skilltron.app.StaticDataHelper.getReportDateFormat()) : "-";
                }
            },
            {
                key: "assignedLearnersCount",
                name: S.getLocaleText("skillDetailedView.journey.analyticsView.assignedLearnersLabel"),
                cls: "",
                sortable: true,
                searchable: false,
                filterable: false,
                type: Skilltron.model.ColumnType.NUMBER,
                rowInfoText: S.getLocaleText("skillDetailedView.journey.analyticsView.learnersEnrolledTooltip"),
                renderer: function (data) {
                    return data.assignedLearnersCount === 0 ? '-' : data.assignedLearnersCount;
                }
            },
            {
                key: "completedLearnersCount",
                name: S.getLocaleText("skillDetailedView.journey.analyticsView.completedLearnersLabel"),
                cls: "",
                sortable: true,
                searchable: false,
                filterable: false,
                type: Skilltron.model.ColumnType.NUMBER,
                renderer: function (data) {
                    return data.completedLearnersCount === 0 ? '-' : data.completedLearnersCount;
                }
            },
            {
                key: "completionPercentage",
                name: S.getLocaleText("analyticsView.completionRatioAnalytics.CompletionPercentage"),
                cls: "",
                sortable: true,
                searchable: false,
                filterable: false,
                type: Skilltron.model.ColumnType.NUMBER,
                rowInfoText: S.getLocaleText("skillDetailedView.journey.analyticsView.completionPercentageTooltip"),
                renderer: function (data) {
                    return (<SkilltronUI.util.ProgressDisplayElement setCompletionAccents={true}
                                                                     animationDuration={1400}
                                                                     trailAccent="accent1"
                                                                     progressElementType="Circle" height={50}
                                                                     width={50} strokeWidth={10}
                                                                     value={Math.round(data.completionPercentage)}
                                                                     identifier={"completionRatio-UDF-for{0}".format(data.identifier.replaceAll(' ', '_'))}/>)
                }
            },
            {
                key: "completionPercentageTotalAudience",
                name: S.getLocaleText("analyticsView.completionRatioAnalytics.completionPercentageTotalAudience"),
                cls: "",
                sortable: true,
                searchable: false,
                filterable: false,
                type: Skilltron.model.ColumnType.NUMBER,
                rowInfoText: S.getLocaleText("skillDetailedView.journey.analyticsView.completionPercentageTotalAudienceTooltip"),
                renderer: function (data) {
                    return (<SkilltronUI.util.ProgressDisplayElement setCompletionAccents={true}
                                                                     animationDuration={1400}
                                                                     trailAccent="accent1"
                                                                     progressElementType="Circle" height={50}
                                                                     width={50} strokeWidth={10}
                                                                     value={Math.round(data.completionPercentageTotalAudience)}
                                                                     identifier={"completionRatio-UDF-for{0}totalaudience".format(data.identifier.replaceAll(' ', '_'))}/>)
                }
            }
        ];

        var buttonLabel = S.getLocaleText("common.export");
        if (this.state.isDownloading) {
            buttonLabel = S.getLocaleText("common.exporting");
        }

        return <div className={"journey-analytics-container journey-module-analytics-ctr"}>
            <AppButton clickHandler={this.onExportClick}
                       disabled={this.state.isDownloading}
                       buttonLabel={buttonLabel}
                       buttonCls="export-journey-btn"/>
            <div className={"journey-analytics-filter-container"}>
                <SkilltronUI.util.Checkbox         checked={this.state.includeInActiveUsers}
                                                   checkBoxLabel = {S.getLocaleText("skillDetailedView.journey.analyticsView.includeInactive")}
                                                   cls={"user-status-checkbox"}
                                                   onCheckboxChange={this.toggleUserStatus}/>
            </div>
            <SkilltronUI.util.SearchWidgetV2 key={this.state.updateKey} nonSelectable={true}
                                             rowsData={this.state.journayAnalyticsData}
                                             onPageIndexChange={this.handlePageIndexChange}
                                             currentPaginationIndex={this.state.currentPaginationIndex}
                                             isPagingNeeded={true}
                                             serverSidePaging={false}
                                             columns={columns}
                                             identifierColumn="identifier"
                                             ctrCls={" col-xs-12 journey-analytics by-elements "}
                                             editable={false}
                                             deletable={false}
                                             totalCount={this.state.totalCount}
                                             isProcessing={this.state.isDataLoading}
                                             pagingType={Skilltron.model.PagingType.LOAD_MORE}
                                             pageLoadingState={this.state.pageLoadingState}
                                             pageSize={this.state.pageSize}
                                             searchable={false}
                                             hideBottomButtons={true}
                                             toShowRecordCount={true}
            />
        </div>;
    },


    toggleUserStatus: function () {
        var includeInActiveUsers = !this.state.includeInActiveUsers;
        this.setState({
            includeInActiveUsers:includeInActiveUsers,
            isDataLoading: true,
            currentPaginationIndex:0
        },this.getAnalyticsData)
    },

    getAnalyticsData: function () {
        var me = this;
        var getJourneyAnalyticsOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getAnalyticsDotNet5MicroServiceAPIUrl("journeys/{0}/report/by-elements?includeInActiveUsers={1}&timezoneOffsetInMins={2}".format(this.props.journeyData.journeyId,this.state.includeInActiveUsers,new Date().getTimezoneOffset())),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            headers: [{ name: "Access-Token", value: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken")}],
            callback: function (responseText) {
                var analyticsData = JSON.parse(responseText);
                analyticsData.items.forEach(function (elementList, index) {
                    elementList['identifier'] = '{0}{1}{2}'.format(elementList.elementId, index ,elementList.elementType).replace(" ","-");
                });
                me.setState({
                    journayAnalyticsData: analyticsData.items,
                    totalCount: analyticsData.totalCount,
                    updateKey: new Date().valueOf(),
                    isDataLoading: false,
                    loadingState: (analyticsData.items.length > 0) ? SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE : SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_BUT_EMPTY
                });
            }
        });
        getJourneyAnalyticsOperation.submitRequest();
    },

    onExportClick: function () {
        var request = Utils.extend({}), params = Utils.extend({}), summary = {};
        var exportTitle= S.getLocaleText("skillDetailedView.journey.analyticsView.journeyName");
        summary[exportTitle] = this.props.journeyData.name;
        params.timezoneOffsetInMins = new Date().getTimezoneOffset();
        params.fetchUdfDetails = true;
        params.fetchCompletionDetails = true;
        params.fetchModuleSpecificDetails = true;
        params.isReport = true;
        params.includeInActiveUsers = true;
        params.journeyId = this.props.journeyData.journeyId;
        params.timeZoneOffsetInMins = new Date().getTimezoneOffset();
        request.urlWithParams = Skilltron.app.AppHelper.getAnalyticsDotNet5MicroServiceAPIUrl("journeys/{0}/report/by-elements?includeInActiveUsers={1}&isReport=true&timezoneOffsetInMins={2}".format(this.props.journeyData.journeyId,this.state.includeInActiveUsers,params.timezoneOffsetInMins));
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
            var paramString = userSelectedDataArray.join('&');
            request.urlWithParams = [request.urlWithParams,paramString].join('&');
        }
        request.bodyParams = {"workSheetName":"Analytics", "fileName": "{0}-{1}.xlsx".format(this.props.journeyData.name, moment().format('MM-DD-YYYY HH:MM')), "summary": summary};
        this.getExcelExport(request);
    },
});