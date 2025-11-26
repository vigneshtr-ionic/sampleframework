import React from "react";
import FileSelectionHelper from "../../helpers/FileSelectionHelper";
import FileSelectorView from "./FileSelectorView";
import { checkCSPForSandbox, openPdfInNewTab } from "../../helpers/CheckCSPForSandboxHelper";
import MICRO_EXPERIENCE_POST_MESSAGE_TYPE from "../../model/microExperience/MicroExperiencePostMessageType";
import MicroExperienceExternalPageView from "../../views/corporate/microExperience/MicroExperienceExternalPageView";

class FileSelector extends React.Component {
    constructor(props) {
        super(props);
        this.state = {
            localFileSelector: null,
            selectedFileName: "",
            isImageFileSelected: false,
            failedImageFiletype: "",
            viewState: FileSelectionHelper.FileSelectorView.UPLOAD_VIEW,
            selectedFileURL: "",
            selectedFileExtension: "",
            selectedFileSize: null,
            isSandboxEnabled: false,
        }
    }

    componentDidMount = () => {
        FileSelectionHelper.addFilePasteEvent(!this.props.disabled, this.captureClipboardImage);
        checkCSPForSandbox().then(sandboxEnabled => {
            this.setState({
                isSandboxEnabled: sandboxEnabled
            });
        });
    }
    
    componentWillReceiveProps = (nextProps) => {
        const { updatedImageUrl = "" } = nextProps;
        if (updatedImageUrl && updatedImageUrl !== this.props.updatedImageUrl) {
            FileSelectionHelper.urlToBase64(updatedImageUrl, this.changeViewByDefaultUrl)
        }
    }

    componentWillUnmount = () => {
        FileSelectionHelper.removeFilePasteEvent(!this.props.disabled, this.captureClipboardImage);
    }

    changeViewByDefaultUrl = (base64, fileType) => {
        const { updatedImageUrl = "", onReady } = this.props;
        const fileInfo = FileSelectionHelper.isImageFileSelected(fileType);
        const callback = () => (!fileInfo.isImage && onReady(base64));
        this.setViewAndFileUrl(FileSelectionHelper.FileSelectorView.PREVIEW, updatedImageUrl, "", fileInfo, callback)   
    }

    setViewAndFileUrl = (viewState, selectedFileURL = "", selectedFileName = "", fileInfo, callback = Utils.emptyFn) => {
        const { isImage: isImageFileSelected = false, fileExtension = "", selectedFileSize = null } = fileInfo;
        this.setState({
            viewState,
            selectedFileURL,
            selectedFileName,
            isImageFileSelected,
            selectedFileExtension: fileExtension,
            selectedFileSize
        }, () => callback());
    }

    isPastedFileTypeAllowed = (fileName = "") => {
        const extension = fileName.substring(fileName.lastIndexOf(".") + 1);
        return this.props.allowedFileTypes?.includes(extension);
    }

    captureClipboardImage = e => {
        const currentFocusedElement = document.activeElement;
        const { maxFileSize, fileSizeExceededMessage, onReady } = this.props;
        if (["INPUT", "TEXTAREA"].includes(currentFocusedElement.tagName)) {
            console.log("Ignoring clipboardevent on ImageSelector, as another element is currently active.");
            return;
        }
        const items = (e.clipboardData || e.originalEvent.clipboardData).items;
        for (var index in items) {
            const item = items[index];
            if (item.kind === "file") {
                const fileName = (e.clipboardData?.files || e.originalEvent.clipboardData?.files)[index]?.name || "";
                const file = item.getAsFile();
                if (this.isPastedFileTypeAllowed(fileName)) {
                    const maxFileSizeInByte = maxFileSize * 1024 * 1024;
                    if (maxFileSize !== null && file?.size > maxFileSizeInByte) {
                        Skilltron.app.AppHelper.showUserAlert({
                            messageText: (fileSizeExceededMessage || S.getLocaleText("imageCropperAndSelector.exceededFileSizeMessage")).format(maxFileSize)
                        });
                    } else {
                        FileSelectionHelper.processSelectedFile(file, onReady, this.setViewAndFileUrl);
                    }
                    break;
                }
            }
        }
    }

    selectFileFromLocalDisk = () => {
        const fileSelector = this.state.localFileSelector;
        FileSelectionHelper.openLocalFileSelector(fileSelector, this.props.allowedFileTypes, this.onLocalFileSelected, this.setFailedImageFileType, this.setFileSelector);
    }

    setFileSelector = fileSelector => {
        this.setState({
            localFileSelector: fileSelector
        }, () => fileSelector.openFileBrowser())
    }

    setFailedImageFileType = (fileType = "") => {
        this.setState({ failedImageFiletype: fileType })
    }

    onLocalFileSelected  = () => {
        const { maxFileSize, fileSizeExceededMessage } = this.props;
        const { localFileSelector } = this.state;
        FileSelectionHelper.fileSizeExceedMessage(localFileSelector, maxFileSize, fileSizeExceededMessage, () => {
            const file = localFileSelector?.getFile();
            FileSelectionHelper.processSelectedFile(file, this.props.onReady, this.setViewAndFileUrl);
        })
    }

    renderFailedImageAlert = () => {
        const { failedImageFiletype } = this.state;
        if (failedImageFiletype !== "") {
            return <SkilltronUI.util.LocalizedOverlay ctrCls="full-app-overlay">
                <SkilltronUI.util.CorporateUserConfirmationAlert
                    messageText={S.getLocaleText("common.isNotSupported").format(failedImageFiletype)}
                    displayNoButton={false}
                    yesButtonText={S.getLocaleText("common.okayButton")}
                    onSubmit={() => this.setFailedImageFileType()}/>
            </SkilltronUI.util.LocalizedOverlay>
        }
    }

