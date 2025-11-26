Utils.namespace("Skilltron.model.quiz");

Skilltron.model.quiz.QuizAnalyticsSummaryByUDF = (function () {
    var QuizAnalyticsSummaryByUDFClass = function (quizData) {
        this.quizData = quizData || [];
        this.quizSettings = new Skilltron.model.quiz.QuizSettings(JSON.parse(this.quizData.quizMetaData));
        this.participantDetails = [];
        this.init();
    };

    //// Getter & Setter methods
    Utils.extend(QuizAnalyticsSummaryByUDFClass.prototype, {
        init: function () {
            var analyticsData = this.quizData.analyticsData;
            analyticsData.forEach(function (item, index) {
                var participantAnswers = item.participantDetails.groupBy(function (participantAnswer) {
                    return participantAnswer.userId
                });
                var totalScore = this.getMaximumScore(participantAnswers[0].values);
                var totalParticipantScore = 0, totalParticipantScoreText = 0, timeTaken = 0;
                var usersPassed = 0;
                participantAnswers.forEach(function (participant) {
                    var rightCount = [0, 0, 0];
                    var wrongCount = [0, 0, 0],
                        correctQuestionCount = 0, timeSpent = 0;
                    participant.values.forEach(function (question) {
                        var participantAnswerData = JSON.parse(question.participantAnswerData);
                        var levelIndex = question.difficultyLevel - 1;
                        if (question.isCorrect) {
                            rightCount[levelIndex]++;
                            correctQuestionCount++;
                        }
                        else if(participantAnswerData.answers.length != 0){
                            wrongCount[levelIndex]++;
                        }
                    });
                    var participantScore =this.getDifficultyLevelScore(0, rightCount, wrongCount) + this.getDifficultyLevelScore(1, rightCount, wrongCount) + this.getDifficultyLevelScore(2, rightCount, wrongCount);

                    timeTaken+= (participant.values[0].timeSpent);
                    var scorePercentage = (participantScore/totalScore) * 100;
                    totalParticipantScore += scorePercentage;
                    totalParticipantScoreText += participantScore;
                    var threshold = this.quizSettings.passCriteria;
                    if(threshold != "") {
                        if(scorePercentage >= threshold) {
                            usersPassed++;
                        }
                    } else {
                        usersPassed++;
                    }
                }, this);
                this.participantDetails.push({
                    udfName: item.udfName,
                    udfId:item.udfId,
                    averageScore:totalParticipantScore/participantAnswers.length,
                    averageScoreText: totalParticipantScoreText/participantAnswers.length,
                    usersPassed: usersPassed,
                    index:index,
                    timeTaken:timeTaken/participantAnswers.length,
                    totalUsers:participantAnswers.length
                })
            }, this);
        },
        getParticipantDetail:function(){
          return this.participantDetails;
        },
        getMaximumScore:function (values) {
            var maximumScore = 0;
            var diffcultyLevelArray = [0, 0, 0];
            values.forEach(function (question) {
                diffcultyLevelArray[question.difficultyLevel - 1]++;
            });
            maximumScore = (diffcultyLevelArray[0] * this.quizSettings.getMarkingSchemeForDifficultyLevel(1).positivePoints)  + (diffcultyLevelArray[1] * this.quizSettings.getMarkingSchemeForDifficultyLevel(2).positivePoints) + (diffcultyLevelArray[2] * this.quizSettings.getMarkingSchemeForDifficultyLevel(3).positivePoints);
            return maximumScore;
        },
        getDifficultyLevelScore: function (difficultyLevelIndex, rightCount, wrongCount) {
            var difficultyLevelId = difficultyLevelIndex + 1, // ASSUMPTION: levelIndex + 1 = LevelId
                markingSchemeForLevel = this.quizSettings.getMarkingSchemeForDifficultyLevel(difficultyLevelId);
            return rightCount[difficultyLevelIndex] * markingSchemeForLevel.positivePoints +
                wrongCount[difficultyLevelIndex] * markingSchemeForLevel.negativePoints;
        },
    });

    return QuizAnalyticsSummaryByUDFClass;
})();

module.exports = Skilltron.model.quiz.QuizAnalyticsSummaryByUDFClass;
