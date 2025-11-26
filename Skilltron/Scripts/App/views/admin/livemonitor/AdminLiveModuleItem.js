Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.admin");

SkilltronUI.view.admin.AdminLiveModuleItem = React.createClass({
    propTypes: {
        user: React.PropTypes.object.isRequired,
        adminSkillModuleData: React.PropTypes.object.isRequired,
        liveClassConfig: React.PropTypes.object
    },

    getInitialState: function () {
        return {
            hasJoined: false
        };
    },

    render: function () {
        var classInProgressMessage = "";
        if (this.props.adminSkillModuleData.isLiveNow && this.state.hasJoined) {
            classInProgressMessage = (
                <SkilltronUI.util.LocalizedOverlay>
                    <div>
                        <div className="module-prereqs-message-text">
                            {S.getLocaleText("skillDetailedView.listing.liveModuleCurrentlyInProgress")}
                        </div>
                    </div>
                </SkilltronUI.util.LocalizedOverlay>);
        }

        var descCls = !this.props.adminSkillModuleData.description ? "hide" : "";

        return (
            <li className="list-item not-clickable module-details clearfix">
                <div className="skill-poster"
                     style={{ backgroundImage: "url('{0}')".format(this.props.adminSkillModuleData.skillDetails.imageUrl) }}></div>
                <div className="module-info live-class learner">
                    <div className="skill-name">{this.props.adminSkillModuleData.skillDetails.name}</div>
                    <div className="module-name">
                        {S.getLocaleText("admin.liveMonitorView.moduleListing.moduleName").format(this.props.adminSkillModuleData.name)}
                    </div>
                    <div className="module-author">{S.getLocaleText("admin.liveMonitorView.moduleListing.byAuthorName").format(this.props.adminSkillModuleData.authorName)}</div>
                    <div className={"module-description " + descCls}>{this.props.adminSkillModuleData.description}</div>
                </div>
                <div className="live-class-info">
                    <div className="learner-attendance">
                        <AppIcon ctrCls="learner-status-icon pull-left live-indicator" iconCls="icon-live-interaction"/>
                        <div className="module-date-text">
                            {S.getLocaleText("admin.liveMonitorView.moduleListing.moduleInProgress")}
                        </div>
                    </div>
                    <AppButton buttonLabel="skillDetailedView.listing.joinLiveModuleButton"
                               clickHandler={this.viewOrJoinClass} buttonCls="action text-uppercase" buttonData={true}
                               buttonIconCls="icon-join"/>
                </div>
                {classInProgressMessage}
            </li>);
    },

    viewOrJoinClass: function (e, isJoinClicked) {
        this.setState({
            hasJoined: isJoinClicked === true
        });

        var joineeInfo = Utils.extend({ asAdmin: true }, this.props.user);
        var learntronWindow = Skilltron.ui.skilldetail.LiveModuleOperationsHelper.joinLiveClass(
            this.props.adminSkillModuleData.moduleId, joineeInfo, this.props.liveClassConfig);
        if (isJoinClicked) {
            this.monitorLearntronWindow(learntronWindow);
        }
    },

    monitorLearntronWindow: function (learntronWindow) {
        var me = this;
        var monitor = setInterval(function () {
            if (!learntronWindow || learntronWindow.closed) {
                me.setState({
                    hasJoined: false
                });
                clearInterval(monitor);
            }
        }, 1000);
    }

});
