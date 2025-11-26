Utils.namespace("Skilltron.model.survey");

Skilltron.model.Survey = (function () {
    var SurveyClass = function (survey) {
        survey = survey || {};
        this.id = survey.id || "";
        this.title = survey.title || "";
        this.settings = {
            "language": "en",
            "is_public": true,
            "progress_bar": "percentage",
            "show_progress_bar": true,
            "show_typeform_branding": false
        };
        this.fields = survey.fields || [];
        this.hidden = ["token"];
        this.logic = survey.logic || [];
        this.isNew = survey.isNew;
        this.display = survey.display || "";
    };
    Utils.extend(SurveyClass.prototype, {
        setSurveyId: function (survey) {
            this.id = survey.id;
            this.display = survey.previewUrl;
            this.isNew = false;
        },

        curateFieldTypes: function () {
            this.fields = this.fields.map(function (field) {
                field = new Skilltron.model.SurveyQuestion(field);
                if (field.type === Skilltron.model.SurveyQuestion.QuestionTypes.MULTIPLE_CHOICE) {
                    this.setChoices(field);
                } else if (field.type === Skilltron.model.SurveyQuestion.QuestionTypes.GROUP) {
                    field.properties.fields = field.properties.fields.map(function (gField) {
                        gField = new Skilltron.model.SurveyQuestion(gField);
                        if (gField === Skilltron.model.SurveyQuestion.QuestionTypes.MULTIPLE_CHOICE) {
                            this.setChoices(gField);
                        }
                        return gField;
                    }, this);
                }
                return field;
            }, this);
        },

        setChoices: function (field) {
            if (field.type === Skilltron.model.SurveyQuestion.QuestionTypes.MULTIPLE_CHOICE) {
                var choicesOptions = Skilltron.model.SurveyQuestion.QuestionTypeOptions.filter(function (typeOption) {
                    return typeOption.type === Skilltron.model.SurveyQuestion.QuestionTypes.MULTIPLE_CHOICE;
                });
                var choicesOfQuestion = choicesOptions.find(function (option) {
                    return option.choices.length === field.properties.choices.length;
                });
                field.properties.choices = choicesOfQuestion.choices;
            }
        },

        checkAndRemoveInvalidGroupQuestions: function () {
            var fields = this.fields;
            fields.forEach(function (field) {
                if (typeof field.properties === "undefined") {
                    field.properties = {description: ""};
                }
                if (field.type === Skilltron.model.SurveyQuestion.QuestionTypes.GROUP) {
                    var groupFields = field.properties.fields;
                    if (groupFields && groupFields.length > 0) {
                        var lastQuestion = groupFields[groupFields.length - 1];
                        if (lastQuestion.isNew && !lastQuestion.isValidNewQuestion()) {
                            var deleteQuestion = groupFields.findAndRemove(function (question) {
                                return question.id === lastQuestion.id;
                            });
                            if (deleteQuestion) {
                                field.properties.fields = groupFields;
                            }
                        } else {
                            lastQuestion.isNew = false;
                            if (typeof lastQuestion.properties === "undefined") {
                                lastQuestion.properties = {description: ""};
                            }
                        }
                        groupFields.forEach(function (gField) {
                            if (gField.properties) {
                                if (gField.properties.choices) {
                                    gField.properties.choices.forEach(function (choice) {
                                        delete choice.id;
                                    });
                                }
                            } else {
                                gField.properties = {description: ""};
                            }
                        });
                        field.properties.fields = groupFields;
                    }
                }
            }, this);
        }
    });

    SurveyClass.SurveyContextTypes = {
        LESSON: 1,
        CLASSROOM_MODULE: 2,
        SELFPACED_MODULE: 3,
        PROGRAM: 4,
        LIVE_MODULE: 5,
        JOURNEY: 6
    };

    SurveyClass.EvaluationContextTypes = {
        MODULE: 1,
        JOURNEY: 4
    };

    return SurveyClass;
})();

module.exports = Skilltron.model.Survey;