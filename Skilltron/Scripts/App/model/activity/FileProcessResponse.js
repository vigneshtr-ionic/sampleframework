Utils.namespace("Skilltron.model.document");

Skilltron.model.document.FileProcessResponse = (function () {

    var FileProcessResponseClass = function (config) {
        config = config || {};
        this.contextId = config.contextId || 0;
        this.contextType = config.contextType || 0;
        this.attachmentId = config.attachmentId || 0; // Will be set for Buzz posts when Context Type will be 2
        this.fileName = config.fileName || "";
        this.filePath = config.filePath || "";
        this.conversationStatus = config.conversationStatus || FileProcessResponseClass.ConversionStatus.NOT_STARTED;
        this.fileType = config.fileType;
        this.pagesConverted = config.pagesConverted || 0;
        this.noOfPages = config.noOfPages || 0;
        this.conversionToken = config.conversionToken || "";
        this.activityId = config.activityId || 0; // TODO: Check and remove this!!
        this.isConversionRequired = config.isConversionRequired === true;
        this.errorCode = config.errorCode || 0; // Error code info, indicating failure to upload/parse files

        this.convertedPagesInfo = config.convertedPagesInfo || [];
        this.actualContentPaths = config.actualContentPaths || []; // CHECK AND REMOVE THIS PROP
        this.previewContentPaths = config.previewContentPaths || []; // CHECK AND REMOVE THIS PROP
    };

    Utils.extend(FileProcessResponseClass.prototype, {
        isConversionStatusCompleted: function () {
            return this.conversationStatus === FileProcessResponseClass.ConversionStatus.COMPLETED;
        },

        isConversionNotStarted: function () {
            return this.conversationStatus === FileProcessResponseClass.ConversionStatus.NOT_STARTED;
        },

        isConversionProcessCompleted: function () {
            return this.pagesConverted === this.noOfPages && this.noOfPages !== 0 &&
                this.conversationStatus === FileProcessResponseClass.ConversionStatus.COMPLETED;
        },

        isConversionProcessInProgress: function () {
            return this.conversationStatus === FileProcessResponseClass.ConversionStatus.IN_PROGRESS;
        },

        isAnyPageConverted: function () {
            return this.pagesConverted <= this.noOfPages && this.pagesConverted > 0 && this.isConversionProcessInProgress();
        },

        getPagesConverted: function () {
            return this.pagesConverted;
        },

        getTotalPageCount: function () {
            return this.noOfPages;
        }

    });

    //// ENUMs
    FileProcessResponseClass.ConversionStatus = {
        NOT_STARTED: 1,
        IN_PROGRESS: 2,
        COMPLETED: 3,
        ERROR: 4,
        QUEUED: 5
    };

    return FileProcessResponseClass;

})();

module.exports = Skilltron.model.document.FileProcessResponse;
