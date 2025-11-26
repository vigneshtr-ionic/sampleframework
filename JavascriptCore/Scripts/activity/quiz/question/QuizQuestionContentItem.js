Utils.namespace("Heuristix.model.quiz");

Heuristix.model.quiz.QuizQuestionContentItem = (function () {

    var QuizQuestionContentItemClass = function (config) {
        config = config || {};

        this.itemText = config.itemText || '';
        this.items = config.items || [];
    };

    Utils.extend(QuizQuestionContentItemClass.prototype, {
        getConstructor: function () {
            return "Heuristix.model.quiz.QuizQuestionContentItem";
        }
    });

    return QuizQuestionContentItemClass;

})();

module.exports = Heuristix.model.quiz.QuizQuestionContentItem;


