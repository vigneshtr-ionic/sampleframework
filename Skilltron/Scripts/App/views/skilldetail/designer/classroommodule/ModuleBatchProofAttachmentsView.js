Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.skilldetail");
SkilltronUI.view.skilldetail.ModuleBatchProofAttachmentsView = React.createClass({
    propTypes: {
        selectedBatch: React.PropTypes.object,
        moduleData: React.PropTypes.object,
        onProofUpdate: React.PropTypes.func,
        selectedSessionId: React.PropTypes.number,
        user: React.PropTypes.object,
    },

    getDefaultProps: function () {
        return {
            selectedBatch: null,
            moduleData: null,
            onProofUpdate: Utils.emptyFn,
            selectedSessionId: null
        }
    },

    getInitialState: function () {
        return {
            fetchingAttachments: false,
            proofAttachments: [],
            showProofAttachments: false,
            isDownloading: false,
            imageToDelete: null
        }
    },

    componentDidMount: function () {
        this.getProofFiles();
    },

    render: function () {
        return <div className={"module-batch-proof-attachments"}>
            {this.renderAddProofBtn()}
            {this.renderProofAttachments()}
            {this.renderDeleteConfirmation()}
        </div>
    },

    showAttachments: function () {
        this.setState({
            showProofAttachments: true
        });
    },

    hideAttachments: function () {
        this.setState({
            showProofAttachments: false
        });
    },

    renderAddProofBtn: function () {
        if (!this.props.selectedSessionId) {
            return null;
        }
        const { proofAttachments, fetchingAttachments } = this.state;
        const hasProofs = proofAttachments.length > 0;
        const proofLabel = hasProofs
            ? S.getLocaleText("skillDetailedView.creation.addViewProofLabel")
            : S.getLocaleText("skillDetailedView.creation.addProofLabel");
        const proofClickMethod = hasProofs ? this.showAttachments : this.addPhotoEvidence;
        const countMessage = hasProofs ? proofAttachments.length > 9 ? "9+" : proofAttachments.length : "";
        const countText = hasProofs ? <div className={"change-count-span"}>{countMessage}</div> : "";
        return (<AppButton
                    uniqueId={'ADD_PROOF'}
                    buttonCls={"cta-button photo-proof-btn"}
                    buttonLabel={proofLabel}
                    disabled={fetchingAttachments || (!hasProofs && !this.hasAddProofAccess())}
                    buttonIconCls={"icon-camera"}
                    buttonIconCtrCls={"add-images-icon"}
                    isNewIcon={true}
                    clickHandler={proofClickMethod}>
                {countText}
            </AppButton>);
    },

    getProofFiles: function () {
        const { moduleData, selectedSessionId, selectedBatch } = this.props;
        this.setState({
            fetchingAttachments: true
        }, () => {
            new Heuristix.AjaxCaller({
                serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/{0}/module-batch/{1}/{2}/completion-proof-attachments"
                    .format(moduleData.moduleId, selectedBatch.batchId, selectedSessionId)),
                callType: Heuristix.AjaxCaller.MethodTypes.GET,
                callback: (data) => {
                    const responseData = JSON.parse(data);
                    this.setState({
                        proofAttachments: responseData,
                        fetchingAttachments: false
                    }, () => {
                        this.props.onProofUpdate(responseData);
                    });
                }
            }).submitRequest();
        });
    },

    renderProofAttachments: function () {
        if (!this.state.showProofAttachments) {
            return null;
        }
        return <div className={"setting-overlay proof-image-overlay"}>
            <div className="col-xs-8 advance-setting-alert user-alert">
                    <div className={"popup-heading"}>
                        <div className={"heading-text"}>
                            {S.getLocaleText("skillDetailedView.creation.proofHeadingLabel")}
                        </div>
                        <div className={"heading-close-btn"}>
                            <AppButton
                                buttonCls={"close-icon secondary-button"}
                                buttonLabel={"+"}
                                clickHandler={this.hideAttachments}/>
                        </div>
                    </div>
                    <div className={"setting-container"}>
                        <Scrollbars autoHide={true}>
                            {this.renderProofImages()}
                        </Scrollbars>
                    </div>
                    <div className={"button-container"}>
                        <AppButton
                            buttonCls={"close-icon "}
                            buttonLabel={S.getLocaleText("skillDetailedView.creation.addProofLabel")}
                            disabled={!this.hasAddProofAccess()}
                            clickHandler={this.addPhotoEvidence}/>
                            
                    </div>
                </div>
            </div>;
    },

    renderProofImages: function () {
        var proofAttachments = this.state.proofAttachments;
        var proofImages = proofAttachments.map(function (attachment, index) {
            return <div key={index} className={"proof-attachment"}>
                <div className={"image-actions"}>
                    <AppButton
                        buttonIconCls={"corp-download-icon"}
                        isNewIcon={true}
                        disabled={this.state.isDownloading}
                        buttonData={attachment}
                        clickHandler={this.downloadImage}/>
                    {this.hasAddProofAccess() &&<AppButton
                        buttonIconCls={"corp-trash-icon-36"}
                        isNewIcon={true}
                        disabled={this.state.isDownloading}
                        buttonData={attachment}
                        clickHandler={this.showDeleteConfirmation}/>}
                </div>
                <SkilltronUI.util.SlickImage
                    ctrCls={"batch-proof-attachment corp-image-holder "}
                    imageUrl={attachment.fileUrl}
                    includeDocs={true}/>
            </div>
        }, this);
        return <div className={"proof-attachments-container"}>
            {proofImages}
        </div>
    },

    downloadImage: function (e, attachment) {
        e.stopPropagation();
        var documentFileUrl = Skilltron.app.AppHelper.getServerUrl("api/fileattachment/downloadAttachment/{0}"
            .format(attachment.attachmentId));
        var me = this;
        me.setState({isDownloading: true});
        Skilltron.app.AppHelper.showLoadingMask({
            text: S.getLocaleText("common.downloading")
        });
        var downloadActivity = new Heuristix.AjaxCaller({
            serviceUrl: documentFileUrl,
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (data) {
                var fileData = [data];
                var mimeType = downloadActivity.getResponseHeader("content-type");
                var contentDepo = downloadActivity.getResponseHeader("Content-Disposition");
                var fileName = me.getFileName(contentDepo);
                Skilltron.app.SimpleFileHelper.downloadBlobAsFile(fileData, fileName, mimeType);
                me.setState({isDownloading: false});
                Skilltron.app.AppHelper.hideLoadingMask();
            }
        });

        downloadActivity.submitRequest({responseType: "arraybuffer"});
    },

    getFileName: function (data) {
        var name = "";
        if (data && data.indexOf('attachment') !== -1) {
            var filenameRegex = /filename[^;=\n]*=((['"]).*?\2|[^;\n]*)/;
            var matches = filenameRegex.exec(data);
            if (matches != null && matches[1]) {
                name = matches[1].replace(/['"]/g, '');
            }
        }
        return name;
    },

    showDeleteConfirmation: function (e, attachment) {
        this.setState({
            showDeleteConfirmation: true,
            imageToDelete: attachment
        });
    },

    hideDeleteConfirmation: function () {
        this.setState({
            showDeleteConfirmation: false
        });
    },

    renderDeleteConfirmation: function () {
        if (!this.state.showDeleteConfirmation) {
            return;
        }
        const deleteConfirmationMsg = S.getLocaleText("lessonPlanningView.lessonDetails.topicDetails.topicDeletionConfirmation")
            .format(`${S.getLocaleText("common.this"), S.getLocaleText("flashCardView.addImageButtonLabel")}`);
        return <SkilltronUI.util.LocalizedOverlay ctrCls="full-app-overlay">
            <SkilltronUI.util.CorporateUserConfirmationAlert
                messageText={deleteConfirmationMsg}
                displayNoButton={true}
                onCancel={this.hideDeleteConfirmation}
                onSubmit={()=> this.deleteImage()}>
            </SkilltronUI.util.CorporateUserConfirmationAlert>
        </SkilltronUI.util.LocalizedOverlay>
    },

    deleteImage: function () {
        var me = this;
        Skilltron.app.AppHelper.showLoadingMask({
            text: S.getLocaleText("lessonPlanningView.lessonDetails.topicCreation.deletionInProgress").format(S.getLocaleText("flashCardView.addImageButtonLabel"))
        });
        var deleteImageProcess = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/deleteBatchAttachment/{0}".format(this.state.imageToDelete.attachmentId)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (data) {
                var attachments = me.state.proofAttachments;
                var removedAttachment = attachments.findAndRemove(function (attachment) {
                    return attachment.attachmentId === me.state.imageToDelete.attachmentId;
                });
                if (removedAttachment) {
                    me.setState({
                        proofAttachments: attachments,
                        showDeleteConfirmation: false,
                        imageToDelete: null
                    }, function () {
                        me.props.onProofUpdate(attachments);
                        if (attachments.length === 0) {
                            me.setState({
                                showProofAttachments: false
                            });
                        }
                    });
                }
                Skilltron.app.AppHelper.hideLoadingMask();
            }
        });
        deleteImageProcess.submitRequest();
    },

    addPhotoEvidence: function () {
        this.allowFileSelectionForImport();
    },


    allowFileSelectionForImport: function () {
        if (!this.state.localFileSelector) {
            const allowedFileTypes = [
                ...Skilltron.model.FileProcessing.SupportedImageExtensions,
                ...Skilltron.model.FileProcessing.SupportedDocumentFileExtensions
            ];
            const localFileSelector = new Skilltron.ui.file.LocalFileSelector({
                allowedFileTypes: allowedFileTypes,
                onFileSelectChange: this.uploadAttachments,
                allowMultiSelect: true,
                onFileSelectionFailed: this.onFileSelectionFailed
            });
            this.setState({
                localFileSelector: localFileSelector
            }, function () {
                localFileSelector.openFileBrowser();
            });
        } else {
            this.state.localFileSelector.openFileBrowser();
        }
    },

    uploadAttachments: function () {
        this.setState({
            isUploading: true
        }, function () {
            Skilltron.app.AppHelper.showLoadingMask({
                text: S.getLocaleText("skillDetailedView.creation.uploadingAttachments")
            });
            var me = this;
            var attachmentFiles = [this.state.localFileSelector.getFile()];
            new Heuristix.AjaxFileUploader({
                serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/uploadSessionAttachment"),
                headers: [
                    {
                        name: "sessionId",
                        value: this.props.selectedSessionId
                    },
                    {
                        name: "isNomination",
                        value: false,
                    },
                ],
                multipleFiles: true,
                fileObj: attachmentFiles,
                callback: function (uploadResponse) {
                    Skilltron.app.AppHelper.hideLoadingMask();
                    var response = JSON.parse(JSON.parse(uploadResponse));
                    var attachments = me.state.proofAttachments;
                    response.attachments.forEach(function (attachment) {
                        attachment.isDownloadable = false;
                        attachments.push(attachment);
                    });

                    me.setState({
                        proofAttachments: attachments,
                        attachmentFiles: [],
                        isUploading: false
                    }, function () {
                        me.props.onProofUpdate(attachments);
                    });
                }
            }).submitRequest({
                errorHandler: function (status, statusText, responseText) {
                    Skilltron.app.AppHelper.hideLoadingMask();
                    var response = JSON.parse(responseText);
                    var errorMessage = Skilltron.app.ConnectivityHelper.getFileUploadErrorMessage(response);
                    me.setState({
                        attachmentFiles: [],
                        isUploading: false,
                    }, function () {
                        Skilltron.app.AppHelper.showUserAlert({messageText: errorMessage});
                    });
                }
            });
        });
    },

    onFileSelectionFailed: function (fileformat) {
        Skilltron.app.AppHelper.showUserAlert({
            messageText: S.getLocaleText("splashView.documentSelectionSplashView.invalidFileSelectionMessage").format(fileformat)
        });
    },
    //ILT Access control
    hasAddProofAccess: function () {        
        return this.props.user.canAddClassroomModules() || this.props.user.canAddClassroomBatch() || this.props.user.canDeliverClassroomModules();
    },
});