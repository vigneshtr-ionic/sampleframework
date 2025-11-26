Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.buzz");

import FloatingMessageBox from "../../components/FloatingMessageBox";

SkilltronUI.view.buzz.BuzzPostCreationForm = React.createClass({

    mixins: [SkilltronUI.mixin.RequestChangeMixin],

    propTypes: {
        ctrCls: React.PropTypes.string,
        user: React.PropTypes.object.isRequired,
        buzzPostData: React.PropTypes.object.isRequired,
        allowedSkills: React.PropTypes.array,
        onCancel: React.PropTypes.func,
        onSave: React.PropTypes.func,
        onPost: React.PropTypes.func,
        programId: React.PropTypes.number,
        contextId: React.PropTypes.number,
        allowedBatches: React.PropTypes.array,
        availableTeams: React.PropTypes.array,
        allowedPrograms: React.PropTypes.array,
        buzzType: React.PropTypes.number,
        currentShareType: React.PropTypes.object,
        isTeamSpecific: React.PropTypes.bool,
        isSpecificUser: React.PropTypes.bool,
        isAttachmentAllowed: React.PropTypes.bool,
        toShowOnlyContentFolders: React.PropTypes.bool,
        availableBuzzTypes: React.PropTypes.array,
        onAttachmentsInit: React.PropTypes.func,
        renderBackButton : React.PropTypes.bool
    },

    getDefaultProps: function () {
        return {
            ctrCls: "",
            onCancel: Utils.emptyFn,
            onSave: Utils.emptyFn,
            onPost: Utils.emptyFn,
            allowedSkills: [],
            allowedBatches: [],
            allowedPrograms: [],
            availableTeams: [],
            onBuzzItemPosted: Utils.emptyFn,
            onAttachmentsInit: Utils.emptyFn,
            contextId: 0,
            buzzType: 1,
            currentShareType: {},
            isTeamSpecific: false,
            isSpecificUser: false,
            toShowOnlyContentFolders: false,
            isAttachmentAllowed: true,
            renderBackButton : true
        };
    },

    getInitialState: function () {
        var selectedSkillId = 0, selectedProgramId = 0, selectedContextId = 0, selectedTeamId = 0, selectedModuleId = 0;
        switch (this.props.buzzPostData.buzzPostShareType) {
            case Skilltron.model.BuzzPostItem.ShareTypes.SPECIFIC_CONTEXT:
                if (this.props.buzzPostData.buzzPostContextId === 0) {
                    if (this.props.contextId !== 0) {
                        selectedSkillId = this.props.contextId;
                    }
                    else {
                        if (this.props.user.isK12Segment()) {
                            selectedSkillId = this.props.allowedSkills[0].courseId;
                        }
                        else {
                            selectedSkillId = this.props.allowedSkills[0].skillId;
                        }
                    }
                }
                else if (this.props.buzzPostData.buzzPostContextId !== 0) {
                    selectedSkillId = this.props.buzzPostData.buzzPostContextId;
                }
                break;
            case Skilltron.model.BuzzPostItem.ShareTypes.EVERYONE:
                if (this.props.buzzPostData.buzzPostContextId === 0) {
                    if (this.props.contextId !== 0) {
                        selectedProgramId = this.props.contextId;
                    }
                    else {
                        selectedProgramId = (this.props.allowedPrograms.length > 0) ? this.props.allowedPrograms[0].programId : 0;
                    }
                } else if (this.props.buzzPostData.buzzPostContextId !== 0) {
                    selectedProgramId = this.props.buzzPostData.buzzPostContextId;
                }
                break;
            case Skilltron.model.BuzzPostItem.ShareTypes.SPECIFIC_MODULE:
                selectedModuleId = this.props.buzzPostData.buzzPostContextId;
                selectedContextId=this.props.contextId;
                break;
            case Skilltron.model.BuzzPostItem.ShareTypes.SPECIFIC_AUDIENCE:
                if (this.props.buzzPostData.buzzPostContextId === 0) {
                    if (this.props.contextId !== 0) {
                        selectedContextId = this.props.contextId;
                    }
                    else {
                        selectedContextId = (this.props.allowedPrograms.length > 0) ? this.props.allowedPrograms[0].programId : 0;
                    }
                } else if (this.props.buzzPostData.buzzPostContextId !== 0) {
                    selectedContextId = this.props.buzzPostData.buzzPostContextId;
                }
                break;
            case Skilltron.model.BuzzPostItem.ShareTypes.SPECIFIC_TEAM:
                selectedTeamId = this.props.buzzPostData.buzzPostContextId;
                break;
            case Skilltron.model.BuzzPostItem.ShareTypes.ALL:
            case Skilltron.model.BuzzPostItem.ShareTypes.SPECIFIC:
                selectedContextId = 0;
                break;
        }

        this.buzzPostCreationConfig = {
            height: 300,
            toolbarSticky: false,
            scrollableContainer: '.buzz-post-creation-form-editor',
            toolbarButtons: ['fullscreen', 'bold', 'italic', 'underline', 'strikeThrough', 'subscript', 'superscript', '|', 'fontFamily', 'fontSize', 'color', 'inlineStyle', 'paragraphStyle', '|', 'paragraphFormat', 'align', 'formatOL', 'formatUL', 'outdent', 'indent', 'quote', '-', 'insertLink', '|', 'specialCharacters', 'insertHR', 'selectAll', 'clearFormatting', '|', 'undo', 'redo', 'insertVideo'],
            quickInsertButtons: ['table', 'ol', 'ul'],
            charCounterCount: false,
            imageEditButtons: ['imageReplace', /*"|",*/ /*"imageCaption", "|",*/ /*'imageAlign'*/],
            key: Skilltron.app.AppHelper.getFroalaEditorKey(location.hostname),
            imageUploadMethod: "POST",
            imageMaxSize: 5 * 1024 * 1024,
            imageUploadURL: "",
            imageUploadParam: 'postedFile',
            requestHeaders: {
                "Access-Token": ""
            },
            videoResponsive: true,
            videoInsertButtons: ["videoBack", "|", "videoByURL", "videoEmbed"],
            videoEditButtons: ['videoRemove'],
            videoResize: false,
            events: {
                'froalaEditor.video.linkError': (link) => {
                    let msg = S.getLocaleText("buzzView.postCreationForm.embedInvalidUrlLabel");
                    Skilltron.app.AppHelper.showUserAlert({
                        messageText: msg,
                    })
                },
                'froalaEditor.video.codeError': (link) => {
                    let msg = S.getLocaleText("buzzView.postCreationForm.embedInvalidCodeLabel");
                    Skilltron.app.AppHelper.showUserAlert({
                        messageText: msg,
                    })
                }

            }
        }

        return {
            viewState: 1, //1 - Normal form, 2- Add Colleagues, 3 - Form with file processor
            buzzPostContent: String.lineBreakToNewline(this.props.buzzPostData.buzzPostContent),
            buzzPostMetaData: this.props.buzzPostData.buzzPostMetaData,
            buzzPostShareType: this.props.buzzPostData.buzzPostShareType,
            selectedSkillId: selectedSkillId,
            selectedProgramId: selectedProgramId,
            selectedContextId: selectedContextId,
            selectedModuleId: selectedModuleId,
            selectedTeamId: selectedTeamId,
            selectedColleagues: [].concat(this.props.buzzPostData.audiences),
            selectedAttachmentNumber: 0,
            selectedBatchId: (this.props.buzzPostData.buzzPostShareType === Skilltron.model.BuzzPostItem.ShareTypes.SPECIFIC_CONTEXT && this.props.buzzPostData.batchId !== 0) ? this.props.buzzPostData.batchId : 0,
            attachments: [].concat(this.props.buzzPostData.attachments),
            step: 1, // For mobile devices where Creation Form is shown in multiple steps: Step 1 - Capturing Buzz Post information, Step 2 - Audience information
            programData: {},
            attachmentType: 1, // 1 - File Selection 2 - Video Record/Audio Record,
            mediaType: 1, // 1- Video 2 - Audio
            searchType: Skilltron.model.BuzzSharePreferenceTypes.PROGRAMLEVELUSER,
            allowedBatches: [],
            sharingUserDetail: {},
            contentChangeKey: new Date().valueOf(),
            canPostBuzz:false,
            toSendBuzzNotification:false,
            toShowBuzzConfirmation:false
        };
    },

    componentDidMount: function () {
        var me = this;
        if (this.props.programId !== 0) {
            var getProgramData = new Heuristix.AjaxCaller({
                serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/program/getProgramData/{0}".format(this.props.programId)),
                callType: Heuristix.AjaxCaller.MethodTypes.GET,
                callback: function (responseText) {
                    var programData = JSON.parse(responseText);
                    me.setState({
                        programData: programData
                    });
                }
            });
            getProgramData.submitRequest();
        }
        if (this.props.user.isK12Segment()) {
            this.setAllowedBatches(this.state.selectedSkillId);
        }
    },

    componentDidUpdate: function(prevProps, prevState){
        if(prevState.buzzPostShareType !== this.state.buzzPostShareType){
            this.setState({
                selectedColleagues: []
            })
        }
    },

    render: function () {
        var leftPanelCls = "gr-smaller-part buzzpost-left-panel";
        var rightPanelCls = "data-input-form";
        var formSizeCls = "", isMobileDevice = Heuristix.support.isMobilePhone();
        var disableProgramSelect = (this.props.buzzPostData.buzzPostShareType === Skilltron.model.BuzzPostItem.ShareTypes.SPECIFIC_AUDIENCE && this.props.buzzPostData.buzzPostContextId !== 0);
        var isForShareModule = this.props.isForShareModule || this.props.buzzPostData.buzzPostShareType === Skilltron.model.BuzzPostItem.ShareTypes.SPECIFIC_MODULE;

        let buzzSharePreferences = this.props.buzzPostData.isClassRoomBatchLevelBuzzPost()
                                    ? ''
                                     : (<SkilltronUI.view.buzz.BuzzSharePreferences
                                            shareType={this.state.buzzPostShareType}
                                            isTeamSpecific={this.props.isTeamSpecific}
                                            isSpecificUser={this.props.isSpecificUser}
                                            allowedSkills={this.props.allowedSkills}
                                            allowedBatches={this.state.allowedBatches}
                                            buzzType={this.props.buzzPostData.buzzPostType}
                                            allowedShareTypes={(this.props.currentShareType) ? this.props.currentShareType.allowedShareOptions : []}
                                            onSharePreferenceChange={this.changeShareGroup}
                                            onColleagueSelection={this.openSearchWidget}
                                            onSkillSelection={this.skillSelected}
                                            onProgramSelection={this.programSelected}
                                            onBatchSelection={this.batchSelected}
                                            onSpecificUserContextChange={this.specificContextChanged}
                                            onTeamSelection={this.changeTeamSelection}
                                            disableProgramSelect={disableProgramSelect}
                                            availableTeams={this.props.availableTeams}
                                            programData={this.state.programData}
                                            allowedPrograms={this.props.allowedPrograms}
                                            selectedSkillId={this.state.selectedSkillId}
                                            selectedBatchId={this.state.selectedBatchId}
                                            selectedProgramId={this.state.selectedProgramId}
                                            selectedTeamId={this.state.selectedTeamId}
                                            selectedContextId={this.state.selectedContextId}
                                            selectedColleaguesCount={this.state.selectedColleagues.length}
                                            user={this.props.user}
                                            toShowOnlyContentFolders={this.props.toShowOnlyContentFolders}
                                            isForShareModule={isForShareModule}
                                            showAllOption={this.props.showAllOption}
                                            />);

        var buzzContentBox = "", isBlog = (this.props.buzzPostData.buzzPostType === 3), blogCls = "";
        var isReadOnly = false;
        var artifactPreviewBox = "";
        if (this.props.buzzPostData.buzzPostMetaData) {
            var metaInfo = JSON.parse(this.props.buzzPostData.buzzPostMetaData);
            if (typeof metaInfo.sourceBuzzPostId !== "undefined") {
                isReadOnly = true;
                blogCls = "read-only";
            }
            if (metaInfo.actionContext == Skilltron.model.BuzzPostItem.BuzzPostActionContextTypes.ARTIFACT) {
                var artifact = metaInfo.contextMeta || {};
                this.buzzPostCreationConfig.height = 90;
                artifactPreviewBox = (
                    <div className={"col-lg-12 col-md-12 col-xs-12"}>
                        <SkilltronUI.view.buzz.BuzzPostArtifactDisplay artifact={artifact}/>
                    </div>
                )
            }
        }
        if (this.props.currentShareType.allowRichText) {
            this.buzzPostCreationConfig.imageUploadURL = Skilltron.app.AppHelper.getServerUrl("api/documentParser/uploadFroalaFile");
            this.buzzPostCreationConfig.requestHeaders["Access-Token"] = Skilltron.app.StaticDataHelper.getDataFromCache("accessToken");
            this.buzzPostCreationConfig.placeholderText = S.getLocaleText("buzzView.postCreationForm.postEditorPlaceHolderText");
            var buzzContent = (this.state.buzzPostContent !== "") ? this.state.buzzPostContent : (this.props.currentShareType.availableTemplates) ? this.props.currentShareType.availableTemplates[0].templateContent : "";
            blogCls = isBlog ? blogCls + " blog-editor" : blogCls;
            buzzContentBox = (
                <div className={"col-lg-12 col-md-12 col-xs-12 buzz-post-creation-form-editor " + blogCls}>
                    <FroalaEditor
                        tag='textarea'
                        config={this.buzzPostCreationConfig}
                        ref="buzzPostContentRef"
                        model={buzzContent}
                        onModelChange={this.handleBuzzPostContentChange}/>
                </div>);
        } else {
            buzzContentBox = (
                <SkilltronUI.util.ExpandingTextArea
                    placeholder={S.getLocaleText("buzzView.postCreationForm.contentBoxPlaceholder")}
                    isRequired={true} focused={true}
                    key={this.state.contentChangeKey}
                    readonly={isReadOnly}
                    ref="buzzPostContentRef" ctrCls="input-item"
                    onChange={this.requestChange("buzzPostContent", "buzzPostContentRef")}
                    value={this.state.buzzPostContent}/>);
        }

        if ((isMobileDevice && (this.state.step === 1))) {
            buzzSharePreferences = ""
        }

        if ((isMobileDevice && (this.state.step === 2))) {
            buzzContentBox = "";
        }
        var currentBuzzType = this.props.availableBuzzTypes.find(function (buzzType) {
            return buzzType.buzzPostTypeId === this.props.buzzPostData.buzzPostType;
        }, this);
        var formHeading = (isMobileDevice && (this.state.step === 2)) ? "" : S.getLocaleText("buzzView.postCreationForm.yourPost").format((currentBuzzType && this.props.buzzPostData.buzzPostType !== 1) ? currentBuzzType.typeName : S.getLocaleText("common.buzz"));

        var attachmentPanel = "", mediaAttachmentCls = "";
        if (this.state.selectedAttachmentNumber > 0) {
            leftPanelCls += " hide";
            rightPanelCls += " col-xs-12 col-md-6 attachment-panel-open-mode ";

            var attachmentInfo = this.state.attachments[this.state.selectedAttachmentNumber - 1];
            mediaAttachmentCls = (attachmentInfo.attachmentType === 2) ? "media-record" : "";
            attachmentPanel = (
                <div
                    className={"col-xs-12 col-md-6 attachment-panel full-height position-relative " + mediaAttachmentCls}>
                    <SkilltronUI.view.buzz.BuzzPostAttachmentView key={attachmentInfo.attachmentId}
                                                                  user={this.props.user}
                                                                  isBuzzPostPublished={!this.props.buzzPostData.isDraft()}
                                                                  onAttachmentUploadStart={this.initAttachmentAddition}
                                                                  buzzPostId={this.props.buzzPostData.buzzPostId}
                                                                  attachmentType={this.state.attachmentType}
                                                                  mediaType={this.state.mediaType}
                                                                  buzzPostAttachment={attachmentInfo}
                                                                  selectedAttachmentNumber={this.state.selectedAttachmentNumber}
                                                                  onCancel={this.closeAttachment}
                                                                  onRemoveAttachment={this.deleteAttachmentFromBuzzPost}
                                                                  onAttachmentEmbed={this.updateAttachmentUnderBuzzPost}/>
                    <AppButton buttonCls="attachment-close-btn" buttonIconCls="icon-close-delete"
                               clickHandler={this.closeAttachment}/>
                </div>);
        } else {
            rightPanelCls += " gr-larger-part";
        }

        var publishBtnCls = (isMobileDevice && (this.state.step === 1)) ? "hide" : "",
            proceedBtnCls = (isMobileDevice && (this.state.step === 2)) ? "hide" : "";

        var rightSection = "";
        var programId = this.props.programId || this.state.selectedContextId;
        var userInitials = (this.props.buzzPostData.authorProfileImage === '') ? Skilltron.model.User.getProfileAlias(this.props.buzzPostData.authorName) : "";
        var extraQueryParams = {};
        if (this.state.viewState === 2) {
            var searchUrl = Skilltron.app.AppHelper.getServerUrl("api/user/getUsersUnderProgram/{0}".format(programId));
            var filterInfo = {userIdsToExclude: [this.props.user.userId]}
            if (this.state.searchType === Skilltron.model.BuzzSharePreferenceTypes.SKILLLEVELUSER) {
                searchUrl = Skilltron.app.AppHelper.getServerUrl("api/user/getUsersUnderSkills/{0}".format(programId));
                var allowedSkillIds = this.props.allowedSkills.map(function (skill) {
                    return (this.props.user.isK12Segment()) ? skill.courseId : skill.skillId;
                }, this);
                filterInfo = {
                    userIdsToExclude: [this.props.user.userId],
                    programId: programId,
                    skillIds: allowedSkillIds
                };
                extraQueryParams = {
                    programLevelFilterInfo: filterInfo
                };
            } else if (this.state.searchType === Skilltron.model.BuzzSharePreferenceTypes.SPECIFICUSER) {
                searchUrl = Skilltron.app.AppHelper.getServerUrl("api/user/getUsersUnderRoles/{0}".format(programId));
                var allowedSkillIds = this.props.allowedSkills.map(function (skill) {
                    return (this.props.user.isK12Segment()) ? skill.courseId : skill.skillId;
                }, this);
                filterInfo = {
                    userIdsToExclude: [this.props.user.userId],
                    specificRoles: this.state.specificRoles,
                    programId: programId,
                    skillIds: allowedSkillIds
                };
                extraQueryParams = {
                    programLevelFilterInfo: filterInfo
                };
            }
            else if (this.state.searchType === Skilltron.model.BuzzSharePreferenceTypes.PROGRAMLEVELUSER) {
                filterInfo = {
                    userIdsToExclude: [this.props.user.userId],
                    programId: programId
                };
                extraQueryParams = {
                    programLevelFilterInfo: filterInfo,
                    restrictToMyUsers: this.props.user.isRestrictedAdminUser()
                };
            }
            else if (this.state.searchType === Skilltron.model.BuzzSharePreferenceTypes.SPECIFIC) {
                searchUrl = "";
                filterInfo = {};
                extraQueryParams = {
                    restrictToMyUsers: this.props.user.isRestrictedAdminUser()
                };
            }


            var selectedUsers = [];
            if (this.state.selectedColleagues && this.state.selectedColleagues.length > 0) {
                for (var i = 0; i < this.state.selectedColleagues.length; i++) {
                    selectedUsers.push({userId: this.state.selectedColleagues[i]});
                }
            }

            var userIdsToExclude = [this.props.user.userId];
            rightSection = (
                <SkilltronUI.util.LocalizedOverlay ctrCls={"buzz-post-user-addition"}>
                    <SkilltronUI.util.UserSelectionWidget key={this.props.user.userId}
                                                          ctrCls={"full-height " + this.props.ctrCls}
                                                          onProcessSelection={this.addColleagesToShare}
                                                          user={this.props.user}
                                                          userIdsToExclude={userIdsToExclude}
                                                          selectedUsers={selectedUsers}
                                                          proceedButtonLabel={this.getProceedButtonLabel}
                                                          onCancel={this.backToForm}
                                                          extraQueryParams={extraQueryParams}/>
                </SkilltronUI.util.LocalizedOverlay>);
        } else {
            var attachmentButtons = "";
            if(this.props.isAttachmentAllowed) {
                if (!Heuristix.support.os.ios && !isBlog && !isReadOnly) {
                    attachmentButtons = (<div className="attachment-buttons ">
                        <AppButton buttonLabel={S.getLocaleText("buzzView.addAttachment")}
                                   buttonIconCls="icon-attachment"
                                   buttonCls="add-attachment-btn text-uppercase"
                                   clickHandler={this.showFileSelection}/>
                        <AppButton buttonLabel={S.getLocaleText("buzzView.captureItButtonLabel")}
                                   buttonIconCls="icon-capture"
                                   buttonCls="add-attachment-btn text-uppercase hidden-sm hidden-md hidden-xs"
                                   clickHandler={this.showCaptureVideo}/>
                        <AppButton buttonLabel={S.getLocaleText("buzzView.sayItButtonLabel")} buttonIconCls="icon-say"
                                   buttonCls="add-attachment-btn text-uppercase hidden-sm hidden-md hidden-xs"
                                   clickHandler={this.showCaptureAudio}/>
                    </div>);
                }
                else if (Skilltron.app.NativeAppHelper.isiOS11() && !isBlog && !isReadOnly) {
                    attachmentButtons = (<div className="attachment-buttons ">
                        <AppButton buttonLabel={S.getLocaleText("buzzView.addAttachment")}
                                   buttonIconCls="icon-attachment"
                                   buttonCls="add-attachment-btn text-uppercase"
                                   clickHandler={this.showFileSelection}/>
                    </div>);
                }
            }
            rightSection = (
                <div className={rightPanelCls + " buzz-post-creation-form-ctr"}>
                    <div className={formSizeCls + " buzz-post-creation-form"}>
                        <div className="form-heading small-heading">{formHeading}</div>
                        {buzzContentBox}
                        {artifactPreviewBox}
                        {this.checkAndShowAttachments(isReadOnly)}
                        {this.renderPIIAlert()}
                        {this.renderWarningMessage()}
                        {attachmentButtons}
                        {buzzSharePreferences}
                    </div>
                    <div className={formSizeCls + " button-container"}>
                        <SkilltronUI.util.BackNavigationControl ref={"navBackButton"}
                                                                ctrCls={"secondary-button"}
                                                                displayLabel={"common.cancelButton"}
                                                                onBack={this.props.onCancel}
                                                                displayType={Skilltron.model.BackNavDisplayType.BUTTON} />
                        <AppButton buttonLabel={S.getLocaleText("buzzView.saveAndPostLater")}
                                   buttonCls="text-uppercase hidden-xs save-later-btn"
                                   buttonIconCls="icon-okay"
                                   clickHandler={this.saveOrPublishBuzzPost}
                                   buttonData={Skilltron.model.BuzzPostItem.BuzzPostStatus.DRAFT}/>
                        <AppButton buttonLabel="common.proceed"
                                   buttonCls={"text-uppercase action hidden-lg hidden-md hidden-sm " + proceedBtnCls}
                                   buttonIconCls="icon-okay"
                                   clickHandler={this.proceedToPost}
                                   buttonData={Skilltron.model.BuzzPostItem.BuzzPostStatus.DRAFT}
                                   disabled={!this.isBuzzPostValidToProceed()}/>
                        <AppButton buttonLabel={S.getLocaleText("buzzView.postNow")}
                                   buttonCls={"action text-uppercase " + publishBtnCls}
                                   buttonIconCls="icon-okay"
                                   clickHandler={this.showBuzzConfirmation}
                                   buttonData={Skilltron.model.BuzzPostItem.BuzzPostStatus.PUBLISHED}
                                   disabled={!this.isBuzzPostFormValid()}/>

                    </div>
                </div>);
        }

        return (
            <div className={"full-height " + this.props.ctrCls}>
              { this.props.renderBackButton ? <SkilltronUI.util.BackNavigationControl ctrCls={"hierarchy-back-button back-btn"} /> :'' }
                <div className={leftPanelCls}>
                    <AppIcon ctrCls="buzz-icon-graphic not-themed hidden-xs" iconCls="icon-buzz-bubbles"/>
                    <div className="buzz-item-author user-thumbnail-list">
                        {(this.props.buzzPostData.authorProfileImage === '') ?
                            <div className="round-thumbnail large-thumbnail">
                                <div className="thumbnail-name">
                                    {userInitials}
                                </div>
                            </div> :
                            <SkilltronUI.util.SlickImage ctrCls="user-thumbnail round-thumbnail large-thumbnail"
                                                         imageUrl={this.props.buzzPostData.getThumbnailUrl()}/>}
                    </div>
                    <div className="user-firstname">{this.props.buzzPostData.authorName}</div>
                </div>
                {rightSection}
                {attachmentPanel}
                {this.state.toShowBuzzConfirmation&&this.renderBuzzConfirmation()}
            </div>);
    },
    getProceedButtonLabel: function () {
        return S.getLocaleText("buzzView.addSelectedCollegue");
    },
    renderPIIAlert() {
        const isPrivacyControlEnabled =
            this.props.user.isPrivacyControlEnabled();
        const piiMessageDetails =
            Skilltron.app.AppHelper.getPIIFloatingMessageDetails();
        return isPrivacyControlEnabled ? (
            <FloatingMessageBox
                type="info"
                messageTitle={piiMessageDetails.messageTitle}
                message={piiMessageDetails.messageForAsset}
            />
        ) :
        null;
    },
    renderWarningMessage() {
        return (
            <FloatingMessageBox
                ctrCls='warning-message-container'
                type="info"
                message={S.getLocaleText("buzzView.warningMessage")}
            />
        );
    },
    onCancel: function () {
        if (this.state.step === 2) {
            this.setState({
                step: 1
            });
        }
        else {
            if (this.props.creationState === 1) {
                this.props.onDelete(this.props.buzzPostData.buzzPostId);
            }
            else {
                this.props.onCancel();
            }
        }
    },

    proceedToPost: function () {
        this.setState({
            step: 2
        });
    },

    initAttachmentAddition: function (callback) {
        var buzzPostContextType = this.getBuzzPostContextType();
        var buzzPostContextId = this.getBuzzPostContextId();

        var buzzPostItemToSave = new Skilltron.model.BuzzPostItem({
            buzzPostId: this.props.buzzPostData.buzzPostId,
            status: Skilltron.model.BuzzPostItem.BuzzPostStatus.DRAFT,
            buzzPostContent: this.state.buzzPostContent.sanitizeForXSS(),
            buzzPostShareType: this.state.buzzPostShareType,
            buzzPostType: this.props.buzzPostData.buzzPostType,
            buzzPostContextType: buzzPostContextType,
            buzzPostContextId: buzzPostContextId,
            batchId: 0,
            audiences: [].concat(this.state.selectedColleagues),
            createdBy: this.props.buzzPostData.createdBy,
            authorName: this.props.buzzPostData.authorName,
            authorProfileImage: this.props.buzzPostData.authorProfileImage,
            attachments: [].concat(this.state.attachments),
            buzzPostMetaData: this.state.buzzPostMetaData
        });
        this.props.onAttachmentsInit(buzzPostItemToSave, callback);
    },

    showFileSelectionForNewAttachment: function () {
        var currAttachments = this.state.attachments;
        currAttachments.push(new Skilltron.model.BuzzPostItemAttachment({
            attachmentId: new Date().valueOf(),
            attachmentType: this.state.attachmentType,
            mediaType: this.state.mediaType
        }));
        this.setState({
            currAttachments: this.state.attachments,
            selectedAttachmentNumber: currAttachments.length
        });
    },

    checkAndShowAttachments: function (isReadOnly) {
        var attachmentsDisplay = "";
        if (this.state.attachments.length > 0) {
            var attachmentItems = [];
            this.state.attachments.forEach(function (attachment, index) {
                attachmentItems.push(
                    <SkilltronUI.view.buzz.BuzzPostAttachmentDisplay key={attachment.attachmentId}
                                                                     onAttachmentSelection={this.openAttachmentInBuzzPost}
                                                                     isSelected={this.state.selectedAttachmentNumber === index + 1}
                                                                     buzzPostAttachment={attachment}
                                                                     notDeletable={isReadOnly}
                                                                     user={this.props.user}
                                                                     onRemoveAttachment={this.deleteAttachmentFromBuzzPost}/>);
            }, this);
            attachmentsDisplay =
                <ul className="buzz-attachments-list">
                    {attachmentItems}
                </ul>;
        }

        return attachmentsDisplay;
    },

    openAttachmentInBuzzPost: function (attachmentId) {
        var indexOfItemToOpen = this.state.attachments.findIndex(function (a) {
            return a.attachmentId === attachmentId;
        });

        if (indexOfItemToOpen >= 0) {
            this.setState({
                selectedAttachmentNumber: indexOfItemToOpen + 1
            });
        }
    },

    deleteAttachmentFromBuzzPost: function (attachmentId, isNew) {
        var removeAttachmentFromListing = function () {
            var currAttachments = this.state.attachments;
            if (currAttachments.length > 0) {
                var indexOfItemToRemove = currAttachments.findIndex(function (a) {
                    return a.attachmentId === attachmentId;
                });
                var removedItem = currAttachments.findAndRemove(function (a) {
                    return a.attachmentId === attachmentId;
                });
                if (removedItem) {
                    if (indexOfItemToRemove === this.state.selectedAttachmentNumber - 1) {
                        this.setState({
                            attachments: currAttachments,
                            selectedAttachmentNumber: 0
                        });
                    } else if (indexOfItemToRemove < this.state.selectedAttachmentNumber - 1) {
                        this.setState({
                            attachments: currAttachments,
                            selectedAttachmentNumber: this.state.selectedAttachmentNumber - 1
                        });
                    } else {
                        this.setState({
                            attachments: currAttachments
                        });
                    }
                }
            }
        };

        if (isNew) {
            removeAttachmentFromListing.call(this);
            return;
        }

        var me = this;
        var deleteBuzzPostAttachment = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/buzz/deleteBuzzPostAttachment/{0}".format(attachmentId)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (data) {
                var result = JSON.parse(data);

                // Remove the deleted attachment from the UI listing
                removeAttachmentFromListing.call(me);
            }
        });
        deleteBuzzPostAttachment.submitRequest();
    },

    updateAttachmentUnderBuzzPost: function (attachmentId, updatedBuzzPostAttachment) {
        var currAttachments = this.state.attachments;
        if (currAttachments.length > 0) {
            var indexOfItemToReplace = currAttachments.findIndex(function (a) {
                return a.attachmentId === attachmentId;
            });
            if (indexOfItemToReplace === -1) {
                currAttachments.push(new Skilltron.model.BuzzPostItemAttachment(updatedBuzzPostAttachment));
            } else {
                currAttachments[indexOfItemToReplace] = new Skilltron.model.BuzzPostItemAttachment(updatedBuzzPostAttachment);
            }

            this.setState({
                attachments: currAttachments
            });
        }
    },

    closeAttachment: function () {
        this.setState({
            selectedAttachmentNumber: 0
        });
    },

    getBuzzPostContextType: function () {
        var buzzPostContextType = 0;
        if (this.state.selectedSkillId !== 0 && this.state.buzzPostShareType === Skilltron.model.BuzzPostItem.ShareTypes.SPECIFIC_CONTEXT) {
            if (this.props.user.isK12Segment()) {
                if (this.state.selectedBatchId !== 0) {
                    buzzPostContextType = Skilltron.model.BuzzPostItem.BuzzPostContextTypes.BATCH;
                }
                else {
                    buzzPostContextType = Skilltron.model.BuzzPostItem.BuzzPostContextTypes.COURSE;
                }
            }
            else {
                buzzPostContextType = Skilltron.model.BuzzPostItem.BuzzPostContextTypes.SKILL;
            }
        }
        else if (this.state.selectedTeamId !== 0 && this.state.buzzPostShareType === Skilltron.model.BuzzPostItem.ShareTypes.SPECIFIC_TEAM) {
            buzzPostContextType = Skilltron.model.BuzzPostItem.BuzzPostContextTypes.TEAM;
        }
        return buzzPostContextType;
    },

    getBuzzPostContextId: function () {
        var buzzPostContextId = 0;
        if (this.state.selectedSkillId !== 0) {
            buzzPostContextId = this.state.selectedSkillId;
        }
        else if (this.state.selectedTeamId !== 0) {
            buzzPostContextId = this.state.selectedTeamId;
        }
        else if(this.state.selectedModuleId!==0){
            buzzPostContextId=this.state.selectedModuleId;
        }
        else {
            if (this.props.programId === 0) {
                buzzPostContextId = this.state.selectedProgramId || this.state.selectedContextId;
            }
            else {
                buzzPostContextId = this.props.programId;
            }
        }
        return buzzPostContextId;
    },

    postBuzz:function(){
        this.setState({
            toShowBuzzConfirmation:false,
            canPostBuzz:true
        },function(){
            this.saveOrPublishBuzzPost();
        });
    },

    updateBuzzNotificationState:function(){
        this.setState({
            toSendBuzzNotification:!this.state.toSendBuzzNotification
        });
    },

    showBuzzConfirmation:function(e,desiredBuzzPostStatus){
        this.setState({
            toShowBuzzConfirmation:true,
            desiredBuzzPostStatus:desiredBuzzPostStatus
        });
    },

    closeBuzzPostConfirmation:function(){
        this.setState({
            toShowBuzzConfirmation:false
        });
    },

    renderBuzzConfirmation:function(){
        var buzzConfig=this.props.user.getBuzzEmailConfiguration();
        var allowedContexts=this.props.user.allowedContexts;
        var showEmailCheckbox= false;
        if((allowedContexts.includes(Skilltron.app.AppHelper.UserContexts.ADMINISTRATOR) && buzzConfig.administrator)||(allowedContexts.includes(Skilltron.app.AppHelper.UserContexts.SKILLMASTER) && buzzConfig.trainer)||(allowedContexts.includes(Skilltron.app.AppHelper.UserContexts.LEARNER) && buzzConfig.learner)){
            showEmailCheckbox=true;
        }
        return(<SkilltronUI.util.LocalizedOverlay ctrCls={"buzz-confirmation-overlay"}>
                    <SkilltronUI.util.CorporateUserConfirmationAlert    ctrCls={"buzz-confirmation-popup"}
                                                                        yesButtonText={S.getLocaleText("common.proceed")}
                                                                        noButtonText={S.getLocaleText("common.cancelButton")}
                                                                        onCancel={this.closeBuzzPostConfirmation}
                                                                        onSubmit={this.postBuzz.bind(null,this.state.desiredBuzzPostStatus)}
                                                                        messageText={<div className="msg-content">
                                                                            <div className="msg-header">
                                                                                {S.getLocaleText("buzzView.postCreationForm.postToBuzzLabel")}
                                                                            </div>
                                                                            <div className="msg-body">
                                                                                {S.getLocaleText("buzzView.postCreationForm.recipientsNotificationLabel")}
                                                                            </div>
                                                                            {showEmailCheckbox &&
                                                                            <SkilltronUI.util.Checkbox
                                                                                checkBoxLabel={S.getLocaleText("buzzView.postCreationForm.postToAllRecipientsLabel")}
                                                                                onCheckboxChange={this.updateBuzzNotificationState}
                                                                                checked={this.state.toSendBuzzNotification}
                                                                                cls={"setting-row"}/>
                                                                            }
                                                                        </div>}/>
                    </SkilltronUI.util.LocalizedOverlay>
                );
    },

    saveOrPublishBuzzPost: function (e, desiredBuzzPostStatus) {
        var me = this;
        var buzzPostContextType = this.getBuzzPostContextType();
        var buzzPostContextId = this.getBuzzPostContextId();
        if(this.state.canPostBuzz){
            desiredBuzzPostStatus=this.state.desiredBuzzPostStatus;
        }
        var buzzPostItemToSave = new Skilltron.model.BuzzPostItem({
            buzzPostId: this.props.buzzPostData.buzzPostId,
            status: desiredBuzzPostStatus,
            buzzPostContent: this.state.buzzPostContent.sanitizeForXSS(),
            buzzPostShareType: this.state.buzzPostShareType,
            buzzPostType: this.props.buzzPostData.buzzPostType,
            buzzPostContextType: buzzPostContextType,
            buzzPostContextId: buzzPostContextId,
            batchId: (this.state.buzzPostShareType === 3) ? this.state.selectedBatchId : 0,
            audiences: [].concat(this.state.selectedColleagues),
            createdBy: this.props.buzzPostData.createdBy,
            authorName: this.props.buzzPostData.authorName,
            authorProfileImage: this.props.buzzPostData.authorProfileImage,
            attachments: [].concat(this.state.attachments),
            buzzPostMetaData: this.state.buzzPostMetaData,
            copyInMail: this.state.toSendBuzzNotification
        });

        if (this.state.buzzPostContent !== "" && profanity.isMessageDirty(this.state.buzzPostContent)) {
            Skilltron.app.AppHelper.showUserAlert({
                messageText: S.getLocaleText("buzzView.postCreationForm.buzzPostInappropriateErrorMsg")
            });
        } else{

            var saveBuzzPostRequest = new Heuristix.AjaxCaller({
                serviceUrl: Skilltron.app.AppHelper.getServerUrl(this.getBuzzSaveUrl()),
                parameterString: JSON.stringify(buzzPostItemToSave),
                callback: function (data) {
                    var result = JSON.parse(data);
                    Skilltron.app.AppHelper.hideLoadingMask();

                    if (desiredBuzzPostStatus === Skilltron.model.BuzzPostItem.BuzzPostStatus.PUBLISHED) {
                        buzzPostItemToSave.setCreatedOn(new Date());
                        me.props.onPost(buzzPostItemToSave, false, true);
                    } else {
                        me.props.onSave(buzzPostItemToSave, false, true);
                    }
                }
            });
            saveBuzzPostRequest.submitRequest();
            var message = this.props.buzzPostData.isDraft() ? S.getLocaleText("buzzView.savePostInProgress") : S.getLocaleText("buzzView.publishInprogress");
            Skilltron.app.AppHelper.showLoadingMask({text: message});
        }
    },

    changeShareGroup: function (prefNo) {
        var me = this;
        if (prefNo !== this.state.buzzPostShareType) {
            var selectedSkillId = 0;
            var selectedContextId = 0;
            var selectedColleagues = [];
            var selectedProgramId = 0, selectedTeamId = 0;
            if (prefNo === Skilltron.model.BuzzPostItem.ShareTypes.EVERYONE) {
                if (this.props.programId !== 0) {
                    selectedProgramId = this.props.programId;
                }
                else {
                    selectedProgramId = this.props.allowedPrograms[0].programId;
                }
            }
            else if (prefNo === Skilltron.model.BuzzPostItem.ShareTypes.SPECIFIC_AUDIENCE) {
                selectedColleagues = this.state.selectedColleagues;
                if (this.props.buzzPostData.buzzPostShareType === Skilltron.model.BuzzPostItem.ShareTypes.SPECIFIC_AUDIENCE && this.props.buzzPostData.buzzPostContextId !== 0) {
                    selectedContextId = this.props.buzzPostData.buzzPostContextId;
                }
                else if (this.props.programId !== 0) {
                    selectedContextId = this.props.programId;
                }
                else {
                    selectedContextId = (this.props.allowedPrograms.length > 0) ? this.props.allowedPrograms[0].programId : 0;
                }
            }
            else if (prefNo === Skilltron.model.BuzzPostItem.ShareTypes.SPECIFIC_CONTEXT) {
                selectedSkillId = (this.props.user.isK12Segment()) ? this.props.allowedSkills[0].courseId : this.props.allowedSkills[0].skillId;
            }
            else if (prefNo === Skilltron.model.BuzzPostItem.ShareTypes.SPECIFIC_TEAM) {
                selectedTeamId = this.props.availableTeams[0].teamId;
                if (selectedTeamId === -1) {
                    this.changeTeamSelection(selectedTeamId);
                }
            }
            else if (prefNo === Skilltron.model.BuzzPostItem.ShareTypes.SPECIFIC_MODULE) {
                selectedContextId = this.props.contextId;
            }

            this.setState({
                buzzPostShareType: prefNo,
                selectedColleagues: selectedColleagues,
                selectedSkillId: selectedSkillId,
                selectedProgramId: selectedProgramId,
                selectedContextId: selectedContextId,
                selectedTeamId: selectedTeamId
            }, function () {
                if (me.props.user.isK12Segment()) {
                    me.setAllowedBatches(selectedSkillId);
                }
            });
        }
    },

    openSearchWidget: function (searchType, specificRoles) {
        this.setState({
            viewState: 2,
            selectedAttachmentNumber: 0,
            searchType: searchType,
            specificRoles: specificRoles
        });
    },

    backToForm: function () {
        this.setState({
            viewState: 1,
            specificRoles: [],
            searchType: Skilltron.model.BuzzSharePreferenceTypes.PROGRAMLEVELUSER
        });
    },

    addColleagesToShare: function (selectedColleagues) {
        var selectedColleaguesArray = selectedColleagues.map(function (colleague) {
            return colleague.userId;
        });

        this.setState({
            selectedColleagues: selectedColleaguesArray
        });
        this.backToForm();
    },

    setAllowedBatches: function (selectedSkillId) {
        var allowedBatches = [], me = this;
        var isDesignerInCourse = this.props.allowedSkills.find(function (skill) {
            return skill.courseId === selectedSkillId && skill.canEnrolUsers;
        }, this);
        if (isDesignerInCourse) {
            allowedBatches.push({
                batchId: 0,
                batchName: S.getLocaleText("buzzView.sharePreferences.allBatchesOption")
            });
        }
        this.props.allowedBatches.forEach(function (batch) {
            if (batch.courseId === selectedSkillId) {
                allowedBatches.push(batch);
            }
        });
        var prevBatchIDIndex = allowedBatches.findIndex(function (batch) {
            return (batch.batchId === this.state.selectedBatchId);
        }, this);
        this.setState({
            allowedBatches: allowedBatches
        }, function () {
            if (allowedBatches.length > 0) {
                this.setState({
                    selectedBatchId: (prevBatchIDIndex >= 0) ? this.state.selectedBatchId : allowedBatches[0].batchId
                });
            } else {
                this.setState({
                    selectedBatchId: 0
                });
            }
        });
    },

    skillSelected: function (selectedSkill, index) {
        if (this.state.buzzPostShareType === Skilltron.model.BuzzPostItem.ShareTypes.SPECIFIC_CONTEXT) {
            var selectedSkillId = (this.props.user.isK12Segment()) ? this.props.allowedSkills[index].courseId : this.props.allowedSkills[index].skillId;
            this.setState({
                selectedSkillId: selectedSkillId
            }, function () {
                if (this.props.user.isK12Segment()) {
                    this.setAllowedBatches(selectedSkillId);
                }
            });

        }
    },

    navigateToTeamCreation: function () {
        Skilltron.app.AppHelper.hideUserAlert();
        sessionStorage.setItem(Skilltron.app.AppHelper.BrowserStorageItems.USER_REQUESTED_PATH, Skilltron.app.AppHelper.getCurrentHashPath());
        Skilltron.app.AppHelper.navigateToUrl("/teams/create/{0}".format(Skilltron.model.TeamCreationTypes.TRAINER_OR_LEARNER));
    },

    changeTeamSelection: function (selectedTeamId) {
        if (selectedTeamId === -1) {
            this.saveBuzzInDraft();
            return;
        }
        if (this.state.buzzPostShareType === Skilltron.model.BuzzPostItem.ShareTypes.SPECIFIC_TEAM) {
            this.setState({
                selectedTeamId: selectedTeamId
            });
        }
    },


    saveBuzzInDraft: function () {
        var me = this;
        var buzzPostContextType = this.getBuzzPostContextType();
        var buzzPostContextId = this.getBuzzPostContextId();

        var buzzPostItemToSave = new Skilltron.model.BuzzPostItem({
            buzzPostId: this.props.buzzPostData.buzzPostId,
            status: Skilltron.model.BuzzPostItem.BuzzPostStatus.DRAFT,
            buzzPostContent: this.state.buzzPostContent,
            buzzPostShareType: this.state.buzzPostShareType,
            buzzPostType: this.props.buzzPostData.buzzPostType,
            buzzPostContextType: buzzPostContextType,
            buzzPostContextId: buzzPostContextId,
            batchId: (this.state.buzzPostShareType === 3) ? this.state.selectedBatchId : 0,
            audiences: [].concat(this.state.selectedColleagues),
            createdBy: this.props.buzzPostData.createdBy,
            authorName: this.props.buzzPostData.authorName,
            authorProfileImage: this.props.buzzPostData.authorProfileImage,
            attachments: [].concat(this.state.attachments),
            buzzPostMetaData: this.state.buzzPostMetaData
        });

        var message = this.props.buzzPostData.isDraft() ? S.getLocaleText("buzzView.savePostInProgress") : S.getLocaleText("buzzView.publishInprogress");
        Skilltron.app.AppHelper.showLoadingMask({text: message});

        var saveBuzzPostRequest = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl(this.getBuzzSaveUrl()),
            parameterString: JSON.stringify(buzzPostItemToSave),
            callback: function (data) {
                var result = JSON.parse(data);
                Skilltron.app.AppHelper.hideLoadingMask();
                Skilltron.app.AppHelper.showUserAlert({
                    messageText: (
                        <SkilltronUI.util.LocalizedOverlay ctrCls={"full-app-overlay"}>
                            <SkilltronUI.util.CorporateUserConfirmationAlert ctrCls={"add-team-alert"}
                                                                             onSubmit={me.navigateToTeamCreation}
                                                                             onCancel={function () {
                                                                                 Skilltron.app.AppHelper.hideUserAlert()
                                                                             }}
                                                                             messageText={S.getLocaleText("buzzView.postCreationForm.goToTeamConfirmationMsg")}/>
                        </SkilltronUI.util.LocalizedOverlay>)
                });
            }
        });
        saveBuzzPostRequest.submitRequest();
    },

    getBuzzSaveUrl: function () {
        var saveUrl = "api/buzz/saveBuzzPost";
        if (this.props.buzzPostData.buzzPostId === 0) {
            saveUrl = "api/buzz/createBuzzPost";
        }
        return saveUrl;
    },

    programSelected: function (selectedProgramId, index) {
        if (this.state.buzzPostShareType === Skilltron.model.BuzzPostItem.ShareTypes.EVERYONE) {
            this.setState({
                selectedProgramId: selectedProgramId
            });
        }
    },

    specificContextChanged: function (selectedProgramId, index) {
        if (this.state.buzzPostShareType === Skilltron.model.BuzzPostItem.ShareTypes.SPECIFIC_AUDIENCE) {
            this.setState({
                selectedContextId: selectedProgramId,
                selectedColleagues: []
            });
        }
    },

    /*specificUsersChange: function () {
        if (this.state.buzzPostShareType === Skilltron.model.BuzzPostItem.ShareTypes.SPECIFIC) {
            this.setState({
                selectedContextId: 0,
                selectedColleagues: []
            });
        }
    },*/

    batchSelected: function (selectedBatchId) {
        if (this.state.buzzPostShareType === Skilltron.model.BuzzPostItem.ShareTypes.SPECIFIC_CONTEXT) {
            this.setState({
                selectedBatchId: selectedBatchId
            });
        }
    },

    isBuzzPostFormValid: function () {
        var isValid = false;
        if (this.state.attachments.length > 0) {
            var validAttachments = this.state.attachments.filter(function (attachment) {
                return this.isValidAttachment(attachment);
            }, this);
            isValid = validAttachments.length === this.state.attachments.length;
        }
        isValid = this.state.buzzPostContent.length > 0;
        if (isValid && (this.state.buzzPostShareType === Skilltron.model.BuzzSharePreferenceTypes.SPECIFICUSER || this.state.buzzPostShareType === Skilltron.model.BuzzSharePreferenceTypes.SPECIFIC)) {
            isValid = isValid && this.state.selectedColleagues.length > 0;
        }
        if (isValid && this.state.buzzPostShareType === Skilltron.model.BuzzSharePreferenceTypes.SKILLLEVELUSER) {
            isValid = isValid && this.state.selectedSkillId !== 0;
        }
        if (isValid && this.state.buzzPostShareType === Skilltron.model.BuzzPostItem.ShareTypes.SPECIFIC_TEAM) {
            isValid = (this.state.selectedTeamId !== 0 && this.state.selectedTeamId !== -1);
        }
        return isValid;
    },

    isValidAttachment: function (attachment) {
        return attachment.fileUrl !== "";
    },

    isBuzzPostValidToProceed: function () {
        return (this.state.buzzPostContent.length > 0);
    },


    showCaptureVideo: function () {
        this.setState({
            attachmentType: 2,
            mediaType: 1
        }, this.showFileSelectionForNewAttachment);
    },

    showCaptureAudio: function () {
        this.setState({
            attachmentType: 2,
            mediaType: 2
        }, this.showFileSelectionForNewAttachment);
    },

    showFileSelection: function () {
        this.setState({
            attachmentType: 1,
            mediaType: 3
        }, this.showFileSelectionForNewAttachment);
    },

    handleBuzzPostContentChange: function (html) {
        const EMPTY_SPACE_REGEX=/<p>(?:&nbsp;\s*)+<\/p>/;
        this.setState({
            buzzPostContent: html.match(EMPTY_SPACE_REGEX) === null ? html :  ''
        }, function () {
            this.props.buzzPostData.buzzPostContent = this.state.buzzPostContent.sanitizeForXSS();
        });
    }
});
