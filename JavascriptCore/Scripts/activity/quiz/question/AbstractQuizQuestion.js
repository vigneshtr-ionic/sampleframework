Utils.namespace("Heuristix.model.quiz");

Heuristix.model.quiz.AbstractQuizQuestion = (function() {

    var AbstractQuizQuestionClass = function (config) {
        config = config || {};

        this.instructions = config.instructions || '';
        this.question = config.question || new Heuristix.model.quiz.QuizQuestionContentItem();
    };

    Utils.extend(AbstractQuizQuestionClass.prototype, {
        getConstructor: function () {
            return "Heuristix.model.quiz.AbstractQuizQuestion";
        }        
    });

    return AbstractQuizQuestionClass;

})();

module.exports = Heuristix.model.quiz.AbstractQuizQuestion;

