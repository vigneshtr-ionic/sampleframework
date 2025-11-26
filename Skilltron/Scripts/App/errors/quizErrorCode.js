let _getErrorMessages = function(){
    return {
        "DIS_Quiz_001": S.getLocaleText("quizView.noAttemptsLeft"),
        "DIS_Quiz_002": S.getLocaleText("quizView.correctAnswerMissing"),
        "DIS_Quiz_003": S.getLocaleText("quizView.multiSelectNotAvailable"),
        "DIS_Quiz_004": S.getLocaleText("quizView.invalidDifficultyColumn"),
        "DIS_Quiz_005": S.getLocaleText("quizView.learner.partialSubmissionDisallowedMessage"),
        "DIS_Quiz_006": S.getLocaleText("quizView.learner.quizSubmissionError"),
        "DIS_Quiz_007": S.getLocaleText("quizView.learner.quizSubmittedorInprogresserror"),
        "DIS_Quiz_008": S.getLocaleText("quizView.learner.quizReattemptErrorMsg"),
        "DIS_Quiz_009": S.getLocaleText("quizView.learner.quizSaveErrorMsg"),
        "DIS_Quiz_010": S.getLocaleText("quizView.learner.quizSubmitErrorMsg")
    };
}

module.exports = {
    getErrorMessages: _getErrorMessages
}