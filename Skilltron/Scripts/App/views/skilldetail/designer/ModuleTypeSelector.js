Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.skilldetail");

SkilltronUI.view.skilldetail.ModuleTypeSelector = React.createClass({
    propTypes: {
        ctrCls: React.PropTypes.string,
        user: React.PropTypes.object.isRequired,
        onSelect: React.PropTypes.func,
        onCancel: React.PropTypes.func
    },

    getDefaultProps: function () {
        return {
            ctrCls: "",
            onSelect: Utils.emptyFn,
            onCancel: Utils.emptyFn
        };
    },

    render: function () {
        var selfPacedModuleCls = this.props.user.canAddSelfPacedModules() ? "" : "not-clickable list-item-disabled",
            liveModuleCls = this.props.user.canScheduleLiveModules() ? "" : "not-clickable list-item-disabled",
            moocModuleCls = /*this.props.user.canAddMoocModules() ? "" :*/ " hide not-clickable list-item-disabled",
            classroomModuleCls = this.props.user.canAddClassroomModules() ? "" : "not-clickable list-item-disabled";

        return (
            <div className={"row " + this.props.ctrCls}>
                <div className="col-xs-12 col-sm-offset-1 col-sm-10 col-md-offset-2 col-md-8 module-type-selector">
                    <div>{S.getLocaleText("skillDetailedView.creation.iwanta")}</div>
                    <ul>
                        <li className={"list-item " + selfPacedModuleCls} onClick={this.onModuleTypeSelection}
                            data-moduletype={Skilltron.model.skill.SkillModule.ModuleTypes.SELFPACED}>
                            <AppIcon ctrCls="module-type-icon" iconCls="icon-self-paced"/>
                            <div className="module-type-description">
                                {S.getLocaleText("skillDetailedView.creation.writeups.selfPacedModule")}
                            </div>
                        </li>
                        <li className={"list-item " + liveModuleCls} onClick={this.onModuleTypeSelection}
                            data-moduletype={Skilltron.model.skill.SkillModule.ModuleTypes.LIVE}>
                            <AppIcon ctrCls="module-type-icon" iconCls="icon-live-interaction"/>
                            <div className="module-type-description">
                                {S.getLocaleText("skillDetailedView.creation.writeups.liveModule")}
                            </div>
                        </li>
                        <li className={"list-item " + moocModuleCls} onClick={this.onModuleTypeSelection}
                            data-moduletype={Skilltron.model.skill.SkillModule.ModuleTypes.MOOC}>
                            <AppIcon ctrCls="module-type-icon" iconCls="icon-mooc2"/>
                            <div className="module-type-description">
                                {S.getLocaleText("skillDetailedView.creation.writeups.moocModule")}
                            </div>
                        </li>
                        <li className={"list-item " + classroomModuleCls} onClick={this.onModuleTypeSelection}
                            data-moduletype={Skilltron.model.skill.SkillModule.ModuleTypes.CLASSROOM}>
                            <AppIcon ctrCls="module-type-icon" iconCls="icon-whiteboard"/>
                            <div className="module-type-description">
                                {S.getLocaleText("skillDetailedView.creation.writeups.classroomModule")}
                            </div>
                        </li>
                    </ul>
                    <div className="button-container text-center">
                        <AppButton buttonLabel="common.cancelButton" buttonCls="secondary-button"
                                   buttonIconCls="icon-close-delete"
                                   clickHandler={this.props.onCancel}/>
                    </div>
                </div>
            </div>
        );
    },

    onModuleTypeSelection: function (e) {
        var moduleType = parseInt(e.currentTarget.getAttribute("data-moduletype"));
        this.props.onSelect(moduleType);
    }

});
