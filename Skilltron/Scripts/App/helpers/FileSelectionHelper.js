import LocalFileSelector from "../components/inputcontrols/LocalFileSelector";

class FileSelectionHelper {

    static FileSelectorView = Object.freeze({
        UPLOAD_VIEW: 1,
        PREVIEW: 2
    })

    static isImagePasteAllowed = () => {
        return Heuristix.BrowserDetect.isChrome() || Heuristix.BrowserDetect.isFirefox();
    }

    static addFilePasteEvent = (condition, listenerFunc = Utils.emptyFn) => {
        if (condition && this.isImagePasteAllowed()) {
            window.addEventListener("paste", listenerFunc);
        }
    }

    static removeFilePasteEvent = (condition, listenerFunc = Utils.emptyFn) => {
        if (condition && this.isImagePasteAllowed()) {
            window.removeEventListener("paste", listenerFunc)
        }
    }

    static processSelectedFile = (file, propCallback = Utils.emptyFn, callbackFunc = Utils.emptyFn) => {
        this.fileToBase64(file).then(base64 => {
            const fileInfo = this.isImageFileSelected(file.type);
            fileInfo.selectedFileSize = file?.size;
            const callback = fileInfo.isImage ? Utils.emptyFn : () => propCallback(file, false);
            callbackFunc(this.FileSelectorView.PREVIEW, base64, file?.name, fileInfo, callback);
        })
    }

    static isImageFileSelected = (fileType = "") => {
        const fileExtension = fileType.substring(fileType.lastIndexOf("/") + 1)
        const isImage = fileType.indexOf("image/") === 0;
        return { isImage, fileExtension };
    }

    static openLocalFileSelector = (fileSelector, ...args) => {
        fileSelector ? fileSelector.openFileBrowser() : this.initializeLocalFileSelector(...args);
    }

    static initializeLocalFileSelector = (allowedFileTypes = [], onFileSelected = Utils.emptyFn, onSelectionFailed = Utils.emptyFn, callback = Utils.emptyFn) => {
        const fileSelector = new LocalFileSelector({
            allowedFileTypes,
            onFileSelectChange: onFileSelected,
            onFileSelectionFailed: onSelectionFailed
        });
        callback(fileSelector);
    }

    static fileSizeExceedMessage = (fileSelector, maxFileSize, fileSizeExceededMessage = "", callback = Utils.emptyFn) => {
        const fileSize = fileSelector?.getFileSize();
        const maxFileSizeInByte = maxFileSize * 1024 * 1024;
        if (maxFileSize !== null && fileSize > maxFileSizeInByte) {
            Skilltron.app.AppHelper.showUserAlert({
                messageText: (fileSizeExceededMessage || S.getLocaleText("imageCropperAndSelector.exceededFileSizeMessage")).format(maxFileSize)
            });
        } else {
            callback();
        }
    }

    static fileToBase64 = (file) => {
        return new Promise((resolve, reject) => {
            const reader = new FileReader();
            reader.readAsDataURL(file);
            reader.onload = () => resolve(reader.result);
            reader.onerror = error => reject(error);
        });
    }

    static urlToBase64 = (url, callback = Utils.emptyFn) => {
        let xhr = new XMLHttpRequest();
        xhr.responseType = "blob";
        xhr.onload = (event) => {
            var reader = new FileReader();
            reader.onloadend = () => {
                callback(reader.result, event?.target?.response?.type);
            };
            reader.readAsDataURL(xhr.response);
        };
        xhr.open('GET', url);
        xhr.send();
    }

    static showErrorMessage = (errorCode, fileName = "") => {
        const { MaliciousFile, MultipleExtension, PasswordProtectedFile } = SkilltronUI.util.ResumableJS.ErrorCodes;
        const { showUserAlert = Utils.emptyFn } = Skilltron.app.AppHelper;
        switch (errorCode) {
            case MaliciousFile:
                showUserAlert({ messageText: S.getLocaleText("fileProcessor.maliciousFileDetected").format(fileName) });
                break;
            case MultipleExtension:
                showUserAlert({ messageText: S.getLocaleText("fileProcessor.suspiciousFileDetected").format(fileName) });
                break;
            case PasswordProtectedFile:
                showUserAlert({ messageText: S.getLocaleText("fileProcessor.passwordProtectedFileDetected").format(fileName) });
                break;
            default:
                showUserAlert({ messageText: S.getLocaleText("common.genericErrorMessage") });
                break;
        }
    }

}

export default FileSelectionHelper;