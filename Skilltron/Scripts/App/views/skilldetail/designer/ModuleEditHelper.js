Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.skilldetail");

SkilltronUI.view.skilldetail.ModuleEditHelper = React.createClass({
    propTypes: {
        ctrCls: React.PropTypes.string,
        moduleDataToEdit: React.PropTypes.object.isRequired,
        user: React.PropTypes.object.isRequired,
        skillId: React.PropTypes.number,
        onUpdate: React.PropTypes.func,
        onCancel: React.PropTypes.func
    },

    getDefaultProps: function () {
        return {
            ctrCls: "",
            onUpdate: Utils.emptyFn,
            onCancel: Utils.emptyFn
        };
    },

    render: function () {
        var toRender;
        switch (this.props.moduleDataToEdit.moduleType) {
            case Skilltron.model.skill.SkillModule.ModuleTypes.SELFPACED:
                Skilltron.app.AppHelper.navigateToUrl("/module/selfpaced/{0}/{1}".format(this.props.skillId, this.props.moduleDataToEdit.moduleId));
                toRender = <div className={"empty"}></div>;
                break;

            case Skilltron.model.skill.SkillModule.ModuleTypes.LIVE:
                    Skilltron.app.AppHelper.navigateToUrl("/module/create/{0}/{1}/2".format(this.props.skillId, this.props.moduleDataToEdit.moduleId));
                    toRender = <div className={"empty"}></div>;
                break;
            case Skilltron.model.skill.SkillModule.ModuleTypes.CLASSROOM:
                Skilltron.app.AppHelper.navigateToUrl("/module/classroom/{0}/{1}/1".format(this.props.skillId, this.props.moduleDataToEdit.moduleId));
                toRender = "";
                break;

            default:
                toRender = <div>Come back later!</div>;
                break;
        }

        return toRender;
    }
});