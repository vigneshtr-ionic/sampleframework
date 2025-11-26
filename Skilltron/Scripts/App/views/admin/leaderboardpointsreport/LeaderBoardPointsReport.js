Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.admin");

SkilltronUI.view.admin.LeaderboardPointsReport = React.createClass({

    propTypes: {
        userContext: React.PropTypes.number,
        user: React.PropTypes.object
    },

    getInitialState: function () {
        return {
            viewState: 1
        };
    },

    getDefaultProps: function () {
        return {
            ctrCls: ""
        };
    },

    render: function () {
        var tabs = [
            {
                name: S.getLocaleText("admin.leaderboardpointsreport.tabs.byLearner"),
                data: 1,
                ctrCls: "by-learner-tab",
                active: this.state.viewState === 1
            },
            {
                name: S.getLocaleText("admin.leaderboardpointsreport.tabs.byType"),
                data: 2,
                ctrCls: "by-type-tab",
                active: this.state.viewState === 2
            }
        ], renderUI;

        switch (this.state.viewState) {
            case 1:
                renderUI = (
                    <Scrollbars className="text-center tab-leaderboard-ctr ">
                        <SkilltronUI.view.admin.LeaderboardPointsReportByLearner user={this.props.user}/>
                    </Scrollbars>
                );
                break;
            case 2:
                renderUI = (
                    <Scrollbars className="text-center tab-leaderboard-ctr ">
                        <SkilltronUI.view.admin.LeaderboardPointsReportByType user={this.props.user}/>
                    </Scrollbars>
                );
                break;
            default:
                renderUI = (<SkilltronUI.util.EmptyDataView
                    displayMsg={S.getLocaleText("admin.leaderboardpointsreport.noDataMessage")} iconCls="icon-feedback"
                    ctrCls={"empty-leaderboard-ctr white-bg text-center " + this.props.ctrCls}/>);
        }

        return (
            <div className="leaderboard-points-report">
                <TabbedComponent
                    ctrCls="leaderboard-tabs landing-page-tab-switcher new-tabs-container center-tab-switch"
                    tabs={tabs}
                    onTabSelection={this.changeViewState}/>
                {renderUI}
            </div>);
    },

    changeViewState: function (tabNumber) {
        this.setState({
            viewState: tabNumber
        });
    }

});
