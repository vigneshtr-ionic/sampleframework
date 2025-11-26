import FileSelectionHelper from "../../../helpers/FileSelectionHelper";
import NetworkResponseCode from "../../../model/enum/NetworkResponseCode";
import getErrorMessage from "../../../errors/baseErrorCode";
import InteractiveUploadProcessView from "../interactive/InteractiveUploadProcessView";

Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.document");

SkilltronUI.view.document.FileUploadProcessor = React.createClass({
    propTypes: {
        fileContextId: React.PropTypes.number.isRequired,
        fileContextType: React.PropTypes.number.isRequired,
        fileAttachmentId: React.PropTypes.number,
        uploadProgressFraction: React.PropTypes.number,
        viewState: React.PropTypes.number,
        activityType: React.PropTypes.number,
        isInteractiveFile: React.PropTypes.bool,
        ctrCls: React.PropTypes.string,
        fileObject: React.PropTypes.object,
        fileProcessResponse: React.PropTypes.object,
        onProcessComplete: React.PropTypes.func,
        onProcessAborted: React.PropTypes.func,
        autoTriggerProcessCompleteInterval: React.PropTypes.number,
        autoTriggerProcessCompleteHandler: React.PropTypes.bool,
        shouldPromptPageSelection: React.PropTypes.bool,
        fromContentVault: React.PropTypes.bool,
        learnerId: React.PropTypes.number,
        reUpload: React.PropTypes.bool,
        onReUploadFailed: React.PropTypes.func,
        isConversionInProgress: React.PropTypes.bool,
        onGoBack: React.PropTypes.func,
        interactivePPTConversionStatus: React.PropTypes.number,
        user: React.PropTypes.object,
        onInteractivePPTConversionComplete: React.PropTypes.func,
        isReUploadFlow: React.PropTypes.bool,
        onConversationComplete: React.PropTypes.func,
    },

    getDefaultProps: function () {
        return {
            ctrCls: "",
            fileAttachmentId: 0,
            uploadProgressFraction: 0.25,
            onProcessComplete: Utils.emptyFn,
            onProcessAborted: Utils.emptyFn,
            autoTriggerProcessCompleteInterval: 3, // in seconds
            autoTriggerProcessCompleteHandler: false,
            shouldPromptPageSelection: false,
            fromContentVault: false,
            activityType: 0,
            learnerId: null,
            reUpload: false,
            onReUploadFailed: Utils.emptyFn,
            isConversionInProgress: false,
            onGoBack: Utils.emptyFn,
            interactivePPTConversionToken: "",
            onInteractivePPTConversionComplete: Utils.emptyFn,
            isReUploadFlow: false,
            onConversationComplete: Utils.emptyFn
        };
    },

    getInitialState: function () {
        return {
            viewState: this.props.viewState || 1, // 1 - Uploading, 2 - Converting, 3 - Processing complete, 4 - Upload Error, 5 - Waiting For Conv Status
            fileUploadProgress: 0, // Goes from 0 to 1
            progressPercentage: 0, // Goes from 0 to uploadProgressFraction * 100
            isCancelled: false,
            isUploadComplete: false,
            fileUploadOperation: null,
            uploadError: null,
            fileProcessResponse: this.props.fileProcessResponse || null,
            fileProgressCheckRoutine: null,
            progressBar: null,
            additionalInfo: null,
            showReUploadAlert: SkilltronUI.view.ActivityAssetReuploadHelper.ALERT_STATE.HIDE,
            canShowBackgroundUpload: this.props.isConversionInProgress
        }
    },

    componentDidMount: function () {
        const pattern = /^[a-zA-Z0-9\s\-_.]+$/;
        var fileName = this.props.fileObject.name
        if(fileName.split('.')>2 || !pattern.test(fileName)){
            Skilltron.app.AppHelper.showUserAlert({
                messageText: S.getLocaleText("fileProcessor.suspiciousFileDetected").format(fileName),
                okButtonClickHandler: () => {
                    this.setState({
                        viewState: 4,
                        uploadError:"Incorrect filename"
                    })
                }
            });
            return
        }
        if (!this.props.isConversionInProgress) {
            this.refs.fileUpload.addFile(this.props.fileObject);
            this.handleProgressBar();
        }
    },

    componentWillUnmount: function () {
        if (this.state.progressBar) {
            this.state.progressBar?.destroy();
        }
        if (this.state.fileProgressCheckRoutine) {
            clearInterval(this.state.fileProgressCheckRoutine);
        }
        Skilltron.app.AppHelper.fire("corporateflow:onFileUploadInProgress", false);
    },

    render: function () {
        if (this.state.canShowBackgroundUpload) {
            return this.renderInteractiveConversionProgress();
        }
        var buttons = [], processingInfo, resultIndicator = "", uploadControl = "";

        if (this.state.viewState === 4) {
            resultIndicator = <AppIcon ctrCls="result" iconCls="icon-wrong"/>;
            processingInfo =
                <div className="text-center processing-info">
                    {S.getLocaleText("fileProcessor.uploadFailed").format(this.state.uploadError)}
                </div>;
            buttons.push(<AppButton key={1} buttonLabel="common.retry" clickHandler={this.retryUploadOperation}/>);
        } else if (this.state.viewState === 3) {
            resultIndicator = <AppIcon ctrCls="result" iconCls="icon-correct"/>;
            processingInfo =
                <div className="text-center processing-info">
                    <u>{this.getFileName()}</u> {" {0}".format(S.getLocaleText("fileProcessor.moduleReadyToEmbed"))}
                </div>;
            if (this.props.shouldPromptPageSelection && !this.props.autoTriggerProcessCompleteHandler) {
                processingInfo =
                    <div className="text-center processing-info">
                        <u>{this.getFileName()}</u> {" {0}".format(S.getLocaleText("fileProcessor.moduleReadyToEmbed"))}
                    </div>;
                buttons.push(<AppButton key={2} buttonLabel="fileProcessor.selectPagesToEmbedButtonLabel"
                                        buttonCls="action" buttonIconCls="icon-specific"
                                        clickHandler={this.informProcessCompletion} buttonData={1}/>);
                buttons.push(<AppButton key={3} buttonLabel="fileProcessor.embedDocumentButtonLabel"
                                        buttonCls="action" buttonIconCls="icon-embed"
                                        clickHandler={this.informProcessCompletion} buttonData={2}/>);
            } else {
                var proceedButtonLabel = this.props.autoTriggerProcessCompleteHandler ? S.getLocaleText("fileProcessor.proceedViewInProgress") : S.getLocaleText("fileProcessor.proceedViewButtonLabel");
                processingInfo =
                    <div className="text-center processing-info">
                        <u>{this.getFileName()}</u>{" {0}".format(S.getLocaleText("fileProcessor.moduleReadyToEmbed"))}
                    </div>;
                buttons.push(<AppButton key={6} buttonLabel={proceedButtonLabel} buttonIconCls="icon-join"
                                        disabled={this.props.autoTriggerProcessCompleteHandler}
                                        clickHandler={this.informProcessCompletion} buttonData={0}/>);
            }
        } else {
            var text;
            if (this.state.viewState === 1) {
                text = !this.state.isCancelled ? S.getLocaleText("common.uploadInProgress") : S.getLocaleText("common.cancelInProgress");
            } else if (this.state.viewState === 2) {
                var f = this.state.fileProcessResponse;
                if (this.state.isCancelled) {
                    text = S.getLocaleText("common.cancelInProgress");
                } else if (f.isAnyPageConverted()) {
                    text = S.getLocaleText("fileProcessor.pagesProcessed").format(f.getPagesConverted(), f.getTotalPageCount(),
                        f.getTotalPageCount() === 1 ? S.getLocaleText("common.page") : S.getLocaleText("common.pages"));
                } else {
                    text = S.getLocaleText("common.processInProgress");
                }
            } else { // 3
                text = S.getLocaleText("fileProcessor.convertStatusInProgress");
            }
            var abortText = this.state.isCancelled ? S.getLocaleText("common.abortInProgress") : S.getLocaleText("common.abort");
            processingInfo = <div className="text-center processing-info">{text}</div>;
            buttons.push(<AppButton key={4} buttonLabel={abortText} clickHandler={this.abortDocumentProcessing}
                                    buttonCls="secondary-button" buttonIconCls="icon-close-delete"
                                    disabled={this.state.isCancelled || this.props.reUpload || this.state.progressPercentage > 20}/>);
        }

        return (
            <div className={this.props.ctrCls}>
                <div className="document-selector">
                    {SkilltronUI.view.ActivityAssetReuploadHelper.reUploadAlert(this.props.reUpload, this.props.activityType)}
                    {this.renderUploadProgress(resultIndicator, processingInfo)}
                    <div className="text-center document-selector-buttons-ctr">
                        {buttons}
                    </div>
                </div>
                {this.renderUploadView()}
                {(this.state.showReUploadAlert != SkilltronUI.view.ActivityAssetReuploadHelper.ALERT_STATE.HIDE)
                    && SkilltronUI.view.ActivityAssetReuploadHelper.activityStatusAlert(this.state.showReUploadAlert, this.props.onReUploadFailed, _, this.props.activityType)}
            </div>);
    },

    componentDidUpdate: function () {
        if (this.state.viewState === 4) { // Failed case
            var failedColor = "#c92434";
            this.state.progressBar?.animate(1, {
                duration: 250,
                step: function (state, circle) {
                    circle.path.setAttribute("stroke", failedColor);
                    circle.setText("");
                }
            });
        } else if (this.state.viewState === 3) { // Success
            var successColor = "#33a356";
            this.state.progressBar?.animate(1, {
                duration: 250,
                step: function (state, circle) {
                    circle.path.setAttribute("stroke", successColor);
                    circle.setText("");
                }
            });
        } else {
            this.state.progressBar?.animate(this.state.progressPercentage / 100, {
                step: function (state, circle) {
                    circle.setText("{0}%".format(circle.value() <= 0 ? 0 : (circle.value() * 100).toFixed(0)));
                }
            });
        }
    },

    handleProgressBar: function () {
        var progressBar = new ProgressBar.Circle("#file-progressbar", {
            color: "#FCB03C",
            strokeWidth: 3,
            trailWidth: 1,
            duration: 1500
        });
        this.setState({
            progressBar: progressBar
        }, function () {
            Skilltron.app.AppHelper.fire("corporateflow:onFileUploadInProgress", true);
        });
    },

    showErrorMessage: function (error) {
        FileSelectionHelper.showErrorMessage(error?.errorCode, this.getFileName())
        this.props.onProcessAborted(error);
    },

    getFileName: function () {
        return this.props.fileObject ? this.props.fileObject.name :
            (this.state.fileProcessResponse ? this.state.fileProcessResponse.fileName : "UnknownFileName");
    },

    renderUploadProgress: function (resultIndicator, processingInfo) {
        return (
            <div>
                <div className="file-progressbar-style">
                    {resultIndicator}
                    <div id="file-progressbar"></div>
                </div>
                {processingInfo}
            </div>
        )
    },

    renderInteractiveConversionProgress: function () {
        const dbPointer = this.props.user.dbPointer;
        const conversionStatus =  this.props.isReUploadFlow ? 
                                    Skilltron.model.document.FileProcessResponse.ConversionStatus.NOT_STARTED :
                                    this.props.interactivePPTConversionStatus;
        return <div className={this.props.ctrCls}>
            <div className="document-selector">
                <InteractiveUploadProcessView
                    activityId={this.props.fileContextId}
                    dbPointer={dbPointer}
                    conversionStatus={conversionStatus}
                    fileName={this.getFileName()}
                    fileProcessResponse={this.state.fileProcessResponse}
                    onComplete={this.props.onInteractivePPTConversionComplete}/>
                {this.renderActionButtons()}
            </div>
        </div>
    },

    renderActionButtons: function () {
        return (
            <div className="text-center document-selector-buttons-ctr">
                <AppButton key={5} buttonLabel={S.getLocaleText("topBar.tooltipMessagess.back")}
                           clickHandler={this.props.onGoBack}
                           buttonCls="secondary-button"
                           buttonIconCls="icon-close-delete"/>
            </div>
        )
    },

    renderVideoUploadProcessor: function () {
        return (
            <SkilltronUI.util.VideoUploadProcessor
                ref={"fileUpload"}
                onUploadProgress={this.updateUploadProgress}
                onUploadComplete={this.setFileResponseAndTrackConversation}
                onUploadError={this.showErrorMessage}
                contextId={this.props.fileContextId}
                attachmentId={this.props.fileAttachmentId}
                contextType={this.props.fileContextType}/>
        )
    },

    renderResumableJsUploadView: function () {
        const {DIGITAL_WHITEBOARD} = Skilltron.model.Activity.ActivityTypes;
        return (
            <SkilltronUI.util.ResumableJS
                ref={"fileUpload"}
                onUploadProgress={this.updateUploadProgress}
                onUploadComplete={this.setFileResponseAndTrackConversation}
                onUploadError={this.showErrorMessage}
                additionalInfo={this.state.additionalInfo}
                contextId={this.props.fileContextId}
                attachmentId={this.props.fileAttachmentId}
                contextType={this.props.fileContextType}
                activityType={this.props.activityType}
                isInteractiveFile={this.props.isInteractiveFile}
                learnerId={this.props.learnerId}
                onInvalidFileError={this.onReUploadFailed}
                reUpload={this.props.reUpload && (this.props.activityType === DIGITAL_WHITEBOARD)}/>
        )
    },

    renderUploadView: function () {
        const {VIDEO} = Skilltron.model.Activity.ActivityTypes;
        const {SupportedAudioFileExtensions} = Skilltron.model.FileProcessing;
        const isAudio = SupportedAudioFileExtensions.some((ext) => !!this.props.fileObject?.name?.endsWith(`.${ext}`));

        if (this.props.activityType === VIDEO && !isAudio) {
            return this.renderVideoUploadProcessor();
        }

        return this.renderResumableJsUploadView();
    },

    goBackToActivityListing: function () {
        // TODO: Run in Background to be implemented for K12 & Corporate
    },

    updateUploadProgress: function (percentage) {
        if (this.state.isCancelled) { // FIXME: This does not seem to be getting hit even after clicking Abort?!!
            return;
        }

        // console.log("in updateUploadProgress");
        //  if (e.lengthComputable) {
        // var assessedProgress = Math.round(e.loaded * this.props.uploadProgressFraction * 100 / e.total);
        var displayPercentage = percentage * this.props.uploadProgressFraction;
        this.setState({
            viewState: 1,
            // fileUploadProgress: (e.loaded / e.total),
            progressPercentage: displayPercentage
        });
        //  }
    },

    signalUploadError: function (error) {
        this.setState({
            viewState: 4,
            uploadError: error
        });
    },

    retryUploadOperation: function () {
        var me = this;
        this.setState({
            viewState: 1,
            uploadError: null
        }, function () {
            if (me.state.fileUploadOperation) {
                me.state.fileUploadOperation.submitRequest();
            }
        });
    },

    checkAndTrackConversion: function (fileProcessResponse) {
        var me = this;
        if (fileProcessResponse.isConversionStatusCompleted() || !fileProcessResponse.isConversionRequired) { // If file DOES NOT need conversion upon upload
            this.setState({
                viewState: 3,
                fileProcessResponse: fileProcessResponse,
                progressPercentage: 100
            }, function () {
                if (me.props.autoTriggerProcessCompleteHandler) {
                    setTimeout(function () {
                        // me.signalProcessCompletion();
                        // alert("me.informProcessCompletion()");
                        me.informProcessCompletion({}, 0); // Programmatically trigger this with {} as an empty event
                    }, me.props.autoTriggerProcessCompleteInterval * 1000);
                }
            });
        } else {
            // Initialize a routine to check for fileprogress every 2 seconds
            var fileProgressCheckRoutine = setTimeout(this.checkFileProgress, 2000);
            this.setState({
                viewState: 2,
                fileProcessResponse: fileProcessResponse,
                fileProgressCheckRoutine: fileProgressCheckRoutine,
                progressPercentage: this.props.uploadProgressFraction * 100
            });
        }
    },

    setFileResponseAndTrackConversation: function (response) {
        const fileExtension = Skilltron.app.SimpleFileHelper.getFileExtensionFromFileUrl(response.fileName);
        const isZipFile = fileExtension === "zip";
        const isInteractiveActivity = this.props.activityType === Skilltron.model.Activity.ActivityTypes.INTERACTIVE;
        const isInteractivePPT = isInteractiveActivity && !isZipFile
        const fileProcessResponse = new Skilltron.model.document.FileProcessResponse(response);
        if (isInteractivePPT) {
            this.updateConversionStatus(fileProcessResponse);
        } else {
            this.checkAndTrackConversion(fileProcessResponse);
        }
    },

    checkFileProgress: function () {
        if (this.state.isCancelled) {
            return;
        }

        var conversionStatusRequest = this.state.fileProcessResponse, me = this;
        conversionStatusRequest.onConversationComplete = "api/webhook/completeUploadConversation"
        var getConversionStatusOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getFileUploadApiUrl("api/fileupload/getStatus"),
            parameterString: JSON.stringify(conversionStatusRequest),
            callback: function (fileResponseMessage) {
                if (me.state.isCancelled) {
                    return;
                }


                var fileResponse = new Skilltron.model.document.FileProcessResponse(JSON.parse(fileResponseMessage));
                if (fileResponse.isConversionNotStarted()) {
                    var fileProgressCheckRoutine = setTimeout(me.checkFileProgress, 2000);
                    me.setState({
                        viewState: 5, // Setting state as Processing complete
                        fileProcessResponse: fileResponse,
                        fileProgressCheckRoutine: fileProgressCheckRoutine,
                        progressPercentage: me.props.uploadProgressFraction * 100
                    });
                } else if (fileResponse.isConversionProcessInProgress()) {
                    var fileProgressCheckRoutine = setTimeout(me.checkFileProgress, 2000);
                    var uf = me.props.uploadProgressFraction;
                    var displayPercentage = Math.floor(
                        (fileResponse.getPagesConverted() * (1 - uf) * 100 / fileResponse.getTotalPageCount()) + (uf * 100)
                    );
                    me.setState({
                        viewState: 2,
                        fileProcessResponse: fileResponse,
                        fileProgressCheckRoutine: fileProgressCheckRoutine,
                        progressPercentage: displayPercentage
                    });
                } else if (fileResponse.isConversionProcessCompleted()) {
                    me.setState({
                        viewState: 3, // Setting state as Processing complete
                        fileProcessResponse: fileResponse
                    }, function () {
                        if (me.props.autoTriggerProcessCompleteHandler) {
                            setTimeout(function () {
                                me.informProcessCompletion({}, 0); // Programmatically trigger this with {} as an empty event
                            }, me.props.autoTriggerProcessCompleteInterval * 1000);
                        }
                    });
                } else {
                    // This case should not be reachable
                }
            }
        });
        getConversionStatusOperation.headers = [{
            name: "Access-Token",
            value: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken")
        }];
        getConversionStatusOperation.submitRequest({
            errorHandler: function (status, statusText, responseText) {
                me.showFileUploadError(status, responseText)
            }
        });
    },

    updateConversionStatus: function (fileProcessResponse) {
        const me = this;
        const {fileContextId} = this.props
        const conversionStatusRequest = {
            activityType: Skilltron.model.Activity.ActivityTypes.INTERACTIVE,
            conversionStatus: Skilltron.model.document.FileProcessResponse.ConversionStatus.QUEUED,
            manifestUrl: ""
        }
        new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getModularMonolithApiUrl(`v1/api/activities/${fileContextId}/conversionStatus`),
            headers: [{name: "Access-Token", value: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken")}],
            callType: Heuristix.AjaxCaller.MethodTypes.PATCH,
            parameterString: JSON.stringify(conversionStatusRequest),
            callback: function () {
                me.setState({
                    viewState: 2,
                    canShowBackgroundUpload: true,
                    fileProcessResponse: fileProcessResponse
                }, () => {
                    Skilltron.app.AppHelper.fire("corporateflow:refreshModuleActivities");
                    Skilltron.app.AppHelper.fire("corporateflow:onFileUploadInProgress", false);
                })
                me.props.onConversationComplete();
            }
        }).submitRequest();
    },

    signalProcessCompletion: function () {
        this.setState({
            viewState: 3
        })
    },

    abortDocumentProcessing: function () {
        var me = this;
        this.setState({
            isCancelled: true
        }, function () {
            if (me.state.viewState === 1) { // If currently in Uploading State
                if (me.state.fileUploadProgress < 1) { // If still uploading file content
                    if (me.refs.fileUpload) {
                        me.refs.fileUpload.cancel();
                    }
                    setTimeout(function () { // Calling onProcessAborted after 1.5s for UI smoothness
                        me.props.onProcessAborted();
                    }, 1500);
                } else {
                    // Means that upload of file content is complete and server-operation has begun
                    // Handled this case with check for isCancelled being true in fileUploadOperation's callback
                }
            } else if (me.state.viewState === 2) {
                clearInterval(me.state.fileProgressCheckRoutine);
                me.proceedToAbortFileOperationOnServer(me.state.fileProcessResponse);
            }
        });
    },

    proceedToAbortFileOperationOnServer: function (fileProcessResponse) {
        this.refs.fileUpload.abortFileUpload(this.props.onProcessAborted, fileProcessResponse.conversionToken)
    },

    informProcessCompletion: function (e, completionMode) {
        var processedFileConfig = {
            contextId: this.state.fileProcessResponse.contextId,
            contextType: this.state.fileProcessResponse.contextType,
            attachmentId: this.state.fileProcessResponse.attachmentId,
            fileName: this.state.fileProcessResponse.fileName,
            extension: Skilltron.app.SimpleFileHelper.getFileExtensionFromFileUrl(this.state.fileProcessResponse.fileName),
            convertedPagesInfo: this.state.fileProcessResponse.convertedPagesInfo,
            errorCode: this.state.fileProcessResponse.errorCode || 0
        };

        this.props.onProcessComplete(completionMode, processedFileConfig);
    },

    onReUploadFailed() {
        this.setState({
            showReUploadAlert: SkilltronUI.view.ActivityAssetReuploadHelper.ALERT_STATE.FAIL
        })
    },

    showFileUploadError(statusCode, response) {
        var me = this;
        const errorMessage = me.getErrorMessage(statusCode, response);
        if (me.state.fileUploadProgress < 1) { // If still uploading file content
            if (me.refs.fileUpload) {
                me.refs.fileUpload.cancel();
            }
        }
        Skilltron.app.AppHelper.showUserAlert({
            messageText: errorMessage,
            okButtonClickHandler: () => {
                me.props.onProcessAborted();
            }
        });
    },

    getErrorMessage(statusCode, response) {
        let errorMessage = "";
        if (statusCode === NetworkResponseCode.BAD_REQUEST) {
            const errorResponse = response ? JSON.parse(response) : null;
            errorMessage = getErrorMessage(errorResponse?.errorCode) || errorResponse?.message;
        } else {
            errorMessage = S.getLocaleText("common.genericErrorMessage")
        }
        return errorMessage
    }

});
