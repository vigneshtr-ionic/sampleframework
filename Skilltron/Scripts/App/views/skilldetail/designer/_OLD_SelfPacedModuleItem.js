Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.skilldetail");

SkilltronUI.view.skilldetail.SelfPacedModuleItem = React.createClass({
    propTypes: {
        user: React.PropTypes.object.isRequired,
        viewMode: React.PropTypes.number.isRequired,
        componentCls: React.PropTypes.string,
        moduleData: React.PropTypes.object.isRequired
    },

    getDefaultProps: function () {
        return {
            componentCls: ""
        };
    },

    getInitialState: function () {
        return {
            moduleName: this.props.moduleData.name || "",
            moduleData: this.props.moduleData
        };
    },

    render: function () {
        var toRender;

        switch (this.props.viewMode) { // 1 - Create New, 2 - Editable, 3 - readonly
            case 1:
                toRender = this.showSelfPacedModuleCreation();
                break;
            case 2:
                toRender = this.showSelfPacedModuleView(true);
                break;
            case 3:
                toRender = this.showSelfPacedModuleView();
                break;
        }

        return toRender;
    },

    showSelfPacedModuleCreation: function () {
        var ctrCls = "col-xs-12 col-lg-offset-2 col-lg-8 data-input-form module-details-input-form "
            + this.props.componentCls;

        return (
            <div className={ctrCls}>
                <div className="text-center form-heading">
                    {S.getLocaleText("skillDetailedView.creation.headingselfpaced")}
                </div>
                <div className="module-details">
                    <div className="module-info">
                        <div className="input-item">
                            <SkilltronUI.util.ExpandingTextArea rows="1"
                                                                labelItem={S.getLocaleText("skillDetailedView.creation.moduleNameField")}
                                                                placeholder={S.getLocaleText("skillDetailedView.creation.moduleNameFieldPlaceHolder")}
                                                                ctrCls="input-item" onChange={this.onNameChange}
                                                                isRequired={true} value={this.state.moduleData.name}/>
                        </div>
                        <div className="input-item">
                            <SkilltronUI.util.ExpandingTextArea rows="1"
                                                                labelItem={S.getLocaleText("skillDetailedView.creation.moduleDescriptionField")}
                                                                placeholder={S.getLocaleText("skillDetailedView.creation.moduleDescriptionFieldPlaceHolder")}
                                                                ctrCls="input-item" onChange={this.onDescriptionChange}
                                                                isRequired={true}
                                                                value={this.state.moduleData.description}/>
                        </div>
                    </div>
                </div>
                <div className="button-container text-center">
                    <AppButton buttonLabel="common.cancelButton" buttonCls="cancellation"
                               buttonIconCls="icon-close-delete"
                               clickHandler={this.props.onCancel}/>
                    <AppButton buttonLabel="common.createButton" buttonCls="action" buttonIconCls="icon-add"
                               clickHandler={this.handleCreate} buttonData={this.state.moduleData}
                               disabled={!this.canCreateModule()}/>
                </div>
            </div>);
    },

    canCreateModule: function () {
        return this.state.moduleData.name.length > 0 && this.state.moduleData.description.length > 0;
    },

    showSelfPacedModuleView: function (editable) {
        var moduleNameDisplay = !editable ? <div className="module-name">{this.state.moduleData.name}</div> :
            <SkilltronUI.util.EditableExpandingTextAreaControl ctrCls="module-name" rows="1"
                                                               value={this.state.moduleData.name}
                                                               showSpinnerPostEdit={true}
                                                               placeholder={S.getLocaleText("skillDetailedView.creation.moduleNameField")}
                                                               onEditComplete={this.onNameUpdate}/>;

        var moduleDescriptionDisplay = !editable ?
            <div className="module-description">{this.state.moduleData.description}</div> :
            <SkilltronUI.util.EditableExpandingTextAreaControl ctrCls="module-description" rows="1"
                                                               value={this.state.moduleData.description}
                                                               spinnerPostEdit={true}
                                                               placeholder={S.getLocaleText("skillDetailedView.creation.moduleDescriptionField")}
                                                               onEditComplete={this.onDescriptionUpdate}/>;

        var authorDisplay = this.state.moduleData.authorUserId === this.props.user.userId ? "" :
            <div className="module-author">{"by {0}".format(this.state.moduleData.authorName)}</div>;

        /* var activityCountText = "{0} {1}".format(this.props.moduleData.activityCount,
         this.props.moduleData.activityCount === 1 ? "activity" : "activities"); */

        var preReqsCount = this.props.moduleData.preRequisiteModules.length, preRequisiteModulesDisplay = "";
        if (preReqsCount > 0) {
            preRequisiteModulesDisplay = (
                <SkilltronUI.util.ScalarDisplay
                    caption={S.getLocaleText("skillDetailedView.listing.prereqModulesCaption", null, preReqsCount)}
                    isLinear={true} ctrCls="module-prereqs-info" clsName="icon-password"
                    displayValue={preReqsCount}/>);
        }

        //var mainActionButton = !editable ? "" :
        //    <AppButton
        //        buttonLabel={this.state.moduleData.activityCount === 0 ? "Manage Activities" : "Proceed to Publish"}
        //        buttonCls="module-main-action-btn" clickHandler={this.navigateToModule}/>;

        var activityCaption = this.props.moduleData.activityCount === 1 ?
            S.getLocaleText("common.activity") : S.getLocaleText("common.activities");

        return (
            <li className="list-item module-details clearfix" onClick={this.navigateToModule}>
                <div className="module-type-info text-center self-paced">
                    <AppIcon ctrCls="module-type-icon" iconCls="icon-self-paced"/>
                    <div className="module-type-label text-uppercase">
                        {S.getLocaleText("skillDetailedView.moduletypes.selfpaced")}
                    </div>
                    <div className={"module-status " + (this.state.moduleData.isDraft() ? "draft" : "published")}>
                        {this.state.moduleData.isDraft() ? "Draft" : "Published"}
                    </div>
                </div>
                <div className="module-info">
                    {moduleNameDisplay}
                    {authorDisplay}
                    {moduleDescriptionDisplay}
                    <div className="module-stats">
                        <SkilltronUI.util.ScalarDisplay caption={activityCaption} isLinear={true}
                                                        ctrCls="invitees-count-info" clsName="icon-chevron"
                                                        displayValue={this.props.moduleData.activityCount}/>
                        {preRequisiteModulesDisplay}
                    </div>
                </div>
            </li>);
    },

    onNameChange: function (newText) {
        var moduleData = this.state.moduleData;
        moduleData.setName(newText);
        this.setState({
            moduleName: newText
        });
    },

    onNameUpdate: function (newText, onUpdateComplete) {
        this.onNameChange(newText);
        this.saveUpdatedModule(onUpdateComplete);
    },

    onDescriptionChange: function (newText) {
        var moduleData = this.state.moduleData;
        moduleData.setDescription(newText);
        this.setState({
            moduleData: moduleData
        });
    },

    onDescriptionUpdate: function (newText, onUpdateComplete) {
        this.onDescriptionChange(newText);
        this.saveUpdatedModule(onUpdateComplete);
    },

    /*isReadonly: function () {
     return this.props.viewMode === 3;
     },*/

    handleCreate: function (e, moduleData) {
        this.props.onCreate("Self-Paced Modules", moduleData);
    },

    saveUpdatedModule: function (onUpdateComplete) {
        var me = this, moduleToUpdate = this.state.moduleData;

        var updateModuleOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/update"),
            parameterString: JSON.stringify(moduleToUpdate),
            callback: function (data) {
                onUpdateComplete();
                // console.log("Module has been updated.");
            }
        });
        updateModuleOperation.submitRequest();
    },

    navigateToModule: function () {
        var moduleData = Utils.extend({}, this.state.moduleData);
        Skilltron.app.AppHelper.fire("appflow:modulechosen", new Skilltron.model.skill.SkillModule(moduleData));
        Skilltron.app.AppHelper.navigateToUrl("/module/{0}".format(this.state.moduleData.moduleId));
    }

});
