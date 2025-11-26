Utils.namespace("Skilltron.model.assignment");

Skilltron.model.assignment.AssignmentActivity = (function (parentClass) {

    var AssignmentActivityClass = function (config) {
        config = config || {};
        this.responseSettings = (config.responseSettings) ? JSON.parse(config.responseSettings) : {};
        this.approxTimeToComplete = config.assignmentMetaData && typeof config.assignmentMetaData === "string" ?
            JSON.parse(config.assignmentMetaData).approxTimeToComplete : 15; // In minutes
        this.assignmentQuestions = [];
        this.launchedBatches = config.launchedBatches || [];
        this.isPersonalized = config.isPersonalized;
        this.moduleAuthorUserId = config.moduleAuthorUserId;
        this.assignmentStatus = config.assignmentStatus || AssignmentActivityClass.Status.DRAFT;
        this.assignmentQuestions = this.initAssignmentQuestion(config.assignmentQuestions || []);
        this.assignmentAttachments = this.initAttachments(config.assignmentAttachments || []);
        this.assignmentEvaluatorDetails = config.assignmentEvaluatorDetails || [];
        this.gradingSettings = {};
        this.evaluators = [];
        this.evaluatorType = 0;
        this.passPercentage = 0;
        this.reattemptsAllowed = 0;
        this.isPassNeeded = false;
        this.isPassCriteriaEditable =false;
        this.numberOfRequiredEvaluators = 1; 
        this.initAssignmentMetaData(config.assignmentMetaData);
        this.initGradeSetting(config.gradingSettings);
        this.sortBatches();
    };

    Utils.extendClass(parentClass, AssignmentActivityClass);

    Utils.extend(AssignmentActivityClass.prototype, {

        initGradeSetting: function (gradingSettingString) {
            var gradeSettingObject = (gradingSettingString) ? JSON.parse(gradingSettingString) : {allowGrading:true};
            var questionsLength = this.assignmentQuestions.length;
            if (gradeSettingObject.grades) {
                this.gradingSettings.grades = gradeSettingObject.grades;
                var emptyGradedQuestions = questionsLength - this.gradingSettings.grades.length;
                // if there are new questions and grade values are not present for those questions
                for (var i = 0; i < emptyGradedQuestions; i++) {
                    this.gradingSettings.grades.push({maxPoint: "", isAttachmentMandatory: false,isRubricsGrading: false});
                }
            } else {
                //creating grade value array with blank values
                this.gradingSettings.grades = this.assignmentQuestions.map(function (i) {
                    return {maxPoint: "", isAttachmentMandatory: false,isRubricsGrading: false};
                });
            }
            if (gradeSettingObject.maxPoints && questionsLength === 1) {
                // if assignment setting value is saved in previous format
                this.gradingSettings.grades.forEach(function (item) {
                    item.maxPoint = gradeSettingObject.maxPoints;
                });
            }
            this.gradingSettings.allowGrading = gradeSettingObject.allowGrading;
        },

        initAssignmentMetaData :function(assignmentMetaData){    
            
            var isMetaAvailable = assignmentMetaData && typeof assignmentMetaData === "string"; 

            this.evaluators = isMetaAvailable ?
                (JSON.parse(assignmentMetaData).evaluators || []) : [];
            this.evaluatorType  = isMetaAvailable ?
            (JSON.parse(assignmentMetaData).evaluatorType >= 0 ? JSON.parse(assignmentMetaData).evaluatorType : 0) : 0;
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

        isAllowedGradingValueDefined: function () {
            return (typeof this.gradingSettings.allowGrading !== 'undefined');
        },

        initAssignmentQuestion: function (assignmentQuestions) {
            var toReturn = [];
            assignmentQuestions.forEach(function (questionResponseItem) {
                toReturn.push(new Skilltron.model.assignment.AssignmentQuestion(questionResponseItem));
            }, this);
            return toReturn;
        },

        initAttachments: function (attachments) {
            var toReturn = [];
            attachments.forEach(function (attachment) {
                toReturn.push(new Skilltron.model.FileAttachment(attachment));
            }, this);
            return toReturn;
        },

        setEmptyQuestion: function () {
            this.assignmentQuestions.push(new Skilltron.model.assignment.AssignmentQuestion());
        },

        addNewQuestion: function (questionData) {
            this.assignmentQuestions.push(new Skilltron.model.assignment.AssignmentQuestion(questionData));
        },

        getTotalNumbersOfQuestion: function () {
            return this.assignmentQuestions.length;
        },

        setPersonalizedValue: function (personalizeValue) {
            this.isPersonalized = personalizeValue;
        },
        setModuleAuthorUserId: function (moduleAuthorUserId) {
            this.moduleAuthorUserId = moduleAuthorUserId;
        },
        isGradingAllowed: function () {
            return this.gradingSettings.allowGrading || false;
        },
        isGradingEmpty: function () {
            return (JSON.stringify(this.gradingSettings) === "{}");
        },
        setIsGradingAllowed: function (isGradingAllowed) {
            this.gradingSettings.allowGrading = isGradingAllowed;
        },
        isAttachmentAllowed: function () {
            return this.responseSettings.allowAttachment || false;
        },
        setIsAttachmentAllowed: function (isAttachmentAllowed) {
            this.responseSettings.allowAttachment = isAttachmentAllowed;
            if (!isAttachmentAllowed) {
                this.gradingSettings.grades.forEach(function (item) {
                    item.isAttachmentMandatory = false;
                });
            }
        },
        isYoutubeAllowed: function () {
            return this.responseSettings.allowYoutube || false;
        },
        setIsYoutubeAllowed: function (isYoutubeAllowed) {
            this.responseSettings.allowYoutube = isYoutubeAllowed;
        },
        isWebcamAllowed: function () {
            return this.responseSettings.allowWebcam || false;
        },
        setIsWebcamAllowed: function (isWebcamAllowed) {
            this.responseSettings.allowWebcam = isWebcamAllowed;
        },
        getGradeDetails: function () {
            return this.gradingSettings.grades;
        },

        getTotalMaxPoints: function () {
            var maxPoint = 0;
            if (this.gradingSettings.grades) {
                this.gradingSettings.grades.forEach(function (item) {
                    maxPoint += parseFloat(item.maxPoint);
                });
            }
            return maxPoint;
        },
        getGradeArray: function () {
            if (this.gradingSettings.grades) {
                return this.gradingSettings.grades;
            }
            return [];
        },

        getMaxPointsForQuestion: function (questionIndex) {
            var questionGradeObj = this.gradingSettings.grades[questionIndex];
            return questionGradeObj.maxPoint;

        },

        setMaxPoints: function (questionIndex, value) {
            this.gradingSettings.grades[questionIndex].maxPoint = value;
        },

        insertEmptyMaxValue: function () {
            if (!this.gradingSettings.grades) {
                this.gradingSettings.grades = [];
            }
            this.gradingSettings.grades.push({maxPoint: "", isAttachmentMandatory: false,isRubricsGrading: false});
        },


        setResponseAttachmentMandatoryValue: function (questionIndex, value) {

            this.gradingSettings.grades[questionIndex].isAttachmentMandatory = value;
        },

        getResponseAttachmentMandateValue: function (questionIndex) {
            return this.gradingSettings.grades[questionIndex].isAttachmentMandatory;
        },

        setIsRubricsGrading: function (questionIndex, value) {

            this.gradingSettings.grades[questionIndex].isRubricsGrading = value;
        },

        getIsRubricsGrading: function (questionIndex) {
            return this.gradingSettings.grades[questionIndex].isRubricsGrading;
        },

        setRubricTemplateId: function (questionIndex, value) {
            this.gradingSettings.grades[questionIndex].rubricTemplateId = value;
        },

        getRubricTemplateId: function (questionIndex) {
            return this.gradingSettings.grades[questionIndex].rubricTemplateId || 0;
        },

        removeGradeValues: function () {
            if (this.gradingSettings.grades) {
                this.gradingSettings.grades.forEach(function (item) {
                    item.maxPoint = "";
                });
            }
        },

        setGradeMaxValues: function () {
            if (this.gradingSettings.grades) {
                this.gradingSettings.grades.forEach(function (item) {
                    item.maxPoint = "10";
                });
            }
        },

        getApproxTimeToComplete: function () {
            return this.approxTimeToComplete;
        },

        setApproxTimeToComplete: function (value) {
            this.approxTimeToComplete = value;
        },

        getAssignmentEvaluators: function () {
            return this.evaluators;
        },

        getAssignmentEvaluatorType: function(){
            return this.evaluatorType;
        },

        setAssignmentEvaluators: function (value) {
            this.evaluators = value;
        },

        setAssignmentEvaluatorType: function (value) {
            this.evaluatorType = value;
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

        canTrainerGradeThisAssignment: function (trainerUserId) {
            return this.moduleAuthorUserId === trainerUserId || this.isAdditionalEvaluator(trainerUserId);
        },

        isAdditionalEvaluator: function (trainerUserId) {
            return (this.evaluators.includes(trainerUserId)) && !this.isModuleAuthor(trainerUserId);
        },

        isModuleAuthor: function (moduleAuthorUserId) {
            return this.moduleAuthorUserId === moduleAuthorUserId;
        },

        getEditorInstanceOfQuestionObject: function (questionIndex) {
            return this.assignmentQuestions[questionIndex].getRawQuestionText();
        },

        getQuestionId: function (questionIndex) {
            return this.assignmentQuestions[questionIndex].getQuestionId();
        },

        isEditAllowed: function () {
            return this.assignmentQuestions[0].isEditAllowed();
        },

        isAssignmentLaunched: function () {
            return (this.launchedBatches.length > 0 && this.assignmentStatus === Skilltron.model.assignment.AssignmentActivity.Status.LAUNCHED);
        },

        getLaunchedBatchDetails: function () {
            return this.launchedBatches;
        },
        getDefaultBatch: function () {
            return this.launchedBatches[0]?.batchId;
        },

        isAssignmentPersonalised: function () {
            return this.isPersonalized;
        },

        isDraft: function () {
            return this.assignmentStatus === AssignmentActivityClass.Status.DRAFT;
        },

        setAssignmentQuestionValue: function (questionIndex, userValue) {
            this.assignmentQuestions[questionIndex].setQuestionText(userValue);
        },

        removeQuestion: function (questionId, cb) {
            var questionIndex = this.assignmentQuestions.findIndex(function (question) {
                return question.questionId === questionId;
            });

            this.assignmentQuestions.splice(questionIndex, 1);
            // removing corresponding grade values
            this.gradingSettings.grades.splice(questionIndex, 1);

            if (cb) {
                cb(this.assignmentQuestions.length);
            }
        },

        sortBatches: function () {
            this.launchedBatches.sort(function (a, b) {
                if (moment(a.createdOn).isBefore(b.createdOn)) { // b is greater
                    return 1;
                } else if (moment(a.createdOn).isAfter(b.createdOn)) { // a is greater
                    return -1;
                }
                return 0;
            })
        },

        getAssignmentEvaluatorDetails: function(){
            return this.assignmentEvaluatorDetails;
        },

        setAssignmentEvaluatorDetails: function(evaluators){
            this.assignmentEvaluatorDetails = evaluators;
        },


    });

    AssignmentActivityClass.Status = {
        DRAFT: 1,
        LAUNCHED: 2
    };

    return AssignmentActivityClass;


})(Skilltron.model.Activity);

module.exports = Skilltron.model.assignment.AssignmentActivity;
