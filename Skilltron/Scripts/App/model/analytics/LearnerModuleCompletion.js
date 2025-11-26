Utils.namespace("Skilltron.model.analytics");

Skilltron.model.analytics.LearnerModuleCompletion = (function () {
    var LearnerModuleCompletionClass = function (completionRecord) {
        completionRecord = completionRecord || {};

        this.userId = completionRecord.userId || 0;
        this.firstName = completionRecord.firstName || "";
        this.lastName = completionRecord.lastName || "";
        this.completedModules = completionRecord.completedModules || 0;
        this.totalModules = completionRecord.totalModules || 0;
    };

    Utils.extend(LearnerModuleCompletionClass.prototype, {
        getCompletionPercentage: function () {
            return this.totalModules > 0 ? Math.floor(100 * this.completedModules / this.totalModules) : 0;
        }
    });

    return LearnerModuleCompletionClass;
})();

module.exports = Skilltron.model.analytics.LearnerModuleCompletion;