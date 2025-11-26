Utils.namespace("Skilltron.model.quiz");

Skilltron.model.quiz.QuizParticipantAnswerSummary = (function () {
    var QuizParticipantAnswerSummaryClass = function (questions, quizSettings) {
        this.questions = questions || [];
        this.quizSettings = quizSettings;
        this.breakdown = {
            rightCount: 0,
            wrongCount:0,
            unAnsweredCount:0,
            score: 0,
            RightCounts: [0, 0, 0],
            WrongCounts: [0, 0, 0],
            UnAnsweredQuestionsInLevel:[0,0,0],
            QuestionsInLevel: [0, 0, 0]
        };
        this.init();
    };

    //// Getter & Setter methods
    Utils.extend(QuizParticipantAnswerSummaryClass.prototype, {
        init: function () {
            for (var i = 0; i < this.questions.length; i++) {
                var level = this.questions[i].getDifficultyLevel(),
                    levelIndex = level - 1;  // ASSUMPTION: levelIndex = LevelId - 1
                this.breakdown.QuestionsInLevel[levelIndex]++;
                if (this.questions[i].isRight()) {
                    this.breakdown.RightCounts[levelIndex]++;
                    this.breakdown.rightCount++;
                } else if(this.questions[i].participantAnswerData.answers.length != 0) {
                    this.breakdown.WrongCounts[levelIndex]++;
                    this.breakdown.wrongCount++;
                }
                if(this.questions[i].participantAnswerData.answers.length == 0){
                    this.breakdown.UnAnsweredQuestionsInLevel[levelIndex]++;
                    this.breakdown.unAnsweredCount++;
                }

            }
            this.breakdown.participantScore = this.getParticipantScore();
            this.breakdown.totalScore = this.getTotalScore();
        },

        getDifficultyLevelRightCount: function (difficultyLevelIndex) {
            return this.breakdown.RightCounts[difficultyLevelIndex];
        },

        getDifficultyLevelWrongCount: function (difficultyLevelIndex) {
            return this.breakdown.WrongCounts[difficultyLevelIndex];
        },
        getDifficultyLevelUnAnsweredQuestions: function (difficultyLevelIndex) {
            return this.breakdown.UnAnsweredQuestionsInLevel[difficultyLevelIndex];
        },

        getDifficultyLevelTotalCount: function (difficultyLevelIndex) {
            return this.breakdown.RightCounts[difficultyLevelIndex] + this.breakdown.WrongCounts[difficultyLevelIndex] + this.breakdown.UnAnsweredQuestionsInLevel[difficultyLevelIndex];
        },

        getDifficultyLevelScore: function (difficultyLevelIndex) {
            var difficultyLevelId = difficultyLevelIndex + 1, // ASSUMPTION: levelIndex + 1 = LevelId
                markingSchemeForLevel = this.quizSettings.getMarkingSchemeForDifficultyLevel(difficultyLevelId);
            return this.breakdown.RightCounts[difficultyLevelIndex] * markingSchemeForLevel.positivePoints +
                   this.breakdown.WrongCounts[difficultyLevelIndex] * markingSchemeForLevel.negativePoints;
        },

        /*getQuestionsInLevel: function () {
            return this.breakdown.QuestionsInLevel;
        },*/

        getTotalScore: function () {
            var totalScore = 0, questionsInLevel = this.breakdown.QuestionsInLevel;
            [0,1,2].forEach(function (difficultyLevelIndex) {
                var difficultyLevelId = difficultyLevelIndex + 1, // ASSUMPTION: levelIndex + 1 = LevelId
                    markingSchemeForLevel = this.quizSettings.getMarkingSchemeForDifficultyLevel(difficultyLevelId);
                totalScore += questionsInLevel[difficultyLevelIndex] * markingSchemeForLevel.positivePoints;
            }, this);

            return totalScore;
        },

        getParticipantScore: function () {
            return this.getDifficultyLevelScore(0) + this.getDifficultyLevelScore(1) + this.getDifficultyLevelScore(2) ;
        },

        getTotalRightCount: function () {
            return this.breakdown.rightCount;
        },

        getTotalWrongCount: function () {
            return this.breakdown.wrongCount;
        },

        getTotalUnansweredCount: function () {
            return this.breakdown.unAnsweredCount;
        },

        getTotalRightAnswerScore: function () {
          return this.breakdown.RightCounts[0] * this.quizSettings.getMarkingSchemeForDifficultyLevel(Skilltron.model.quiz.QuizQuestion.DifficultyLevels.EASY).positivePoints +
              this.breakdown.RightCounts[1] * this.quizSettings.getMarkingSchemeForDifficultyLevel(Skilltron.model.quiz.QuizQuestion.DifficultyLevels.MEDIUM).positivePoints +
              this.breakdown.RightCounts[2] * this.quizSettings.getMarkingSchemeForDifficultyLevel(Skilltron.model.quiz.QuizQuestion.DifficultyLevels.DIFFICULT).positivePoints;
        },

        getTotalWrongAnswerScore: function () {
            return this.breakdown.WrongCounts[0] * this.quizSettings.getMarkingSchemeForDifficultyLevel(Skilltron.model.quiz.QuizQuestion.DifficultyLevels.EASY).negativePoints +
                this.breakdown.WrongCounts[1] * this.quizSettings.getMarkingSchemeForDifficultyLevel(Skilltron.model.quiz.QuizQuestion.DifficultyLevels.MEDIUM).negativePoints +
                this.breakdown.WrongCounts[2] * this.quizSettings.getMarkingSchemeForDifficultyLevel(Skilltron.model.quiz.QuizQuestion.DifficultyLevels.DIFFICULT).negativePoints;
        },

    });

    return QuizParticipantAnswerSummaryClass;
})();

module.exports = Skilltron.model.quiz.QuizParticipantAnswerSummary;