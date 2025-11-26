Utils.namespace("Skilltron.model.document");

Skilltron.model.document.DocumentActivity = (function () {

    var DocumentActivityClass = function (config) {
        config = config || {};
        this.activityId = config.activityId || 0;
        this.activityName = config.activityName || "";
        this.convertedPagesInfo = config.convertedPagesInfo;
        this.isDownloadable = config.isDownloadable === true;
        this.isEmbedded = config.isEmbedded || false;
        this.isPublished = config.isPublished || false;
        this.isPersonalized = config.isPersonalized || false; // Would apply only for Edu workflow

        this.isMandatory = config.isMandatory !== false;
        this.extension = config.extension || "";
        this.usageAnalytics = this.parseAnalytics(config.usageAnalytics || []);
        this.isComplete = config.isComplete === true; // Learner property
        this.isValid = config.isValid;
        this.selectedPages = config.selectedPages || [];
        this.cumulativeTimeSpent = config.cumulativeTimeSpent || 0;
    };

    Utils.extend(DocumentActivityClass.prototype, {
        parseAnalytics: function (analyticsData) {
            var usageAnalytics = [];
            analyticsData.forEach(function (data) {
                if (data && data.length > 0) {
                    usageAnalytics.push(JSON.parse(data));
                } else {
                    console.warn("Encountered an empty analytics usage entry for document activityId = {0}. Ignoring."
                        .format(this.activityId));
                }
            });
            return usageAnalytics;
        }
    });

    return DocumentActivityClass;

})();

module.exports = Skilltron.model.document.DocumentActivity;
