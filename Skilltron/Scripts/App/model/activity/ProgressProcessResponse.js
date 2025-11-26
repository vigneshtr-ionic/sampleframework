Utils.namespace("Skilltron.model");

Skilltron.model.ProgressProcessResponse = (function () {

    var ProgressProcessResponseClass = function (config) {
        config = config || {};
        this.errorMessage = config.errorMessage || "";
        this.processToken = config.processToken || "";
        this.processStatus = config.processStatus || ProgressProcessResponseClass.processStatus.NOTSTARTED;
        this.progressedData = config.progressedData || "";
    };

    Utils.extend(ProgressProcessResponseClass.prototype, {
        isExportStatusCompleted: function () {
            return this.processStatus === ProgressProcessResponseClass.processStatus.COMPLETED;
        },
        isExportNotStarted: function () {
            return this.processStatus === ProgressProcessResponseClass.processStatus.NOTSTARTED;
        },
        isExportProcessInProgress: function () {
            return this.processStatus === ProgressProcessResponseClass.processStatus.INPROGRESS;
        },
        isExportFailed:function () {
            return this.processStatus === ProgressProcessResponseClass.processStatus.ERROR;
        }

    });

    //// ENUMs
    ProgressProcessResponseClass.processStatus = {
        NOTSTARTED: 1,
        INPROGRESS: 2,
        COMPLETED: 3,
        ERROR: 4
    };

    return ProgressProcessResponseClass;

})();

module.exports = Skilltron.model.ProgressProcessResponse;
