Utils.namespace("Skilltron.model.quiz");

Skilltron.model.quiz.QuizAnalyticsSummary = (function () {
    var QuizAnalyticsSummaryClass = function (quizData, batchParticipants) {
        this.quizData = quizData || [];
        this.quizSettings = new Skilltron.model.quiz.QuizSettings(JSON.parse(this.quizData.quizMetaData));
        this.participantGroup = [];

        this.moduleAudiences= [];
        this.participantDetails = [];
        this.pariticpantUserScore = {
        };
        this.participantScoreDetails = [];
        this.init( batchParticipants || []);
    };

    //// Getter & Setter methods
    Utils.extend(QuizAnalyticsSummaryClass.prototype, {
        init: function (batchParticipants) {
            var batchUserIds = [];
            batchParticipants.forEach(function (user) {
                batchUserIds.push(user.participantId);
            });
            var participantDetails = this.quizData.participantDetails;
            participantDetails.forEach(function (item) {
                var questionObject = new Heuristix.Serializer.deSerialize(item.questionSerializedString);
                questionObject.curateData(); // Reg backward compatibility for Quiz question object with z_correctAnswers
                var answersData = JSON.parse(item.participantAnswerData);
                item.participantAnswerData = answersData;
                item.questionText = questionObject.question.itemText;
                item.correctAnswers = questionObject.options.filter(function(item, index){
                    return questionObject.getCorrectAnswers().indexOf(index+1) >= 0
                });
                item.participantAnswerValue = answersData ?
                                                questionObject.options.filter(function(item, index){
                                                    return answersData.answers.indexOf(index+1) >= 0
                                                }) : null;
            }, this);
            this.participantDetails =  participantDetails.filter(function (quizParticipant) {
                return (batchUserIds.length === 0 || batchUserIds.contains(quizParticipant.userId));
            });
            this.participantDetails.forEach(function (participantItem) {
                var userCompletedData = batchParticipants.find(function(userItem){
                    return (userItem.participantId == participantItem.userId);
                });
                if(userCompletedData){
                    participantItem.completionDate = userCompletedData.completionDate;
                    participantItem.userName = userCompletedData.participantUniqueName;
                }
            });
            this.participantGroup = this.participantDetails.groupBy(function (item) {
                return item.userId;
            });
            var moduleAudiences = this.quizData.moduleAudiences;
            this.moduleAudiences = this.quizData.moduleAudiences.filter(function (user) {
                return (batchUserIds.length === 0 || batchUserIds.contains(user.userId));
            });
            this.getParticipantScoreDetails();
        },
        getParticipantGroup:function(){
            return this.participantGroup;
        },
        getMaximumScore:function () {
            var maximumScore = 0;
            var diffcultyLevelArray = [0, 0, 0];
            this.participantGroup[0].values.forEach(function (question) {
                diffcultyLevelArray[question.difficultyLevel - 1]++;
            });
            maximumScore = (diffcultyLevelArray[0] * this.quizSettings.getMarkingSchemeForDifficultyLevel(1).positivePoints)  + (diffcultyLevelArray[1] * this.quizSettings.getMarkingSchemeForDifficultyLevel(2).positivePoints) + (diffcultyLevelArray[2] * this.quizSettings.getMarkingSchemeForDifficultyLevel(3).positivePoints);
            return maximumScore;
        },
        getIndividualQuestionScore:function(data){
           var  markingSchemeForLevel = this.quizSettings.getMarkingSchemeForDifficultyLevel(data.difficultyLevel);
           if(data.isCorrect){
               return markingSchemeForLevel.positivePoints.toString();
           }
           else{
               return markingSchemeForLevel.negativePoints.toString();
           }
        },
        getParticipantQuestions:function(userId){
            var participantGroup= this.participantGroup.find(function (group) {
                return userId === Number(group.key);
            });
            return participantGroup.values;
        },
        getMaximumScoreForIndividualUser:function (userId) {
            var maximumScore = 0;
            var diffcultyLevelArray = [0, 0, 0];
            var participantGroup= this.participantGroup.find(function (group) {
                return userId === Number(group.key);
            })
            participantGroup.values.forEach(function (question) {
                diffcultyLevelArray[question.difficultyLevel - 1]++;
            });
            maximumScore = (diffcultyLevelArray[0] * this.quizSettings.getMarkingSchemeForDifficultyLevel(1).positivePoints)  + (diffcultyLevelArray[1] * this.quizSettings.getMarkingSchemeForDifficultyLevel(2).positivePoints) + (diffcultyLevelArray[2] * this.quizSettings.getMarkingSchemeForDifficultyLevel(3).positivePoints);
            return maximumScore;
        },

        isIrregularityInQuestionsPresent: function() {
            var irregularityPresent =false;
            if(this.participantGroup.length>0) {
                var totalQuestions=this.participantGroup[0].values.length;
                this.participantGroup.forEach(function (group) {
                    if(totalQuestions !== group.values.length){
                        irregularityPresent=true;
                    }
                });
            }
            return irregularityPresent;
        },
        getQuizParticipantMetrics:function () {
            return this.participantScoreDetails;
        },
        getTotalQuestionCount:function () {
            return this.quizData.totalQuestionCount;
        },
        getModuleAudiences:function () {
            return this.moduleAudiences;
        },
        getDifficultyLevelScore: function (difficultyLevelIndex, rightCount, wrongCount) {
            var difficultyLevelId = difficultyLevelIndex + 1, // ASSUMPTION: levelIndex + 1 = LevelId
                markingSchemeForLevel = this.quizSettings.getMarkingSchemeForDifficultyLevel(difficultyLevelId);
            return rightCount[difficultyLevelIndex] * markingSchemeForLevel.positivePoints +
                wrongCount[difficultyLevelIndex] * markingSchemeForLevel.negativePoints;
        },
        getNotAttemptedParticipants:function () {
            var notAttemptedParticipants = [];
            var me = this;
            this.moduleAudiences.forEach(function (participant) {
                var isParticipantSubmittedAnswer = me.participantScoreDetails.findIndex(function (participantSubmitted) {
                    return parseInt(participantSubmitted.userId) === participant.userId;
                });
                if (isParticipantSubmittedAnswer === -1) {
                    var participantScoreDetail = {
                        userId: participant.userId,
                        firstName: participant.firstName,
                        lastName: participant.lastName,
                        userName: participant.userName
                    };
                    notAttemptedParticipants.push(participantScoreDetail);
                }
            });
            return notAttemptedParticipants;
        },

        getParticipantScore:function(participantId){
            var rightCount = [0, 0, 0];
            var wrongCount = [0, 0, 0],
                correctQuestionCount = 0;

            var participantDetails = this.participantGroup.find(function(participantGroup){
                return parseInt(participantGroup.key) === participantId;
            });
            if(participantDetails){
                participantDetails.values.forEach(function (question) {
                    var levelIndex = question.difficultyLevel - 1;
                    if (question.isCorrect) {
                        rightCount[levelIndex]++;
                        correctQuestionCount++;
                    }
                    else if(question.participantAnswerData.answers.length != 0 ){
                        wrongCount[levelIndex]++;
                    }
                });
                return this.getDifficultyLevelScore(0, rightCount, wrongCount) + this.getDifficultyLevelScore(1, rightCount, wrongCount) + this.getDifficultyLevelScore(2, rightCount, wrongCount);
            }
            return 0;
        },

        getParticipantScoreDetails:function () {
            var participantScoreDetails = [];
            this.participantGroup.forEach(function (participant) {

                var rightCount = [0, 0, 0];
                var wrongCount = [0, 0, 0],
                    correctQuestionCount = 0;
                participant.values.forEach(function (question) {
                    var levelIndex = question.difficultyLevel - 1;
                    if (question.isCorrect) {
                        rightCount[levelIndex]++;
                        correctQuestionCount++;
                    }
                    else if(question.participantAnswerData.answers.length != 0){
                        wrongCount[levelIndex]++;
                    }
                });
                var participantScoreDetail = {
                    userId: parseInt(participant.key),
                    userName: participant.values[0].userName,
                    firstName: participant.values[0].firstName,
                    lastName: participant.values[0].lastName,
                    userStatus: participant.values[0].userStatus,
                    timeSpent: participant.values[0].timeSpent,
                    score: this.getDifficultyLevelScore(0, rightCount, wrongCount) + this.getDifficultyLevelScore(1, rightCount, wrongCount) + this.getDifficultyLevelScore(2, rightCount, wrongCount),
                    correctQuestionCount: correctQuestionCount,
                    completionDate: participant.values[0].completionDate
                };
                this.pariticpantUserScore[participantScoreDetail.userId] = participantScoreDetail.score;
                participantScoreDetails.push(participantScoreDetail);
            }, this);
            this.participantScoreDetails = participantScoreDetails;
        }
    });

    return QuizAnalyticsSummaryClass;
})();

module.exports = Skilltron.model.quiz.QuizAnalyticsSummaryClass;
