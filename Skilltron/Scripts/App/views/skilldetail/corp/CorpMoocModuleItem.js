Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.skilldetail.corp");

SkilltronUI.view.skilldetail.corp.CorpMoocModuleItem = React.createClass({
    mixins: [SkilltronUI.mixin.ModuleMoveMixin],
    propTypes: {
        user: React.PropTypes.object.isRequired,
        moduleData: React.PropTypes.object.isRequired,
        selectable: React.PropTypes.bool,
        dependentModules: React.PropTypes.array,
        userContext: React.PropTypes.number,
        isLoading: React.PropTypes.bool,
        fromSearchView: React.PropTypes.bool,
        onModuleMoved: React.PropTypes.func
    },

    getDefaultProps: function () {
        return {
            editable: false,
            componentCls: "",
            isLoading: false,
            fromSearchView: false,
            onModuleMoved: Utils.emptyFn
        };
    },

    render: function () {
        return (
            <div className="new-self-paced-module-card-container corp-module-card-container">
                <SkilltronUI.view.skilldetail.CorporateTrainerModuleItem
                    ref="card"
                    key={this.props.moduleData.moduleId}
                    editable={this.props.editable}
                    skillId={this.props.skillId}
                    dependentModules={this.props.dependentModules}
                    user={this.props.user}
                    userContext={this.props.userContext}
                    moduleData={this.props.moduleData}
                    onModuleClick={this.navigateToModule}
                    itemIndex={this.props.itemIndex}
                    activeModule={this.props.activeModule}
                    isLoading={this.props.isLoading}
                    onModuleDelete={this.props.onModuleDelete}
                    getOptionsList={this.getOptionsForMoocModule}
                    fromSearchView={this.props.fromSearchView}
                />
                {this.checkAndDisplayModuleMigrationScreen()}
            </div>
        );
    },

    getConsumerComponentRef: function () {
        return this.refs.card;
    },

    navigateToModule: function () {
        if (this.props.selectable) {
            var param = {
                skillId: this.props.skillId,
                skillName: this.props.moduleData.skillName,
                programId: this.props.moduleData.programId,
                programName: this.props.moduleData.programName,
                skillPermissions: this.props.user.skillPermissions
            };
            var meta = Skilltron.model.skill.SkillModule.getEncodedMetaForModuleUrl(param);
            Skilltron.app.AppHelper.navigateToUrl("/mooc/create/{0}/{1}/3/{2}".format(this.props.moduleData.skillId, this.props.moduleData.moduleId, meta));
        }
    },
    getOptionsForMoocModule: function () {
        var optionsList = [];
        optionsList.push(<li key="1" className="option-item list-group-item" onClick={this.navigateToModule}>{S.getLocaleText("common.edit")}</li>);
        optionsList.push(<li key="2" className="option-item list-group-item" onClick={this.onMoveModule}>{S.getLocaleText("skillDetailedView.listing.moveText")}</li>);
        return (
            <ul className={"options-list list-group"} ref="optionsList">
                {optionsList}
            </ul>
        );
    }
});
