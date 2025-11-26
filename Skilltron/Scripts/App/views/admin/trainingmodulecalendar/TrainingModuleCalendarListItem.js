Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.admin");

SkilltronUI.view.admin.TrainingModuleCalendarListItem = React.createClass({
    propTypes: {
        trainingModuleItem: React.PropTypes.object.isRequired,
        clickHandler: React.PropTypes.func
    },

    getDefaultProps: function () {
        return {
            clickHandler: Utils.emptyFn
        };
    },

    render: function () {
        var extraCls = this.props.selectable ? "" : "not-clickable";
        return (
            <div className={"training-module-list-item list-item {0}".format(extraCls)}
                 onClick={this.props.selectable ? this.itemClickHandler : Utils.emptyFn}>
                <div
                    className={"item-icon {0}".format(this.props.trainingModuleItem.moduleType == Skilltron.model.skill.SkillModule.ModuleTypes.LIVE ? "live":"self-paced")}>
                    <AppIcon ctrCls="module-type-icon"
                             iconCls={this.props.trainingModuleItem.moduleType == Skilltron.model.skill.SkillModule.ModuleTypes.LIVE ? "icon-live-interaction":"icon-self-paced"}/>
                    <div
                        className="module-type">{this.props.trainingModuleItem.moduleType == Skilltron.model.skill.SkillModule.ModuleTypes.LIVE ? S.getLocaleText("skillDetailedView.moduletypes.live") : S.getLocaleText("skillDetailedView.moduletypes.selfpaced")}</div>
                </div>
                <div className="item-details">
                    <div className="item-title">{this.props.trainingModuleItem.name}</div>
                    <div className="item-skillname">
                        {"{0}".format(this.props.trainingModuleItem.skillName != undefined ? this.props.trainingModuleItem.skillName : "")}
                    </div>
                </div>
                <div className="item-duedate">
                    <AppIcon iconCls="icon-timer"/>
                    <span> {moment(this.props.trainingModuleItem.start).format("DD MMM YYYY")}</span>
                </div>
            </div>);
    },

    itemClickHandler: function (event) {
        event.stopPropagation();
        this.props.clickHandler(this.props.trainingModuleItem);
    }
});