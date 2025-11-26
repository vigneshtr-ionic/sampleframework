/**
 * Created by ragu on 03-04-2017.
 */
Utils.namespace("Skilltron.model");

Skilltron.model.FileAttachment = (function () {
    var FileAttachmentClass = function (config) {
        config = config || {};

        this.attachmentId = config.attachmentId || 0;
        this.fileUrl = config.fileUrl || "";
        this.fileExtension = config.fileExtension || "";
        this.attachmentMetaData = config.attachmentMetaData || "";
        this.attachmentContextType = config.attachmentContextType;
        this.convertedPagesInfo = config.convertedPagesInfo || [];
        this.isDownloadable = config.isDownloadable || false;
        this.attachmentType = config.attachmentType || FileAttachmentClass.AttachmentTypes.FILE;
        this.mediaType = config.mediaType || 1;
        //Bytes
        this.fileSize = config.fileSize || 0;
        this.isNewFile = config.isNewFile === true;
        this.file = config.file;
        this.uploadedBy = config.uploadedBy;
    };

    Utils.extend(FileAttachmentClass.prototype, {
        isNew: function () {
            return !this.fileUrl && !this.attachmentMetaData;
        },

        setAttachmentId: function (attachmentId) {
            this.attachmentId = attachmentId;
        },

        setFileUrl: function (fileUrl) {
            this.fileUrl = fileUrl;
            if (this.fileUrl) {
                this.fileExtension = Skilltron.app.SimpleFileHelper.getFileExtensionFromFileUrl(this.fileUrl);
            }
        },

        setConvertedPagesInfo: function (convertedPagesInfo) {
            this.convertedPagesInfo = convertedPagesInfo;
        },

        isPreviewable: function (considerImageInPlaceOfDocTypes) {
            var previewableTypes = [].concat(
                considerImageInPlaceOfDocTypes === true ?
                    Skilltron.model.FileProcessing.SupportedImageExtensions : Skilltron.model.FileProcessing.SupportedDocumentFileExtensions,
                Skilltron.model.FileProcessing.SupportedVideoFileExtensions
            );
            var result = previewableTypes.contains(this.fileExtension.toLowerCase());
            return result;
        },

        isImage: function () {
            var result = Skilltron.model.FileProcessing.SupportedImageExtensions.contains(this.fileExtension.toLowerCase());
            return result;
        },

        isVideo: function () {
            var result = Skilltron.model.FileProcessing.SupportedVideoFileExtensions.contains(this.fileExtension.toLowerCase());
            return result;
        },

        getDirectFileUrl: function () {
            return this.fileUrl;
        },

        getFileSizeInMb: function () {
            return (this.fileSize / (1024 * 1024)).toFixed(2);
        },

        isPasswordProtected: function () {
            var result = false;
            if (Skilltron.app.SimpleFileHelper.isDocumentType(this.fileExtension)) {
                result = this.convertedPagesInfo.length === 1 &&
                    this.convertedPagesInfo[0].pageUrl.indexOf(this.fileUrl) !== -1;
            }
            return result;
        },

        isBuzzCommentAttachment: function () {
            return this.attachmentContextType === FileAttachmentClass.ContextTypes.BUZZ_COMMENT_ATTACHMENT;
        }
    });


    FileAttachmentClass.ContextTypes = {
        ACTIVITY: 1,
        BUZZ: 2,
        ASSIGNMENT_QUESTION: 3,
        ASSIGNMENT_QUESTION_RESPONSE: 4,
        BUZZ_COMMENT_ATTACHMENT: 5,
        ASSIGNMENT_ATTACHMENT: 6,
        BATCH_ATTACHMENT: 7,
        MODULE_ATTACHMENT: 8
    };

    FileAttachmentClass.AttachmentTypes = {
        FILE: 1,
        AUDIO: 2,
        VIDEO: 3
    };

    FileAttachmentClass.MediaTypes = {
        VIDEO: 1,
        AUDIO: 2,
        FILE: 3
    };

     FileAttachmentClass.UploadType = {
        UserProfile: 1,
        Assignment: 2,
        Buzz: 3,
        Activity: 4,
        Flash: 5,
        Import: 6 //xlsx file only
    };

    return FileAttachmentClass;

})();

module.exports = Skilltron.model.FileAttachment;