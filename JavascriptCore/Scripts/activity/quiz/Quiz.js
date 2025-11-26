Utils.namespace("Heuristix.activity");

Heuristix.activity.Quiz = (function() {

    var QuizClass = function (config) {
        config = config || {};

        this.quizId = config.quizId || 0;
        this.instructions = config.instructions || '';
        this.title = config.title || '';

        // Quiz properties
        this.status = config.status || QuizClass.Status.DRAFT;
        this.type = config.type || QuizClass.Types.LIVE;
        this.participantStatus = config.participantStatus || QuizClass.ParticipantStatus.NOTSTARTED;
        this.author = config.author || '';
        this.timeLimit = config.timeLimit || 60; // Time in seconds allowed per question on the Quiz
        this.timeLimitLevel = config.timeLimitLevel || QuizClass.TimeLimitLevels.QUESTION; // Question or Quiz level time limit
        this.isRevealed = (config.isRevealed === true);
        this.isPublished = (config.isPublished === true);
        this.authoringMode = config.authoringMode || QuizClass.AuthoringModes.QUESTION;
        this.createdDate = config.createdDate || '';
        this.launchedDate = config.launchedDate || '';
        this.endPage = config.endPage || 1;

        this.participantAnswers = []; // Collection to track participant answers

        this.tr_responseData = { isEmpty: true }; // Information Object to track participant responses
        this.tr_mode = QuizClass.Modes.AUTHORING;
        this.tr_viewMode = QuizClass.ViewModes.CHOICES;
    };


    //// ENUMs

    QuizClass.Status = { // Status of the Quiz at any time, persisted to DB
        DRAFT: 1,
        LAUNCHED: 2,
        RELAUNCHED: 3
    };

    QuizClass.Modes = { // More granular modes for a Quiz for controlling client-side actions
        AUTHORING: 1,
        ANSWERING: 2,
        VIEWING: 3,
        REVEALED: 4
    };

    QuizClass.ParticipantStatus = {
        NOTSTARTED: 1,
        SUBMITTED: 2,
        INPROGRESS: 3
    };

    QuizClass.Types = {
        LIVE: 1,
        OFFLIVE: 2
    };

    QuizClass.TimeLimitLevels = {
        QUESTION: 1,
        QUIZ: 2
    };

    /* Move this to a separate LiveQuizOperations class.
    QuizClass.SocketActions = {
        LAUNCH: 1,
        PUBLISH: 2,
        REVEAL: 3,
        PARTICIPANTANSWER: 4,
        CLOSE: 5,
        LAUNCH_SUCCESS_NOTIFICATION: 6,
        RANDOMIZED_LAUNCH: 7
    };
    */

    return QuizClass;

})();

module.exports = Heuristix.activity.Quiz;
