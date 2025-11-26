Utils.namespace("Skilltron.model");

Skilltron.model.PlatformModuleConfiguration = (function () {
    var PlatformModuleConfigurationClass = function (config) {
        config = config || {};

        this.selfpacedModuleConfig = config.selfpacedModuleConfig || {};
        this.liveModuleConfig = config.liveModuleConfig || {};
        this.classroomModuleConfig = config.classroomModuleConfig || {};
        this.moocModuleConfig = config.moocModuleConfig || {};
        this.artifactModuleConfig = config.artifactModuleConfig || {};
    };

    Utils.extend(PlatformModuleConfigurationClass.prototype, {
        isClassroomApprovalNeeded: function (cost) {
            var rules = this.classroomModuleConfig.approvalRules || [];
            for (var i = 0; i < rules.length; i++) {
                var rule = rules[i];
                if (rule.minThreshold <= cost && cost <= rule.maxThreshold && rule.approvalManagerTypes.length > 0) {
                    // if cost is in the range for rule and if approval is needed for rule
                    return true;
                }
            }
            return false;
        },

        toEnableSessionsForBatches: function () {
            return this.classroomModuleConfig.enableSessionsForBatches === true;
        },

        toEnableTrainingType: function () {
            return this.classroomModuleConfig.externalTrainingEnabled === true;
        },

        toEnableMultiBatchesImport: function () {
            return this.classroomModuleConfig.enableMultiBatchesImport === true;
        },

        toEnableMultiBatchSupportForLearners: function () {
            return this.classroomModuleConfig.multiBatchSupportForLearners === true;
        },

        isArtifactModuleEnabled: function () {
            return this.artifactModuleConfig.enabled === true;
        },

        isArtifactCommentsEnabled: function () {
            return this.artifactModuleConfig.enableComments === true;
        },

        isAllSessionAttendanceTobeConsideredForCompletion: function () {
            return this.classroomModuleConfig.considerAllSessionAttendanceForBatchCompletion === true;
        },

        isLiveEnabled: function () {
            return this.liveModuleConfig.enabled === true;
        },

        isGameinarAVDisabled: function () {
          return this.liveModuleConfig.disableGameinarAV === true;
        },

        isTrainerModuleCompletionMarkingEnabled: function () {
            return this.selfpacedModuleConfig.trainerCanMarkCompletion === true;
        },

        isTrainerMoocCompletionMarkingEnabled: function () {
            return this.moocModuleConfig.trainerCanMarkCompletion === true;
        },

        isAutoResetAllowed: function() {
            return this.selfpacedModuleConfig.allowAutoReset === true;
        },

        isBulkCreateAllowed: function() {
            return this.classroomModuleConfig?.bulkCreateAllowed === true;
        },

        isBulkCreateFeatureBeta: function() {
            return this.classroomModuleConfig?.bulkCreateFeatureBeta === true;
        },

        isInteractivePPTFeatureBeta: function () {
            return this.selfpacedModuleConfig?.isInteractivePPTFeatureBeta === true;
        },

        getAllowedVersionCount: function() {
            return this.selfpacedModuleConfig?.versionConfig?.allowedVersionCount || 0
        },

        getVersionConfig: function() {
            return this.selfpacedModuleConfig?.versionConfig || {}
        },

        isNewTimeSpentFrameworkEnabled() {
            return this.artifactModuleConfig?.isNewTimeSpentFrameworkEnabled === true;
        },

        getYoutubePlayerThreshold: function() {
            const threshold = this.selfpacedModuleConfig?.youtubePlayerThreshold || 75;
            return Math.min(Math.abs(Number(threshold)), 100);
        },

        getInteractiveTabSwitchThreshold: function() {
            const threshold = this.selfpacedModuleConfig?.interactiveTabSwitchThresholdSec || 0;
            return Math.abs(Number(threshold));
        },

        isContentAuthoringEnabled(){
            return this.selfpacedModuleConfig?.allowContentAuthoring === true;
        },

        isEasyGeneratorEnabled() {
            return this.selfpacedModuleConfig?.allowEasyGenerator === true;
        },

        isAutoBatchNameRuleEnabled() {
            const autoBatchNameRule = this.classroomModuleConfig?.autoBatchNameRule;
            return Boolean(autoBatchNameRule?.trim());
        },

        isSessionUtilizationEnabled() {
            return this.classroomModuleConfig?.sessionUtilizationEnabled === true;
        },

        isTrainerConflictDetectionEnabled() {
            return this.classroomModuleConfig?.trainerConflictDetectionEnabled === true;
        },

        isDelegatedAuthCheckEnabled(){
            return this.classroomModuleConfig?.delegatedAuthCheckEnabled === true;
        },

        isBatchLevelInstructorUpdateEnabled() {
            return this.classroomModuleConfig?.batchLevelInstructorUpdateEnabled === true;
        },
        isSelfPacedModuleConsentFormEnabled() {
            return this.selfpacedModuleConfig?.consentFormEnabled === true;
        }
    });

    return PlatformModuleConfigurationClass;
})();

module.exports = Skilltron.model.PlatformModuleConfiguration;
