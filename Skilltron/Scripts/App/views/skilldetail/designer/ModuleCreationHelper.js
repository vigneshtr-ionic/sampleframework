Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.skilldetail");

SkilltronUI.view.skilldetail.ModuleCreationHelper = React.createClass({
    propTypes: {
        ctrCls: React.PropTypes.string,
        moduleType: React.PropTypes.number.isRequired,
        user: React.PropTypes.object.isRequired,
        skillId: React.PropTypes.number,
        onCreate: React.PropTypes.func,
        onCancel: React.PropTypes.func
    },

    getDefaultProps: function () {
        return {
            ctrCls: "",
            onCreate: Utils.emptyFn,
            onCancel: Utils.emptyFn
        };
    },

    render: function () {
        var toRender;
        switch (this.props.moduleType) {
            case Skilltron.model.skill.SkillModule.ModuleTypes.SELFPACED:
                var newModule = new Skilltron.model.skill.SkillModule({
                    moduleType: Skilltron.model.skill.SkillModule.ModuleTypes.SELFPACED,
                    authorUserId: this.props.user.userId,
                    authorName: this.props.user.getFullName()
                });
                newModule.discoverabilityData = new Skilltron.model.skill.DiscoverabilityData({strictEnforceDiscoverabilityTargets: true});
                Skilltron.app.AppHelper.navigateToUrl("/module/selfpaced/{0}/{1}".format(this.props.skillId, 0));
                toRender = <div className={"empty"}></div>;
               /* toRender =
                    <SkilltronUI.view.skilldetail.SelfPacedModuleItem componentCls={this.props.ctrCls}
                                                                      viewMode={1}
                                                                      moduleData={newModule}
                                                                      user={this.props.user}
                                                                      onCreate={this.props.onCreate}
                                                                      onCancel={this.props.onCancel}/>;*/
                break;

            case Skilltron.model.skill.SkillModule.ModuleTypes.LIVE:
                    Skilltron.app.AppHelper.navigateToUrl("/module/create/{0}/{1}/2".format(this.props.skillId, 0));
                    toRender = <div className={"empty"}></div>;
                break;

            case Skilltron.model.skill.SkillModule.ModuleTypes.CLASSROOM:
                toRender = null;
                Skilltron.app.AppHelper.navigateToUrl("/module/classroom/{0}/{1}/1".format(this.props.skillId, 0));
                break;

            default:
                toRender = <div>Come back later!</div>;
                break;
        }

        return toRender;
    }
});