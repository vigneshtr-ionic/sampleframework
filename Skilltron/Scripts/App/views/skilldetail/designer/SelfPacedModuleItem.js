Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.skilldetail");

SkilltronUI.view.skilldetail.SelfPacedModuleItem = React.createClass({
    propTypes: {
        user: React.PropTypes.object.isRequired,
        viewMode: React.PropTypes.number.isRequired,
        componentCls: React.PropTypes.string,
        skillId: React.PropTypes.number,
        moduleData: React.PropTypes.object.isRequired,
        selectable: React.PropTypes.bool,
        onModuleEdit: React.PropTypes.func,
        onCreate: React.PropTypes.func,
        onUpdate: React.PropTypes.func,
        onCancel: React.PropTypes.func,
        onModuleDelete: React.PropTypes.func,
        dependentModules: React.PropTypes.array,
        userContext: React.PropTypes.number,
        onModuleMoved: React.PropTypes.func
    },

    getDefaultProps: function () {
        return {
            componentCls: "",
            onModuleEdit: Utils.emptyFn,
            onCreate: Utils.emptyFn,
            onUpdate: Utils.emptyFn,
            onCancel: Utils.emptyFn,
            onModuleDelete: Utils.emptyFn,
            onModuleMoved: Utils.emptyFn
        };
    },

    getInitialState: function () {
        return {
            moduleName: this.props.moduleData.name || "",
            moduleData: this.props.moduleData,
            showDeleteConfirmationButtons: false,
            showSkillPicker: false,
            moduleCloneOperation: false
        };
    },

    render: function () {
        var toRender;

        switch (this.props.viewMode) { // 1 - Create New, 2 - Card View
            case 1:
                toRender = this.showSelfPacedModuleCreation();
                break;
            case 2:
                toRender = this.showSelfPacedModuleView();
                break;
        }

        return toRender;
    },

    showSelfPacedModuleCreation: function () {
        var ctrCls = "col-xs-12 col-lg-offset-2 col-lg-8 data-input-form module-details-input-form module-creation "
            + this.props.componentCls;

        var formHeading, saveButton;
        if (this.props.moduleData.isNew()) {
            formHeading = S.getLocaleText("skillDetailedView.creation.headingselfpaced");
            saveButton = <AppButton buttonLabel="common.createButton" buttonCls="action"
                                    buttonIconCls="icon-add" buttonData={this.state.moduleData}
                                    clickHandler={this.handleCreate} disabled={!this.canCreateModule()}/>;
        } else {
            formHeading = S.getLocaleText("skillDetailedView.updation.headingselfpaced");
            saveButton = <AppButton buttonLabel="common.saveButton" buttonCls="action"
                                    buttonIconCls="icon-save" buttonData={this.state.moduleData}
                                    clickHandler={this.saveUpdatedModule} disabled={!this.canCreateModule()}/>;
        }

        return (
            <div className={ctrCls}>
                <div className="text-center form-heading">
                    {formHeading}
                </div>
                <div className={"form-container"}>
                    <div className="input-item">
                        <div className="input-label-item">
                            {S.getLocaleText("skillDetailedView.creation.moduleNameField")}
                        </div>
                        <SkilltronUI.util.ExpandingTextArea rows="1" maxCharacter={150}
                                                            placeholder={S.getLocaleText("skillDetailedView.creation.moduleNameFieldPlaceHolder")}
                                                            ctrCls="input-item" onChange={this.onNameChange}
                                                            isRequired={true} value={this.state.moduleData.name}/>
                    </div>
                    <div className="input-item">
                        <div className="input-label-item">
                            {S.getLocaleText("skillDetailedView.creation.moduleDescriptionField")}
                        </div>
                        <SkilltronUI.util.ExpandingTextArea rows="1"
                                                            placeholder={S.getLocaleText("skillDetailedView.creation.moduleDescriptionFieldPlaceHolder")}
                                                            ctrCls="input-item" onChange={this.onDescriptionChange}
                                                            isRequired={true}
                                                            value={this.state.moduleData.description}/>
                    </div>
                </div>
                <div className="button-container text-center">
                    <AppButton buttonLabel="common.cancelButton" buttonCls="secondary-button"
                               buttonIconCls="icon-close-delete"
                               clickHandler={this.props.onCancel}/>
                    {saveButton}
                </div>
            </div>);
    },

    onSettingsChange: function (newSettings) {
        var moduleData = this.state.moduleData;
        moduleData.discoverabilityData = newSettings;
        this.setState({
            moduleData: moduleData
        });
    },

    canCreateModule: function () {
        return this.state.moduleData.name.length > 0 && this.state.moduleData.description.length > 0;
    },

    showSelfPacedModuleView: function () {

        /*var preReqsCount = this.props.moduleData.preRequisiteModules.length, preRequisiteModulesDisplay = "";
         if (preReqsCount > 0) {
         preRequisiteModulesDisplay = (
         <SkilltronUI.util.ScalarDisplay
         caption={S.getLocaleText("skillDetailedView.listing.prereqModulesCaption", null, preReqsCount)}
         isLinear={true} ctrCls="module-prereqs-info" clsName="icon-password"
         displayValue={preReqsCount}/>);
         }*/

        ////////////

        var draftDisplay = "";
        if (this.props.moduleData.isDraft()) {
            draftDisplay = (
                <div className="ribbon-box">
                    <div
                        className="ribbon-text">{this.props.moduleData.isInReOpenedState() ? S.getLocaleText("skillDetailedView.creation.reopened") : S.getLocaleText("skillDetailedView.creation.draft")}</div>
                </div>);
        }

        var activityCount = this.props.moduleData.activityCount, activitiesDurationText;
        if (activityCount > 0) {
            var activityCaption = this.getActivitiesText();
            var estimatedDuration = this.props.moduleData.getEstimatedDurationForAllActivities();
            if (estimatedDuration !== 0) {
                activitiesDurationText = S.getLocaleText("skillDetailedView.creation.activitiesDuration").format("", activityCaption, estimatedDuration);
            } else {
                activitiesDurationText = "{0} {1} ({2})".format("", activityCaption, S.getLocaleText("common.unlimitedTime"));
            }
        } else {
            activitiesDurationText = S.getLocaleText("skillDetailedView.creation.noActivities");
        }

        var dueDateStatistic = "", completionRateText = "";
        if (this.props.moduleData.isDraft()) {
            dueDateStatistic = this.showModuleStatistic("icon-timer", S.getLocaleText("skillDetailedView.creation.setDueDatePublish"));
            completionRateText = S.getLocaleText("skillDetailedView.creation.publishMonitorCompletionRates");
        } else {
            var completedCount = this.props.moduleData.completedLearnersCount;
            if (completedCount === 0) {
                completionRateText = S.getLocaleText("skillDetailedView.creation.noneCompleted");
            } else if (completedCount < this.props.moduleData.allLearnersCount) {
                completionRateText = S.getLocaleText("skillDetailedView.creation.someCompleted").format(completedCount, this.props.moduleData.allLearnersCount);
            } else {
                completionRateText = S.getLocaleText("skillDetailedView.creation.allCompleted").format(this.props.moduleData.allLearnersCount);
            }
            if (this.props.moduleData.moduleDueDate) {
                var dueDate = moment(this.props.moduleData.moduleDueDate);
                dueDateStatistic =
                    <SkilltronUI.util.DueDateStatusDisplay ctrCls="module-stats-item" dueDate={dueDate}/>;
            }
        }

        var extraCls = this.props.selectable ? "" : "not-clickable";
        return (
            <li className={"list-item module-card-item self-paced {0}".format(extraCls)}
                onClick={this.navigateToModule}>
                <div className="module-type-info text-center">
                    <AppIcon ctrCls="module-type-icon" iconCls="icon-self-paced"/>
                    {this.checkAndRenderModuleType()}
                    {draftDisplay}
                    {this.displayMoreOptions()}
                </div>
                <div className="module-info">
                    <div className="module-name text-center"
                         title={this.props.moduleData.name}>{this.props.moduleData.name}</div>
                    <div className="module-type-label-inside-info">
                        {S.getLocaleText("skillDetailedView.moduletypes.selfpaced")}
                        <div className="text-capitalize">
                            {S.getLocaleText("skillDetailedView.listing.skillNameLabel").format(this.props.moduleData.skillName)}
                        </div>
                    </div>
                    <div className="module-author text-uppercase text-center">{this.getAuthorName()}</div>
                    <div className="skill-name text-uppercase text-center">{this.props.moduleData.skillName}</div>
                    <div className="module-description"
                         title={this.props.moduleData.description}>{this.props.moduleData.description}</div>
                    {dueDateStatistic}
                    {this.showModuleStatistic("icon-info", activitiesDurationText)}
                    {this.showModuleStatistic("icon-athlete", completionRateText)}
                </div>
                {this.checkAndDisplayDeleteConfirmationButtons()}
                {this.checkAndDisplayModuleMigrationScreen()}
            </li>);
    },

    getActivitiesText: function () {
        var moduleData = this.props.moduleData;
        if (moduleData.activities.length === 1) {
            var activity = new Skilltron.model.Activity(moduleData.activities[0]);
            return activity.getActivityTypeDisplayMeta().typeName;
        } else {
            return "{0} {1}".format(moduleData.activities.length, S.getLocaleText("common.activities"));
        }

    },

    checkAndRenderModuleType: function () {
        if (this.props.moduleData.moocCourseProviderName) {
            return <div className="module-type-label text-uppercase">
                {this.props.moduleData.moocCourseProviderName}
            </div>
        } else {
            return <div className="module-type-label text-uppercase">
                {S.getLocaleText("skillDetailedView.moduletypes.selfpaced")}
            </div>
        }
    },

    getAuthorName: function () {
        return "{0}{1}".format(this.props.moduleData.authorName,
            this.props.moduleData.authorUserId === this.props.user.userId ? " (Me)" : "");
    },

    displayMoreOptions: function () {
        if (!this.props.user.canAddSelfPacedModules() && !this.props.user.canPublishSelfPacedModules()) {
            return "";
        }

        var canModifyThisModule = this.props.user.canAddSelfPacedModules() &&
            this.props.moduleData.canUserEditThisModule(this.props.user.userId);

        var optionsItems = [];
        optionsItems.push({value: "empty", displayValue: S.getLocaleText("common.empty"), iconCls: "icon-more"});
        if (canModifyThisModule) {
            optionsItems.push({value: "edit", displayValue: S.getLocaleText("common.edit"), iconCls: "icon-edit"});
            optionsItems.push({value: "delete", displayValue: S.getLocaleText("common.delete"), iconCls: "icon-trash"});
        }
        if ((canModifyThisModule && this.props.moduleData.isDraft()) ||
            (this.props.user.canPublishSelfPacedModules() && !this.props.moduleData.isDraft())) {
            optionsItems.push({value: "moveModule", displayValue: "Move", iconCls: "icon-join"});
        }
        if (this.props.user.canAddSelfPacedModules()) {
            optionsItems.push({value: "cloneModule", displayValue: "Clone", iconCls: "icon-run-in-bg"});
        }

        if (optionsItems.length === 1 && optionsItems[0].value === "empty") { // If not conditions above were met
            return "";
        }

        var optionRenderer = function (dropdownItem) {
            return (
                <div className="user-context-item">
                    <AppIcon iconCls={dropdownItem.iconCls}/>
                    <div className="item-text">{dropdownItem.displayValue}</div>
                </div>);
        };

        var catchClickEvent = function (e) {
            e.stopPropagation();
        };

        return (
            <div onClick={catchClickEvent}>
                <SkilltronUI.util.Dropdown key={new Date().valueOf()} ctrCls="module-options-dropdown"
                                           valueRenderFunction={optionRenderer}
                                           onSelect={this.triggerModuleManipulationOption}
                                           items={optionsItems}/>
            </div>);
    },

    triggerModuleManipulationOption: function (selectedOption) {
        if (selectedOption.value === "edit") {
            this.triggerModuleEdit();
        } else if (selectedOption.value === "delete") {
            this.triggerModuleDelete();
        } else if (selectedOption.value === "moveModule") {
            this.displaySkillPicker();
        }
        else if (selectedOption.value === "cloneModule") {
            this.setState({
                moduleCloneOperation: true
            }, function () {
                this.displaySkillPicker();
            });
        }
    },

    checkAndDisplayDeleteConfirmationButtons: function () {
        if (!this.state.showDeleteConfirmationButtons) {
            return "";
        }
        if (this.props.dependentModules.length > 0) {
            var moduleNames = this.props.dependentModules.map(function (module) {
                return module.name;
            });
            return (
                <SkilltronUI.util.LocalizedOverlay>
                    <AppButton buttonCls="close-button" buttonIconCls="icon-close-delete"
                               clickHandler={this.hideDeleteModuleButtons}/>
                    <div className="module-buttons-container">
                        {S.getLocaleText("skillDetailedView.listing.selfpacedModuleDeletePrereqAlert")
                            .format(moduleNames.joinHumanized(", ", S.getLocaleText("common.and")))}
                    </div>
                </SkilltronUI.util.LocalizedOverlay>)
        }

        return (
            <SkilltronUI.util.LocalizedOverlay>
                <AppButton buttonCls="close-button" buttonIconCls="icon-close-delete"
                           clickHandler={this.hideDeleteModuleButtons}/>
                <div className="module-buttons-container">
                    <div className="heading-text">
                        {S.getLocaleText("skillDetailedView.listing.selfpacedModuleDeleteConfirmationMsg")}
                    </div>
                    <AppButton buttonLabel="common.yesButton" buttonCls="action text-uppercase"
                               buttonIconCls="icon-okay"
                               clickHandler={this.proceedModuleDeletion}/>
                    <AppButton buttonLabel="common.noButton" buttonCls="secondary-button text-uppercase"
                               buttonIconCls="icon-close-delete"
                               clickHandler={this.hideDeleteModuleButtons}/>
                </div>
            </SkilltronUI.util.LocalizedOverlay>);
    },

    checkAndDisplayModuleImage: function () {
        var moduleImage = "";
        if (this.props.moduleData.moduleTypeImageUrl) {
            moduleImage = <img className="module-image" src={this.props.moduleData.moduleTypeImageUrl}/>;
        }
        return moduleImage;
    },

    showModuleStatistic: function (iconCls, content) {
        return (
            <div className="module-stats-item">
                <AppIcon ctrCls="item-icon" iconCls={iconCls}/>
                <div className="item-content">{content}</div>
            </div>);
    },

    onNameChange: function (newText) {
        var moduleData = this.state.moduleData;
        moduleData.setName(newText);
        this.setState({
            moduleName: newText
        });
    },

    onDescriptionChange: function (newText) {
        var moduleData = this.state.moduleData;
        moduleData.setDescription(newText);
        this.setState({
            moduleData: moduleData
        });
    },

    triggerModuleEdit: function () {
        this.props.onModuleEdit(this.props.moduleData);
    },

    proceedModuleDeletion: function (e) {
        e.stopPropagation();
        this.setState({
            showDeleteConfirmationButtons: false
        }, function () {
            this.props.onModuleDelete(this.state.moduleData.moduleId);
        });

    },

    triggerModuleDelete: function () {
        this.setState({
            showDeleteConfirmationButtons: true
        });
    },

    displaySkillPicker: function () {
        this.setState({showSkillPicker: true});
    },

    removeModuleMigrationMode: function () {
        this.setState({
            showSkillPicker: false,
            moduleCloneOperation: false
        });
    },

    hideDeleteModuleButtons: function (e) {
        e.stopPropagation();
        this.setState({
            showDeleteConfirmationButtons: false
        });
    },

    handleCreate: function (e, moduleData) {
        this.props.onCreate("Self-Paced Modules", moduleData);
    },

    saveUpdatedModule: function () {
        Skilltron.app.AppHelper.showLoadingMask({text: S.getLocaleText("skillDetailedView.updation.saveInProgress")});
        var me = this, moduleToUpdate = this.state.moduleData;
        moduleToUpdate.discoverabilityData.moduleId = moduleToUpdate.moduleId;
        var updateModuleOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/update"),
            parameterString: JSON.stringify(moduleToUpdate),
            callback: function (data) {
                Skilltron.app.AppHelper.hideLoadingMask();
                var result = JSON.parse(data);
                me.props.onUpdate();
            }
        });
        updateModuleOperation.submitRequest();
    },

    navigateToModule: function () {
        if (this.props.selectable) {
            var moduleData = Utils.extend({}, this.state.moduleData);
            //Skilltron.app.AppHelper.fire("appflow:modulechosen", new Skilltron.model.skill.SkillModule(moduleData));
            Skilltron.app.AppHelper.navigateToUrl("/module/selfpaced/{0}/{1}".format(this.props.skillId, this.state.moduleData.moduleId));
            // Skilltron.app.AppHelper.navigateToUrl("/module/{0}".format(this.state.moduleData.moduleId));
            //Skilltron.app.AppHelper.navigateToUrl("/module/create/{0}/{1}/1".format(this.props.skillId," +
            //" this.state.moduleData.moduleId));
        }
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
    removeCurrentModule: function (moduleId, destinationSkillId) {
        var me = this;
        if (!this.state.moduleCloneOperation) {
            this.props.onModuleMoved(this.state.moduleData.moduleId);
        }
        else if (destinationSkillId === this.props.skillId) {
            Skilltron.app.AppHelper.showUserAlert({
                messageText: S.getLocaleText("skillDetailedView.listing.clonerenamemessage").format(this.props.moduleData.name),
                okButtonClickHandler: function () {
                    me.openClonedModule(destinationSkillId, moduleId);
                }
            })
        }
        this.removeModuleMigrationMode();
    },

    openClonedModule: function (skillId, moduleId) {
        sessionStorage.setItem(Skilltron.app.AppHelper.BrowserStorageItems.IS_CLONED, true);
        Skilltron.app.AppHelper.navigateToUrl("/module/selfpaced/{0}/{1}".format(skillId, moduleId));
    }
});
