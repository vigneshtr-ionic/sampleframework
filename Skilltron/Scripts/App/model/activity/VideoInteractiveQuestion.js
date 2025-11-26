Utils.namespace("Skilltron.model.video");

Skilltron.model.video.VideoInteractiveQuestion = (function () {
    var VideoInteractiveQuestionClass = function (questionData) {
        questionData = questionData || {};
        this.isNewQuestion = !(questionData.questionId > 0);
        this.questionId = questionData.questionId || (new Date().valueOf());
        this.questionObject = this.parseQuestionObject(questionData.questionObject); // Heuristix.model.quiz.MultipleChoiceQuestion
        this.timeToProjectQuestion = questionData.timeToProjectQuestion || 0; // in milliseconds
    };

    Utils.extend(VideoInteractiveQuestionClass.prototype, {
        parseQuestionObject: function (questionObjectString) {
            if (questionObjectString) {
                if (typeof questionObjectString === "string") {
                    // This may need to parsed into different question types when Support for the same is added
                    return new Heuristix.model.quiz.MultipleChoiceQuestion(JSON.parse(questionObjectString));
                } else {
                    return questionObjectString;
                }
            }
            return {};
        },

        isNew: function () {
            return this.isNewQuestion;
        },

        cloneQuestionObject: function () {
            return this.parseQuestionObject(JSON.stringify(this.questionObject));
        },

        setQuestionId: function (questionId) {
            this.questionId = questionId;
            this.isNewQuestion = this.questionId > 0;
        },

        setQuestionObject: function (questionObject) {
            this.questionObject = questionObject;
        },

        setProjectionTime: function (newProjectionTime) {
            this.timeToProjectQuestion = newProjectionTime;
        },

        serializeForDataSave: function () {
            return JSON.stringify({
                questionObject: JSON.stringify(this.questionObject),
                timeToProjectQuestion: this.timeToProjectQuestion
            });
        },

        isQuestionValidPopupValue: function(){

            if(this.questionObject.question.itemText.length == 0){
                return S.getLocaleText("model.activity.videoInteractiveQuestion.fillQuestion");
            }else{
                var isOptionValid = "";
                this.questionObject.options.map(function (optionItem) {
                    if(optionItem.itemText.length == 0){
                        isOptionValid = S.getLocaleText("model.activity.videoInteractiveQuestion.fillOption");
                        // to-do : below line not working
                        return isOptionValid;
                    }
                },this);


                if(isOptionValid.length != 0){
                    return isOptionValid;
                }
                if(this.questionObject.getCorrectAnswers().length === 0 || this.questionObject.getCorrectAnswers().indexOf(0) !== -1){
                    return S.getLocaleText("model.activity.videoInteractiveQuestion.selectCorrectAnswer");
                }

            }
            return "";
        }
    });


    //// STATIC methods

    VideoInteractiveQuestionClass.deserializeFromSavedData = function (data) {
        var questionData = Utils.extend({}, JSON.parse(data.questionObject));
        questionData.questionId = data.questionId;
        return new Skilltron.model.video.VideoInteractiveQuestion(questionData);
    };

    return VideoInteractiveQuestionClass;
})();

module.exports = Skilltron.model.video.VideoInteractiveQuestion;
