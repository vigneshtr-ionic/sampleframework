Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.skilldetail.designer");

SkilltronUI.view.skilldetail.designer.ModuleDefinitionCreationView = React.createClass({

    propTypes: {
        moduleData: React.PropTypes.any,
        skillId: React.PropTypes.number,
        user: React.PropTypes.object,
        userContext: React.PropTypes.number,
        backToModulesListing: React.PropTypes.func,
        onModuleDefined: React.PropTypes.func
    },
    getDefaultProps: function () {
        return {
            backToModulesListing: Utils.emptyFn,
            onModuleDefined: Utils.emptyFn
        }
    },
    getInitialState: function () {
        return {
            moduleData: this.props.moduleData,
            selectedImageUrl: null,
            textForRecommendations: this.props.moduleData.name
        }
    },
    componentDidMount: function () {
        this.refs.selfPacedModuleName.focus();
    },
    render: function () {
        var ctrCls = "col-xs-12 col-lg-offset-2 col-lg-8 data-input-form module-details-input-form module-creation "
            + this.props.componentCls;

        var formHeading, saveButton,
            cancelBtnText = this.state.moduleData.isDraft() || this.isSaveNeeded() ? "common.cancelButton" : "common.doneButton";
        var moduleDetail = this.getDetailByModuleType();
        var cancelButton = <AppButton buttonLabel={cancelBtnText} buttonCls="classroom-main-btn"
                                      buttonData={this.state.moduleData}
                                      clickHandler={this.props.backToModulesListing}/>;

        if ((this.state.moduleData.isDraft() || this.isSaveNeeded()) && this.canEdit()) {
            formHeading = moduleDetail.formHeading;
            saveButton = <AppButton buttonLabel="common.saveAndContinue" buttonCls="classroom-main-btn"
                                    buttonIconCls="icon-add" buttonData={this.state.moduleData}
                                    clickHandler={this.handleCreate} disabled={!this.canCreateModule()}/>;
        }
        var nameLabel = moduleDetail.nameLabel, descriptionLabel = moduleDetail.descriptionLabel,
            imageLabel = moduleDetail.imageLabel;
        return (
            <div className={ctrCls}>
                <div className="text-center form-heading">
                    {formHeading}
                </div>
                <div className={"form-container"}>
                    <div className="input-item">
                        <div className={"col-xs-12 no-padding"}>
                            <SkilltronUI.util.ExpandingTextArea ref={"selfPacedModuleName"} labelItem={nameLabel} rows="1" maxCharacter={150}
                                                                placeholder={moduleDetail.namePlaceHolder}
                                                                ctrCls="input-item" onChange={this.onModuleNameChange}
                                                                onBlur={this.getRecommendedImages}
                                                                isRequired={true} value={this.state.moduleData.name}/>
                        </div>
                    </div>
                    <div className="input-item">
                        <SkilltronUI.util.ExpandingTextArea rows="1" labelItem={descriptionLabel}
                                                            placeholder={moduleDetail.descriptionPlaceHolder}
                                                            ctrCls="input-item"
                                                            onChange={this.onModuleDescriptionChange}
                                                            isRequired={true}
                                                            value={this.state.moduleData.description}/>
                    </div>
                    <div className={"input-item"}>
                        <div className="input-label-item">
                            {imageLabel}
                        </div>
                        <SkilltronUI.util.ImageSelectorAndCropper
                            defaultImageUrl={this.state.moduleData.moduleImageUrl}
                            updatedImageUrl={this.state.selectedImageUrl}
                            includeRecommendations={true}
                            textForRecommendations={this.state.textForRecommendations}
                            label={S.getLocaleText("skillsView.creation.imageInputField")}
                            allowedAspectRatio={(4 / 3)} onReady={this.setModuleImage}
                            autoCropArea={1} onSelectionCancelled={this.removeModuleImage}
                            onImageError={this.removeModuleImage}/>
                    </div>
                </div>
                <div className={"bottom-button-container"}>
                    {cancelButton}
                    {saveButton}
                </div>
            </div>);
    },
    isSaveNeeded: function () {
        return ((JSON.stringify(this.state.moduleData) !== JSON.stringify(this.state.moduleMirror)));
    },
    setDefaultImageUrl: function (e, data) {
        var src = e.target.src;
        this.setState({
            selectedImageUrl: src
        });
    },
    setModuleImage: function (moduleImageDataUrl) {
        var moduleData = this.state.moduleData;
        moduleData.setModuleImageUrl(moduleImageDataUrl);
        // this.setState({
        //     moduleData: moduleData
        // });
    },
    removeModuleImage: function () {
        var moduleData = this.state.moduleData;
        moduleData.setModuleImageUrl("");
    },
    canCreateModule: function () {
        return this.state.moduleData.name.trim().length > 0 && this.state.moduleData.description.trim().length > 0;
    },
    canEdit: function () {
        return this.state.moduleData.canUserEditThisModule(this.props.user.userId);
    },
    updateModuleData: function (moduleData) {
        this.setState({
            moduleData: moduleData
        });
    },

    onModuleNameChange: function (value) {
        var moduleData = this.state.moduleData;
        moduleData.name = value;
        this.updateModuleData(moduleData);
    },

    onModuleDescriptionChange: function (value) {
        var moduleData = this.state.moduleData;
        moduleData.description = value;
        this.updateModuleData(moduleData);
    },
    handleCreate: function (e, moduleData) {
        // Ensuring additional properties are set on the object to save, for this Live module
        Skilltron.app.AppHelper.showLoadingMask({text: this.state.moduleData.isNew() ? S.getLocaleText("skillDetailedView.creation.creationInProgress") : S.getLocaleText("skillDetailedView.creation.savingInProgress")});
        var createUrl = this.state.moduleData.isNew() ? "api/module/create" : "api/module/update";
        this.packageAddtionalDataToSave(moduleData);
        var moduleInfo = this.getDetailByModuleType();
        var moduleToCreate = Utils.extendIf({
            skillId: this.props.skillId,
            topicId: null, // TODO: Can be non-Null
            topicName: moduleInfo.moduleTypeName,
            isModuleVisibleToNewLearners: false
        }, moduleData);

        var me = this;
        var createModuleOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl(createUrl),
            parameterString: JSON.stringify(moduleToCreate),
            callback: function (data) {
                Skilltron.app.AppHelper.hideLoadingMask();
                var result = JSON.parse(data); // This will return an array with module ID and classroom session IDs. ModuleID will be in the first position.
                //  var createdModule = result;
                //  moduleData.consumeCreateMethodResult(createdModule);
                moduleData.skillId = me.props.skillId;
                if (me.state.moduleData.isNew()) {
                    moduleData.moduleId = result;
                    Skilltron.app.AppHelper.navigateToUrl("/module/create/{0}/{1}/{2}".format(me.props.skillId, me.state.moduleData.moduleId, me.state.moduleData.moduleType));
                }
                var moduleMirror = Object.assign({}, moduleData);
                moduleMirror.discoverabilityData = Object.assign({}, moduleMirror.discoverabilityData);
                me.setState({
                    moduleData: moduleData,
                    moduleMirror: moduleMirror,
                }, function () {
                    me.props.onModuleDefined(me.state.moduleData, me.state.moduleMirror);
                });
            }
        });
        createModuleOperation.submitRequest();
    },
    packageAddtionalDataToSave: function (moduleData) {
        moduleData.logoIdentifier = LogoLoader.getLogoIdentifier();
        var metaInfo = moduleData.metaInformation ? JSON.parse(moduleData.metaInformation) : null;
        moduleData.metaInformation = JSON.stringify({
            scheduledDate: metaInfo ? metaInfo.scheduledDate : null,
            sessionDuration: metaInfo ? metaInfo.sessionDuration : 0,
            learnerCount: metaInfo ? metaInfo.learnerCount : 0,
            sessionPresenterId: metaInfo ? metaInfo.sessionPresenterId : null,
            sessionPresenterUserName: metaInfo ? metaInfo.sessionPresenterUserName : null,
            sessionPresenterName: metaInfo ? metaInfo.sessionPresenterName : null,
            moderators: metaInfo ? metaInfo.moderators : [],
            guestUrl: metaInfo ? metaInfo.guestUrl : "",
            moderatorCount: metaInfo ? metaInfo.moderatorCount : 0,
            recordSession: metaInfo ? metaInfo.recordSession : true,
            terminateSessionAt: metaInfo ? metaInfo.terminateSessionAt : null,
            allowGuest: metaInfo ? metaInfo.allowGuest : true,
            surveyId: metaInfo ? metaInfo.surveyId : "",
            previewUrl: metaInfo ? metaInfo.previewUrl : "",
            isReplayAccessible: metaInfo ? metaInfo.isReplayAccessible : true
        });
    },

    getDetailByModuleType: function () {
        var nameLabel, descriptionLabel, imageLabel, moduleTypeName, formHeading, namePlaceHolder,
            descriptionPlaceHolder;
        switch (this.state.moduleData.moduleType) {
            case Skilltron.model.skill.SkillModule.ModuleTypes.SELFPACED:
                nameLabel = S.getLocaleText("skillDetailedView.creation.moduleNameField");
                descriptionLabel = S.getLocaleText("skillDetailedView.creation.moduleNameField");
                imageLabel = S.getLocaleText("skillDetailedView.creation.moduleImage");
                moduleTypeName = S.getLocaleText("skillDetailedView.moduletypes.selfpaced");
                formHeading = S.getLocaleText("skillDetailedView.creation.headingselfpaced");
                namePlaceHolder = S.getLocaleText("skillDetailedView.creation.liveModuleNameFieldPlaceHolder");
                descriptionPlaceHolder = S.getLocaleText("skillDetailedView.creation.liveModuleDescriptionFieldPlaceHolder");
                break;
            case Skilltron.model.skill.SkillModule.ModuleTypes.LIVE:
                nameLabel = S.getLocaleText("skillDetailedView.creation.liveModuleNameField");
                descriptionLabel = S.getLocaleText("skillDetailedView.creation.liveModuleDescriptionField");
                imageLabel = S.getLocaleText("skillDetailedView.creation.liveModuleImage");
                moduleTypeName = S.getLocaleText("skillDetailedView.moduletypes.live");
                formHeading = S.getLocaleText("skillDetailedView.creation.headinglive");
                namePlaceHolder = S.getLocaleText("skillDetailedView.creation.liveModuleNameFieldPlaceHolder");
                descriptionPlaceHolder = S.getLocaleText("skillDetailedView.creation.liveModuleDescriptionFieldPlaceHolder");
                break;
        }
        return {
            nameLabel: nameLabel,
            descriptionLabel: descriptionLabel,
            imageLabel: imageLabel,
            moduleTypeName: moduleTypeName,
            formHeading: formHeading,
            namePlaceHolder: namePlaceHolder,
            descriptionPlaceHolder: descriptionPlaceHolder
        }
    },

    getRecommendedImages: function () {
        this.setState({
            textForRecommendations: this.state.moduleData.name
        })
    }


});