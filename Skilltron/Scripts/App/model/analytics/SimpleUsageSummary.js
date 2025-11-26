Utils.namespace("Skilltron.model.analytics");

Skilltron.model.analytics.SimpleUsageSummary = (function () {
    var SimpleUsageSummaryClass = function (config) {
        config = config || {};
        this.skillsCount = config.skillsCount || 0;
        this.skillsCompletedCount = config.skillsCompletedCount || 0;

        this.buzzPostsCount = config.buzzPostsCount || 0;
        this.buzzPostsUnreadCount = config.buzzPostsUnreadCount || 0;
    };

    Utils.extend(SimpleUsageSummaryClass.prototype, {
    });

    return SimpleUsageSummaryClass;
})();

module.exports = Skilltron.model.analytics.SimpleUsageSummary;
