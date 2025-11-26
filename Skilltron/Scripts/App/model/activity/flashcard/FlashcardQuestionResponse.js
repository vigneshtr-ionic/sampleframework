Utils.namespace("Skilltron.model.flashcard");

Skilltron.model.flashcard.FlashcardQuestionResponse = (function () {

    var FlashcardQuestionResponseClass = function (config) {
        config = config || {};
        this.answerState = config.answerState || FlashcardQuestionResponseClass.ANSWER_STATE.OPEN;
        this.isCorrect = config.isCorrect || false;
        this.score = config.score || 0; //this is either score or negative score based on correct answer
        this.timeSpent = config.timeSpent || 0; //in seconds
        this.answer = config.answer || "";
        this.pastAttemptsCount = config.pastAttemptsCount || 0;
        this.pastAttempts = config.pastAttempts || [];
    };

    Utils.extend(FlashcardQuestionResponseClass.prototype, {
        markAsAnswered: function(answer, isCorrect){
            this.answerState = FlashcardQuestionResponseClass.ANSWER_STATE.ANSWERED;
            if(typeof answer === "object"){
                this.answer = JSON.stringify(answer);
            }else{
                this.answer = answer;
            }
            this.isCorrect = isCorrect;
        },
        markAsTimedOut: function(){
            this.answerState = FlashcardQuestionResponseClass.ANSWER_STATE.TIMED_OUT;
            this.isCorrect = false;
        },
        setScore: function(score){
            this.score = score;
        },
        getScore: function(){
            return this.score;
        },
        setTimeSpent: function(timeInSeconds){
            this.timeSpent = timeInSeconds || 0;
        },
        getTimeSpent: function(){
            return this.timeSpent;
        },
        isAnswered: function(){
            return this.answerState !== FlashcardQuestionResponseClass.ANSWER_STATE.OPEN;
        },
        isTimedOut: function(){
            return this.answerState === FlashcardQuestionResponseClass.ANSWER_STATE.TIMED_OUT;
        },
        getAnswer: function(){
            try {
                return JSON.parse(this.answer);
            } catch (error) {
                return [this.answer];
            }
        },
        getTotalAttempts: function(){
            return this.pastAttemptsCount + (this.isAnswered() ? 1 : 0);
        },
        performReattempt: function(){
            //add current data to past attempts
            this.pastAttempts.push({
                answerState: this.answerState,
                isCorrect: this.isCorrect,
                score: this.score,
                timeSpent: this.timeSpent,
                answer: this.answer
            });
            this.pastAttemptsCount += 1;
            
            //reset the response
            this.answerState = FlashcardQuestionResponseClass.ANSWER_STATE.OPEN;
            this.isCorrect = false;
            this.score = 0;
            this.timeSpent = 0;
            this.answer = "";
        }
    });
    FlashcardQuestionResponseClass.ANSWER_STATE = {
        OPEN: 1, //the user hasn't attended the question yet
        ANSWERED: 2, //user has given a response
        TIMED_OUT: 3 //user couldn't answer within the given time
    };

    return FlashcardQuestionResponseClass;

})();

module.exports = Skilltron.model.flashcard.FlashcardQuestionResponse;
