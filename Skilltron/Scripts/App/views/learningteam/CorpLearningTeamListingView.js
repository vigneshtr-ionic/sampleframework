Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view");

SkilltronUI.view.CorpLearningTeamListingView = React.createClass({
    propTypes: {
        onRendered: React.PropTypes.func,
        updateWidgetCount: React.PropTypes.func,
        logInfo: React.PropTypes.object
    },

    getDefaultProps: function () {
        return {
            ctrCls: "",
            updateWidgetCount: Utils.emptyFn,
            onRendered: Utils.emptyFn
        };
    },

    getInitialState: function () {
        return {
            myTeamsCount: null,
            isLoadingView: true,
            key: new Date().valueOf()
        }
    },

    onWidgetInView: function (widgetId) {
        if (widgetId === "learningTeamsView") {
            if (this.state.isLoadingView) {
                this.getMyTeams();
            }
        }
    },

    getMyTeams: function () {
        this.setState({
            isLoadingView: false,
            key: new Date().valueOf()
        })
    },

    componentDidMount: function () {
        Heuristix.appEvents.bind("corporateflow:learnerWidgetInView", this.onWidgetInView);
    },

    componentWillUnmount: function () {
        Heuristix.appEvents.unbind("corporateflow:learnerWidgetInView", this.onWidgetInView);
    },

    render: function () {
        const ctrCls = this.props.user.isNewLearnerLandingPageEnabled() ? "with-left-bar" : ""
        return (
            <div className={`col-md-12 widget-teams-view ${ctrCls}`}>
                <div className={"col-md-5 all-teams full-height {0}".format(this.state.myTeamsCount === 0 ? "empty-content" : "" )} ref="allTeams">
                    <SkilltronUI.view.CorpLearningTeamsList key={this.state.key}
                                                            user={this.props.user}
                                                            isLoadingView={this.state.isLoadingView}
                                                            userContext={this.props.userContext}
                                                            updateWidgetCount={this.props.updateWidgetCount}
                                                            onRendered={this.onRendered}
                                                            logInfo={this.props.logInfo}
                                                            ctrCls={""}
                    />
                </div>
                {this.state.myTeamsCount === 0 ? null :
                    <div className={"col-md-7 current-team-members"}>
                        <SkilltronUI.view.CorpTeamSocialLearning key={this.state.key}
                                                                 user={this.props.user}
                                                                 isLoadingView={this.state.isLoadingView}
                                                                 userContext={this.props.userContext}
                                                                 ctrCls={""}
                                                                 logInfo={this.props.logInfo}
                                                                 userLimit={8}
                        />
                    </div>
                }
            </div>);
    },

    onRendered: function (config) {
        if (config && typeof config.myTeamsCount === "number") {
            this.props.updateWidgetCount(config.myTeamsCount);
            if (this.state.myTeamsCount !== config.myTeamsCount) {
                this.setState({
                    myTeamsCount: config.myTeamsCount
                });
            }
        }
        this.props.onRendered(config);
    }
});
