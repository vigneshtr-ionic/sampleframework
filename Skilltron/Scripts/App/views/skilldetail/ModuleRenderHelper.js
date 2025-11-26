Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.skilldetail");

SkilltronUI.view.skilldetail.ModuleRenderHelper = React.createClass({
    propTypes: {
        userContext: React.PropTypes.number.isRequired,
        user: React.PropTypes.object,
        moduleData: React.PropTypes.object.isRequired,
        skillId: React.PropTypes.number,
        //moduleLearners: React.PropTypes.array,
        //onEditModuleLearners: React.PropTypes.func,
        //onEditPresenter: React.PropTypes.func,
        liveClassConfig: React.PropTypes.object,
        onConfigSettings: React.PropTypes.func,
        onModuleEdit: React.PropTypes.func,
        onModuleDelete: React.PropTypes.func,
        selectable: React.PropTypes.bool,
        dependentModules: React.PropTypes.array,
        unEnrollFromBatch: React.PropTypes.func,
        onModuleMoved: React.PropTypes.func,
        onModuleCopy: React.PropTypes.func,
        editable: React.PropTypes.bool,
        fromSearchView: React.PropTypes.bool,
        onModuleArchive: React.PropTypes.func,
        programCategoryId: React.PropTypes.number,
    },

    getDefaultProps: function () {
        return {
            selectable: true,
            onModuleEdit: Utils.emptyFn,
            onConfigSettings: Utils.emptyFn,
            unEnrollFromBatch: Utils.emptyFn,
            onModuleMoved: Utils.emptyFn,
            onModuleCopy: Utils.emptyFn,
            editable: false,
            isLoading: false,
            fromSearchView: false
        };
    },

    render: function () {
        var toRender;
        if (!this.props.user.isK12Segment() && this.props.userContext === Skilltron.app.AppHelper.UserContexts.SKILLMASTER) {
            return this.renderNewTrainerModuleCardExperience();
        }
        switch (this.props.moduleData.moduleType) {
            case Skilltron.model.skill.SkillModule.ModuleTypes.SELFPACED:
                if (this.props.userContext === Skilltron.app.AppHelper.UserContexts.SKILLMASTER) {
                    // var viewMode = this.props.moduleData.isDraft() ? 2 : 3;
                    toRender =
                        <SkilltronUI.view.skilldetail.SelfPacedModuleItem viewMode={2}
                                                                          selectable={this.props.selectable}
                                                                          onModuleEdit={this.props.onModuleEdit}
                                                                          skillId={this.props.skillId}
                                                                          onModuleDelete={this.props.onModuleDelete}
                                                                          user={this.props.user}
                                                                          dependentModules={this.props.dependentModules}
                                                                          userContext={this.props.userContext}
                                                                          onModuleMoved={this.props.onModuleMoved}
                                                                          moduleData={this.props.moduleData}/>;
                } else if (this.props.userContext === Skilltron.app.AppHelper.UserContexts.LEARNER) {
                    toRender =
                        <SkilltronUI.view.skilldetail.LearnerSelfPacedModuleItem
                            selectable={this.props.selectable}
                            user={this.props.user}
                            userContext={this.props.userContext}
                            learnerModuleData={this.props.moduleData}/>;
                }
                break;
            case Skilltron.model.skill.SkillModule.ModuleTypes.LIVE:
                if (this.props.userContext === Skilltron.app.AppHelper.UserContexts.SKILLMASTER) {
                    //var viewMode = this.props.moduleData.isDraft() ? 2 : 3;
                    /*var meta = JSON.parse(this.props.moduleData.metaInformation);
                    if ((typeof meta.moderators !== "undefined" && meta.moderators.contains(this.props.user.userId)) && this.props.moduleData.authorUserId !== this.props.user.userId) {
                        toRender =
                            <SkilltronUI.view.skilldetail.LearnerLiveModuleItem
                                learnerModuleData={this.props.moduleData}
                                isModerator={true}
                                selectable={this.props.selectable}
                                liveClassConfig={this.props.liveClassConfig}
                                user={this.props.user}/>;
                    } else {*/
                    toRender =
                        <SkilltronUI.view.skilldetail.NewLiveModuleItem viewMode={2}
                                                                        selectable={this.props.selectable}
                                                                        onModuleEdit={this.props.onModuleEdit}
                                                                        onModuleDelete={this.props.onModuleDelete}
                                                                        onModuleCopy={this.props.onModuleCopy}
                                                                        userContext={this.props.userContext}
                                                                        onConfigSettings={this.props.onConfigSettings}
                                                                        user={this.props.user}
                                                                        liveClassConfig={this.props.moduleData.liveClassConfig}
                                                                        skillId={this.props.skillId}
                                                                        moduleData={this.props.moduleData}/>;
                }
                else if (this.props.userContext === Skilltron.app.AppHelper.UserContexts.LEARNER) {
                    toRender =
                        <SkilltronUI.view.skilldetail.LearnerLiveModuleItem learnerModuleData={this.props.moduleData}

                                                                            selectable={this.props.selectable}
                                                                            liveClassConfig={this.props.moduleData.liveClassConfig}
                                                                            user={this.props.user}/>;
                } else if (this.props.userContext === Skilltron.app.AppHelper.UserContexts.ADMINISTRATOR) {
                    toRender =
                        <SkilltronUI.view.admin.AdminLiveModuleItem adminSkillModuleData={this.props.moduleData}
                                                                    liveClassConfig={this.props.moduleData.liveClassConfig}
                                                                    user={this.props.user}/>;
                }
                break;
            case Skilltron.model.skill.SkillModule.ModuleTypes.MOOC:
                toRender =
                    <SkilltronUI.view.skilldetail.MOOCModuleItem viewMode={2}
                                                                 selectable={this.props.selectable}
                        // onModuleEdit={this.props.onModuleEdit}
                        // onModuleDelete={this.props.onModuleDelete}
                                                                 skillId={this.props.skillId}
                                                                 user={this.props.user}
                                                                 dependentModules={this.props.dependentModules}
                                                                 moduleData={this.props.moduleData}/>;
                break;
            case Skilltron.model.skill.SkillModule.ModuleTypes.CLASSROOM:
                toRender = <SkilltronUI.view.skilldetail.ClassRoomModuleItem componentCls={this.props.ctrCls}
                                                                             viewMode={2}
                                                                             onModuleDelete={this.props.onModuleDelete}
                                                                             selectable={this.props.selectable}
                                                                             moduleData={this.props.moduleData}
                                                                             showSessionDetails={this.props.showSessionDetails}
                                                                             showAvailableBatches={this.props.showAvailableBatches}
                                                                             skillId={this.props.skillId}
                                                                             unEnrollFromBatch={this.props.unEnrollFromBatch}
                                                                             user={this.props.user}
                                                                             userContext={this.props.userContext}
                                                                             onModuleEdit={this.props.onModuleEdit}/>;
                break;
            default:
                toRender = <div>Come back later!</div>;
                break;
        }

        return toRender;
    },

    renderNewTrainerModuleCardExperience: function () {
        var moduleData = this.props.moduleData;
        switch (moduleData.moduleType) {
            case Skilltron.model.skill.SkillModule.ModuleTypes.SELFPACED:
                return (
                    <SkilltronUI.view.skilldetail.corp.CorpSelfPacedModuleItem
                        selectable={this.props.selectable}
                        onModuleEdit={this.props.onModuleEdit}
                        skillId={this.props.skillId}
                        editable={this.props.editable}
                        onModuleDelete={this.props.onModuleDelete}
                        user={this.props.user}
                        dependentModules={this.props.dependentModules}
                        userContext={this.props.userContext}
                        onModuleMoved={this.props.onModuleMoved}
                        onModuleCopy={this.props.onModuleCopy}
                        moduleData={this.props.moduleData}
                        setActiveModule={this.props.setActiveModule}
                        itemIndex={this.props.itemIndex}
                        onModuleArchive={this.props.onModuleArchive}
                        activeModule={this.props.activeModule}
                        isLoading={this.props.isLoading}
                        fromSearchView={this.props.fromSearchView}
                        programCategoryId={this.props.programCategoryId}
                    />
                );
            case Skilltron.model.skill.SkillModule.ModuleTypes.CLASSROOM:
                return (
                    <SkilltronUI.view.skilldetail.corp.CorpClassRoomModuleItem
                        selectable={this.props.selectable}
                        onModuleEdit={this.props.onModuleEdit}
                        skillId={this.props.skillId}
                        editable={this.props.editable}
                        onModuleDelete={this.props.onModuleDelete}
                        user={this.props.user}
                        dependentModules={this.props.dependentModules}
                        userContext={this.props.userContext}
                        onModuleMoved={this.props.onModuleMoved}
                        onModuleCopy={this.props.onModuleCopy}
                        moduleData={this.props.moduleData}
                        setActiveModule={this.props.setActiveModule}
                        itemIndex={this.props.itemIndex}
                        onModuleArchive={this.props.onModuleArchive}
                        activeModule={this.props.activeModule}
                        isLoading={this.props.isLoading}
                        fromSearchView={this.props.fromSearchView}
                        programCategoryId = {this.props.programCategoryId}
                    />
                )

            case Skilltron.model.skill.SkillModule.ModuleTypes.LIVE:
                return (
                    <SkilltronUI.view.skilldetail.corp.CorpLiveModuleItem
                        selectable={this.props.selectable}
                        onModuleEdit={this.props.onModuleEdit}
                        skillId={this.props.skillId}
                        editable={this.props.editable}
                        onModuleDelete={this.props.onModuleDelete}
                        user={this.props.user}
                        dependentModules={this.props.dependentModules}
                        userContext={this.props.userContext}
                        onModuleMoved={this.props.onModuleMoved}
                        onModuleCopy={this.props.onModuleCopy}
                        moduleData={this.props.moduleData}
                        setActiveModule={this.props.setActiveModule}
                        itemIndex={this.props.itemIndex}
                        activeModule={this.props.activeModule}
                        isLoading={this.props.isLoading}
                        fromSearchView={this.props.fromSearchView}
                    />
                );
            case Skilltron.model.skill.SkillModule.ModuleTypes.MOOC:
                return (<SkilltronUI.view.skilldetail.corp.CorpMoocModuleItem
                    selectable={this.props.selectable}
                    skillId={this.props.skillId}
                    user={this.props.user}
                    userContext={this.props.userContext}
                    onModuleMoved={this.props.onModuleMoved}
                    dependentModules={this.props.dependentModules}
                    moduleData={this.props.moduleData}
                    setActiveModule={this.props.setActiveModule}
                    itemIndex={this.props.itemIndex}
                    activeModule={this.props.activeModule}
                    isLoading={this.props.isLoading}
                    fromSearchView={this.props.fromSearchView}
                />);

            default:
                return "";
        }
    }
});
