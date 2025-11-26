Utils.namespace("Skilltron.model");

Skilltron.model.LearnerActivity = (function (parentClass) {
    var LearnerActivityClass = function (activityData) {
        activityData = activityData || {};
        parentClass.call(this, activityData);

        this.isInProgress = activityData.isInProgress === true;
        this.isCompleted = activityData.isCompleted === true;
        this.completionDate = activityData.completionDate || null;
        this.isGraded = activityData.isGraded !== false;
        this.isReattemptAllowed = activityData.isReattemptAllowed !== false; //Quiz related
        this.reattemptsPending = activityData.reattemptsPending || 0; //Quiz related
        this.isRevealed = activityData.isRevealed === true; // Quiz related
        this.isUserScoredPerfectScore = false; //Quiz related
        this.isUserPassedQuiz = false; //Quiz related
        this.userStatus = activityData.userStatus || 0;
    };

    Utils.extendClass(parentClass, LearnerActivityClass);

    Utils.extend(LearnerActivityClass.prototype, {
        setCompleted: function () {
            this.setReattemptsPending()
            this.isCompleted = true;
            this.completionDate = new Date();
        },

        setInProgress: function () {
            this.isInProgress = true;
        },

        setIsGraded: function(value){
            this.isGraded = value;
        },

        setUserStatus: function(value){
            this.userStatus = value;
        },

        setIsUserScoredPerfectScore: function (value) {
            this.isUserScoredPerfectScore = value
        },

        setIsUserPassedQuiz: function(value){
            this.isUserPassedQuiz = value
        },

        setReattemptsPending: function (canUpdate = false) {
            if (this.activityType === Skilltron.model.Activity.ActivityTypes.QUIZ) {
                var meta = (typeof this.metaInformation === "string" && this.metaInformation.length > 0) ? JSON.parse(this.metaInformation) : {};
                if (meta.reattemptsAllowed) {
                    const isReattemptNotAllowed = (
                        (!meta.isReattemptToBeatScore && this.isUserPassedQuiz) ||
                        this.isUserScoredPerfectScore
                    );
                    if (meta.reattemptsAllowed === -1) {
                        this.reattemptsPending = meta.reattemptsAllowed;
                        this.isReattemptAllowed = !isReattemptNotAllowed;
                    } else {
                        this.reattemptsPending = canUpdate ? this.reattemptsPending - 1 : this.reattemptsPending;
                        this.isReattemptAllowed = !(this.reattemptsPending === 0 || isReattemptNotAllowed) 
                    }
                }   
            }
        },

        isLearnerAnEvaluatorOnAssignment: function (learnerUserId) {
            if (this.activityType === Skilltron.model.Activity.ActivityTypes.ASSIGNMENT) {
                var meta = (typeof this.metaInformation === "string" && this.metaInformation.length > 0) ? JSON.parse(this.metaInformation) : {};
                if (meta.evaluators && meta.evaluators.contains(learnerUserId)) {
                    return true;
                }
            }
            return false;
        }

    });

    return LearnerActivityClass;
})(Skilltron.model.Activity);

module.exports = Skilltron.model.LearnerActivity;
