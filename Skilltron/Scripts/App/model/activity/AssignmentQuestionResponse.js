Utils.namespace("Skilltron.model.assignment");

Skilltron.model.assignment.AssignmentQuestionResponse = (function (parentClass) {

    var AssignmentQuestionResponseClass = function (config) {
        config = config || {};
        this.responseRawText = config.responseObject || "";
        this.grade = null;
        this.averageGrade = null;
        this.comment = null;
        this.usersRubricGrades = [];
        this.additionalEvaluations = [];
        this.initGradeComments(config.gradeReceived || "");
        parentClass.call(this, config);
        this.questionAttachments = this.initAttachments(config.questionAttachments) || [];
        this.responseAttachments = this.initAttachments(config.responseAttachments) || [];
        this.feedbackAttachments = this.initAttachments(config.feedbackAttachments) || [];
    };

    Utils.extendClass(parentClass, AssignmentQuestionResponseClass);


    Utils.extend(AssignmentQuestionResponseClass.prototype, {
        getResponseRawText: function(){
            if(!this.responseRawText){
                return null;
            }
            return this.responseRawText;
        },

        setResponseRawText:function(value){
            this.responseRawText = value;
        },
        
        isEditAllowed: function(){
            return (this.responseRawText.length === 0);
        },
        initGradeComments: function(gradeString){
            if(gradeString.length === 0){
                return null;
            }
            this.grade = JSON.parse(gradeString).grade;
            this.averageGrade = JSON.parse(gradeString).averageGrade;
            this.comment = JSON.parse(gradeString).comment;
            this.additionalEvaluations = JSON.parse(gradeString).additionalEvaluations || [];
            this.usersRubricGrades = JSON.parse(gradeString).usersRubricGrades || [];
            this.gradedByUserId = JSON.parse(gradeString).gradedByUserId;
            this.gradedOn = JSON.parse(gradeString).gradedOn || null;
        },
        getGrade: function() {
            return this.grade;
        },
        getComment:function(){
            return this.comment;
        },
        getAllEvaluationsForQuestion:function(){
            var result = [{ grade: this.grade, comment: this.comment,usersRubricGrades:this.usersRubricGrades, gradedByUserId: this.gradedByUserId, gradedOn: this.gradedOn }];
            this.additionalEvaluations.forEach(function (e) {
                result.push({ grade: e.grade, comment: e.comment,usersRubricGrades: e.usersRubricGrades, gradedByUserId: e.gradedByUserId, gradedOn: e.gradedOn || null});
            });
            return result.length > 1 ? result.sort((a,b)=> a.gradedOn - b.gradedOn) : result;
        },
        initAttachments: function (attachments) {
            var toReturn = [];
            attachments.forEach(function (attachment) {
                toReturn.push(new Skilltron.model.FileAttachment(attachment));
            }, this);
            return toReturn;
        },

        getAvgScoreOfQuestion: function () {
            return this.averageGrade;
        }

    });

    return AssignmentQuestionResponseClass;

})(Skilltron.model.assignment.AssignmentQuestion);

module.exports = Skilltron.model.assignment.AssignmentQuestionResponse;
