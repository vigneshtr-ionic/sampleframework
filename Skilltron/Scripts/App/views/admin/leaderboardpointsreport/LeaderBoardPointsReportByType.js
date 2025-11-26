Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.admin");

SkilltronUI.view.admin.LeaderboardPointsReportByType = React.createClass({
    mixins: [SkilltronUI.mixin.ProgressExportMixinForMicroService],

    propTypes: {
        ctrCls: React.PropTypes.string,
        user: React.PropTypes.object
    },

    getDefaultProps: function () {
        return {
            ctrCls: ""
        };
    },

    getInitialState: function () {
        return {
            isDataLoading: false,
            isFilterChanged: false,
            isFetchedDataEmpty: false,
            userFilteredValues: []
        };
    },

    triggerFilter: function (selections, udfSelectedValues) {
        var userSelectedValues = Skilltron.app.AppHelper.getFilterValues(selections);
        if(selections.fromTimePeriod){
            selections.fromTimePeriod = moment(selections.fromTimePeriod)
        }

        if(selections.toTimePeriod){
            selections.toTimePeriod = moment(selections.toTimePeriod)
        }
        var userFilteredValues = Skilltron.activity.model.CompletionFunnelsDrilldownModel.getUserFilteredValues(selections, udfSelectedValues);
        var fromDateFound = false;
        userSelectedValues.forEach(function(value,i){
            var fromTimePeriod = value["fromTimePeriod"] || "";
            var toTimePeriod = value["toTimePeriod"] || "";

            if(fromTimePeriod){
                userSelectedValues[i].fromDate = fromTimePeriod;
                delete userSelectedValues[i].fromTimePeriod;
                fromDateFound = true;
            }

            if(toTimePeriod){
                userSelectedValues[i].toDate = toTimePeriod;
                delete userSelectedValues[i].toTimePeriod;
                fromDateFound = false;
            }
        });
        if(fromDateFound) {
            userSelectedValues.push({toDate : new Date().toISOString()});
        }

        this.setState({
            isDataLoading: true,
            userSelectedValues: userSelectedValues,
            userFilteredValues: userFilteredValues
        })
    },

    renderDefaultFilter: function () {
        return <SkilltronUI.util.UserSearchFilter key={"leaderboard-points-report-learner-view-2"}
                                                               isSearchInProgress={this.state.isDataLoading}
                                                               onSearch={this.triggerFilter}
                                                               searchFilterLabel={S.getLocaleText("admin.leaderboardpointsreport.filterSearchLabel")}
                                                               isFilterChanged={this.state.isFilterChanged}
                                                               userFilteredValues={this.state.userFilteredValues}
                                                               isSearchFilterAsButton={true}
                                                               isTimePeriodFilterAllowed={true}
                                                               user={this.props.user} 
                                                               toIncludeTimeSelection={false} />;

    },

    checkFetchedDataEmpty: function (isEmpty) {
        this.setState({
            isFetchedDataEmpty: isEmpty
        })
    },

    render: function () {
        var queryParams = {
            fetchCount: 30
        };
        var allLearnersView = <SkilltronUI.util.UserDataReport
        emptyDataMessage={S.getLocaleText("admin.leaderboardpointsreport.noDataMessage")}
        fetchingMessage={S.getLocaleText("admin.leaderboardpointsreport.fetchingMessage")}
        user={this.props.user}
        supportLog={true}
        logData={{
            logSender: "Leaderboard Points Report",
            reportLevel: "By Type",
            reportPage: 1
        }}
        queryParams={queryParams}
        columns={this.getColumns()}
        resultFormatter={this.getResultFormat}
        onFetchUserModuleCompletions={this.checkFetchedDataEmpty}
        userSelectedValues={this.state.userSelectedValues}
        isSearchFilterAsButton={true}
        url={Skilltron.app.AppHelper.getAnalyticsMicroServiceAPIUrl("api/analytics/getLeaderboardPointsByType")} />

        return (
            <div className={"leaderboard-points-report-ctr"}>
                <div className={"learners-list-full-view type-view"}>
                    <div className={"learner-list-wrapper"}>
                        <div className="header-ctr">
                            <div className="header-text-ctr">
                                <AppIcon iconCls="icon-analytics" className="leaderboard-icon"/>
                                <div className="header-text" title={S.getLocaleText("admin.leaderboardpointsreport.byType.title")}>
                                    {S.getLocaleText("admin.leaderboardpointsreport.byType.title")}
                                </div>
                            </div>
                            <div className="multi-buttons-ctr exclude-default-filters">
                                {this.renderDefaultFilter()}
                                <AppButton
                                    buttonLabel={S.getLocaleText("admin.leaderboardpointsreport.exportToExcel")}
                                    tooltipText={S.getLocaleText("admin.leaderboardpointsreport.exportToExcel")}
                                    buttonCls=""
                                    disabled={this.state.isDownloading || this.state.isFetchedDataEmpty}
                                    clickHandler={this.exportExcel}
                                />
                            </div>
                        </div>
                        {allLearnersView}
                    </div>
                </div>
            </div>
        );
    },

    exportExcel: function () {
        var downloadLeaderboardPointsByTypeUrl = "api/analytics/downloadLeaderboardPointsByType";
        var request = Utils.extend({}),params = {};
        var fileName = "Leaderboard-Points-By-Type";
        request.urlWithParams = "{0}?{1}".format(Skilltron.app.AppHelper.getAnalyticsMicroServiceAPIUrl(downloadLeaderboardPointsByTypeUrl),Skilltron.activity.model.CompletionFunnelsDrilldownModel.getModuleAnalyticsQueryString(params, this.state.userSelectedValues || []));
        request.bodyParams = {"workSheetName":"LeaderboardPointsByType", "fileName": "{0}-{1}.xlsx".format(fileName, Skilltron.app.SimpleFileHelper.getTimestampForFileExport())};
        var logData = {
            logSender: "Leaderboard Points Report",
            reportLevel: "By Type",
            reportPage: 1
        };
        this.getExcelExport(request, true, logData, this.props.user);
    },

    getResultFormat: function (fetchResult) {
        var categorizedPointsList = fetchResult.sort(function (value1, value2) {
            var statusA = value1.category == undefined ? '' : value1.category.toUpperCase();
            var statusB = value2.category == undefined ? '' : value2.category.toUpperCase();
            if (statusA < statusB) {
                return 1;
            }
            if (statusA > statusB) {
                return -1;
            }
            return 0;
        });
        var list = categorizedPointsList, totalUserCount = list.length || 0;
        var outputResult = {
            list: list,
            totalUserCount: totalUserCount
        }
        return outputResult;
    },

    getColumns: function () {
        var columns = [];
        columns.push({
            key: "event",
            name: S.getLocaleText("admin.leaderboardpointsreport.leaderboardColumns.event"),
            cls: "break-long-text long-string-column",
            sortable: true,
            type: Skilltron.model.ColumnType.STRING
        });

        columns.push({
            key: "category",
            name: "Category",
            cls: "break-long-text half-string-column",
            sortable: true,
            type: Skilltron.model.ColumnType.STRING
        });

        columns.push({
            key: "points",
            name: S.getLocaleText("admin.leaderboardpointsreport.leaderboardColumns.points"),
            cls: "break-long-text long-string-column",
            sortable: true,
            type: Skilltron.model.ColumnType.VISUAL_NUMBER
        });

        return columns;
    }
});
