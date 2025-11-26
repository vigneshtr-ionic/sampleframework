Utils.namespace("Skilltron.model.assignment");

Skilltron.model.assignment.AssignmentUserGrading = (function (parentClass) {

    var AssignmentUserGradingClass = function (config, assignmentData, trainerId, participantStatus) {
        if (!assignmentData || !trainerId) {
            throw "Make sure assignmentData and trainerId are passed to constructor.";
        }

        config = config || {};
        this.userId = config.userId;
        this.firstName = config.firstName;
        this.email = config.email;
        this.lastName = config.lastName;
        this.userFullName = config.userFullName;
        this.profilePic = config.profilePic;
        this.roleName=  config.roleName;
        this.userProfileLinks = config.userProfileLinks;
        this.userProfileUrlInfo = config.userProfileUrlInfo;
        this.gradeCommentObject = JSON.parse(config.assignmentGrade);
        this.responseText = config.responseText;
        this.profileDocumentLink = "";
        this.status = AssignmentUserGradingClass.Status.NOT_STARTED;
        this.isGradingAllowed = config.isGradingAllowed;
        this.userManagerId = parseInt(config.userManagerId) || 0;

        this.assignmentData = assignmentData;
        this.evaluatorId = trainerId;
        this.participantStatus = participantStatus;
        this.isGradeCommentReceived = this.hasUserBeenEvaluated(); // (config.isGradeCommentReceived === "True");

        this.calculateUserDefinedFieldKeys(config);
    };


    Utils.extend(AssignmentUserGradingClass.prototype, {
        calculateUserDefinedFieldKeys: function(userObject){
            var allKeys = Object.keys(userObject);
            var exisitingKeys = [
                "userId",
                "firstName",
                "email",
                "lastName",
                "userFullName",
                "profilePic",
                "roleName",
                "userProfileLinks",
                "userProfileUrlInfo",
                "gradeCommentObject",
                "responseText",
                "profileDocumentLink",
                "status",
                "isGradingAllowed",
                "isGradeCommentReceived",
                "userManagerId"
            ];
            allKeys.forEach(function (itemKey) {
                if(!exisitingKeys.contains(itemKey)){
                    this[""+itemKey] = userObject[itemKey];
                }
            },this);
        },
        setStatusForUser: function(statusValue){
            this.status = statusValue;
            switch (statusValue) {
                case Skilltron.model.assignment.AssignmentUserGrading.Status.NOT_STARTED:
                    break;
                case Skilltron.model.assignment.AssignmentUserGrading.Status.IN_PROGRESS:
                case Skilltron.model.assignment.AssignmentUserGrading.Status.SUBMITTED_AND_GRADED:
                case Skilltron.model.assignment.AssignmentUserGrading.Status.SUBMITTED_AND_NOT_GRADED:
                case Skilltron.model.assignment.AssignmentUserGrading.Status.SUBMITTED_AND_VIEWED:
                case Skilltron.model.assignment.AssignmentUserGrading.Status.SUBMITTED_AND_NOT_VIEWED:
                case Skilltron.model.assignment.AssignmentUserGrading.Status.SUBMITTED_AND_GRADED_BY_MANAGER:
                    this.profileDocumentLink = "Dummy";
                    break;
            }

        },

        didUserSubmitResponse: function(){
            return !(this.status === AssignmentUserGradingClass.Status.NOT_STARTED || this.status === AssignmentUserGradingClass.Status.IN_PROGRESS);
        },

        getUserStatus: function(){
            return this.status;
        },

        getUserId: function(){
            return this.userId;
        },
        getUserFullName: function(){
            return this.userFullName;
        },
        getUserResponse: function(){
            return this.responseText;
        },

        getQuestionGradeObjectByIndex: function (index) {
            var obj = null;
            if (this.gradeCommentObject && index < this.gradeCommentObject.length &&
                this.gradeCommentObject[index] && this.gradeCommentObject[index].gradeInfo) {
                obj = JSON.parse(this.gradeCommentObject[index].gradeInfo);
                if (((obj.additionalEvaluations && obj.additionalEvaluations.length > 0))&&(this.assignmentData.isAdditionalEvaluator(this.evaluatorId) || this.userManagerId === this.evaluatorId)) {
                    obj = (obj.additionalEvaluations || []).find(function (e) {
                        return e.gradedByUserId === this.evaluatorId;
                    }, this);
                }
                else if(!this.assignmentData.isModuleAuthor(this.evaluatorId))
                    obj = null;
            }
            return obj;
        },

        getUserGrade: function(currentQuestionId){
            if(this.gradeCommentObject){
                var index =  this.gradeCommentObject.findIndex(function(item){
                    return item.questionId === currentQuestionId;
                });
                if(index === -1){
                    return null;
                }
                var obj = this.getQuestionGradeObjectByIndex(index);
                return obj ? obj.grade : null;
            }
            return null;
        },

        getUserGradedRubrics: function(currentQuestionId){
            if(this.gradeCommentObject){
                var index =  this.gradeCommentObject.findIndex(function(item){
                    return item.questionId === currentQuestionId;
                });
                if(index === -1){
                    return null;
                }
                var obj = this.getQuestionGradeObjectByIndex(index);
                return obj ? obj.usersRubricGrades : null;
            }
            return [];
        },

        isUserInProgress: function(){
            return (this.status === AssignmentUserGradingClass.Status.IN_PROGRESS);
        },

        getUserComment: function (currentQuestionId) {
            if(this.gradeCommentObject){
                var index =  this.gradeCommentObject.findIndex(function(item){
                    return item.questionId === currentQuestionId;
                });
                if(index === -1){
                    return "";
                }
                var obj = this.getQuestionGradeObjectByIndex(index);
                return obj ? obj.comment : null;
            }
            return "";
        },

        getTotalUserGrade:function(){
            if(this.gradeCommentObject){
                var totalGrad = 0;
                this.gradeCommentObject.forEach(function (item) {
                    var gradeValue = this.getUserGrade(item.questionId);
                    //if(item.gradeInfo !== ""){
                    //    var gradeValue = JSON.parse(item.gradeInfo).grade;
                        if (gradeValue && !window.isNaN(parseFloat(gradeValue))) {
                            totalGrad += parseFloat(gradeValue)
                        }
                    //}
                }, this);
                return totalGrad.toFixed(2);
            }
            return "";
        },

        isUserGraded: function(){
            return this.isGradeCommentReceived;
        },

        /**
         * Check if user inside non graded assignment is evaluated or not.
         * NOTE - Comment is not mandatory for non graded assignment.
         * @returns {Boolean} true/false
         */
        isNonGradedUserEvaluated() {
            const submittedAndViewed = 
                Skilltron.model.assignment.AssignmentUserGrading.Status.SUBMITTED_AND_VIEWED;
            return this.participantStatus === submittedAndViewed || false;
        },

        hasUserBeenEvaluated: function () {
            var result = false;
            if(this.gradeCommentObject && this.gradeCommentObject.length > 0){
                result = true;
                this.gradeCommentObject.forEach(function (item, index) {
                    var obj = this.getQuestionGradeObjectByIndex(index);
                    result = result && Boolean(obj) &&
                        Boolean(
                            this.assignmentData.isGradingAllowed()
                                ? obj.grade || obj.grade === 0
                                : this.isNonGradedUserEvaluated()
                        );
                }, this);
            }
            return result;
        },

        isGradingAllowedForAssignment: function(){
            return this.isGradingAllowed;
        },

        updateGradeForQuestion: function (currentQuestionId, gradeInfo) {
            var currentGradeObject = this.gradeCommentObject || [], me = this, questionGradeObj , currentQuestionGrades=[];
            var index = currentGradeObject.findIndex(function (item) {
                return item.questionId === currentQuestionId;
            });

            var getNewQuestionGradeDataStructure = function () {
                var obj = { // New grade response object structure
                    grade: null,
                    comment: null,
                    gradedByUserId: null,
                    averageGrade: gradeInfo.grade,
                    usersRubricGrades : [],
                    additionalEvaluations: []
                };
                if (me.assignmentData.isModuleAuthor(me.evaluatorId)) {
                    obj.grade = gradeInfo.grade;
                    obj.comment = gradeInfo.comment;
                    obj.gradedByUserId = me.evaluatorId;
                    obj.gradedOn = new Date().valueOf();
                    obj.usersRubricGrades = gradeInfo.usersRubricGrades;
                } else if (me.assignmentData.isAdditionalEvaluator(me.evaluatorId) || me.userManagerId === me.evaluatorId) {
                    obj.additionalEvaluations.push({
                        grade: gradeInfo.grade,
                        comment: gradeInfo.comment,
                        gradedByUserId: me.evaluatorId,
                        gradedOn: new Date().valueOf(),
                        usersRubricGrades : gradeInfo.usersRubricGrades
                    });
                }
                return obj;
            };

            if (index === -1) {
                questionGradeObj = getNewQuestionGradeDataStructure();
                currentGradeObject.push({
                    questionId: currentQuestionId,
                    gradeInfo: JSON.stringify(questionGradeObj)
                });
            } else {
                var gradeInfoObj = currentGradeObject[index];
                if (!gradeInfoObj.gradeInfo) {
                    questionGradeObj = getNewQuestionGradeDataStructure();
                } else {
                    questionGradeObj = JSON.parse(gradeInfoObj.gradeInfo);
                    if (this.assignmentData.isModuleAuthor(this.evaluatorId)) {
                        questionGradeObj.grade = gradeInfo.grade;
                        questionGradeObj.comment = gradeInfo.comment;
                        questionGradeObj.gradedByUserId = this.evaluatorId;
                        questionGradeObj.usersRubricGrades = gradeInfo.usersRubricGrades;
                        if(!questionGradeObj.gradedOn)
                            questionGradeObj.gradedOn = new Date().valueOf();
                    } else if (this.assignmentData.isAdditionalEvaluator(this.evaluatorId) || this.userManagerId === this.evaluatorId) {
                        questionGradeObj.additionalEvaluations = questionGradeObj.additionalEvaluations || []; // On old records this prop will be absent
                        var additionalEvaluatorObj = questionGradeObj.additionalEvaluations.find(function (o) {
                            return o.gradedByUserId === this.evaluatorId;
                        }, this);
                        if (additionalEvaluatorObj) {
                            additionalEvaluatorObj.grade = gradeInfo.grade;
                            additionalEvaluatorObj.comment = gradeInfo.comment;
                            additionalEvaluatorObj.gradedByUserId = this.evaluatorId;
                            additionalEvaluatorObj.usersRubricGrades = gradeInfo.usersRubricGrades;
                        } else {
                            questionGradeObj.additionalEvaluations.push({
                                grade: gradeInfo.grade,
                                comment: gradeInfo.comment,
                                gradedByUserId: this.evaluatorId,
                                gradedOn: new Date().valueOf(),
                                usersRubricGrades : gradeInfo.usersRubricGrades
                            });
                        }
                    }
                    
                    if(questionGradeObj?.gradedOn){
                        currentQuestionGrades.push({
                            grade : questionGradeObj.grade,
                            comment : questionGradeObj.comment,
                            gradedByUserId : questionGradeObj.gradedByUserId,
                            gradedOn : questionGradeObj.gradedOn,
                            usersRubricGrades : questionGradeObj.usersRubricGrades
                        })
                    }

                    if(questionGradeObj.additionalEvaluations.length > 0){
                        currentQuestionGrades.push(...questionGradeObj.additionalEvaluations);
                    }
                    if(currentQuestionGrades.length)
                        currentQuestionGrades.sort((a,b) => a.gradedOn - b.gradedOn );
                    // Compute avg before storing
                    if (this.assignmentData.isGradingAllowed()) {
                        var requiredNumberOfEvaluators = this.assignmentData.getNumberOfRequiredEvaluators();
                        currentQuestionGrades = currentQuestionGrades.slice(0,requiredNumberOfEvaluators);
                        var totalGradeOnQuestion =currentQuestionGrades.reduce((acc,questionGrade)=>{
                            return acc + questionGrade.grade;
                        },0);
                        questionGradeObj.averageGrade =
                            totalGradeOnQuestion / currentQuestionGrades.length;
                    }
                }

                gradeInfoObj.gradeInfo = JSON.stringify(questionGradeObj);
            }
            this.setGradingInfo(currentGradeObject);
            return currentGradeObject;
        },

        setGradingInfo: function (gradeCommentInfo, toUpdateStatus) {
            this.gradeCommentObject = gradeCommentInfo;
            this.profileDocumentLink = "Dummy";

            if (toUpdateStatus === true) {
                if(this.gradeCommentObject){
                    if(this.isGradingAllowed){
                        this.status = AssignmentUserGradingClass.Status.SUBMITTED_AND_GRADED;
                    }else{
                        this.status = AssignmentUserGradingClass.Status.SUBMITTED_AND_VIEWED;
                    }
                }else{
                    if(this.isGradingAllowed){
                        this.status = AssignmentUserGradingClass.Status.SUBMITTED_AND_NOT_GRADED;
                    }else{
                        this.status = AssignmentUserGradingClass.Status.SUBMITTED_AND_NOT_VIEWED;
                    }
                }
            }
        },

        setGradingComplete:function(){
            this.isGradeCommentReceived = true;
        },

        getGradingInfo:function(){
            return this.gradeCommentObject;
        },

        removeLearnerGrade:function(){
            this.status = AssignmentUserGradingClass.Status.IN_PROGRESS;
            this.isGradeCommentReceived = false;
            this.gradeCommentObject.forEach(function(questionGrade){
                questionGrade.gradeInfo = "";
            });
        },

        getUserManagerId: function(){
            return parseInt(this.userManagerId);
        }

    });

    AssignmentUserGradingClass.Status = {
        NOT_STARTED:0,
        IN_PROGRESS:1,
        SUBMITTED:2,
        SUBMITTED_AND_NOT_GRADED:3,
        SUBMITTED_AND_GRADED:4,
        SUBMITTED_AND_NOT_VIEWED:5,
        SUBMITTED_AND_VIEWED:6,
        SUBMITTED_AND_GRADED_BY_MANAGER: 7
    };
    AssignmentUserGradingClass.ExportTypes = {
        RESPONSES: 1,
        ATTACHMENTS: 2
    };

    return AssignmentUserGradingClass;

})();

module.exports = Skilltron.model.assignment.AssignmentUserGrading;
