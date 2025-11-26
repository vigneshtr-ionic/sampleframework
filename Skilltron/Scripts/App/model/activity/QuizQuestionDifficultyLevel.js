Utils.namespace("Skilltron.model.quiz");

Skilltron.model.quiz.QuizQuestionDifficultyLevel = (function () {

    var QuizQuestionDifficultyLevelClass = function (config) {
        config = config || {};

        this.difficultyLevelId = config.difficultyLevelId || 0;
        this.difficultyLevelName = config.difficultyLevelName || "";
        this.positivePoints = config.positivePoints || 0;
        this.negativePoints = config.negativePoints || 0;
        if (this.negativePoints > 0) {
            this.negativePoints = this.negativePoints * -1; // Ensuring this.negativePoints is a negative value
        }
    };

    Utils.extend(QuizQuestionDifficultyLevelClass.prototype, {
        setPoints: function (pointType, points) {
            switch (pointType) {
                case QuizQuestionDifficultyLevelClass.PointTypes.POSITIVE:
                    this.positivePoints = points;
                    break;
                case QuizQuestionDifficultyLevelClass.PointTypes.NEGATIVE:
                    this.negativePoints = points;
                    break;
            }
        }
    });

    // ENUM
    QuizQuestionDifficultyLevelClass.PointTypes = {
        POSITIVE: 1,
        NEGATIVE: 2
    };

    return QuizQuestionDifficultyLevelClass;
})();

module.exports = Skilltron.model.quiz.QuizQuestionDifficultyLevel;
