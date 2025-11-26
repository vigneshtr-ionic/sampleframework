Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.admin");

SkilltronUI.view.admin.K12DashboardView = React.createClass({
    propTypes: {
        viewMode: React.PropTypes.number
    },

    /* ViewMode:
     * 1 - Default Dashboard View
     * 2 - UsageStatisticsView -> Usage Summary
     * 3 - UsageStatisticsView -> Usage Detailed Summary
     * */

    getDefaultProps: function () {
        return {
            viewMode: Skilltron.model.AppViewTypes.AdminDashboardViewTypes.DEFAULT
        };
    },

    getInitialState: function () {
        return {
            reportPeriodObject: {
                startTime: moment().subtract(7, "d"),
                endTime: moment().endOf('day')
            },
            updateKey: new Date().valueOf()
        };
    },

    render: function () {
        var toRender;
        switch (this.props.viewMode) {
            case Skilltron.model.AppViewTypes.AdminDashboardViewTypes.DEFAULT:
                toRender = (
                    <div className="reportdashboard">
                        <div className="first-row">
                            <SkilltronUI.view.admin.UsageStatisticsView viewMode={1}
                                                                        changeReportPeriod={this.onFilterChange}/>
                        </div>
                        <div className="second-row">
                            <SkilltronUI.view.admin.UserCountsMetric ctrCls="col-xs-12" key={this.state.updateKey}
                                                                     reportPeriodObject={this.state.reportPeriodObject}/>
                            <SkilltronUI.view.admin.UserActivityTrend ctrCls="col-xs-12"/>
                        </div>
                    </div>
                );
                break;
            case Skilltron.model.AppViewTypes.AdminDashboardViewTypes.USAGE_SUMMARY:
                toRender = (
                    <div className="reportdashboard">
                        <div className="first-row full-height">
                            <SkilltronUI.view.admin.UsageStatisticsView viewMode={2}/>
                        </div>
                    </div>
                );
                break;
            case Skilltron.model.AppViewTypes.AdminDashboardViewTypes.USAGE_SUMMARY_DETAILED:
                toRender = (
                    <div className="reportdashboard">
                        <div className="first-row full-height">
                            <SkilltronUI.view.admin.UsageStatisticsView viewMode={3}/>
                        </div>
                    </div>
                );
                break;
        }

        return toRender;
    },

    onFilterChange: function (reportPeriodObject) {
        this.setState({
            reportPeriodObject: reportPeriodObject,
            updateKey: new Date().valueOf()
        });
    }
});