    renderFileSelectorView = () => {
        const { label, disabled } = this.props;
        const clickHandler = disabled ? Utils.emptyFn : this.selectFileFromLocalDisk;
        const disableCls = disabled ? "disabled" : "";
        const ctrCls = `file-selector-view-ctr ${disableCls}`;
        return <FileSelectorView
            ctrCls={ctrCls}
            customLabel={label}
            onClickHandler={clickHandler}
        />
    }

    onSelectionCancelledOrError = (callback = Utils.emptyFn) => {
        this.setViewAndFileUrl(FileSelectionHelper.FileSelectorView.UPLOAD_VIEW, "", "", {}, callback);
    }

    renderFileAttachmentPreview = (fileIcon = "icon-staticfile", isFilePreviewNotSuppoted = false) => {
        return <div className="attachment-ctr">
            <div className="file-attachments-ctr">
                <div className="file-name-ctr">
                    <span className="file-icon">
                        <AppIcon iconCls={fileIcon}
                                 isNewIcon={false} />
                    </span>
                    <p className="file-name">{this.state.selectedFileName || ""}</p>
                </div>
                <AppButton buttonCls="delete-file-btn"
                           isNewIcon={true}
                           buttonIconCls="corp-trash-icon-36"
                           clickHandler={() => this.onSelectionCancelledOrError(this.props.onSelectionCancelled)}/>
            </div>
            <span className="previw-not-available">* 
                {isFilePreviewNotSuppoted 
                    ? ` ${S.getLocaleText("imageCropperAndSelector.previewNotAvailableForPdf")}`
                    : ` ${S.getLocaleText("inputControls.imageSelectorAndCropper.previewNotAvailableText")}`}
            </span>
        </div>;
    }

    renderPreviewNotAvailable = () => {
        return(
            <div className='file-selector-view-ctr disabled'>
            <p>{S.getLocaleText("common.pdfErrorMsg")}</p>
            <p>
              <a href={this.state.selectedFileURL} download>
              {S.getLocaleText("common.clickHere")}
              </a> 
              {S.getLocaleText("common.pdfDownloadMsg")}
            </p>
          </div>
        )
    }

    renderUploadedPdfFileAttachment = () => {
        const maxFileSizeInByte = 1.5 * 1024 * 1024; // Above 1.5MB PDF is not loading in the browser iframe
        if (this.state.selectedFileSize > maxFileSizeInByte) {
            return this.renderFileAttachmentPreview("icon-pdf", true)
        }
            return <div className="attachment-iframe-ctr">
                <AppButton buttonCls="delete-file-btn"
                            isNewIcon={true}
                            buttonIconCls="corp-close-icon"
                            clickHandler={() => this.onSelectionCancelledOrError(this.props.onSelectionCancelled)}/>
                {this.state.isSandboxEnabled ? 
                this.renderPreviewNotAvailable(): this.renderCertificatePreviewUsingOJTWeb()}
            </div>
    }

    renderCertificatePreviewUsingOJTWeb = () => {
        const { user, userContext } = this.props;  
        const { selectedFileURL } = this.state;
        return (
            <div className="pdf-file-selector-view-ctr">
                <MicroExperienceExternalPageView
                    user={user}
                    userContext={userContext}
                    initialPostMessageType={MICRO_EXPERIENCE_POST_MESSAGE_TYPE.PDF_PREVIEW}
                    postMessage={{pdfUrl: selectedFileURL}}
                    ctrCls='certificate-pdf-preview'
                />
            </div>
        )
    }

    renderFileAttachment = () => {
        switch (this.state.selectedFileExtension?.toLowerCase()) {
            case "pdf":
                return this.renderUploadedPdfFileAttachment();
            default:
                return this.renderFileAttachmentPreview();
        }
    }

    renderImageCropper = () => {
        const { onSelectionCancelled, onImageError } = this.props;
        return <SkilltronUI.util.ImageSelectorAndCropper
            {...this.props}
            updatedImageUrl={this.state.selectedFileURL}
            defaultImageUrl={this.state.selectedFileURL}
            imagePasteAllowed={false}
            onSelectionCancelled={() => this.onSelectionCancelledOrError(onSelectionCancelled)} 
            onImageError={() => this.onSelectionCancelledOrError(onImageError)}
        />
    }

    renderPreview = () => {
        return <div className="file-selector-preview">
            {this.state.isImageFileSelected ? this.renderImageCropper() : this.renderFileAttachment()}
        </div> 
    }

    render () {
        return <div className="file-selector-ctr">
            {(this.state.viewState === FileSelectionHelper.FileSelectorView.UPLOAD_VIEW) ? this.renderFileSelectorView() : this.renderPreview()}
            {this.renderFailedImageAlert()}
        </div>
    }
}

FileSelector.propTypes = {
    ctrCls: React.PropTypes.string,
    label: React.PropTypes.string,
    onReady: React.PropTypes.func,
    onSelectionCancelled: React.PropTypes.func,
    onImageError: React.PropTypes.func,
    disabled: React.PropTypes.bool,
    maxFileSize: React.PropTypes.number,
    fileSizeExceededMessage: React.PropTypes.string,
    allowedFileTypes: React.PropTypes.array,
    updatedImageUrl: React.PropTypes.string
}

FileSelector.defaultProps = {
    ctrCls: "",
    label: "",
    updatedImageUrl: "",
    onReady: Utils.emptyFn,
    disabled: false,
    onSelectionCancelled: Utils.emptyFn,
    onImageError: Utils.emptyFn,
    maxFileSize: null,
    fileSizeExceededMessage: "",
    allowedFileTypes: []
}

export default FileSelector;