Utils.namespace("Skilltron.model");

Skilltron.model.StudentGradebookComponentScore  = (function (parentClass) {
    var StudentGradebookRecordClass = function (componentScore,studentId) {
        componentScore = componentScore || {};
        parentClass.call(this, componentScore);
        this.maxPoints = componentScore.maxPoint || 0;
        this.scoreMetaData = componentScore.scoreMetaData;
        this.activityMetaData = componentScore.activityMetaData;
        this.score = (componentScore.score === null) ? "" : componentScore.score;
        this.isLiveQuiz = componentScore.isLiveQuiz;
        this.initScore(studentId);
    };
    Utils.extendClass(parentClass, StudentGradebookRecordClass);

    Utils.extend(StudentGradebookRecordClass.prototype, {
        setScore:function(value){
            this.score = value;
        },
        getScore:function(){
            return this.score;
        },
        initScore:function(studentId){
            if(this.isCustomComponent() || this.isCustomComponentWithSubComponents()){
                return ;
            }
            var scoreMetaData = JSON.parse(this.scoreMetaData);
            if(this.activityMetaData){
                // for quiz
                /*if(scoreMetaData.length > 0){
                    var quizSummary = new Skilltron.model.quiz.QuizAnalyticsSummary({quizMetaData:this.activityMetaData,participantDetails:scoreMetaData,moduleAudiences:[]},[]);
                    this.score = quizSummary.getParticipantScore(studentId);
                    this.maxPoints = quizSummary.getMaximumScore();
                }*/
            }else if(this.isLiveQuiz){

                var participantScore = 0;
                scoreMetaData.forEach(function(question){
                    if(question.isCorrect){
                        participantScore ++;
                    }
                });
                this.score = participantScore;

            }else{
                // for assignment
                participantScore = null;
                scoreMetaData.forEach(function(question){
                    if(question){
                        participantScore += parseFloat(JSON.parse(question).grade);
                    }
                });
                this.score = participantScore;
            }
        }
    });

    return StudentGradebookRecordClass;
})(Skilltron.model.GradebookComponent);

module.exports = Skilltron.model.StudentGradebookComponentScore;
