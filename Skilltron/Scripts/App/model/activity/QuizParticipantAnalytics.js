Utils.namespace("Skilltron.model.quiz");

Skilltron.model.quiz.QuizParticipantAnalytics = (function () {
    var QuizParticipantAnalyticsClass = function (analyticsData) {
        this.quizSummary = analyticsData;
    };

    //// Getter & Setter methods
    Utils.extend(QuizParticipantAnalyticsClass.prototype, {

        isLastRankParticipant:function () {
            return (this.quizSummary.lastRank == this.quizSummary.participantRank);
        },
        isTopper:function () {
            return (this.getTopperScore() == this.quizSummary.participantDetail.score);
        },
        getParticipantScore:function () {
            return this.quizSummary.participantDetail.score;
        },
        getTopperScore:function () {
            return this.quizSummary.topperList[0].score;
        },
        getTotalParticipants:function () {
            return this.quizSummary.numberofParticipants;
        },
        getToppersCount:function () {
            return this.quizSummary.topperList.length;
        },
        getBehindParticipantsCount:function () {
            return  (this.isTopper() ? this.getTotalParticipants() - this.getToppersCount() : this.isLastRankParticipant() ? 0 : (this.getTotalParticipants() - this.quizSummary.participantRank + 1 - this.getToppersCount()));
        },
        getAheadParticipantsCount:function () {
            return (this.isTopper() ? 0 : this.isLastRankParticipant() ? this.getTotalParticipants() - 1 : (this.quizSummary.participantRank - 1 + this.getToppersCount() - 1));
        },
        getParticipantDetail:function() {
            return this.quizSummary.participantDetail;
        }


    });

    return QuizParticipantAnalyticsClass;
})();

module.exports = Skilltron.model.quiz.QuizParticipantAnalytics;