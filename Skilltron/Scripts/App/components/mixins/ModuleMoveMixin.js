Skilltron.app.AppHelper.reactNamespace("SkilltronUI.mixin");

SkilltronUI.mixin.ModuleMoveMixin = {

    getInitialState: function () {
        return {
            showSkillPicker: false,
            moduleCloneOperation: false
        };
    },

    collapseOptionMenu: function (e) {
        if (Utils.isFunction(this.getConsumerComponentRef)) {
            var componentRef = this.getConsumerComponentRef();
            componentRef.collapseOptions(e);
        } else {
            throw "Consumer should implement this.getConsumerComponentRef"
        }
    },


    onCloneModule: function (e) {
        e.stopPropagation();
        this.collapseOptionMenu(e);
        this.setState({
            moduleCloneOperation: true
        }, function () {
            this.displaySkillPicker();
        })
    },

    onMoveModule: function (e) {
        e.stopPropagation();
        this.collapseOptionMenu(e);
        this.displaySkillPicker();
    },

    displaySkillPicker: function () {
        this.setState({
            showSkillPicker: true
        });
    },

    removeModuleMigrationMode: function () {
        this.setState({
            showSkillPicker: false,
            moduleCloneOperation: false
        });
    },

    checkAndDisplayModuleMigrationScreen: function () {
        if (this.state.showSkillPicker) {
            return (
                <div onClick={this.preventClick}>
                    <SkilltronUI.view.skilldetail.ModuleMigrationView
                        skillId={this.props.skillId}
                        user={this.props.user}
                        isCloningMode={this.state.moduleCloneOperation}
                        userContext={this.props.userContext}
                        onCancel={this.removeModuleMigrationMode}
                        onSuccess={this.removeCurrentModule}
                        moduleData={this.props.moduleData}/>
                </div>
            );
        }
        return "";
    },

    preventClick: function (e) {
        e.stopPropagation();
        e.preventDefault();
    },

    removeCurrentModule: function (moduleId, destinationSkill) {
        var me = this, destinationSkillId = destinationSkill.skillId;
        if (!this.state.moduleCloneOperation) {
            this.props.onModuleMoved(this.props.moduleData.moduleId);
        }
        else if (destinationSkillId === this.props.skillId) {
            Skilltron.app.AppHelper.showUserAlert({
                messageText: S.getLocaleText("skillDetailedView.listing.clonerenamemessage").format(this.props.moduleData.name),
                okButtonClickHandler: function () {
                    me.openClonedModule(destinationSkill, moduleId);
                }
            })
        }
        this.removeModuleMigrationMode();
    },

    openClonedModule: function (skill, moduleId) {
        sessionStorage.setItem(Skilltron.app.AppHelper.BrowserStorageItems.IS_CLONED, true);
        var param = {
            skillId: skill.skillId,
            skillName: skill.name,
            programId: skill.programId,
            programName: skill.programName,
            skillPermissions: this.props.user.skillPermissions
        };
        var meta = Skilltron.model.skill.SkillModule.getEncodedMetaForModuleUrl(param);
        var moduleString = (this.state.moduleData.moduleType === 1) ? "selfpaced" : "mooc";
        Skilltron.app.AppHelper.navigateToUrl("/{0}/create/{1}/{2}/3/{3}".format(moduleString, skill.skillId, moduleId, meta));
    }

};