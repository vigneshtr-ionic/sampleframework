Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.skills");

SkilltronUI.view.skills.SkillLevelAnalyticsDisplay = React.createClass({
    propTypes: {
        ctrCls: React.PropTypes.string,
        analyticsData: React.PropTypes.object.isRequired
    },

    getDefaultProps: function () {
        return {
            ctrCls: ""
        };
    },

    render: function () {
        return (
            <div className={"row skill-analytics-ctr " + this.props.ctrCls}>
                <div className="col-xs-12 panel-header">
                    {S.getLocaleText("skillsView.analytics.heading").format(this.props.analyticsData.skillName)}
                </div>
                <SkilltronUI.view.skills.LearnerModuleCompletionDetails completionData={this.props.analyticsData.learnerModuleCompletionData} />
                <div className="text-center buttons-ctr">
                    <AppButton buttonLabel={S.getLocaleText("skillsView.analytics.backToSkillsButton")}
                               buttonCls="action" buttonIconCls="icon-back"
                               clickHandler={this.goBack}/>
                </div>
            </div>
        );
    },

    goBack: function () {
        window.history.back();
    }

});
