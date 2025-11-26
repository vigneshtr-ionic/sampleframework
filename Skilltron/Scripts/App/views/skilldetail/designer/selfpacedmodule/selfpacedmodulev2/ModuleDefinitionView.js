Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.module");

import FloatingMessageBox from '../../../../../components/FloatingMessageBox';

const MODULE_TITLE_MAX_LENGTH = 150;
const MODULE_DESCRIPTION_MAX_LENGTH = 5000;


SkilltronUI.view.module.ModuleDefinitionView = React.createClass({
    mixins: [SkilltronUI.mixin.LXPTrainerViewNavigationMixin],
    propTypes: {
        moduleData: React.PropTypes.any,
        skillId: React.PropTypes.number,
        user: React.PropTypes.object,
        userContext: React.PropTypes.number,
        backToModulesListing: React.PropTypes.func,
        onModuleDefined: React.PropTypes.func,
        cancelEdit: React.PropTypes.func,
        metaData: React.PropTypes.object
    },
    getDefaultProps: function () {
        return {
            backToModulesListing: Utils.emptyFn,
            onModuleDefined: Utils.emptyFn,
            cancelEdit: Utils.emptyFn,
            metaData: {}
        }
    },
    getInitialState: function () {
        this.initialmoduleName = this.props.moduleData.name;
        this.initialmoduleDescription = this.props.moduleData.description;
        this.initialmoduleImageUrl = this.props.moduleData.moduleImageUrl;
        this.moduleCourseType = this.props.moduleData.moduleCourseType;
        this.intialAttachments = JSON.parse(JSON.stringify(this.props.moduleData.attachments));
        return {
            moduleData: this.props.moduleData,
            selectedImageUrl: null,
            textForRecommendations: this.props.moduleData.name,
            moocPartners: [],
            moduleImageId: null,
        }
    },
    componentDidMount: function () {
        this.refs.moduleName.focus();
        if (this.canHaveProvider()) {
            this.getMoocPartners();
        }
    },
    componentWillUnmount: function () {
        this.initialmoduleName = null;
        this.initialmoduleDescription = null;
        this.initialmoduleImageUrl = null;
        this.moduleCourseType = null;
        this.intialAttachments = null;
    },
    render: function () {
        var ctrCls = "col-xs-12 col-lg-offset-2 col-lg-8 data-input-form module-details-input-form module-creation "
            + this.props.componentCls;

        var formHeading, saveButton,
            cancelBtnText = this.state.moduleData.isDraft() || this.isSaveNeeded() ? "common.cancelButton" : "common.doneButton";
        var moduleDetail = this.getDetailByModuleType();
        var cancelButton = <SkilltronUI.util.BackNavigationControl ctrCls={"classroom-main-btn secondary-button"}
                                                                   displayLabel={cancelBtnText}
                                                                   displayType={Skilltron.model.BackNavDisplayType.BUTTON}
                                                                   onBack={this.cancelEdit}/>;

        if ((this.state.moduleData.isDraft() || this.isSaveNeeded()) && this.canEdit()) {
            formHeading = moduleDetail.formHeading;
            saveButton = <AppButton buttonLabel="common.saveAndContinue" buttonCls="classroom-main-btn"
                                    buttonData={this.state.moduleData}
                                    clickHandler={this.handleCreate} disabled={!this.canSaveModule()}/>;
        }
        var nameLabel = moduleDetail.nameLabel, descriptionLabel = moduleDetail.descriptionLabel,
            imageLabel = moduleDetail.imageLabel;
        return (
            <div className={"module-definition-ctr"}>
                <div className={"bread-crumbs-ctr"}>
                    <div className={"back-button-container"}>
                        <SkilltronUI.util.BackNavigationControl
                            ref={"navBackButton"}
                            ctrCls={"trainer-back-btn"}
                            onBack={this.cancelEdit}/>
                    </div>
                    <div className={"bread-crumbs"}>
                        {this.renderBreadCrumb(moduleDetail.moduleTypeName)}
                    </div>
                </div>
                <div className={ctrCls}>
                    <div className="form-heading">
                        {formHeading}
                    </div>
                    <div className={"form-container"}>
                        <div className="input-item">
                            <div className={"no-padding {0}".format(this.canHaveProvider() ? "col-xs-6" : "col-xs-12")}>
                                <SkilltronUI.util.ExpandingTextArea ref={"moduleName"} 
                                                                    rows="1"
                                                                    maxCharacter={MODULE_TITLE_MAX_LENGTH}
                                                                    ctrCls="input-item"
                                                                    onChange={this.onModuleNameChange}
                                                                    onBlur={this.getRecommendedImages}
                                                                    labelItem={nameLabel}
                                                                    isRequired={true}
                                                                    showCurrentLengthInFooter={true}
                                                                    value={this.state.moduleData.name}/>
                            </div>
                            {this.state.moocPartners.length > 0 ? this.renderCourseTypeSelector() : ""}
                        </div>
                        <div className="input-item">
                            <SkilltronUI.util.ExpandingTextArea rows="1"
                                                                maxCharacter={MODULE_DESCRIPTION_MAX_LENGTH}
                                                                ctrCls="input-item module-description"
                                                                onChange={this.onModuleDescriptionChange}
                                                                isRequired={true}
                                                                labelItem={descriptionLabel}
                                                                showCurrentLengthInFooter={true}
                                                                value={this.state.moduleData.description}/>
                        </div>
                        {this.renderModuleSpecificControls()}
                        <SkilltronUI.util.RequiredField labelItem={imageLabel} ctrCls={"input-item"}>
                            <SkilltronUI.util.ImageSelectorAndCropper
                                defaultImageUrl={this.state.moduleData.moduleImageUrl}
                                updatedImageUrl={this.state.selectedImageUrl}
                                includeRecommendations={true}
                                defaultImages={moduleDetail.defaultImages}
                                textForRecommendations={this.state.textForRecommendations}
                                label={S.getLocaleText("skillsView.creation.imageSelectionMessage").format(moduleDetail.moduleTypeName)}
                                allowedAspectRatio={(4 / 3)} onReady={this.setModuleImage}
                                autoCropArea={1} onSelectionCancelled={this.removeModuleImage}
                                onImageError={this.removeModuleImage}/>
                        </SkilltronUI.util.RequiredField>
                    </div>
                    <div className="button-container text-center btns-view highlighted">
                        {cancelButton}
                        {saveButton}
                    </div>
                </div>
                <SkilltronUI.util.ResumableJS ref={"moduleCreationImageUpload"}
                                              onUploadComplete={this.proceedToCreateModule}
                                              contextType={Skilltron.model.FileProcessing.FileContextTypes.MODULE_CREATION}>

                </SkilltronUI.util.ResumableJS>
                <SkilltronUI.util.ResumableJS ref={"moduleAttachementImageUpload"}
                                              allowMultipleUpload={true}
                                              onUploadError={this.showAttachmentUploadError}
                                              onUploadComplete={this.proceedToSaveUploadedAttachments}
                                              contextType={Skilltron.model.FileProcessing.FileContextTypes.MODULE_ATTACHMENT}>

                </SkilltronUI.util.ResumableJS>
            </div>);
    },

    renderModuleSpecificControls: function () {
        var toRender = "";
        if (this.state.moduleData.isClassRoomModule()) {
            const isPrivacyControlEnabled = this.props.user.isPrivacyControlEnabled();
            const piiMessageDetails = Skilltron.app.AppHelper.getPIIFloatingMessageDetails();
            const piiAlert = isPrivacyControlEnabled 
                                ? (<div className="pii-alert-container">
                                    <FloatingMessageBox
                                        ctrCls="pii-message-udf"
                                        type = "info"
                                        messageTitle={piiMessageDetails.messageTitle}
                                        message={piiMessageDetails.messageForAsset}
                                    />
                                </div>)
                                : null;
            toRender =( <div>
                            <SkilltronUI.view.module.ModuleCustomControls moduleData={this.state.moduleData}
                                                                     user={this.props.user}
                                                                     onModuleDataUpdate={this.updateModuleData}/>
                            {piiAlert}
                        </div>);
        }
        return toRender;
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
    setModuleImage: function (moduleImageDataUrl, moduleImageId = null) {
        var moduleData = this.state.moduleData;
        moduleData.setModuleImageUrl(moduleImageDataUrl);
        this.setState({
            moduleData: moduleData,
            moduleImageId: moduleImageId
        });
    },
    removeModuleImage: function () {
        var moduleData = this.state.moduleData;
        moduleData.setModuleImageUrl("");
        this.setState({
            moduleData: moduleData
        });
    },
    canCreateModule: function () {
        return this.state.moduleData.name.trim().length > 0 &&
            this.state.moduleData.name.length <= MODULE_TITLE_MAX_LENGTH &&
            this.state.moduleData.description.trim().length > 0 &&
            this.state.moduleData.description.length <= MODULE_DESCRIPTION_MAX_LENGTH &&
            this.state.moduleData.moduleImageUrl.trim().length > 0 &&
            !this.state.moduleData.moduleImageUrl.startsWith("http");
    },
    canSaveModule: function () {
        var canSaveModule = false;
        var isModuleDefinitionChanged = (this.initialmoduleName !== this.state.moduleData.name ||
            this.initialmoduleDescription !== this.state.moduleData.description ||
            this.initialmoduleImageUrl !== this.state.moduleData.moduleImageUrl || this.moduleCourseType !== this.state.moduleData.moduleCourseType);
        if (!this.state.moduleData.isClassRoomModule()) {
            canSaveModule = this.canCreateModule() && isModuleDefinitionChanged;
        } else {
            var isAttachmentsChanged = (JSON.stringify(this.state.moduleData.attachments) !== JSON.stringify(this.intialAttachments));
            canSaveModule = (this.canCreateModule() && (isModuleDefinitionChanged || isAttachmentsChanged));
        }
        return canSaveModule;
    },
    canEdit: function () {
        return this.state.moduleData.canUserEditThisModule(this.props.user.userId);
    },
    updateModuleData: function (moduleData) {
        this.setState({
            moduleData: moduleData
        }, function () {
            Skilltron.app.AppHelper.hideLoadingMask();
        });
    },

    onModuleNameChange: function (value) {
        var moduleData = this.state.moduleData;
        moduleData.name = value?.trim();
        this.updateModuleData(moduleData);
    },

    onModuleDescriptionChange: function (value) {
        var moduleData = this.state.moduleData;
        moduleData.description = value;
        this.updateModuleData(moduleData);
    },
    proceedToCreateModule: function (uploadedResult) {
        var createUrl = this.state.moduleData.isNew() ? "api/module/create" : "api/module/update";
        var moduleInfo = this.getDetailByModuleType();
        var moduleToCreate = Utils.extendIf({
            skillId: this.props.skillId,
            topicId: null, // TODO: Can be non-Null
            topicName: moduleInfo.moduleTypeName,
            isModuleVisibleToNewLearners: false
        }, this.state.moduleData);
        moduleToCreate.metaInformation = JSON.stringify(moduleToCreate.getMetaInformationObjectBasedOnType());
        moduleToCreate.moduleImageUrl = uploadedResult.url;
        var me = this;
        var createModuleOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl(createUrl),
            parameterString: JSON.stringify(moduleToCreate),
            callback: function (data) {
                Skilltron.app.AppHelper.hideLoadingMask();
                var result = JSON.parse(data); // This will return an array with module ID and classroom session IDs. ModuleID will be in the first position.
                if( me.state.moduleData.isNew()){
                    moduleToCreate.moduleId = result;
                }
                moduleToCreate.moduleImageUrl = me.state.moduleData.moduleImageUrl; //This will preserve module image locally for next page
                var moduleMirror = Object.assign({}, moduleToCreate);
                moduleMirror.discoverabilityData = Object.assign({}, moduleMirror.discoverabilityData);
                me.setState({
                    moduleData: moduleToCreate,
                    moduleMirror: moduleMirror,
                }, function () {
                    var newAttachments = me.state.moduleData.attachments.filter(function (attachment) {
                        return attachment.isNewFile === true;
                    });
                    if (newAttachments.length > 0) {
                        me.uploadModuleFiles(moduleToCreate.moduleId !== 0 ? moduleToCreate.moduleId : result)
                    } else {
                        me.props.onModuleDefined(me.state.moduleData, me.state.moduleMirror, result);
                    }
                });
            }
        });
        createModuleOperation.submitRequest();
        this.state.moduleImageId !== null && Skilltron.app.ImageServiceHelper.updateUnsplashImageTracker(this.state.moduleImageId);
    },
    handleCreate: function (e, moduleData) {
        Skilltron.app.AppHelper.showLoadingMask({text: this.state.moduleData.isNew() ? S.getLocaleText("skillDetailedView.creation.creationInProgress") : S.getLocaleText("skillDetailedView.creation.savingInProgress")});
        var imageFile = Skilltron.app.SimpleFileHelper.convertDataURLToFile(moduleData.moduleImageUrl);
        this.refs.moduleCreationImageUpload.addFile(imageFile);
    },
    proceedToSaveUploadedAttachments: function (uploadedDetails) {
        var request = {
            moduleId: this.state.moduleData.moduleId,
            fileDetails: uploadedDetails
        }
        var me = this;
        var fileUploadOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/updateAttachmentsUnderModule"),
            callType: Heuristix.AjaxCaller.MethodTypes.POST,
            parameterString: JSON.stringify(request),
            callback: function (uploadResponse) {
                Skilltron.app.AppHelper.hideLoadingMask();
                var response =  JSON.parse(uploadResponse);
                var attachments = response.map(function (attachment) {
                    return new Skilltron.model.FileAttachment({
                        name: Skilltron.app.SimpleFileHelper.getFileNameFromPath(attachment.fileUrl),
                        fileUrl: attachment.fileUrl,
                        fileExtension: attachment.fileExtension,
                        attachmentId: attachment.attachmentId,
                        fileSize: attachment.fileSize
                    });
                });
                var moduleData = me.state.moduleData;
                var oldAttachments = me.getOldAttachments();
                moduleData.attachments = oldAttachments.concat(attachments);
                me.props.onModuleDefined(moduleData, me.state.moduleMirror, me.state.moduleId);
            }
        });
        fileUploadOperation.submitRequest({
            errorHandler: function (status, statusText, responseText) {
                Skilltron.app.AppHelper.hideLoadingMask();
                var response = JSON.parse(responseText);
                var errorMessage = (response.error) ? response.error : S.getLocaleText("common.genericErrorMessage");
                Skilltron.app.AppHelper.showUserAlert({messageText: errorMessage});
            }
        });
    },
    showAttachmentUploadError: function (response) {
        Skilltron.app.AppHelper.hideLoadingMask();
        var response = JSON.parse(response);
        var errorMessage = (response.error) ? response.error : S.getLocaleText("common.genericErrorMessage");
        Skilltron.app.AppHelper.showUserAlert({messageText: errorMessage});
    },
    getNewAttachments: function () {
        return this.state.moduleData.attachments.filter(function (attachment) {
            return attachment.isNewFile === true;
        });
    },
    getOldAttachments: function () {
        return this.state.moduleData.attachments.filter(function (attachment) {
            return attachment.isNewFile !== true;
        });
    },
    uploadModuleFiles: function () {
        var newAttachments = this.getNewAttachments();
        var attachmentFiles = newAttachments.map(function (attachment) {
            return attachment.file;
        });
        Skilltron.app.AppHelper.showLoadingMask({text: S.getLocaleText("skillDetailedView.creation.uploadingAttachments")});
        this.refs.moduleAttachementImageUpload.addFiles(attachmentFiles);
    },

    getDetailByModuleType: function () {
        var nameLabel, descriptionLabel, imageLabel, moduleTypeName, formHeading, namePlaceHolder,
            descriptionPlaceHolder, defaultImages;
        switch (this.state.moduleData.moduleType) {
            case Skilltron.model.skill.SkillModule.ModuleTypes.SELFPACED:
                nameLabel = S.getLocaleText("skillDetailedView.creation.moduleNameField");
                descriptionLabel = S.getLocaleText("skillDetailedView.creation.moduleDescriptionField");
                imageLabel = S.getLocaleText("skillDetailedView.creation.moduleImage");
                moduleTypeName = S.getLocaleText("skillDetailedView.moduletypes.selfpaced");
                formHeading = S.getLocaleText("skillDetailedView.creation.headingselfpaced");
                namePlaceHolder = S.getLocaleText("skillDetailedView.creation.liveModuleNameFieldPlaceHolder");
                descriptionPlaceHolder = S.getLocaleText("skillDetailedView.creation.liveModuleDescriptionFieldPlaceHolder");
                defaultImages = Skilltron.model.CorpStockImages.SelfPaced;
                break;
            case Skilltron.model.skill.SkillModule.ModuleTypes.LIVE:
                nameLabel = S.getLocaleText("skillDetailedView.creation.liveModuleNameField");
                descriptionLabel = S.getLocaleText("skillDetailedView.creation.liveModuleDescriptionField");
                imageLabel = S.getLocaleText("skillDetailedView.creation.liveModuleImage");
                moduleTypeName = S.getLocaleText("skillDetailedView.moduletypes.live");
                formHeading = S.getLocaleText("skillDetailedView.creation.headinglive");
                namePlaceHolder = S.getLocaleText("skillDetailedView.creation.liveModuleNameFieldPlaceHolder");
                descriptionPlaceHolder = S.getLocaleText("skillDetailedView.creation.liveModuleDescriptionFieldPlaceHolder");
                defaultImages = Skilltron.model.CorpStockImages.Live;
                break;
            case Skilltron.model.skill.SkillModule.ModuleTypes.MOOC:
                nameLabel = S.getLocaleText("skillDetailedView.creation.moocNameLabel");
                descriptionLabel = S.getLocaleText("skillDetailedView.creation.descriptionLabel");
                imageLabel = S.getLocaleText("skillDetailedView.creation.moocImage");
                moduleTypeName = S.getLocaleText("skillDetailedView.moduletypes.moocModule");
                formHeading = S.getLocaleText("skillDetailedView.creation.moocHeading");
                namePlaceHolder = S.getLocaleText("skillDetailedView.creation.classRoomModuleNamePlaceHolder");
                descriptionPlaceHolder = S.getLocaleText("skillDetailedView.creation.classRoomModuleDescriptionPlaceHolder");
                defaultImages = Skilltron.model.CorpStockImages.ClassRoom;
                break;
            case Skilltron.model.skill.SkillModule.ModuleTypes.CLASSROOM:
                nameLabel = S.getLocaleText("skillDetailedView.creation.classRoomModuleNameField");
                descriptionLabel = S.getLocaleText("skillDetailedView.creation.classRoomModuleDescriptionField");
                imageLabel = S.getLocaleText("skillDetailedView.creation.classroomImage");
                moduleTypeName = S.getLocaleText("skillDetailedView.moduletypes.classroom");
                formHeading = S.getLocaleText("skillDetailedView.creation.headingClassRoom");
                namePlaceHolder = S.getLocaleText("skillDetailedView.creation.classRoomModuleNamePlaceHolder");
                descriptionPlaceHolder = S.getLocaleText("skillDetailedView.creation.classRoomModuleDescriptionPlaceHolder");
                defaultImages = Skilltron.model.CorpStockImages.ClassRoom;
                break;
        }
        return {
            nameLabel: nameLabel,
            descriptionLabel: descriptionLabel,
            imageLabel: imageLabel,
            moduleTypeName: moduleTypeName,
            formHeading: formHeading,
            namePlaceHolder: namePlaceHolder,
            descriptionPlaceHolder: descriptionPlaceHolder,
            defaultImages: defaultImages
        }
    },

    getRecommendedImages: function () {
        this.setState({
            textForRecommendations: this.state.moduleData.name
        })
    },

    cancelEdit: function () {
        var moduleData = this.state.moduleData;
        moduleData.name = this.initialmoduleName;
        moduleData.description = this.initialmoduleDescription;
        moduleData.setModuleImageUrl(this.initialmoduleImageUrl);
        this.setState({
            moduleData: moduleData
        }, function () {
            this.props.cancelEdit(this.refs.navBackButton);
        });

    },

    renderBreadCrumb: function (module) {
        var links = [
            {
                label: S.getLocaleText("common.home"),
                url: this.isNavigatedFromTrainerSkillsViewV2(this.props.metaData.programCategoryId)
                        ? "/t/trainerprogramsview/skillsListing" 
                        : "/t/trainerprogramsview/programs",
                active: false
            }, {
                label: "{0}".format(this.props.metaData.programName),
                url: this.isNavigatedFromTrainerSkillsViewV2(this.props.metaData.programCategoryId) 
                        ? "/t/trainerprogramsview/skillsListing"
                        : "/t/trainerskillsview/skills/{0}".format(this.props.metaData.programId),
                active: false,
                callback: this.setLxpSkillsListingMetaData.bind(null, "skillFamily", 0, this.props.metaData.programId, this.props.metaData.programCategoryId)
            }, {
                label: "{0}".format(this.props.metaData.skillName),
                url: "/t/trainerskilldetailsview/{0}/modules".format(this.props.metaData.skillId),
                active: false
            }, {
                label: "{0} {1}".format(this.props.moduleData.moduleId === 0 ? S.getLocaleText("skillDetailedView.creation.newLabel") : S.getLocaleText("common.edit"), module),
                active: true
            }
        ];
        return <SkilltronUI.util.BreadCrumb links={links}/>
    },

    getMoocPartners: function () {
        var me = this;
        Skilltron.app.StaticDataHelper.getMOOCPartners().then(function (allMoocPartners) {
            var moocPartners = allMoocPartners.filter(function (partner) {
                return this.state.moduleData.isPartnerApplicableForModule(partner.partnerId);
            }, me);
            me.setState({
                moocPartners: moocPartners
            }, function () {
                // For Live module, set the first provider type by default if not already set
                if (moocPartners.length > 0 && me.state.moduleData.isLiveModule()) {
                    var moduleCourseType = moocPartners[0].partnerId;
                    if (me.state.moduleData.moduleCourseType > 0) {
                        var selectedMoocPartner = moocPartners.find(function(partner){
                            return partner.partnerId === me.state.moduleData.moduleCourseType
                        });
                        moduleCourseType = selectedMoocPartner.partnerId;
                    }
                    me.setModuleCourseType({value: moduleCourseType});
                }
            });
        });

    },

    renderCourseTypeSelector: function () {
        var options = [];
        if (this.state.moduleData.moduleCourseType !== 0 && !this.state.moduleData.isLiveModule()) { // module course cannot be set to empty
            options = [{value: 0, label: S.getLocaleText("skillDetailedView.creation.emptyLabel")}];
        }
        options = options.concat(this.state.moocPartners.map(function (partner) {
            return {value: partner.partnerId, label: partner.partnerName};
        }));
        var isLiveModuleCreated = this.state.moduleData.isLiveModule() && (!!this.state.moduleData.providerMeetingId || !!this.state.moduleData.lessonId);
        var courseTypeSelector = <div className={"col-xs-6 "}>
            <div className={"input-item"}>
                <div className="input-label-item">
                    {this.state.moduleData.isLiveModule() ?
                        S.getLocaleText("skillDetailedView.creation.deliveryPlatformLabel") :
                        S.getLocaleText("skillDetailedView.creation.courseTypeLabel")}
                </div>
                <SelectControl key={new Date().valueOf()}
                               clearable={false}
                               searchable={false}
                               disabled={isLiveModuleCreated}
                               className="no-padding enforce-selector"
                               onChange={this.setModuleCourseType}
                               placeholder={S.getLocaleText("common.selectLabel")}
                               value={this.state.moduleData.moduleCourseType}
                               options={options}/>
            </div>
        </div>;
        return courseTypeSelector;
    },

    setModuleCourseType: function (selectedCourseType) {
        var moduleData = this.state.moduleData;
        this.moduleCourseType = selectedCourseType.value;
        moduleData.moduleCourseType = this.moduleCourseType;
        this.updateModuleData(moduleData);
    },

    canHaveProvider: function () {
        return this.state.moduleData.isSelfPaced() || this.state.moduleData.isLiveModule();
    },

});
