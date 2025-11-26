Utils.namespace("Skilltron.model");

Skilltron.model.BuzzPostItemAttachment = (function () {
    var BuzzPostItemAttachmentClass = function (config) {
        config = config || {};

        this.attachmentId = config.attachmentId || 0;
        this.fileUrl = config.fileUrl || "";
        this.fileExtension = config.fileExtension || "";
        this.attachmentMetaData = config.attachmentMetaData || "";
        this.convertedPagesInfo = config.convertedPagesInfo || [];
        this.isDownloadable = config.isDownloadable || false;
        this.attachmentType = config.attachmentType || 1;
        this.mediaType = config.mediaType || 1;
    };

    Utils.extend(BuzzPostItemAttachmentClass.prototype, {
        isNew: function () {
            return !this.fileUrl && !this.attachmentMetaData;
        },

        setAttachmentId: function (attachmentId) {
            this.attachmentId = attachmentId;
        },

        setFileUrl: function (fileUrl) {
            this.fileUrl = fileUrl;
            if (this.fileUrl) {
                this.fileExtension = this.fileUrl.substring(this.fileUrl.lastIndexOf(".") + 1);
            }
        },

        setConvertedPagesInfo: function (convertedPagesInfo) {
            this.convertedPagesInfo = convertedPagesInfo;
        },

        isPreviewable: function (dontConsiderDocs) {
            var previewableTypes = [].concat(
                dontConsiderDocs === true ? [] : Skilltron.model.FileProcessing.SupportedDocumentFileExtensions,
                Skilltron.model.FileProcessing.SupportedVideoFileExtensions,
                Skilltron.model.FileProcessing.SupportedImageExtensions
            );
            var result = previewableTypes.contains(this.fileExtension);
            return result;
        },

        getDirectFileUrl: function () {
            return this.fileUrl;
        },

        isPasswordProtected: function () {
            var result = false;
            if (Skilltron.app.SimpleFileHelper.isDocumentType(this.fileExtension)) {
                result = this.convertedPagesInfo.length === 1 &&
                    this.convertedPagesInfo[0].pageUrl.indexOf(this.fileUrl) !== -1;
            }
            return result;
        },

        prepForReUpload: function () {
            this.fileUrl = "";
            this.attachmentMetaData = "";
            this.convertedPagesInfo = null;
        },

        isDocument: function () {
            return Skilltron.model.FileProcessing.SupportedDocumentFileExtensions.contains(this.fileExtension.toLowerCase());
        },
        isVideo: function () {
            return Skilltron.model.FileProcessing.SupportedVideoFileExtensions.contains(this.fileExtension.toLowerCase());
        },
        isImage: function () {
            return Skilltron.model.FileProcessing.SupportedImageExtensions.contains(this.fileExtension.toLowerCase());
        }
    });

    return BuzzPostItemAttachmentClass;

})();

module.exports = Skilltron.model.BuzzPostItemAttachment;