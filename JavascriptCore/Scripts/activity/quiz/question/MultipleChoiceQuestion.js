Utils.namespace("Heuristix.model.quiz");

Heuristix.model.quiz.MultipleChoiceQuestion = (function (parentClass) {

    var MultipleChoiceQuestionClass = function (config) {
        config = config || {};
        parentClass.call(this, config);

        this.options = config.options || [];
        this.correctAnswer = config.correctAnswer || 0;
        this.z_correctAnswers = config.z_correctAnswers || [this.correctAnswer];
    };

    Utils.extendClass(parentClass, MultipleChoiceQuestionClass);

    Utils.extend(MultipleChoiceQuestionClass.prototype, {
        getConstructor: function () {
            return "Heuristix.model.quiz.MultipleChoiceQuestion";
        },

        validateQuestion: function () {
            if (this.question.itemText.length > 0) {
                for (var i = 0; i < this.options.length; i++) {
                    if (this.options[i].itemText.length == 0) {
                        return false;
                    }
                    for (var j = i + 1; j < this.options.length; j++) {
                        if (this.options[i].itemText == this.options[j].itemText) {
                            return false;
                        }
                    }
                }
            } else {
                return false;
            }
            return true;
        },

        curateData: function () {
            if (this.z_correctAnswers.length === 1 && this.z_correctAnswers[0] === 0) {
                this.z_correctAnswers = [this.correctAnswer];
            }
        },

        isCorrectAnswer: function (optionNumbers) {
            if (this.z_correctAnswers.length != optionNumbers.length) {
                return false;
            } else {
                return this.z_correctAnswers.every(function (item) {
                    return optionNumbers.includes(item);
                });
            }
        },

        setCorrectAnswers: function (optionNumbers) {
            this.z_correctAnswers = optionNumbers;
        },

        getCorrectAnswers: function() {
            return this.z_correctAnswers;
        },
		
        doesQuestionHaveMultipleCorrectAnswers: function () {
            return this.getCorrectAnswers().length > 1;
        }

    });

    return MultipleChoiceQuestionClass;

})(Heuristix.model.quiz.AbstractQuizQuestion);

module.exports = Heuristix.model.quiz.MultipleChoiceQuestion;
