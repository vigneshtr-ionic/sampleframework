Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.admin");

SkilltronUI.view.admin.LeaderboardPointsReportByLearner = React.createClass({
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
            drillDownForReportByLearner: 0,
            isDataLoading: false,
            isFilterChanged: false,
            isFetchedDataEmpty: false,
            userFilteredValues: [],
            drilldownUserData: [],
            leaderboardPointsReport: []
        };
    },

    triggerFilter: function (selections, udfSelectedValues) {
        var userSelectedValues = Skilltron.app.AppHelper.getFilterValues(selections);
        var sortedUserSelectedValues = userSelectedValues.sort(function (value1, value2) {
            var statusA = value1.fieldId;
            var statusB = value2.fieldId;
            if (statusA < statusB) {
                return -1;
            }
            if (statusA > statusB) {
                return 1;
            }
            return 0;
        });

        var fromDateFound = false;
        sortedUserSelectedValues.forEach(function(value,i){
            var fromTimePeriod = value["fromTimePeriod"] || "";
            var toTimePeriod = value["toTimePeriod"] || "";

            if(fromTimePeriod){
                sortedUserSelectedValues[i].fromDate = fromTimePeriod;
                delete sortedUserSelectedValues[i].fromTimePeriod;
                fromDateFound = true;
            }

            if(toTimePeriod){
                sortedUserSelectedValues[i].toDate = toTimePeriod;
                delete sortedUserSelectedValues[i].toTimePeriod;
                fromDateFound = false;
            }
        });
        if(fromDateFound) {
            sortedUserSelectedValues.push({toDate : new Date().toISOString()});
        }

        if(selections.fromTimePeriod){
            selections.fromTimePeriod = moment(selections.fromTimePeriod)
        }

        if(selections.toTimePeriod){
            selections.toTimePeriod = moment(selections.toTimePeriod)
        }

        var userFilteredValues = Skilltron.activity.model.CompletionFunnelsDrilldownModel.getUserFilteredValues(selections, udfSelectedValues);

        this.setState({
            isDataLoading: true,
            userSelectedValues: sortedUserSelectedValues,
            userFilteredValues: userFilteredValues
        })
    },

    renderDefaultFilter: function () {
        var defaultFilter = null;
        var additionalUserFilters = [{
                type: "list",
                key: "userStatus",
                label: S.getLocaleText("common.userStatus"),
                options: Skilltron.model.User.getUserStatusOptions()
        }];

        if (this.state.drillDownForReportByLearner === 0) {
            defaultFilter = <SkilltronUI.util.UserSearchFilter key={"leaderboard-points-report-learner-view-1"}
                                                               isSearchInProgress={this.state.isDataLoading}
                                                               onSearch={this.triggerFilter}
                                                               searchFilterLabel={S.getLocaleText("admin.leaderboardpointsreport.filterSearchLabel")}
                                                               isFilterChanged={this.state.isFilterChanged}
                                                               userFilteredValues={this.state.userFilteredValues}
                                                               isSearchFilterAsButton={true}
                                                               isTimePeriodFilterAllowed={true}
                                                               additionalUserFilters={additionalUserFilters}
                                                               user={this.props.user}
                                                               toIncludeTimeSelection={false} />;
        }
        return defaultFilter;
    },

    checkFetchedDataEmpty: function (isEmpty) {
        this.setState({
            isFetchedDataEmpty: isEmpty
        })
    },

    render: function () {
        var queryParam = {
            fetchCount: 25,
            offset: ((this.state.currentPaginationIndex || 1) - 1) * 25,
            isAdmin: true
        };
        var allLearnersView = <SkilltronUI.util.UserDataReport
        emptyDataMessage={S.getLocaleText("admin.leaderboardpointsreport.noDataMessage")}
        fetchingMessage={S.getLocaleText("admin.leaderboardpointsreport.fetchingMessage")}
        queryParams={queryParam}
        columns={this.getColumns()}
        resultFormatter={this.getResultFormat}
        user={this.props.user}
        supportLog={true}
        logData={{
            logSender: "Leaderboard Points Report",
            reportLevel: "By Learner",
            reportPage: this.state.drillDownForReportByLearner === 0 ? 1 : 2
        }}
        userSelectedValues={this.state.userSelectedValues}
        isSearchFilterAsButton={true}
        onFetchUserModuleCompletions={this.checkFetchedDataEmpty}
        url={Skilltron.app.AppHelper.getAnalyticsMicroServiceAPIUrl("api/analytics/getLeaderboardDetails")} /> //Skilltron.app.AppHelper.getModularMonolithApiUrl("api/leaderboard/ranks")

        var drilldownLevel2View = "";
        if (this.state.drillDownForReportByLearner === 1) {
            drilldownLevel2View =  <SkilltronUI.util.UserLeaderboardLogsView
                                        user={this.props.user}
                                        userId={this.state.drilldownUserData["userId"]}
                                    />;

        }

        return (
            <div className={"leaderboard-points-report-ctr"}>
                <div className={"learners-list-full-view drill-down-view-state-{0}".format(this.state.drillDownForReportByLearner)}>

                    <div className={"learner-list-wrapper"}>
                        <div className="header-ctr">
                            <div className="header-text-ctr">
                                <AppIcon iconCls="icon-analytics" className="leaderboard-icon"/>
                                <div className="header-text" title={S.getLocaleText("admin.leaderboardpointsreport.byLearner.title")}>
                                    {S.getLocaleText("admin.leaderboardpointsreport.byLearner.title")}
                                </div>
                            </div>
                            <div className="multi-buttons-ctr">
                                {this.renderDefaultFilter()}
                                <AppButton
                                    buttonLabel={S.getLocaleText("admin.leaderboardpointsreport.exportToExcel")}
                                    tooltipText={S.getLocaleText("admin.leaderboardpointsreport.exportToExcel")}
                                    buttonCls=""
                                    disabled={this.state.isDownloading || this.state.isFetchedDataEmpty}
                                    clickHandler={this.exportExcel.bind(null, false,{})}
                                />
                            </div>
                        </div>
                        {allLearnersView}
                    </div>

                    <div className="learner-list-wrapper">
                        <div className={"header-ctr"}>
                            <div className="header-text-ctr">
                                <AppIcon iconCls="icon-analytics" className="leaderboard-icon"/>
                                <div className="header-text" title={S.getLocaleText("admin.leaderboardpointsreport.byLearner.drilldownTitle").format(this.state.drilldownUserData["userFullName"])}>
                                    {S.getLocaleText("admin.leaderboardpointsreport.byLearner.drilldownTitle").format(this.state.drilldownUserData["userFullName"])}
                                </div>
                            </div>

                            <div className="multi-buttons-ctr">
                                <AppButton
                                    buttonLabel={S.getLocaleText("admin.leaderboardpointsreport.exportAllDataToExcel")}
                                    tooltipText={S.getLocaleText("admin.leaderboardpointsreport.exportAllDataToExcel")}
                                    buttonCls=""
                                    disabled={this.state.isDownloading}
                                    clickHandler={this.exportExcel.bind(null, true,{})}
                                />
                                <AppButton
                                    buttonLabel={S.getLocaleText("admin.leaderboardpointsreport.exportToExcel")}
                                    tooltipText={S.getLocaleText("admin.leaderboardpointsreport.exportToExcel")}
                                    buttonCls=""
                                    disabled={this.state.isDownloading}
                                    clickHandler={this.exportExcel.bind(this, true,{ userId: this.state.drilldownUserData["userId"] })}
                                />
                                <AppButton
                                    buttonIconCls="icon-close-delete"
                                    buttonCls="learner-drilldown-close-icon"
                                    clickHandler={this.toggleDrilldown.bind(null, 0)}
                                />
                            </div>
                        </div>
                        {drilldownLevel2View}
                    </div>

                </div>
            </div>
        );
    },

    exportExcel: function (toDownloadConsolidatedData, userData) {
        var downloadAnalyticsUrl = "api/analytics/{0}".format(toDownloadConsolidatedData === true ? "downloadLeaderboardLog" : "downloadLeaderboardDetails");
        var request = Utils.extend({}), params = Utils.extend({});

        var fileName = toDownloadConsolidatedData ? userData ? "Detailed-Leaderboard-Points-Report-Of-learner-{0}".format(this.state.drilldownUserData["userName"])
                            : "Detailed-Leaderboard-Points-Report-Of-All-learners" : "Leaderboard-Points-Report-Of-All-learners";

        params.isReport = true;
        if(!toDownloadConsolidatedData){
            params.isAdmin = true;
        }
        if(userData.userId){
            params.userId = userData.userId
        }

        request.urlWithParams = "{0}?{1}".format(Skilltron.app.AppHelper.getAnalyticsMicroServiceAPIUrl(downloadAnalyticsUrl),Skilltron.activity.model.CompletionFunnelsDrilldownModel.getModuleAnalyticsQueryString(params, this.state.userSelectedValues || []));
        request.bodyParams = {"workSheetName":"LeaderboardPointsReport", "fileName": "{0}-{1}.xlsx".format(fileName, Skilltron.app.SimpleFileHelper.getTimestampForFileExport())};
        var logData = {
            logSender: "Leaderboard Points Report",
            reportLevel: "By Learner",
            reportPage: this.state.drillDownForReportByLearner === 0 ? 1 : 2
        };
        this.getExcelExport(request, true, logData, this.props.user);
    },

    switchLearnerByToUserLevel: function (userObject) {
        this.setState({
            drilldownUserData: userObject,
            drillDownForReportByLearner: 1
        });
    },

    toggleDrilldown: function (viewState) {
        this.setState({
            drillDownForReportByLearner: viewState,
            isFilterChanged: true
        });
    },

    getResultFormat: function (fetchResult) {
        var list = fetchResult.allUsers ? fetchResult.allUsers : fetchResult ,
            totalUserCount = list.length === 0 ? 0 : fetchResult.searchCount ? fetchResult.searchCount : fetchResult.totalUsersCount ? fetchResult.totalUsersCount : fetchResult[0].totalCount ? fetchResult[0].totalCount : fetchResult.length ? fetchResult.length : 0;
        var outputResult = {
            list: list,
            totalUserCount: totalUserCount
        }
        this.setState({leaderboardPointsReport:list});
        return outputResult;
    },

    getColumns: function () {
        var columns = [], me=this;
        var isSortalble = !this.props.user.isPIIDataEncrypted();
        if(this.state.drillDownForReportByLearner === 0) {
            columns = columns.concat([
                {
                    key: "userFullName",
                    name: S.getLocaleText("common.userFullName"),
                    cls: "break-long-text half-string-column",
                    sortable: isSortalble,
                    type: Skilltron.model.ColumnType.STRING,
                    renderer: function (data) {
                        return Skilltron.app.AppHelper.toTitleCase(data.userFullName)
                    },
                    isClickable: function () {
                        return (typeof me.switchLearnerByToUserLevel === "function") ? true : false;
                    },
                    onClick: function (data) {
                        me.switchLearnerByToUserLevel(data);
                    }
                },
                {
                    key: "userName",
                    name: S.getLocaleText("common.userName"),
                    cls: "break-long-text half-string-column",
                    sortable: isSortalble,
                    type: Skilltron.model.ColumnType.STRING
                },
                {
                    key: "email",
                    name: S.getLocaleText("admin.common.userEmail"),
                    cls: "raw-column-data half-string-column break-long-text",
                    sortable: isSortalble,
                    type: Skilltron.model.ColumnType.STRING
                }
            ]);

            columns.unshift({
                key: "userRank",
                name: S.getLocaleText("admin.leaderboardpointsreport.leaderboardColumns.leaderboardRank"),
                cls: "break-long-text half-string-column",
                sortable: true,
                type: Skilltron.model.ColumnType.NUMBER
            });

            columns.push({
                key: "userStatus",
                name: S.getLocaleText("common.userStatus"),
                cls: "break-long-text half-string-column",
                sortable: true,
                type: Skilltron.model.ColumnType.STRING
            });

            columns.push({
                key: "userScore",
                name: S.getLocaleText("admin.leaderboardpointsreport.leaderboardColumns.totalPointsAwarded"),
                cls: "break-long-text half-string-column",
                sortable: true,
                type: Skilltron.model.ColumnType.NUMBER
            });

            if(this.props.user.canEnableLeaderboardRedeemWorkflow())
            {
                columns.push({
                    key: "redeemablePoints",
                    name: S.getLocaleText("admin.leaderboardpointsreport.leaderboardColumns.redeemablePoints"),
                    cls: "break-long-text half-string-column",
                    sortable: true,
                    type: Skilltron.model.ColumnType.NUMBER,
                    renderer: function ({redeemablePoints}) {
                        return <div className='redeemable-points'>{redeemablePoints}</div>
                    }
                })
            }

            if (this.state.leaderboardPointsReport.length > 0) {
                const udfColumns = Skilltron.app.UserDefinedFieldHelper.getUdfs(this.state.leaderboardPointsReport[0], this.props.user.organizationalMetaDataFields)
                columns = columns.concat(udfColumns)
            }
        }

        return columns;
    }

});
