Utils.namespace("Skilltron.model.analytics");

Skilltron.model.analytics.SkillLevelAnalytics = (function () {
    var SkillLevelAnalyticsClass = function (config) {
        config = config || {};

        this.skillId = config.skillId || 0;
        this.skillName = config.skillName || "";
        this.learnerModuleCompletionData = config.learnerModuleCompletionData || [];

        // Sorting the records in DESC order of completion percentage
        this.learnerModuleCompletionData.sort(function (item1, item2) {
            return -(item1.getCompletionPercentage() - item2.getCompletionPercentage());
        });
    };

    Utils.extend(SkillLevelAnalyticsClass.prototype, {

    });

    return SkillLevelAnalyticsClass;
})();

module.exports = Skilltron.model.analytics.SkillLevelAnalytics;