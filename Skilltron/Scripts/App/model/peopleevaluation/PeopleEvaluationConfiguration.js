Utils.namespace("Skilltron.model");

Skilltron.model.PeopleEvaluationConfiguration = (function () {
    var PeopleEvaluationConfigurationClass = function (config) {
        var evaluationWebUrl  = config?.evaluationsWebUrl
            ? Skilltron.app.AppHelper.getCacheInvalidatedUrl(config.evaluationsWebUrl) : "";
        config = config || {};
        this.surveysEnabled = config.surveysEnabled === true;
        this.skillBasedAssessmentsEnabled = config.skillBasedAssessmentsEnabled === true;
        this.evaluationsWebUrl = evaluationWebUrl || "";
        this.isFrontlineUsecase = config.isFrontlineUsecase === true;
        this.allowSkillBasedFeebackCreation = config.allowSkillBasedFeebackCreation === true;
    };

    Utils.extend(PeopleEvaluationConfigurationClass.prototype, {

        isPeopleEvaluationEnabled: function () {
            return this.surveysEnabled === true || this.skillBasedAssessmentsEnabled === true;
        },

        isStandaloneSurveysEnabled: function () {
            return this.surveysEnabled === true;
        },

        isSkillBasedAssessmentEnabled: function () {
            return this.skillBasedAssessmentsEnabled === true;
        },

        isFrontlineUsecaseEnabled: function () {
            return this.isFrontlineUsecase === true;
        },

        canAllowSkillBasedFeebackCreation: function () {
            return this.allowSkillBasedFeebackCreation === true;
        }
    });


    return PeopleEvaluationConfigurationClass;
}());

module.exports = Skilltron.model.PeopleEvaluationConfiguration;