Utils.namespace("Skilltron.model.survey");

Skilltron.model.SurveyQuestion = (function () {
    var SurveyQuestionClass = function (question, isQuestionResponseAggregated) {
        question = question || {};
        this.id = question.id || new Date().valueOf();
        this.title = question.title || "";
        this.ref = question.ref || "";
        this.properties = question.properties || {};
        this.validations = typeof question.validations !== "undefined" ? question.validations : (question.type !== Skilltron.model.SurveyQuestion.QuestionTypes.GROUP) ? {"required": true} : {};
        this.type = question.type || "";
        this.isNew = question.isNew || false;
        this.audienceCompleted = question.audienceCompleted || 0;
        if(isQuestionResponseAggregated === true) {
            this.answers = question.answers || [];
            this.countValue = question.countValue || 0;
            this.groupName = question.groupName || "";
        }
    };

    Utils.extend(SurveyQuestionClass.prototype, {
        setQuestionId: function (questionID) {
            this.id = questionID;
            this.isNew = false;
        },

        setDefaultProperty: function () {
            this.properties = {description: ""}
        },

        isValidNewQuestion:function () {
            return this.isNew && this.title !== "" && this.type !== "";
        },

        getQuestionTypeText: function () {
            var questionTypeText = "";
            switch (this.type) {
                case Skilltron.model.SurveyQuestion.QuestionTypes.RATING:
                    if (this.properties.steps === 10) {
                        questionTypeText = S.getLocaleText("moduleSurvey.surveyQuestion.type.10rating");
                    }
                    else {
                        questionTypeText = S.getLocaleText("moduleSurvey.surveyQuestion.type.5rating");
                    }
                    break;
                case Skilltron.model.SurveyQuestion.QuestionTypes.SHORT_DESCRIPTIVE:
                case Skilltron.model.SurveyQuestion.QuestionTypes.LONG_DESCRIPTIVE:
                    questionTypeText = "Descriptive Text";
                    break;
                case Skilltron.model.SurveyQuestion.QuestionTypes.YESNO:
                    questionTypeText = S.getLocaleText("moduleSurvey.surveyQuestion.type.yesno");
                    break;
                case Skilltron.model.SurveyQuestion.QuestionTypes.MULTIPLE_CHOICE:
                    if (this.properties.choices.length === 4) {
                        questionTypeText = S.getLocaleText("moduleSurvey.surveyQuestion.type.agreeDisagree");
                    }
                    else if (this.properties.choices.length === 3 || (this.properties.choices[0].label.toLowerCase() === "excellent")) {
                        questionTypeText = S.getLocaleText("moduleSurvey.surveyQuestion.type.qualityType");
                    }
                    else {
                        questionTypeText = S.getLocaleText("moduleSurvey.surveyQuestion.type.satisfiedDissatisfied");
                    }
                    break;
                case Skilltron.model.SurveyQuestion.QuestionTypes.GROUP:
                    questionTypeText = S.getLocaleText("skillDetailedView.creation.newSectionLabel");
                    break;
            }
            return questionTypeText;
        }
    });


    SurveyQuestionClass.QuestionTypeOptions = [
        {
            ref: "nice_readable_rating_reference",
            get display() { return S.getLocaleText("moduleSurvey.surveyQuestion.type.10rating") },
            value: "10rating",
            type: "rating",
            steps: 10
        },
        {
            ref: "nice_readable_rating_reference",
            get display() { return S.getLocaleText("moduleSurvey.surveyQuestion.type.5rating") },
            value: "5rating",
            type: "rating",
            steps: 5
        },
        {
            ref: "nice_readable_long_text_reference",
            get display() { return S.getLocaleText("moduleSurvey.surveyQuestion.type.descriptiveText") },
            type: "long_text",
            value: "longtext"
        },
        {
            ref: "nice_readable_yes_no_reference",
            get display() { return S.getLocaleText("moduleSurvey.surveyQuestion.type.yesno") },
            type: "yes_no",
            value: "yesno"
        },
        {
            ref: "nice_readable_multiple_choice_reference",
            get display() { return S.getLocaleText("moduleSurvey.surveyQuestion.type.agreeDisagree") },
            value: "agree_multiple_choice",
            type: "multiple_choice",
            choices: [
                {
                    get label() { return S.getLocaleText("moduleSurvey.surveyQuestion.options.agreeType.stronglyAgree") }
                },
                {
                    get label() { return S.getLocaleText("moduleSurvey.surveyQuestion.options.agreeType.agree") }
                },

                {
                    get label() { return S.getLocaleText("moduleSurvey.surveyQuestion.options.agreeType.disagree") }
                },
                {
                    get label() { return S.getLocaleText("moduleSurvey.surveyQuestion.options.agreeType.stronglyDisagree") }
                }
            ]
        },
        {
            ref: "nice_readable_multiple_choice_reference",
            get display() { return S.getLocaleText("moduleSurvey.surveyQuestion.type.satisfiedDissatisfied") },
            value: "satisfaction_multiple_choice",
            type: "multiple_choice",
            choices: [
                {
                    get label() { return S.getLocaleText("moduleSurvey.surveyQuestion.options.satisfiedType.verySatisfied") }
                },
                {
                    get label() { return S.getLocaleText("moduleSurvey.surveyQuestion.options.satisfiedType.satisfied") }
                },
                {
                    get label() { return S.getLocaleText("moduleSurvey.surveyQuestion.options.satisfiedType.neutral") }
                },
                {
                    get label() { return S.getLocaleText("moduleSurvey.surveyQuestion.options.satisfiedType.dissatisfied") }
                },
                {
                    get label() { return S.getLocaleText("moduleSurvey.surveyQuestion.options.satisfiedType.veryDissatisfied") }
                }
            ]
        },
        {
            ref: "nice_readable_multiple_choice_reference",
            get display() { return S.getLocaleText("moduleSurvey.surveyQuestion.type.qualityType") },
            value: "quality_multiple_choice",
            type: "multiple_choice",
            choices: [
                {
                    get label() { return S.getLocaleText("moduleSurvey.surveyQuestion.options.qualityType.poor") }
                },
                {
                    get label() { return S.getLocaleText("moduleSurvey.surveyQuestion.options.qualityType.good") }
                },
                {
                    get label() { return S.getLocaleText("moduleSurvey.surveyQuestion.options.qualityType.excellent") }
                }
            ]
        }];

    SurveyQuestionClass.QuestionTypes = {
        MULTIPLE_CHOICE: "multiple_choice",
        LONG_DESCRIPTIVE: "long_text",
        SHORT_DESCRIPTIVE: "short_text",
        RATING: "rating",
        GROUP: "group",
        YESNO: "yes_no"
    };

    return SurveyQuestionClass;
})();

module.exports = Skilltron.model.SurveyQuestion;