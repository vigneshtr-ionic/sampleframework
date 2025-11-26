/**
 * Created by ragu on 03-04-2017.
 */
Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.attachment");

SkilltronUI.view.attachment.AttachmentView = React.createClass({
    mixins: [SkilltronUI.mixin.DataFetchAndDisplayMixin],

    propTypes: {
        contextId: React.PropTypes.number.isRequired,
        attachmentData: React.PropTypes.object.isRequired,
        contextType: React.PropTypes.number.isRequired,
        isPublished: React.PropTypes.bool.isRequired,
        user: React.PropTypes.object.isRequired,
        onAttachmentEmbed: React.PropTypes.func,
        onCancel: React.PropTypes.func,
        allowContentVaultUpload: React.PropTypes.bool,
        contentVaultConfig: React.PropTypes.object,
        timerSecs: React.PropTypes.number,
        learnerId: React.PropTypes.number,
        onRemoveAttachment: React.PropTypes.func
    },

    getDefaultProps: function () {
        return {
            onAttachmentEmbed: Utils.emptyFn,
            onCancel: Utils.emptyFn,
            attachmentType: Skilltron.model.FileAttachment.AttachmentTypes.FILE,
            allowContentVaultUpload: false,
            contentVaultConfig: {},
            timerSecs: 30,
            learnerId: null,
            onRemoveAttachment: Utils.emptyFn
        };
    },

    getInitialState: function () {
        return {
            exists: true,
            viewState: this.props.attachmentData.isNew() ? 1 : null, // 1 - File Selection view, 2 - File Processing Progress, 3 - Attachment Viewing
            attachmentData: new Skilltron.model.FileAttachment(this.props.attachmentData),
            fileObject: null,
            fileProcessResponse: null,
            cannotPreview: false,
            attachmentType: this.props.attachmentData.attachmentType,
            mediaType: this.props.attachmentData.mediaType,
            mediaData: null,
            fromContentVault: false
        };
    },

    componentDidMount: function () {
        if (this.state.attachmentData.isNew()) {
            this.setState({
                loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_BUT_EMPTY
            }, function () {
                if (this.state.attachmentType === Skilltron.model.FileAttachment.AttachmentTypes.FILE && !this.props.allowContentVaultUpload) {
                    this.refs.fileSelector.selectFileFromLocalDisk();
                }
            });
            return;
        }

        if (this.state.attachmentData.attachmentMetaData) {
            var fileProcessInfo = JSON.parse(this.state.attachmentData.attachmentMetaData),
                fileProcessResponse = new Skilltron.model.document.FileProcessResponse(fileProcessInfo);

            if (fileProcessResponse.isConversionProcessCompleted()) {
                var AttachmentData = this.state.attachmentData;
                AttachmentData.setConvertedPagesInfo(fileProcessInfo.convertedPagesInfo);
                this.setState({
                    loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE,
                    attachmentData: AttachmentData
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

        // Get the attachment pages from server-side
        var me = this;
        var getAttachmentDataDetails = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/assignment/getAttachmentPages/{0}"
                .format(this.state.attachmentData.attachmentId)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (data) {
                var attachmentPages = JSON.parse(data);
                if (!me.state.attachmentData.isPreviewable() || (attachmentPages && attachmentPages.length > 0)) {
                    var AttachmentData = me.state.attachmentData;
                    AttachmentData.setConvertedPagesInfo(attachmentPages);
                    me.setState({
                        loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE,
                        cannotPreview: me.state.attachmentData.isPasswordProtected(),
                        attachmentData: AttachmentData
                    });
                } else {
                    console.warn("AttachmentDataId: {0} did not return any pages for preview."
                        .format(me.state.attachmentData.attachmentId));
                    me.setState({
                        loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_BUT_EMPTY,
                        viewState: 1
                    });
                }
            }
        });
        getAttachmentDataDetails.submitRequest();
    },

    showFetchingMessage: function () {
        var msg = (this.state.viewState === 2) ? S.getLocaleText("assignmentView.attachView.embedInProgress") : S.getLocaleText("documentActivityView.fetchInProgress");
        return this.getCenteredMessageDisplay("col-xs-12 attachment-content", msg, true);
    },

    showEmptyData: function () {
        var emptyContent;
        if (!this.state.exists) {
            emptyContent = this.getCenteredMessageDisplay("col-xs-12 attachment-content",
                S.getLocaleText("assignmentView.attachView.invalidAttachment"));
        } else if (this.state.viewState === 1) {
            if (this.state.attachmentType === Skilltron.model.FileAttachment.AttachmentTypes.FILE) {
                emptyContent =
                    <SkilltronUI.view.document.DocumentSelectionSplashView ref="fileSelector"
                                                                           ctrCls="col-xs-12 attachment-selector"
                                                                           fileCategory={0}
                                                                           fileUploadType = {Skilltron.model.FileAttachment.UploadType.Assignment}
                                                                           user={this.props.user}
                                                                           allowContentVaultUpload={this.props.allowContentVaultUpload}
                                                                           contentVaultConfig={this.props.contentVaultConfig}
                                                                           onReadyFromContentVault={this.processSelectedFileFromContentVault}
                                                                           onReadyForUpload={this.processSelectedFile}/>;
            } else {
                emptyContent = (
                    <div className="attachment-recording-container">
                        <div className="attachment-recording">
                            <SkilltronUI.view.buzz.CaptureVideo mediaType={this.props.attachmentData.mediaType}
                                                                onStartRecord={this.onStartRecord}
                                                                onStop={this.onRecordStop}
                                                                timerSecs={this.props.timerSecs}
                                                                key={this.props.attachmentData.mediaType}
                                                                onDismiss={this.props.onCancel}/>
                        </div>
                        <div className="upload-button">
                            <AppButton buttonCls="upload-record" buttonIconCls="icon-reupload"
                                       disabled={this.state.mediaData === null}
                                       buttonLabel={S.getLocaleText("common.upload")}
                                       clickHandler={this.uploadMediaAttachment}/>
                        </div>
                    </div>);
            }
        } else if (this.state.viewState === 2) {
            var fileAttachmentId = !this.state.attachmentData.isNew() ? this.state.attachmentData.attachmentId : 0;
            emptyContent =
                <SkilltronUI.view.document.FileUploadProcessor ctrCls="col-xs-12 attachment-selector"
                                                         fileContextId={this.props.contextId}
                                                         fileContextType={this.props.contextType}
                                                         fileAttachmentId={fileAttachmentId}
                                                         fileObject={this.state.fileObject}
                                                         viewState={this.state.fileProcessResponse ? 2 : 0}
                                                         fileProcessResponse={this.state.fileProcessResponse}
                                                         shouldPromptPageSelection={false}
                                                         autoTriggerProcessCompleteHandler={true}
                                                         fromContentVault={this.state.fromContentVault}
                                                         onProcessAborted={this.goBackToFileSelection}
                                                         onProcessComplete={this.viewAttachment}
                                                         learnerId={this.props.learnerId}/>;
        }

        return emptyContent;
    },

    showData: function () {
        var toRender, fileExtension = this.state.attachmentData.fileExtension.replace(".",""),
            F = Skilltron.model.FileProcessing;

        if (!this.state.cannotPreview && F.SupportedDocumentFileExtensions.contains(fileExtension.toLowerCase())) {
            var documentDetails = new Skilltron.model.document.DocumentActivity({
                // activityId: this.state.attachmentData.attachmentId,
                convertedPagesInfo: this.state.attachmentData.convertedPagesInfo,
                // isDownloadable: true,
                isEmbedded: true
            });
            toRender = (
                <SkilltronUI.view.document.DocumentViewer ctrCls="attachment-content"
                                                          documentActivity={documentDetails}
                                                          user={this.props.user}
                                                          canEdit={!this.props.isPublished}
                                                          shouldTrackAnalytics={false}
                                                          onDone={this.props.onCancel}
                                                          isDownloadable={false}
                                                          viewState={2}
                                                          onReUpload={this.proceedToReUpload}/>);
        } else if (!this.state.cannotPreview && F.SupportedVideoFileExtensions.contains(fileExtension.toLowerCase())) {
            var videoDetails = new Skilltron.model.video.VideoActivity({
                // activityId: this.state.attachmentData.attachmentId,
                convertedPagesInfo: this.state.attachmentData.convertedPagesInfo,
                // isDownloadable: true,
                isEmbedded: true
            });
            toRender = (
                <SkilltronUI.view.video.FlowPlayerViewer ctrCls="attachment-content"
                                                         videoActivity={videoDetails}
                                                         user={this.props.user}
                                                         showProgress={false}
                                                         shouldTrackAnalytics={false}
                                                         canEdit={!this.props.isPublished}
                                                         canEditSettings={!this.props.isPublished}
                                                         allowDownload={true}
                                                         onReUpload={this.proceedToReUpload}/>);
        }
        else if (!this.state.cannotPreview && F.SupportedAudioFileExtensions.contains(fileExtension.toLowerCase())) {
            toRender =
                <SkilltronUI.view.buzz.AudioPlayer audioSource={this.state.attachmentData.convertedPagesInfo[0].pageUrl}
                                                   showToolTip={false} showVisualizer={false}/>;
        }
        else if (!this.state.cannotPreview && F.SupportedImageExtensions.contains(fileExtension.toLowerCase())) {
            toRender = <div className={"image-attachment-container"}>
                <SkilltronUI.util.SlickImage ctrCls="attachment-image"
                                             imageUrl={this.state.attachmentData.convertedPagesInfo[0].pageUrl}/>
            </div>;
        }
        else {
            toRender = <SkilltronUI.util.EmptyDataView ctrCls="attachment-selector"
                                                       iconCls="icon-staticfile"
                                                       displayMsg={S.getLocaleText("assignmentView.attachView.invalidAttachmentPreview")}/>;
        }

        return toRender;
    },

    updateAudioVideoMediaType: function (state) {
          var  mediaType = !state ? Skilltron.model.MediaTypes.AUDIO : Skilltron.model.MediaTypes.VIDEO;
        this.props.onMediaTypeUpdate(mediaType);
    },

    processSelectedFile: function (fileObject) {
        this.setState({
            viewState: 2,
            fileObject: fileObject,
            fromContentVault: false
        });
    },

    processSelectedFileFromContentVault: function (fileData) {
        this.setState({
            viewState: 2,
            fileObject: fileData,
            fromContentVault: true
        });
    },

    goBackToFileSelection: function (error) {
        this.setState({
            viewState: 1,
            fileObject: null
        }, function() {
            if(error && error.errorCode === SkilltronUI.util.ResumableJS.ErrorCodes.PasswordProtectedFile){
              this.props.onRemoveAttachment(error.attachmentId,false,this.state.attachmentData);
            }
        });
    },

    proceedToReUpload: function () {
        var AttachmentData = this.state.attachmentData;
        this.setState({
            viewState: 1,
            loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_BUT_EMPTY,
            attachmentData: AttachmentData
        });
    },

    viewAttachment: function (completionMode, processedFileConfig) {
        var updatedAttachmentData = this.state.attachmentData;
        var currAttachmentId = updatedAttachmentData.attachmentId; // Used in-case this is a new attachment

        // currAttachmentId will be different from processedFileConfig.attachmentId, if this is a new file upload
        updatedAttachmentData.setAttachmentId(processedFileConfig.attachmentId);
        updatedAttachmentData.setFileUrl(processedFileConfig.fileName);
        updatedAttachmentData.setConvertedPagesInfo(processedFileConfig.convertedPagesInfo);

        this.setState({
            viewState: 3,
            cannotPreview: processedFileConfig.errorCode !== 0,
            loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE,
            fileObject: null,
            attachmentData: updatedAttachmentData
        }, function () {
            this.props.onAttachmentEmbed(currAttachmentId, updatedAttachmentData);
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
        var format = (this.state.attachmentData.attachmentType === Skilltron.model.FileAttachment.AttachmentTypes.VIDEO) ? "webm" : "mp3";
        var fileName = Skilltron.app.AppHelper.slugifyString(this.props.user.getFullName()) + "_Record{0}.{1}".format(this.props.selectedAttachmentNumber, format);
        var file = new File([this.state.mediaData], fileName, {
            type: (this.state.attachmentData.attachmentType === Skilltron.model.FileAttachment.AttachmentTypes.VIDEO) ? 'video/webm;codecs=vp9' : "audio/mpeg",
            lastModified: Date.now()
        });
        this.processSelectedFile(file);
    }

});
