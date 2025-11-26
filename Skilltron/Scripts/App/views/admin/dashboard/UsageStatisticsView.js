Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.admin");

SkilltronUI.view.admin.UsageStatisticsView = React.createClass({
    mixins: [SkilltronUI.mixin.DataFetchAndDisplayMixin],

    propTypes: {
        ctrCls: React.PropTypes.string,
        viewMode: React.PropTypes.number,
        reportPeriodObject: React.PropTypes.object,
        user: React.PropTypes.object
    },


    /* ViewMode:
     * 1 - Default Dashboard View
     * 2 - UsageStatisticsView -> Usage Summary
     * 3 - UsageStatisticsView -> Usage Detailed Summary
     * */

    getDefaultProps: function () {
        return {
            ctrCls: "",
            viewMode: 1,
            reportPeriodObject: null,
            user: {}
        };
    },

    getInitialState: function () {
        return {
            selectedReportPeriod: this.props.reportPeriodObject
        }
    },

    componentWillReceiveProps: function (nextProps) {
        var isFromTimeEqual = nextProps.reportPeriodObject.fromTime === this.props.reportPeriodObject.fromTime;
        var isEndTimeEqual = nextProps.reportPeriodObject.endTime === this.props.reportPeriodObject.endTime;
        if (!isFromTimeEqual || !isEndTimeEqual) {
            this.setState({
                selectedReportPeriod: nextProps.reportPeriodObject
            });
        }
    },


    componentWillMount: function () {
        this.setState({
            loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE
        });
    },

    showFetchingMessage: function () {
        //Doesn't get displayed.
        var message = S.getLocaleText("admin.dashboardView.usageAnalytics.fetchingUsageStatisticsMsg"),
            containerCls = "analytics-widget-container fetching-message " + this.props.ctrCls + " usage-statistics-ctr";
        return this.getCenteredMessageDisplay(containerCls, message, true);
    },

    showData: function () {
        var toRender, chartTitle = "";

        switch (this.props.viewMode) {
            case 1:
                toRender = (
                    <SkilltronUI.view.admin.CategorisedLoginCounts ctrCls="col-xs-12"
                                                                   key={this.state.updateKey}
                                                                   user={this.props.user}
                                                                   selectedReportPeriod={this.state.selectedReportPeriod}/>
                );
                chartTitle =
                    <div className="chart-title panel-title">
                        {S.getLocaleText("admin.dashboardView.usageAnalytics.categorisedLoginCounts.chartTitle")}
                        <div className={"delete-hint"}>
                            <span className={"important"}>*</span> {S.getLocaleText("admin.dashboardView.usageAnalytics.usageSummary.deletedUsersHint")}
                        </div>
                    </div>;
                break;
            case 2:
                toRender = (
                    <SkilltronUI.view.admin.UsageSummary ctrCls="col-xs-12"
                                                         selectedReportPeriod={this.state.selectedReportPeriod}
                                                         user={this.props.user}
                                                         key={this.state.updateKey}/>
                );
                break;
            case 3:
                toRender = (
                    <SkilltronUI.view.admin.UsageDetailedSummary ctrCls="col-xs-12"
                                                                 user={this.props.user}
                                                                 selectedReportPeriod={this.state.selectedReportPeriod}
                                                                 key={this.state.updateKey}/>
                );
                chartTitle =
                    <div className="chart-title panel-title text-center">
                        {S.getLocaleText("admin.dashboardView.usageAnalytics.usageDetailedSummary.tableTitle")}
                        <div className={"delete-hint"}>
                            <span className={"important"}>*</span> {S.getLocaleText("admin.dashboardView.usageAnalytics.usageSummary.deletedUsersHint")}
                        </div>
                    </div>;
                break;
        }
        if (this.state.selectedReportPeriod) {
            return (
                <div className="usage-statistics-ctr full-height">
                    {/*{dropDown}*/}
                    {chartTitle}
                    {toRender}
                </div>
            );
        } else {
            return null;
        }

    },

    showEmptyData: Utils.emptyFn,


    getTimeRangeDropdownOptions: function () {
        var dropdownItems = [
            {
                value: 0,
                reportDays: 1,
                display: S.getLocaleText("admin.dashboardView.usageAnalytics.dropdownItemOneDay")
            },
            {
                value: 1,
                reportDays: 7,
                display: S.getLocaleText("admin.dashboardView.usageAnalytics.dropdownItemSevenDays")
            },
            {
                value: 2,
                reportDays: 14,
                display: S.getLocaleText("admin.dashboardView.usageAnalytics.dropdownItemFourteenDays")
            },
            {
                value: 3,
                reportDays: 30,
                display: S.getLocaleText("admin.dashboardView.usageAnalytics.dropdownItemThirtyDays")
            }
        ];
        return dropdownItems;
    },


});
