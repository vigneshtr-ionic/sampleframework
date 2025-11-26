Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.admin");

SkilltronUI.view.admin.TimeSpentReportAnalyticsContainer = React.createClass({

    propTypes: {
        userContext: React.PropTypes.number,
        user: React.PropTypes.object
    },

    getInitialState: function () {
        return {
            viewState: 1,
            providers: null
        };
    },

    getDefaultProps: function () {
        return {
            ctrCls: ""
        };
    },

    componentDidMount: function () {
        var me = this;
        Skilltron.app.StaticDataHelper.getAllProviders()
            .then(function (data) {
                me.setState({
                    providers: data || []
                })
            });
    },

    render: function () {
        var tabs = [
            {
                name: S.getLocaleText("timeSpentAnalytics.tabHeading.timeSpentSummary"),
                data: 1,
                active: this.state.viewState === 1
            },
            {
                name: S.getLocaleText("timeSpentAnalytics.tabHeading.timeSpentDetails"),
                data: 2,
                active: this.state.viewState === 2
            }
        ], renderUI;

        if (!!this.state.providers) {
            switch (this.state.viewState) {
                case 2:
                    renderUI = (
                        <Scrollbars className="text-center tab-analytics-ctr ">
                            <SkilltronUI.view.admin.TimeSpentReportAnalyticsViewer
                                user={this.props.user}
                                analyticsUrl={Skilltron.app.AppHelper.getAnalyticsMicroServiceAPIUrl("api/analytics/getLearnerTimeSpentDetailedAnalytics")}
                                downloadAnalyticsUrl={Skilltron.app.AppHelper.getAnalyticsMicroServiceAPIUrl("api/analytics/downloadLearnerTimeSpentDetailedAnalytics")}
                                toFetchDetailedAnalytics={true}
                                providers={this.state.providers}/>
                        </Scrollbars>
                    );
                    break;
                default:
                    renderUI = (<SkilltronUI.view.admin.TimeSpentReportAnalyticsViewer
                        user={this.props.user}
                        analyticsUrl={Skilltron.app.AppHelper.getAnalyticsMicroServiceAPIUrl("api/analytics/getLearnerTimeSpentSummaryAnalytics")}
                        downloadAnalyticsUrl={Skilltron.app.AppHelper.getAnalyticsMicroServiceAPIUrl("api/analytics/downloadLearnerTimeSpentSummaryAnalytics")}/>);
            }
        }

        return (
            <div className="completion-ratio-analytics">
                <TabbedComponent
                    ctrCls="analytics-tabs landing-page-tab-switcher center-tab-switch new-tabs-container center-tab-switch"
                    tabs={tabs}
                    onTabSelection={this.changeViewState}/>
                {renderUI}
            </div>
        );
    },

    changeViewState: function (tabNumber) {
        this.setState({
            viewState: tabNumber
        });
    }

});
