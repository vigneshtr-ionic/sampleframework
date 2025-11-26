Utils.namespace("Skilltron.model.assignment");

Skilltron.model.assignment.LearnerAssignmentActivity  = (function (parentClass) {
    var LearnerAssignmentActivityClass = function (activityData) {
        activityData = activityData || {};
        parentClass.call(this, activityData);
        this.participantStatus = activityData.assignmentStatus;
        this.evaluators =[];
        this.evaluatorType = activityData.evaluatorType;
        this.passPercentage = 0;
        this.reattemptsAllowed = 0;
        this.isPassNeeded = false;
        this.isPassCriteriaEditable =false;
        this.numberOfRequiredEvaluators = 1; 
        this.remainingAttempts = activityData.remainingAttempts || 0;
        this.initAssignmentMetaData(activityData.assignmentMetaData);
    };

    Utils.extendClass(parentClass, LearnerAssignmentActivityClass);

    Utils.extend(LearnerAssignmentActivityClass.prototype, {


        initAssignmentQuestion: function(assignmentQuestions){
            var toReturn = [];
            assignmentQuestions.forEach(function(questionResponseItem){
                toReturn.push(new Skilltron.model.assignment.AssignmentQuestionResponse(questionResponseItem));
            },this);
            return toReturn;
        },

        initAssignmentMetaData :function(assignmentMetaData){    
            
            var isMetaAvailable = assignmentMetaData && typeof assignmentMetaData === "string"; 
            this.evaluators = isMetaAvailable ?
                (JSON.parse(assignmentMetaData).evaluators || []) : [];
            this.passPercentage = isMetaAvailable ?
                (JSON.parse(assignmentMetaData).passPercentage || 0) : 0;
            this.reattemptsAllowed = isMetaAvailable ?
                (JSON.parse(assignmentMetaData).reattemptsAllowed || 0) : 0;
            this.isPassNeeded = isMetaAvailable ?
                (JSON.parse(assignmentMetaData).isPassNeeded || false) : false;
            this.isPassCriteriaEditable  = isMetaAvailable ?
                (JSON.parse(assignmentMetaData).isPassCriteriaEditable  || false) : false;
            this.numberOfRequiredEvaluators  = isMetaAvailable ?
                (JSON.parse(assignmentMetaData).minEvaluatorCount  || 1) : 1;
        },

        isSubmissionAllowed: function () {
            return !LearnerAssignmentActivityClass.NotAllowingSubmissionStatuses.includes(this.participantStatus)
        },

        getEditorInstanceOfResponseObject:function(index){
            return this.assignmentQuestions[index].getResponseRawText();
        },

        setAssignmentQuestionResponseValue:function(questionIndex,userValue){
            this.assignmentQuestions[questionIndex].setResponseRawText(userValue);
        },

        getGradeReceived: function(index){
            return this.assignmentQuestions[index].getGrade();
        },

        getAllEvaluationsForQuestion: function(questionIndex){
            return this.assignmentQuestions[questionIndex].getAllEvaluationsForQuestion();
        },

        getCommentReceived: function(index){
            return this.assignmentQuestions[index].getComment();
        },

        isFirstTime: function(){
            return (this.participantStatus === LearnerAssignmentActivityClass.ParticipantAssignmentQuestionStatus.NOTSTARTED)
        },

        getResponsesWhichDoNotSatisifiesMandateAttachment:function(){
            var mandateQuestionsWhichDoNotContainsAttachment = [];
            this.gradingSettings.grades.forEach(function(gradeItem,i){
                if(gradeItem.isAttachmentMandatory){
                    var isAnyAttachmentNonEmpty = true;
                    if(this.assignmentQuestions[i].responseAttachments.length === 0){
                        isAnyAttachmentNonEmpty = false;
                    }else{
                        var nonEmptyAttachmentIndex =  this.assignmentQuestions[i].responseAttachments.findIndex(function(attachmentItem){
                            return (attachmentItem.fileUrl !== "");
                        });
                        isAnyAttachmentNonEmpty = (nonEmptyAttachmentIndex !== -1);
                    }
                    if(!isAnyAttachmentNonEmpty){
                        mandateQuestionsWhichDoNotContainsAttachment.push(i + 1);
                    }
                }
            },this);
            //returning question numbers
            return mandateQuestionsWhichDoNotContainsAttachment;
        },

        getResponsesWhichDoNotSatisifiesNonMandateAttachment:function(){
            var nonMandateQuestionsWhichDoNotContainsAttachment = [];
            this.gradingSettings.grades.forEach(function(gradeItem,i){
                if(!gradeItem.isAttachmentMandatory){
                    var isAnyAttachmentNonEmpty = true;
                    if(this.assignmentQuestions[i].responseAttachments.length === 0){
                        isAnyAttachmentNonEmpty = false;
                    }else{
                        var nonEmptyAttachmentIndex =  this.assignmentQuestions[i].responseAttachments.findIndex(function(attachmentItem){
                            return (attachmentItem.fileUrl !== "");
                        });
                        isAnyAttachmentNonEmpty = (nonEmptyAttachmentIndex !== -1);
                    }
                    if(!isAnyAttachmentNonEmpty){
                        nonMandateQuestionsWhichDoNotContainsAttachment.push(i+1);
                    }
                }
            },this);
            //returning question numbers
            return nonMandateQuestionsWhichDoNotContainsAttachment;
        },

        calculateAvgActivityScore: function () {
            var assignmentQuestions = this.assignmentQuestions;
            var totalScore = 0;
            var avgScore = 0;
            assignmentQuestions.forEach(function (item,index) {
                avgScore = avgScore + Number(Math.round((item.getAvgScoreOfQuestion()) + 'e' + 2) + 'e-' + 2);
                totalScore = totalScore + parseFloat(this.getMaxPointsForQuestion(index));
            },this);
            if(avgScore > 0) {
                return "{0}/{1}".format(avgScore.toFixed(2), totalScore.toFixed(2))
            }
            return "";
        },

        getPassPercentage: function () {
            return this.passPercentage;
        },
        setPassPercentage: function (value) {
            this.passPercentage = value;
        },
        getAllowedReattempts: function () {
            return this.reattemptsAllowed;
        },
        setAllowedReattempts: function (value) {
            this.reattemptsAllowed = value;
        },
        getIsPassNeeded: function () {
            return this.isPassNeeded;
        },
        setIsPassNeeded: function (value) {
            this.isPassNeeded = value;
        },
        getIsPassCriteriaEditable: function(){
            return this.isPassCriteriaEditable;
        },
        setIsPassCriteriaEditable: function(value){
            this.isPassCriteriaEditable = value;
        },
        getNumberOfRequiredEvaluators: function(){
            return this.numberOfRequiredEvaluators;
        },
        
        setNumberOfRequiredEvaluators: function(value){
            this.numberOfRequiredEvaluators = value;
        },

        getAverageScore:function(){
            var assignmentQuestions = this.assignmentQuestions;
            var avgScore = 0;
            assignmentQuestions.forEach(function (item,index) {
                avgScore = avgScore + Number(Math.round((item.getAvgScoreOfQuestion()) + 'e' + 2) + 'e-' + 2);
            },this);
            return avgScore.toFixed(2);
        },

        getTotalScore: function(){
            var assignmentQuestions = this.assignmentQuestions;
            var totalScore = 0;
            assignmentQuestions.forEach(function (item,index) {
                totalScore = totalScore + parseFloat(this.getMaxPointsForQuestion(index));
            },this);
            return totalScore.toFixed(2);
        },

        isLearnerPassed: function(){
            var percentageScored = Math.round(Math.max(0,this.getAverageScore()) / this.getTotalScore() * 100);
            return this.getPassPercentage() === 0 || (this.getPassPercentage() <= percentageScored);
        },

        getParticipantStatus: function(){
            return this.participantStatus;
        },

        checkIfGraded: function () {
            var gradeCount = 0;
            this.getAllEvaluationsForQuestion(0).forEach(function (gradeInfo) {
                var gradeInfoExists = this.isGradingAllowed() ? (gradeInfo.grade !== null) : (gradeInfo.comment !== null);
                if (!gradeInfoExists) {
                    return;
                }
                gradeCount++;
            },this);
            return gradeCount > 0;
        },

        getGradedEvaluationCount:function(questionIndex){
            var gradeCount = 0;
            this.getAllEvaluationsForQuestion(questionIndex).forEach(function (gradeInfo) {
                var gradeInfoExists = this.isGradingAllowed() ? (gradeInfo.grade !== null) : (gradeInfo.comment !== null);
                if (!gradeInfoExists) {
                    return;
                }
                gradeCount++;
            },this);
            return gradeCount ;
        },

        isRequiredEvaluationCompleted: function(){
            var questionsCount= 0;
            var minEvaluationCount = this.getNumberOfRequiredEvaluators();
            this.assignmentQuestions?.forEach((question,index)=>{  
                var gradeCount = this.getGradedEvaluationCount(index);
                if(gradeCount >= minEvaluationCount)
                    questionsCount++;
            })
            return questionsCount === this.assignmentQuestions?.length;
        },

        getRemainingReattempts:function(){
            return this.remainingAttempts;
        },

        getAssignmentEvaluatorType: function(){
            return this.evaluatorType;
        },


    });

    LearnerAssignmentActivityClass.ParticipantAssignmentQuestionStatus = {
        NOTSTARTED : 0,
        INPROGRESS: 1,
        SUBMITTED: 2,
        SUBMITTED_AND_GRADED: 4,
        SUBMITTED_AND_GRADED_BY_MANAGER: 7
    };

    LearnerAssignmentActivityClass.NotAllowingSubmissionStatuses = [
        LearnerAssignmentActivityClass.ParticipantAssignmentQuestionStatus.SUBMITTED,
        LearnerAssignmentActivityClass.ParticipantAssignmentQuestionStatus.SUBMITTED_AND_GRADED,
        LearnerAssignmentActivityClass.ParticipantAssignmentQuestionStatus.SUBMITTED_AND_GRADED_BY_MANAGER
    ];

    return LearnerAssignmentActivityClass;
})(Skilltron.model.assignment.AssignmentActivity);

module.exports = Skilltron.model.assignment.LearnerAssignmentActivity;
