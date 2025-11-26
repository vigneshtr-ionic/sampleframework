Utils.namespace("Skilltron.model.quiz");

Skilltron.model.quiz.QuizQuestionAnswer = (function (parentClass) {

    var QuizQuestionAnswerClass = function (config) {
        config = config || {};
        parentClass.call(this, config.questionObject, config.difficultyLevel, config.sectionName, config.questionExplanationText);
        this.isCorrect = config.isCorrect;
        this.questionNo = config.questionNo;
        this.participantAnswerData = config.participantAnswerData || {answers:[]};
        this.participantAnswerSaved = this.participantAnswerData.answers.length >0 ?  true : false;
    };

    Utils.extendClass(parentClass, QuizQuestionAnswerClass);

    //// Getter & Setter methods
    Utils.extend(QuizQuestionAnswerClass.prototype, {
        getParticipantAnswerData: function () {
            return this.participantAnswerData;
        },
        getParticipantAnswers: function() {
            return this.participantAnswerData.answers;
        },
        setParticipantAnswers: function (answers) {
             this.participantAnswerData.answers = answers;
        },
        isRight: function (evaluateNow) {
            if(evaluateNow) {
                return this.questionObject.isCorrectAnswer(this.participantAnswerData.answers);
            }else {
                return this.isCorrect;
            }
        },
        isAnswered: function () {
            return this.participantAnswerData.answers.length>0;
        },
        isAnswerSaved: function () {
            return this.participantAnswerSaved;
        },
        getCorrectnessIconClass:function () {
          return (!this.isAnswered() ? "icon-unattempted" : this.isRight() ? "icon-correct-filled" : "icon-filled-wrong");
        },
        setCorrect: function (isCorrect) {
            return this.isCorrect = isCorrect;
        },
        getQuestionNo:function () {
            return this.questionNo;
        },
        checkIfParticipantAnswer: function (optionNumber) {
            return this.participantAnswerData.answers.includes(optionNumber);
        }
    });

    return QuizQuestionAnswerClass;

})(Skilltron.model.quiz.QuizQuestion);

module.exports = Skilltron.model.quiz.QuizQuestionAnswer;
