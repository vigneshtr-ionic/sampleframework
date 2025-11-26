Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.skilldetail.corp");

SkilltronUI.view.skilldetail.corp.CorpSelfPacedModuleItem = React.createClass({
    mixins: [SkilltronUI.mixin.ModuleMoveMixin],

    propTypes: {
        user: React.PropTypes.object.isRequired,
        skillId: React.PropTypes.number,
        moduleData: React.PropTypes.object.isRequired,
        selectable: React.PropTypes.bool,
        editable: React.PropTypes.bool,
        onModuleEdit: React.PropTypes.func,
        onModuleDelete: React.PropTypes.func,
        dependentModules: React.PropTypes.array,
        userContext: React.PropTypes.number,
        onModuleMoved: React.PropTypes.func,
        isLoading: React.PropTypes.bool,
        fromSearchView: React.PropTypes.bool,
        onModuleArchive: React.PropTypes.func,
        programCategoryId: React.PropTypes.number
    },

    getDefaultProps: function () {
        return {
            editable: false,
            componentCls: "",
            onModuleEdit: Utils.emptyFn,
            onModuleDelete: Utils.emptyFn,
            onModuleMoved: Utils.emptyFn,
            isLoading: false,
            fromSearchView: false
        };
    },

    getInitialState: function () {
        return {
            moduleName: this.props.moduleData.name || "",
            moduleData: this.props.moduleData,
            showDeleteConfirmationButtons: false,
            showArchiveConfirmation: false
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
                    liveClassConfig={this.state.liveClassConfig}
                    onConfigSettings={this.showConfigSettingsScreen}
                    user={this.props.user}
                    userContext={this.props.userContext}
                    moduleData={this.props.moduleData}
                    getOptionsList={this.getOptionsForSelfPacedModule}
                    onModuleClick={this.navigateToModule}
                    setActiveModule={this.props.setActiveModule}
                    itemIndex={this.props.itemIndex}
                    activeModule={this.props.activeModule}
                    isLoading={this.props.isLoading}
                    onModuleDelete={this.props.onModuleDelete}
                    fromSearchView={this.props.fromSearchView}
                />
                {this.renderOverlay()}
                {this.checkAndDisplayModuleMigrationScreen()}
            </div>
        )

    },

    renderOverlay: function () {
        return this.state.showOverlay ?
            (<div className="overlay-container" onClick={this.preventClick} onBlur={this.preventClick}>
                <SkilltronUI.util.LocalizedOverlay ctrCls="full-app-overlay">
                    {this.state.showDeleteConfirmation ? this.renderNewDeleteConfirmation() : ""}
                    {this.state.showArchiveConfirmation ? this.renderArchiveConfirmation() : ""}
                </SkilltronUI.util.LocalizedOverlay>
            </div>) : "";
    },

    getConsumerComponentRef: function () {
        return this.refs.card;
    },

    onDeleteSubmit: function () {
        this.hideDeleteConfirmation();
        this.props.onModuleDelete(this.props.moduleData.moduleId);
    },

    renderArchiveConfirmation: function () {
        return <SkilltronUI.util.CorporateUserConfirmationAlert ctrCls={"new-delete-box delete-confirm-box"}
                                                                displayNoButton={true}
                                                                yesButtonText={S.getLocaleText("common.proceed")}
                                                                noButtonText={S.getLocaleText("common.cancelButton")}
                                                                onSubmit={this.onArchive}
                                                                onCancel={this.hideArchiveConfirmation}
                                                                messageText={S.getLocaleText("skillDetailedView.listing.modulearchiveConfirmation")}/>
    },

    renderNewDeleteConfirmation: function () {
        var deleteMessage = S.getLocaleText("skillDetailedView.listing.wantToDeleteModule");
        if (this.props.moduleData.prerequisiteToModules.length > 0) {
            var moduleNamesString = this.props.moduleData.prerequisiteToModules.join(", ");
            deleteMessage = S.getLocaleText("skillDetailedView.listing.selfpacedModuleDeletePrereqAlert")
                .format("\"{0}\"".format(moduleNamesString));
        }
        else if (this.props.moduleData.remedialToModules.length > 0) {
            var moduleNamesString = this.props.moduleData.remedialToModules.join(", ");
            deleteMessage = S.getLocaleText("skillDetailedView.listing.selfpacedModuleDeleteRemedialAlert")
                .format("\"{0}\"".format(moduleNamesString))
        }

        return (<SkilltronUI.util.CorporateUserConfirmationAlert ctrCls={"new-delete-box delete-confirm-box"}
                                                                 displayNoButton={true}
                                                                 yesButtonText={S.getLocaleText("common.delete")}
                                                                 noButtonText={S.getLocaleText("common.cancelButton")}
                                                                 onSubmit={this.onDeleteSubmit}
                                                                 onCancel={this.hideDeleteConfirmation}
                                                                 messageText={deleteMessage}/>);
    },

    hideDeleteConfirmation: function (e) {
        if (e) {
            e.nativeEvent.stopImmediatePropagation();
            e.preventDefault();
            e.stopPropagation();
        }
        this.setState({
            showDeleteConfirmation: false,
            showOverlay: false
        });
    },


    getOptionsForSelfPacedModule: function () {
        if (!this.props.user.canAddSelfPacedModules()) {
            return "";
        }
        var optionsList = [];
        if (this.props.moduleData.canUserEditThisModule(this.props.user.userId)) {

            optionsList.push(<li key="1" className="option-item list-group-item"
                                 onClick={this.onSelfPacedModuleEdit}>{S.getLocaleText("common.edit")}</li>);
            if (!this.props.moduleData.isGoOneModule()){
                optionsList.push(<li key="2" className="option-item list-group-item"
                                    onClick={this.showDeleteConfirmation}>{S.getLocaleText("common.delete")}</li>);
            }
            optionsList.push(<li key="3" className="option-item list-group-item"
                                 onClick={this.onMoveModule}>{S.getLocaleText("skillDetailedView.listing.moveText")}</li>);
        }

        var canArchive = this.props.moduleData.isCurrentUserIsModuleAuthor(this.props.user.userId) || this.props.user.isSuperAdmin();

        if ((!this.props.moduleData.isDraft() && !this.props.moduleData.isGoOneModule()) && canArchive) {
            optionsList.push(<li key="5" className="option-item list-group-item"
                                 onClick={this.showArchiveConfirmation}>{S.getLocaleText("skillDetailedView.listing.archiveText")}</li>);
        }
        if (!this.props.moduleData.isGoOneModule()){
            optionsList.push(<li key="4" className="option-item list-group-item"
                                    onClick={this.onCloneModule}>{S.getLocaleText("skillDetailedView.listing.cloneText")}</li>);
        }
        return (
            <ul className={"options-list list-group"} ref="optionsList">
                {optionsList}
            </ul>
        )
    },


    showArchiveConfirmation: function (e) {
        e.stopPropagation();
        this.refs.card.collapseOptions(e);
        this.setState({
            showArchiveConfirmation: true,
            showOverlay: true
        });
    },

    hideArchiveConfirmation: function () {
        this.setState({
            showArchiveConfirmation: false,
            showOverlay: false
        });
    },

    onArchive: function () {
        this.hideArchiveConfirmation();
        this.props.onModuleArchive(this.props.moduleData.moduleId);
    },

    showDeleteConfirmation: function (e) {
        e.stopPropagation();
        this.refs.card.collapseOptions(e);
        this.setState({
            showDeleteConfirmation: true,
            showOverlay: true
        });
    },

    triggerModuleEdit: function () {
        this.props.onModuleEdit(this.props.moduleData);
    },

    hideDeleteModuleButtons: function (e) {
        e.stopPropagation();
        this.setState({
            showDeleteConfirmationButtons: false
        });
    },


    onSelfPacedModuleEdit: function () {
        var param = {
            skillId: this.props.skillId,
            skillName: this.props.moduleData.skillName,
            programId: this.props.moduleData.programId,
            programName: this.props.moduleData.programName,
            skillPermissions: this.props.user.skillPermissions,
            programCategoryId: this.props.programCategoryId,
        };
        var meta = Skilltron.model.skill.SkillModule.getEncodedMetaForModuleUrl(param);
        sessionStorage.setItem(Skilltron.app.AppHelper.BrowserStorageItems.USER_REQUESTED_PATH, Skilltron.app.AppHelper.getCurrentHashPath());
        Skilltron.app.AppHelper.navigateToUrl("/selfpaced/create/{0}/{1}/1/{2}".format(this.props.moduleData.skillId, this.props.moduleData.moduleId, meta));
    },

    navigateToModule: function () {
        if (this.props.selectable) {
            this.onSelfPacedModuleEdit();
        }
    }
});
