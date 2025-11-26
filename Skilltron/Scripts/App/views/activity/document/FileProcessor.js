Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.document");
//TODO: This file can be removed
SkilltronUI.view.document.FileProcessor = React.createClass({
    propTypes: {
        fileContextId: React.PropTypes.number.isRequired,
        fileContextType: React.PropTypes.number.isRequired,
        fileAttachmentId: React.PropTypes.number,
        uploadProgressFraction: React.PropTypes.number,
        viewState: React.PropTypes.number,
        ctrCls: React.PropTypes.string,
        fileObject: React.PropTypes.object,
        fileProcessResponse: React.PropTypes.object,
        onProcessComplete: React.PropTypes.func,
        onProcessAborted: React.PropTypes.func,
        autoTriggerProcessCompleteInterval: React.PropTypes.number,
        autoTriggerProcessCompleteHandler: React.PropTypes.bool,
        shouldPromptPageSelection: React.PropTypes.bool,
        fromContentVault: React.PropTypes.bool
    },

    _isMounted: false, // http://facebook.github.io/react/blog/2015/12/16/ismounted-antipattern.html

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
            fromContentVault: false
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
            progressBar: null
        }
    },

    componentDidMount: function () {
        var me = this;

        var headers = [
            {name: "contextId", value: this.props.fileContextId},
            {name: "contextType", value: this.props.fileContextType},
            {name: "attachmentId", value: this.props.fileAttachmentId}//,
            //{name: "fileName", value: this.getFileName()}
        ];
        var serviceUrl = !this.props.fromContentVault ? Skilltron.app.AppHelper.getServerUrl("api/documentParser/Upload") : Skilltron.app.AppHelper.getServerUrl("api/documentParser/UploadFromContentVault");
        if (this.props.fromContentVault) {
            headers.push({name: "contextFile", value: this.props.fileObject.contentUrl});
        }
        var fileUploadOperation = new Heuristix.AjaxFileUploader({
            serviceUrl: serviceUrl,
            headers: headers,
            fileObj: this.props.fileObject,
            callback: function (uploadResponse) {
                var result = (uploadResponse.target) ? uploadResponse.target.responseText : uploadResponse;
                var parsedResult = JSON.parse(result); // parsedResult contains "message" property that is a stringified FileResponse
                if (parsedResult.exceptionMessage && parsedResult.exceptionMessage.toLowerCase() == "file is suspected as it has multiple extensions") {
                    Skilltron.app.AppHelper.showUserAlert({ messageText: S.getLocaleText("fileProcessor.suspiciousFileDetected").format(me.getFileName()) });
                    me.props.onProcessAborted();
                }
                if(parsedResult.exceptionMessage && parsedResult.exceptionMessage.toLowerCase() == "malicious file found"){
                    Skilltron.app.AppHelper.showUserAlert({messageText: S.getLocaleText("fileProcessor.maliciousFileDetected").format(me.getFileName())});
                    me.props.onProcessAborted();
                }
                var fileResponse = JSON.parse(parsedResult.message),
                    fileProcessResponse = new Skilltron.model.document.FileProcessResponse(fileResponse)

                if (me.state.isCancelled) { // If the Upload operation was interrupted, the proceed to abort
                    me.proceedToAbortFileOperationOnServer(fileProcessResponse);
                } else {
                    me.checkAndTrackConversion(fileProcessResponse);
                }
            }
        });
        fileUploadOperation.xmlHttp.upload.addEventListener("progress", this.updateUploadProgress, false);
        fileUploadOperation.xmlHttp.addEventListener("error", this.signalUploadError, false);

        var progressBar = new ProgressBar.Circle("#file-progressbar", {
            color: "#FCB03C",
            strokeWidth: 3,
            trailWidth: 1,
            duration: 1500
        });

        this._isMounted = true;

        this.setState({
            fileUploadOperation: fileUploadOperation,
            progressBar: progressBar
        }, function () {
            if (me.state.viewState === 1) {
                fileUploadOperation.submitRequest({
                    errorHandler: function (status, statusText, responseText) {
                        var response = JSON.parse(responseText);
                        var errorMessage = (response.error) ? response.error : S.getLocaleText("common.genericErrorMessage");
                        Skilltron.app.AppHelper.showUserAlert({messageText: errorMessage});
                        me.props.onProcessAborted();
                    }
                });
            } else if (me.state.viewState === 2 && me.state.fileProcessResponse) {
                me.checkAndTrackConversion(me.state.fileProcessResponse)
            }
        });
    },

    componentWillUnmount: function () {
        this._isMounted = false;
        if (this.state.progressBar) {
            this.state.progressBar.destroy();
        }
        if (this.state.fileProgressCheckRoutine) {
            clearInterval(this.state.fileProgressCheckRoutine);
        }
    },

    render: function () {
        var buttons = [], processingInfo, resultIndicator = "";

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
            if (this.props.shouldPromptPageSelection) {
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
                                    disabled={this.state.isCancelled}/>);
            buttons.push(<AppButton key={5} buttonLabel={S.getLocaleText("fileProcessor.runInBackground")}
                                    clickHandler={this.goBackToActivityListing}
                                    buttonIconCls="icon-run-in-bg"
                                    disabled={this.state.viewState === 1 || this.state.isCancelled}/>);
        }

        return (
            <div className={this.props.ctrCls}>
                <div className="document-selector">
                    <div className="file-progressbar-style">
                        {resultIndicator}
                        <div id="file-progressbar"></div>
                    </div>
                    {processingInfo}
                    <div className="text-center document-selector-buttons-ctr">
                        {buttons}
                    </div>
                </div>
            </div>);
    },

    componentDidUpdate: function () {
        if (this.state.viewState === 4) { // Failed case
            var failedColor = "#c92434";
            this.state.progressBar.animate(1, {
                duration: 250,
                step: function (state, circle) {
                    circle.path.setAttribute("stroke", failedColor);
                    circle.setText("");
                }
            });
        } else if (this.state.viewState === 3) { // Success
            var successColor = "#33a356";
            this.state.progressBar.animate(1, {
                duration: 250,
                step: function (state, circle) {
                    circle.path.setAttribute("stroke", successColor);
                    circle.setText("");
                }
            });
        } else {
            this.state.progressBar.animate(this.state.progressPercentage / 100, {
                step: function (state, circle) {
                    circle.setText("{0}%".format(circle.value() <= 0 ? 0 : (circle.value() * 100).toFixed(0)));
                }
            });
        }
    },

    getFileName: function () {
        return this.props.fileObject ? this.props.fileObject.name :
            (this.state.fileProcessResponse ? this.state.fileProcessResponse.fileName : "UnknownFileName");
    },

    goBackToActivityListing: function () {
        // TODO: Run in Background to be implemented for K12 & Corporate
    },

    updateUploadProgress: function (e) {
        if (this.state.isCancelled) { // FIXME: This does not seem to be getting hit even after clicking Abort?!!
            return;
        }

        // console.log("in updateUploadProgress");
        if (e.lengthComputable) {
            var assessedProgress = Math.round(e.loaded * this.props.uploadProgressFraction * 100 / e.total);
            var displayPercentage = Math.min(assessedProgress, this.props.uploadProgressFraction * 100);
            this.setState({
                viewState: 1,
                fileUploadProgress: (e.loaded / e.total),
                progressPercentage: displayPercentage
            });
        }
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
        if (fileProcessResponse.isConversionStatusCompleted()) { // If file DOES NOT need conversion upon upload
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
            }, function () {
                //me.checkFileProgress(); // Make a checkFileProgress rightaway
            });
        }
    },

    checkFileProgress: function () {
        if (this.state.isCancelled || !this._isMounted) {
            return;
        }

        var conversionStatusRequest = this.state.fileProcessResponse, me = this;
        var getConversionStatusOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/documentParser/getStatus"),
            parameterString: JSON.stringify(conversionStatusRequest),
            callback: function (fileResponseMessage) {
                if (me.state.isCancelled || !me._isMounted) {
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
        getConversionStatusOperation.submitRequest();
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
                    if (me.state.fileUploadOperation) {
                        me.state.fileUploadOperation.xmlHttp.abort();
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
        var me = this;
        var abortFileProcessingOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/documentParser/abortFileProcessingOperation"),
            parameterString: JSON.stringify(fileProcessResponse),
            callback: function (data) {
                var result = JSON.parse(data);
                console.log("abortFileProcessingOperation completed with result: " + result);
                me.props.onProcessAborted();
            }
        });
        abortFileProcessingOperation.submitRequest();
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
    }

});
