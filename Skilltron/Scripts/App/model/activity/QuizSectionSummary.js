Utils.namespace("Skilltron.model.quiz");

Skilltron.model.quiz.QuizSectionSummary = (function () {
    var QuizSectionSummaryClass = function (quizData) {
        this.quizData = quizData || [];
        this.quizSettings = new Skilltron.model.quiz.QuizSettings(JSON.parse(this.quizData.quizMetaData));
        this.participantDetails = this.quizData.participantDetails;
        this.sectionWiseSummary = [];
        this.groupedParticipantDetailsBySection = this.participantDetails.groupBy(function (item) {
            return item.sectionName;
        });
        this.init();
    }
    Utils.extend(QuizSectionSummaryClass.prototype, {
        init:function () {
            this.participantDetails.forEach(function(item){
                item.participantAnswerData = JSON.parse(item.participantAnswerData);
            });
            var sectionWiseSummary = [];
            this.groupedParticipantDetailsBySection.forEach(function (item, index) {
                var participantDetails = item.values;
                var sectionName = item.key;

                 var groupedByDifficultyLevel = participantDetails.groupBy(function (item) {
                     return item.difficultyLevel;
                 });
                 var accuracy = {"easy":0, "medium":0, "difficult":0,"sectionName":JSON.parse(sectionName), index:index};
                 var rightCount = [0,0,0];
                 var attemptedOverall = [0,0,0];
                 groupedByDifficultyLevel.forEach(function (item) {
                     var attempted = item.values.length;
                     var levelIndex = parseInt(item.key) - 1;
                     var isCorrect = 0;
                     item.values.forEach(function (questionAnswer) {
                         if(questionAnswer.isCorrect){
                             isCorrect++;
                             rightCount[levelIndex]++;
                         }
                     }, this);
                     attemptedOverall[levelIndex] = attempted;
                     if(item.key == Skilltron.model.quiz.QuizQuestion.DifficultyLevels.EASY){
                            accuracy["easy"] = (isCorrect/attempted) * 100;
                     }
                     else if(item.key == Skilltron.model.quiz.QuizQuestion.DifficultyLevels.MEDIUM){
                         accuracy["medium"] = (isCorrect/attempted) * 100;
                     }
                     else if(item.key == Skilltron.model.quiz.QuizQuestion.DifficultyLevels.DIFFICULT){
                         accuracy["difficult"] = (isCorrect/attempted) * 100;
                     }
                 }, this);
                 var overallAttempted = attemptedOverall[0] + attemptedOverall[1] + attemptedOverall[2];
                 var overallCorrect = rightCount[0] + rightCount[1] + rightCount[2];
                 accuracy["overallY"] =  overallAttempted > 0 ? (overallCorrect /overallAttempted) * 100 : 0;
                 accuracy["rightCount"] = rightCount;
                 accuracy["attempted"] = attemptedOverall;
                 sectionWiseSummary.push(accuracy);
            }, this);
            var overAllX = {sectionName:"Overall", "easy":0, "medium":0, "difficult": 0};
            var overallAttempted = [0, 0, 0];
            var overallCorrect =  [0,0,0];

            sectionWiseSummary.forEach(function (item) {
                overallAttempted[0] += item.attempted[0]
                overallAttempted[1] += item.attempted[1]
                overallAttempted[2] += item.attempted[2]

                overallCorrect[0] += item.rightCount[0]
                overallCorrect[1] += item.rightCount[1]
                overallCorrect[2] += item.rightCount[2]
            });
            var overallAttemptedY = overallAttempted[0] + overallAttempted[1] + overallAttempted[2];
            var overallCorrectY = overallCorrect[0] + overallCorrect[1] + overallCorrect[2];
            overAllX.easy = overallAttempted[0] > 0 ? (overallCorrect[0] / overallAttempted[0]) *100 : 0;
            overAllX.medium = overallAttempted[1] > 0 ? (overallCorrect[1] / overallAttempted[1]) *100 : 0;
            overAllX.difficult = overallAttempted[2] > 0 ? (overallCorrect[2] / overallAttempted[2]) *100 : 0;
            overAllX.overallY =  overallAttemptedY > 0 ? (overallCorrectY/overallAttemptedY) * 100 : 0;
            sectionWiseSummary.push(overAllX);
            this.sectionWiseSummary = sectionWiseSummary;
        },
        getSectionWiseSummary:function () {
            return this.sectionWiseSummary;
        }
    });

    return QuizSectionSummaryClass;
})();

module.exports = Skilltron.model.quiz.QuizSectionSummaryClass;