Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.skilldetail");

SkilltronUI.view.skilldetail.MOOCModuleItem = React.createClass({
    propTypes: {
        user: React.PropTypes.object.isRequired,
        viewMode: React.PropTypes.number.isRequired,
        componentCls: React.PropTypes.string,
        moduleData: React.PropTypes.object.isRequired,
        selectable: React.PropTypes.bool,
        // onModuleEdit: React.PropTypes.func,
        // onCreate: React.PropTypes.func,
        // onUpdate: React.PropTypes.func,
        // onCancel: React.PropTypes.func,
        // onModuleDelete: React.PropTypes.func,
        dependentModules: React.PropTypes.array
    },

    getDefaultProps: function () {
        return {
            componentCls: ""
            // onModuleEdit: Utils.emptyFn,
            // onCreate: Utils.emptyFn,
            // onUpdate: Utils.emptyFn,
            // onCancel: Utils.emptyFn,
            // onModuleDelete: Utils.emptyFn
        };
    },

    getInitialState: function () {
        return {
            moduleName: this.props.moduleData.name || "",
            moduleData: this.props.moduleData,
            showDeleteConfirmationButtons: false
        };
    },

    render: function () {
        var toRender;

        switch (this.props.viewMode) { // 1 - Create New, 2 - Card View
            case 1:
                toRender = this.showMOOCModuleCreation();
                break;
            case 2:
                toRender = this.showMOOCModuleView();
                break;
        }

        return toRender;
    },

    showMOOCModuleCreation: function () {
        var ctrCls = "col-xs-12 col-lg-offset-2 col-lg-8 data-input-form module-details-input-form "
            + this.props.componentCls;
        return (
            <div className={ctrCls}>
                <div>NOT SUPPORTED AT THE MOMENT</div>
            </div>);
    },

    /*canCreateModule: function () {
        return this.state.moduleData.name.length > 0 && this.state.moduleData.description.length > 0;
    },*/

    showMOOCModuleView: function () {
        var draftDisplay = "";
        if (this.props.moduleData.isDraft()) {
            draftDisplay = (
                <div className="ribbon-box">
                    <div
                        className="ribbon-text">{this.props.moduleData.isInReOpenedState() ? S.getLocaleText("skillDetailedView.creation.reopened") : S.getLocaleText("skillDetailedView.creation.draft")}</div>
                </div>);
        }

        /*var activityCount = this.props.moduleData.activityCount, activitiesDurationText;
        if (activityCount > 0) {
            var activityCaption = activityCount === 1 ? S.getLocaleText("common.activity") :
                S.getLocaleText("common.activities");
            activitiesDurationText = S.getLocaleText("skillDetailedView.creation.activitiesDuration").format(activityCount, activityCaption,
                this.props.moduleData.getEstimatedDurationForAllActivities())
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
        }*/

        var extraCls = this.props.selectable ? "" : "not-clickable", moduleDescription = "";
        if (String.isRichText(this.props.moduleData.description)) {
            moduleDescription = (<div className="module-description"
                                      title={this.props.moduleData.description}
                                      dangerouslySetInnerHTML={{__html: this.props.moduleData.description.sanitizeForXSS()}}/>);
        }
        else {
            moduleDescription = (<div className="module-description"
                                      title={this.props.moduleData.description}>{this.props.moduleData.description}
            </div>);
        }
        return (
            <li className={"list-item module-card-item mooc-module {0}".format(extraCls)}
                onClick={this.navigateToModule}>
                <div className="module-type-info text-center">
                    <AppIcon ctrCls="module-type-icon" iconCls="icon-mooc2"/>
                    <div className="module-type-label text-uppercase">
                        {S.getLocaleText("skillDetailedView.moduletypes.moocModule")}
                    </div>
                    {draftDisplay}
                    {/*this.displayMoreOptions()*/}
                </div>
                <div className="module-info">
                    <div className="module-name text-center"
                         title={this.props.moduleData.name}>{this.props.moduleData.name}</div>
                    <div className="module-type-label-inside-info">
                        {S.getLocaleText("skillDetailedView.moduletypes.moocModule")}
                        <div className="text-capitalize">
                            {S.getLocaleText("skillDetailedView.listing.skillNameLabel").format(this.props.moduleData.skillName)}
                        </div>
                    </div>
                    <div className="module-author text-uppercase text-center">{this.getAuthorName()}</div>
                    <div className="skill-name text-uppercase text-center">{this.props.moduleData.skillName}</div>
                    {moduleDescription}
                    <div className="module-type-name mooc-provider-logo"
                         style={{backgroundImage: "url({0}".format(this.props.moduleData.moduleTypeImageUrl)}}/>
                    {/*dueDateStatistic*/}
                    {/*this.showModuleStatistic("icon-info", activitiesDurationText)*/}
                    {/*this.showModuleStatistic("icon-athlete", completionRateText)*/}
                </div>
                {this.checkAndDisplayDeleteConfirmationButtons()}
                {/*{this.checkAndDisplayModuleImage()}*/}
            </li>);
    },

    getAuthorName: function () {
        return "{0}{1}".format(this.props.moduleData.authorName,
            this.props.moduleData.authorUserId === this.props.user.userId ? " (Me)" : "");
    },

    displayMoreOptions: function () {
        var optionsItems = [];
        optionsItems.push({value: "empty", displayValue: S.getLocaleText("common.empty"), iconCls: "icon-more"});
        optionsItems.push({value: "edit", displayValue: S.getLocaleText("common.edit"), iconCls: "icon-edit"});
        optionsItems.push({value: "delete", displayValue: S.getLocaleText("common.delete"), iconCls: "icon-trash"});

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
        if (this.props.moduleData.moduleImageUrl) {
            moduleImage = <img className="module-image" src={this.props.moduleData.moduleImageUrl}/>;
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
           //window.open(this.props.moduleData.enrollmentUrl);
            Skilltron.app.AppHelper.navigateToUrl("/module/mooc/{0}/{1}".format(this.props.skillId, this.state.moduleData.moduleId));
        }
    }

});
