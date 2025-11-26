Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.skilldetail");

SkilltronUI.view.skilldetail.ModuleDefinitionView = React.createClass({
    mixins: [SkilltronUI.mixin.DataFetchAndDisplayMixin],
    propTypes: {
        moduleData: React.PropTypes.any,
        skillId: React.PropTypes.number,
        user: React.PropTypes.object,
        userContext: React.PropTypes.number,
        onModuleDefined: React.PropTypes.func,
        cancelEdit: React.PropTypes.func
    },
    getDefaultProps: function () {
        return {
            onModuleDefined: Utils.emptyFn,
            cancelEdit: Utils.emptyFn
        }
    },
    getInitialState: function () {
        this.initialmoduleName = this.props.moduleData.name;
        this.initialmoduleDescription = this.props.moduleData.description;
        this.initialmoduleImageUrl = this.props.moduleData.moduleImageUrl;
        return {
            moduleData: this.props.moduleData,
            selectedImageUrl: null,
            textForRecommendation: ""
        }
    },
    componentDidMount: function () {
        var me = this;
        if (this.state.moduleData.getLearnersCount() > 0) {
            // Get all learners invited for this live module at present
            var getLiveClassInvitees = new Heuristix.AjaxCaller({
                serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/getLearnersForModule/{0}"
                    .format(this.state.moduleData.moduleId)),
                callType: Heuristix.AjaxCaller.MethodTypes.GET,
                callback: function (data) {
                    var learnerList = JSON.parse(data), selectedLearners = [];
                    learnerList.forEach(function (learner) {
                        if (me.state.sessionPresenterId !== learner.userId) {
                            selectedLearners.push(learner.userId);
                        } else {
                            // Ignore the learner, who may be presenter
                        }
                    });
                    me.setState({
                        loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE,
                        selectedLearners: selectedLearners,
                        learnerCount: selectedLearners.length
                    }, function () {
                        this.refs.liveModuleName.focus();
                    });
                }
            });
            getLiveClassInvitees.submitRequest();
        }
        else {
            this.setState({
                loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE
            }, function () {
                this.refs.liveModuleName.focus();
            });
        }
    },
    componentWillUnmount: function () {
        this.initialmoduleName = null;
        this.initialmoduleDescription = null;
        this.initialmoduleImageUrl = null;
    },
    showEmptyData: function () {
        var infoFetchMessage = S.getLocaleText("skillDetailedView.liveModuleItem.noInviteesLabel");
        return <SkilltronUI.util.EmptyDataView ctrCls="col-xs-12 class-room-view"
                                               iconCls="icon-module2"
                                               displayMsg={infoFetchMessage}
                                               displayAddBtn={false}/>;
    },
    showFetchingMessage: function () {
        return this.getCenteredMessageDisplay("col-xs-12 v-span-viewport-below-top-bar data-input-form module-details-input-form module-creation live-module-creation",
            S.getLocaleText("skillDetailedView.liveModuleItem.fetchinglearnerDetails"), true);
    },
    showData: function () {
        var ctrCls = "col-xs-12 col-lg-offset-2 col-lg-8 data-input-form module-details-input-form module-creation "
            + this.props.componentCls;

        var formHeading, saveButton,
            cancelBtnText = this.state.moduleData.isDraft() || this.isSaveNeeded() ? "common.cancelButton" : "common.doneButton";


        if ((this.state.moduleData.isDraft() || this.isSaveNeeded()) && this.canEdit()) {
            formHeading = this.state.moduleData.moduleType === 1 ? S.getLocaleText("skillDetailedView.creation.headingselfpaced") : S.getLocaleText("skillDetailedView.creation.headinglive");
            saveButton = <AppButton buttonLabel="common.saveAndContinue" buttonCls="classroom-main-btn"
                                    buttonIconCls="icon-add" buttonData={this.state.moduleData}
                                    clickHandler={this.handleCreate} disabled={!this.canSaveModule()}/>;
        }

        return (
            <div className={ctrCls}>
                <div className="text-center form-heading">
                    {formHeading}
                </div>
                <div className={"form-container"}>
                    <div className="input-item">
                        <div className={"col-xs-12 no-padding"}>
                            <div className="input-label-item">
                                {S.getLocaleText("skillDetailedView.creation.liveModuleNameField")}
                            </div>
                            <SkilltronUI.util.ExpandingTextArea ref={"liveModuleName"} rows="1" maxCharacter={150}
                                                                onBlur={this.getRecommendedImages}
                                                                placeholder={S.getLocaleText("skillDetailedView.creation.liveModuleNameFieldPlaceHolder")}
                                                                ctrCls="input-item" onChange={this.onModuleNameChange}
                                                                isRequired={true} value={this.state.moduleData.name}/>
                        </div>
                    </div>
                    <div className="input-item">
                        <div className="input-label-item">
                            {S.getLocaleText("skillDetailedView.creation.liveModuleDescriptionField")}
                        </div>
                        <SkilltronUI.util.ExpandingTextArea rows="1"
                                                            placeholder={S.getLocaleText("skillDetailedView.creation.liveModuleDescriptionFieldPlaceHolder")}
                                                            ctrCls="input-item"
                                                            onChange={this.onModuleDescriptionChange}
                                                            isRequired={true}
                                                            value={this.state.moduleData.description}/>
                    </div>
                    <div className={"input-item"}>
                        <div className="input-label-item">
                            {S.getLocaleText("skillDetailedView.creation.liveModuleImage")}
                        </div>
                        <SkilltronUI.util.ImageSelectorAndCropper
                            defaultImageUrl={this.state.moduleData.moduleImageUrl}
                            updatedImageUrl={this.state.selectedImageUrl}
                            label={S.getLocaleText("skillsView.creation.imageInputField")}
                            allowedAspectRatio={(4 / 3)} onReady={this.setModuleImage}
                            autoCropArea={1} onSelectionCancelled={this.removeModuleImage}
                            onImageError={this.removeModuleImage}
                            includeRecommendations={true}
                            textForRecommendations={this.state.textForRecommendation}
                            defaultImages={Skilltron.model.CorpStockImages.Live}/>
                    </div>
                </div>
                <div className="button-container text-center creation-btns highlighted">
                    <AppButton buttonLabel={cancelBtnText} buttonCls="classroom-main-btn secondary-button"
                               buttonIconCls="icon-close-delete"
                               clickHandler={this.cancelEdit}/>
                    {saveButton}
                </div>
            </div>);
    },
    cancelEdit: function () {
        var moduleData = this.state.moduleData;
        moduleData.name = this.initialmoduleName;
        moduleData.description = this.initialmoduleDescription;
        moduleData.setModuleImageUrl(this.initialmoduleImageUrl);
        this.setState({
            moduleData: moduleData
        }, function () {
            this.props.cancelEdit();
        });

    },
    isSaveNeeded: function () {
        return ((JSON.stringify(this.state.moduleData) !== JSON.stringify(this.state.moduleMirror)));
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
        return (this.state.moduleData.name && this.state.moduleData.name.trim().length > 0 && this.state.moduleData.description && this.state.moduleData.description.trim().length > 0 && !this.state.moduleData.moduleImageUrl.startsWith("http"));
    },

    canSaveModule: function () {
        return this.canCreateModule() && (this.initialmoduleName != this.state.moduleData.name ||
            this.initialmoduleDescription != this.state.moduleData.description ||
            this.initialmoduleImageUrl != this.state.moduleData.moduleImageUrl);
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
    sendCreateRequest: function (moduleData) {
        // Ensuring additional properties are set on the object to save, for this Live module
        Skilltron.app.AppHelper.showLoadingMask({text: this.state.moduleData.isNew() ? S.getLocaleText("skillDetailedView.creation.creationInProgress") : S.getLocaleText("skillDetailedView.creation.savingInProgress")});
        var createUrl = this.state.moduleData.isNew() ? "api/module/create" : "api/livemodule/updateLiveModule";
        this.packageAddtionalDataToSave(moduleData);
        moduleData.learnerIds = this.state.selectedLearners;
        moduleData.canSendUpdateEmail = this.state.moduleData.isNew() || ((moduleData.name != this.initialmoduleName) && this.state.moduleData.getScheduledDate() != null);
        var moduleToCreate = Utils.extendIf({
            skillId: this.props.skillId,
            topicId: null, // TODO: Can be non-Null
            topicName: "Live Modules",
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
                    Skilltron.app.AppHelper.navigateToUrl("/module/create/{0}/{1}/2".format(me.props.skillId, me.state.moduleData.moduleId));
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
    handleCreate: function (e, moduleData) {
        if (!this.state.moduleData.isNew() && (moduleData.name != this.initialmoduleName)
            && this.state.moduleData.getScheduledDate() != null) {
            var me = this;
            var messageText = this.state.moduleData.getLearnersCount() == 0 ? S.getLocaleText("skillDetailedView.listing.liveModuleOperations.moduleNameChangedWithoutLearners")
                : S.getLocaleText("skillDetailedView.listing.liveModuleOperations.moduleNameChanged");
            Skilltron.app.AppHelper.showUserAlert({
                messageText: messageText,
                okButtonClickHandler: function () {
                    me.sendCreateRequest(moduleData);
                }
            });
        }
        else {
            this.sendCreateRequest(moduleData);
        }
    },

    getRecommendedImages: function () {
        this.setState({
            textForRecommendation: this.state.moduleData.name
        })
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
    }


})