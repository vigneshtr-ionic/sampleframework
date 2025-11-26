Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.buzz");

SkilltronUI.view.buzz.BuzzPostAttachmentView = React.createClass({
    mixins: [SkilltronUI.mixin.DataFetchAndDisplayMixin],

    propTypes: {
        buzzPostId: React.PropTypes.number.isRequired,
        buzzPostAttachment: React.PropTypes.object.isRequired,
        isBuzzPostPublished: React.PropTypes.bool.isRequired,
        user: React.PropTypes.object.isRequired,
        onAttachmentEmbed: React.PropTypes.func,
        onCancel: React.PropTypes.func,
        enablePreventDefault: React.PropTypes.bool,
        isListView: React.PropTypes.bool,
        onAttachmentUploadStart: React.PropTypes.func,
        onRemoveAttachment: React.PropTypes.func
    },

    getDefaultProps: function () {
        return {
            onAttachmentEmbed: Utils.emptyFn,
            onCancel: Utils.emptyFn,
            onAttachmentUploadStart: Utils.emptyFn,
            attachmentType: 1,
            enablePreventDefault: false,
            isListView: false,
            onRemoveAttachment: Utils.emptyFn
        };
    },

    getInitialState: function () {
        return {
            exists: true,
            viewState: this.props.buzzPostAttachment.isNew() ? 1 : null, // 1 - File Selection view, 2 - File Processing Progress, 3 - Attachment Viewing
            buzzPostAttachment: new Skilltron.model.BuzzPostItemAttachment(this.props.buzzPostAttachment),
            fileObject: null,
            fileProcessResponse: null,
            cannotPreview: false,
            attachmentType: this.props.buzzPostAttachment.attachmentType,
            mediaType: this.props.buzzPostAttachment.mediaType,
            mediaData: null
        };
    },

    componentDidMount: function () {
        if (this.state.buzzPostAttachment.isNew()) {
            this.setState({
                loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_BUT_EMPTY
            }, function () {
                if (this.state.attachmentType === 1) {
                    this.refs.fileSelector.selectFileFromLocalDisk();
                }
            });
            return;
        }

        if (this.state.buzzPostAttachment.attachmentMetaData) {
            var fileProcessInfo = JSON.parse(this.state.buzzPostAttachment.attachmentMetaData),
                fileProcessResponse = new Skilltron.model.document.FileProcessResponse(fileProcessInfo);

            if (fileProcessResponse.isConversionProcessCompleted()) {
                var buzzPostAttachment = this.state.buzzPostAttachment;
                buzzPostAttachment.setConvertedPagesInfo(fileProcessInfo.convertedPagesInfo);
                this.setState({
                    loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE,
                    buzzPostAttachment: buzzPostAttachment
                });
            } else { // File processing is still going on
                this.setState({
                    loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_BUT_EMPTY,
                    viewState: 2,
                    fileProcessResponse: fileProcessResponse
                });
            }
            return;
        }

        if (!this.props.isListView) {
            // Get the attachment pages from server-side
            var me = this;
            var getBuzzPostAttachmentDetails = new Heuristix.AjaxCaller({
                serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/buzz/getBuzzPostAttachmentPages/{0}"
                    .format(this.state.buzzPostAttachment.attachmentId)),
                callType: Heuristix.AjaxCaller.MethodTypes.GET,
                callback: function (data) {
                    var attachmentPages = JSON.parse(data);
                    if (!me.state.buzzPostAttachment.isPreviewable() || (attachmentPages && attachmentPages.length > 0)) {
                        var buzzPostAttachment = me.state.buzzPostAttachment;
                        if (Skilltron.model.FileProcessing.SupportedImageExtensions.contains(buzzPostAttachment.fileExtension.toLowerCase())) {
                            attachmentPages = [attachmentPages[0]];
                        }
                        buzzPostAttachment.setConvertedPagesInfo(attachmentPages);
                        me.setState({
                            loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE,
                            cannotPreview: me.state.buzzPostAttachment.isPasswordProtected(),
                            buzzPostAttachment: buzzPostAttachment
                        });
                    } else {
                        console.warn("BuzzPostAttachmentId: {0} did not return any pages for preview."
                            .format(me.state.buzzPostAttachment.attachmentId));
                        me.setState({
                            loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_BUT_EMPTY,
                            viewState: 1
                        });
                    }
                }
            });
            getBuzzPostAttachmentDetails.submitRequest();
        } else {
            this.setState({
                cannotPreview: this.state.buzzPostAttachment.isPasswordProtected(),
                loadingState: this.state.buzzPostAttachment.convertedPagesInfo.length > 0 ? SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE : SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_BUT_EMPTY,
                viewState: 1
            })
        }
    },

    showFetchingMessage: function () {
        var msg = "";
        if (this.state.viewState === 2) {
            msg = S.getLocaleText("buzzView.embedPages")
        } else {
            var fileExtension = this.state.buzzPostAttachment.fileExtension,
                F = Skilltron.model.FileProcessing,
                supportedDocumentExtensions = F.SupportedDocumentFileExtensions.concat(F.SupportedImageExtensions),
                supportedVideoExtensions = F.SupportedVideoFileExtensions;
            if (this.state.attachmentType === 1) {
                if (supportedDocumentExtensions.contains(fileExtension.toLowerCase())) {
                    msg = S.getLocaleText("documentActivityView.fetchInProgress")
                } else if (supportedVideoExtensions.contains(fileExtension.toLowerCase())) {
                    msg = S.getLocaleText("videoActivityView.fetchInProgress");
                }
            }
            else {
                msg = S.getLocaleText("documentActivityView.mediaFetchInProgress");
            }
        }
        return this.getCenteredMessageDisplay("col-xs-12 attachment-content", msg, true);
    },

    showEmptyData: function () {
        var emptyContent = null;
        if (!this.props.enablePreventDefault) {
            if (!this.state.exists) {
                emptyContent = this.getCenteredMessageDisplay("col-xs-12 attachment-content",
                    S.getLocaleText("buzzView.postAttachmentView.invalidAttachmentEmptyMessage"));
            } else if (this.state.viewState === 1) {
                if (this.state.attachmentType === 1) {
                    emptyContent =
                        <SkilltronUI.view.document.DocumentSelectionSplashView ref="fileSelector"
                                                                               ctrCls="col-xs-12 attachment-selector"
                                                                               fileCategory={0}
                                                                               user={this.props.user}
                                                                               onClosePanel={this.props.onCancel}
                                                                               isCloseBtnNeeded={true}
                                                                               fileUploadType = {Skilltron.model.FileAttachment.UploadType.Buzz}
                                                                               onReadyForUpload={this.processSelectedFile}/>;
                } else {
                    emptyContent = (
                        <div className="attachment-recording-container">
                            <div className="attachment-recording">
                                <SkilltronUI.view.buzz.CaptureVideo mediaType={this.props.buzzPostAttachment.mediaType}
                                                                    onStartRecord={this.onStartRecord}
                                                                    onStop={this.onRecordStop}
                                                                    key={this.props.buzzPostAttachment.mediaType}
                                                                    onDismiss={this.props.onCancel}/>
                                <div className="col-xs-12 upload-button">
                                    <AppButton buttonCls="upload-record" buttonIconCls="icon-reupload"
                                               disabled={this.state.mediaData === null} buttonLabel={"common.upload"}
                                               clickHandler={this.uploadMediaAttachment}/>
                                </div>
                            </div>
                        </div>);
                }
            } else if (this.state.viewState === 2) {
                var fileAttachmentId = !this.state.buzzPostAttachment.isNew() ? this.state.buzzPostAttachment.attachmentId : 0;
                emptyContent =
                    <SkilltronUI.view.document.FileUploadProcessor ctrCls="col-xs-12 attachment-selector"
                                                             fileContextId={this.props.buzzPostId}
                                                             fileContextType={Skilltron.model.FileProcessing.FileContextTypes.BUZZ}
                                                             fileAttachmentId={fileAttachmentId}
                                                             fileObject={this.state.fileObject}
                                                             viewState={this.state.fileProcessResponse ? 2 : 0}
                                                             fileProcessResponse={this.state.fileProcessResponse}
                                                             shouldPromptPageSelection={false}
                                                             autoTriggerProcessCompleteHandler={true}
                                                             onProcessAborted={this.goBackToFileSelection}
                                                             onProcessComplete={this.viewAttachment}/>;
            }
        }
        return emptyContent;
    },

    showData: function () {
        var toRender, fileExtension = this.state.buzzPostAttachment.fileExtension.replace(".",""),
            F = Skilltron.model.FileProcessing,
            supportedDocumentExtensions = F.SupportedDocumentFileExtensions.concat(F.SupportedImageExtensions);

        if (!this.state.cannotPreview && supportedDocumentExtensions.contains(fileExtension.toLowerCase())) {
            var documentDetails = new Skilltron.model.document.DocumentActivity({
                // activityId: this.state.buzzPostAttachment.attachmentId,
                extension: fileExtension,
                convertedPagesInfo: this.state.buzzPostAttachment.convertedPagesInfo,
                // isDownloadable: true,
                isEmbedded: true
            });
            toRender = (
                <SkilltronUI.view.document.DocumentViewer ctrCls="attachment-content"
                                                          documentActivity={documentDetails}
                                                          user={this.props.user}
                                                          canEdit={!this.props.isBuzzPostPublished}
                                                          allowDownload={true}
                                                          viewState={2}
                                                          isPinchZoomNeeded={false}
                                                          onReUpload={this.proceedToReUpload}/>);
        } else if (!this.state.cannotPreview && F.SupportedVideoFileExtensions.contains(fileExtension.toLowerCase())) {
            var videoDetails = new Skilltron.model.video.VideoActivity({
                activityId: this.state.buzzPostAttachment.attachmentId,
                convertedPagesInfo: this.state.buzzPostAttachment.convertedPagesInfo,
                // isDownloadable: true,
                isEmbedded: true
            });
            toRender = (
                <SkilltronUI.view.video.FlowPlayerViewer ctrCls="attachment-content"
                                                         videoActivity={videoDetails}
                                                         user={this.props.user}
                                                         showProgress={false}
                                                         canEdit={!this.props.isBuzzPostPublished}
                                                         canEditSettings={!this.props.isBuzzPostPublished}
                                                         allowDownload={true}
                                                         onReUpload={this.proceedToReUpload}
                                                         enablePreventDefault={this.props.enablePreventDefault}/>);
        }
        else if (!this.state.cannotPreview && F.SupportedAudioFileExtensions.contains(fileExtension.toLowerCase())) {
            toRender = <SkilltronUI.view.buzz.AudioPlayer
                audioSource={this.state.buzzPostAttachment.convertedPagesInfo[0].pageUrl} showToolTip={false}/>;
        }
        else {
            toRender = <SkilltronUI.util.EmptyDataView ctrCls="attachment-selector"
                                                       iconCls="icon-staticfile"
                                                       displayMsg={S.getLocaleText("buzzView.postAttachmentView.emptyMessagePreview")}/>;
        }

        return toRender;
    },


    changeProcessingState: function () {
        this.setState({
            viewState: 2
        });
    },


    processSelectedFile: function (fileObject) {
        this.setState({
            fileObject: fileObject
        }, function () {
            if (this.props.buzzPostId === 0) {
                this.props.onAttachmentUploadStart(this.changeProcessingState);
            } else {
                this.changeProcessingState();
            }
        });
    },

    goBackToFileSelection: function (error) {
        this.setState({
            viewState: 1,
            fileObject: null
        },function () {
            if(error && error.errorCode === SkilltronUI.util.ResumableJS.ErrorCodes.PasswordProtectedFile){
                this.props.onRemoveAttachment(error.attachmentId,false,this.state.attachmentData);
            }
        });
    },

    proceedToReUpload: function () {
        var buzzPostAttachment = this.state.buzzPostAttachment;
        // buzzPostAttachment.prepForReUpload(); // This can probably be removed
        this.setState({
            viewState: 1,
            loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_BUT_EMPTY,
            buzzPostAttachment: buzzPostAttachment
        });
    },

    viewAttachment: function (completionMode, processedFileConfig) {
        var updatedBuzzPostAttachment = this.state.buzzPostAttachment;
        var currAttachmentId = updatedBuzzPostAttachment.attachmentId; // Used in-case this is a new attachment

        // currAttachmentId will be different from processedFileConfig.attachmentId, if this is a new file upload
        updatedBuzzPostAttachment.setAttachmentId(processedFileConfig.attachmentId);
        updatedBuzzPostAttachment.setFileUrl(processedFileConfig.fileName);
        updatedBuzzPostAttachment.setConvertedPagesInfo(processedFileConfig.convertedPagesInfo);

        this.setState({
            viewState: 3,
            cannotPreview: processedFileConfig.errorCode !== 0,
            loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE,
            fileObject: null,
            buzzPostAttachment: updatedBuzzPostAttachment
        }, function () {
            this.props.onAttachmentEmbed(currAttachmentId, updatedBuzzPostAttachment);
        });
    },

    onDismiss: function () {
        this.setState({
            recordingState: false,
            mediaData: null
        });
    },

    onStartRecord: function () {
        this.setState({
            recordingState: true
        });
    },

    onRecordStop: function (blob) {
        this.setState({
            mediaData: blob
        });
    },

    uploadMediaAttachment: function () {
        var format = (this.state.buzzPostAttachment.mediaType === Skilltron.model.MediaTypes.VIDEO) ? "webm" : "mp3";
        var blobType = {
            type: 'video/webm;codecs=vp9',
            lastModified: Date.now()
        };
        if (this.state.buzzPostAttachment.mediaType === Skilltron.model.MediaTypes.AUDIO) {
            blobType = {
                type: "audio/mpeg",
                lastModified: Date.now()
            }
        }
        var fileName = Skilltron.app.AppHelper.slugifyString(this.props.user.getFullName()) + "_Record{0}.{1}".format(this.props.selectedAttachmentNumber, format);
        var file = new File([this.state.mediaData], fileName, blobType);
        this.processSelectedFile(file);
    }
});
