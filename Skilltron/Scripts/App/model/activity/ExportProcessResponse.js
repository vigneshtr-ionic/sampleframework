Utils.namespace("Skilltron.model");

Skilltron.model.ExportProcessResponse = (function () {

    var ExportProcessResponseClass = function (config) {
        config = config || {};
        this.fileUrl =  config.fileUrl || "";
        this.errorMessage = config.errorMessage || "";
        this.exportToken = config.exportToken || "";
        this.exportStatus = config.exportStatus || ExportProcessResponseClass.ConversionStatus.NOTSTARTED;
    };

    Utils.extend(ExportProcessResponseClass.prototype, {
        isExportStatusCompleted: function () {
            return this.conversationStatus === ExportProcessResponseClass.ConversionStatus.COMPLETED;
        },
        isExportNotStarted: function () {
            return this.conversationStatus === ExportProcessResponseClass.ConversionStatus.NOTSTARTED;
        },
        isExportProcessInProgress: function () {
            return this.conversationStatus === ExportProcessResponseClass.ConversionStatus.INPROGRESS;
        },
        isExportFailed:function () {
            return this.conversationStatus === ExportProcessResponseClass.ConversionStatus.ERROR;
        }

    });

    //// ENUMs
    ExportProcessResponseClass.ConversionStatus = {
        NOTSTARTED: 1,
        INPROGRESS: 2,
        COMPLETED: 3,
        ERROR: 4,
    };

    return ExportProcessResponseClass;

})();

module.exports = Skilltron.model.ExportProcessResponse;
