Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view");

SkilltronUI.view.CorpLearningTeamView = React.createClass({
    propTypes: {
        user: React.PropTypes.object,
        userContext: React.PropTypes.number,
        onRendered: React.PropTypes.func,
        updateWidgetCount: React.PropTypes.func,
        teamStats: React.PropTypes.object,
        logInfo: React.PropTypes.object
    },

    getDefaultProps: function () {
        return {
            ctrCls: "",
            onRendered: Utils.emptyFn,
            updateWidgetCount: Utils.emptyFn,
            teamStats: null
        };
    },

    render: function () {
        if (this.props.isFullScreen) {
            return <SkilltronUI.view.LearningTeamListingView
                user={this.props.user}
                ctrCls={"teams-view team-listing body-below-full-screen-header {0}".format(this.props.ctrCls)}
                onRendered={this.onRendered}
                userContext={this.props.userContext}
            />;
        } else {
            return <SkilltronUI.view.CorpLearningTeamListingView
                user={this.props.user}
                ctrCls={"{0}".format(this.props.ctrCls)}
                onRendered={this.props.isDashboardView ? this.props.onRendered : this.onRendered}
                logInfo={this.props.logInfo}
                updateWidgetCount={this.props.updateWidgetCount}
                userContext={this.props.userContext}
                teamStats={this.props.teamStats} />;
        }
    },

    onRendered: function (showViewAll) {
        this.props.onRendered(showViewAll);
    }
});
