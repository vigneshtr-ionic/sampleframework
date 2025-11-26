Utils.namespace("Skilltron.model");

Skilltron.model.EvaluationFeedback = (function () {
    var EvaluationFeedbackClass = function (config) {
        config = config || {};
        this.evaluationCategory = config.evaluationCategory;
        this.evaluationId = config.evaluationId;
        this.evaluationName = config.evaluationName;
        this.evaluationRunId = config.evaluationRunId;
        this.evaluationType = config.evaluationType;
        this.evaluationDueDate = config.evaluationDueDate || null;
        this.init();
    };

    Utils.extend(EvaluationFeedbackClass.prototype, {

        init: function () {
            if (this.evaluationType === EvaluationFeedbackClass.EvaluationTypes.FEEDBACK_360) {
                switch (this.evaluationCategory) {
                    case EvaluationFeedbackClass.EvaluationCategories.SELF:
                        this.cls = "feedback-self";
                        this.icon = "Images/illustrations/self-feedback.svg";
                        this.label = S.getLocaleText("corpLandPageView.myEvaluationFeedback.selfFeedbackLbl");
                        this.uniqueId = "self-feedback-1743653640150";
                        break;
                    case EvaluationFeedbackClass.EvaluationCategories.PEER:
                        this.cls = "feedback-peer";
                        this.icon = "Images/illustrations/peer-feedback.svg";
                        this.label = S.getLocaleText("corpLandPageView.myEvaluationFeedback.prreFeedbackLbl");
                        this.uniqueId = "peer-feedback-1743653640151";
                        break;
                    case EvaluationFeedbackClass.EvaluationCategories.REPORTEE:
                        this.cls = "feedback-reportee";
                        this.icon = "Images/illustrations/reportee-feedback.svg";
                        this.label = S.getLocaleText("corpLandPageView.myEvaluationFeedback.reporteeFeedbackLbl");
                        this.uniqueId = "reportee-feedback-1743653640152";
                        break;
                    case EvaluationFeedbackClass.EvaluationCategories.MANAGER:
                        this.cls = "feedback-manager";
                        this.icon = "Images/illustrations/manager-feedback.svg";
                        this.label = S.getLocaleText("corpLandPageView.myEvaluationFeedback.managerFeedbackLbl");
                        this.uniqueId = "manager-feedback-1743653640153";
                        break;
                }
            } else if (this.evaluationType === EvaluationFeedbackClass.EvaluationTypes.STANDALONE_SURVEYS) {
                this.icon = "Images/illustrations/standalone-survey-feedback.svg";
                this.label = S.getLocaleText("corpLandPageView.myEvaluationFeedback.standAloneSurveyLbl");
                this.cls = "standalone-survey";
                this.uniqueId = "standalone-survey-1743653640154";
            } else if (this.evaluationType === EvaluationFeedbackClass.EvaluationTypes.MODULE_FEEDBACK) {
                this.icon = "Images/illustrations/module-survey.svg";
                this.label = S.getLocaleText("corpLandPageView.myEvaluationFeedback.moduleSurveyLbl");
                this.cls = "module-survey";
                this.uniqueId = "module-feedback-1743653640155";
            }
            else if (this.evaluationType === EvaluationFeedbackClass.EvaluationTypes.JOURNEY_SURVEY) {
                this.icon = "Images/illustrations/module-survey.svg";
                this.label = S.getLocaleText("corpLandPageView.myEvaluationFeedback.jounreySurveyLbl");
                this.cls = "journey-Survey";
                this.uniqueId = "jounrey-feedback-1742643643255";
            }
        },

        is360DegreeFeedback: function () {
            return this.evaluationType === EvaluationFeedbackClass.EvaluationTypes.FEEDBACK_360;
        },

        isStandaloneFeedback: function () {
            return this.evaluationType === EvaluationFeedbackClass.EvaluationTypes.STANDALONE_SURVEYS;
        },

        isModuleFeedback: function () {
            return this.evaluationType === EvaluationFeedbackClass.EvaluationTypes.MODULE_FEEDBACK;
        },

        isJourneyFeedback :  function () {
            return this.evaluationType === EvaluationFeedbackClass.EvaluationTypes.JOURNEY_SURVEY;
        },
        
        isSelfFeedback: function () {
            return this.is360DegreeFeedback() && this.evaluationCategory === EvaluationFeedbackClass.EvaluationCategories.SELF;
        }

    });

    EvaluationFeedbackClass.EvaluationTypes = {
        MODULE_FEEDBACK: 1,
        FEEDBACK_360: 2,
        STANDALONE_SURVEYS: 3,
        JOURNEY_SURVEY : 4
    };

    EvaluationFeedbackClass.EvaluationStatus = {
        DRAFT : 0,
        PUBLISHED : 1
    }

    EvaluationFeedbackClass.EvaluationCategories =
        {
            SELF: 1,
            PEER: 2,
            REPORTEE: 3,
            MANAGER: 4
        };

    return EvaluationFeedbackClass;
}());

module.exports = Skilltron.model.EvaluationFeedback;
