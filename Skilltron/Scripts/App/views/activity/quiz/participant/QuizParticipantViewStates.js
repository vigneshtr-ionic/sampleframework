Utils.namespace("Skilltron.ui.quiz");

module.exports = Skilltron.ui.quiz.QuizParticipantViewStates = {
    NOT_STARTED: 0,
    ANSWERING: 1, // Corresponds to DB values
    SUBMITTED: 2, // Corresponds to DB values
    SUBMISSION_CONFIRMATION: 3,
    VIEWING: 4,
    TIMEUP_NOTIFICATION: 5
};