Utils.namespace("Skilltron.model.assignment");

Skilltron.model.assignment.AssignmentQuestion = (function () {

    var AssignmentQuestionClass = function (config) {
        config = config || {};
        this.questionId = config.questionId || 0;
        this.questionRawText = config.questionObject || null;
        this.questionAttachments = this.initAttachments(config.questionAttachments) || [];
        this.responseAttachments = this.initAttachments(config.responseAttachments) || [];
        this.questionRubrics = [];
    };


    Utils.extend(AssignmentQuestionClass.prototype, {

        getRawQuestionText: function(){
            return this.questionRawText;
        },
        getQuestionId: function(){
            return this.questionId;
        },
        isEditAllowed: function(){ // need to change, once logic for preview/readonly mode is ready in case of k12 product
            return (this.questionId === 0);
        },
        setQuestionText: function(userValue){
            this.questionRawText = userValue;
        },
        initAttachments:function (attachments) {
            var toReturn = [];
            attachments.forEach(function(attachment){
                toReturn.push(new Skilltron.model.FileAttachment(attachment));
            },this);
            return toReturn;
        },
        initRubrics: function (rubrics) {
            var toReturn = [];
            var emptyElementsToAdd = 10;
            if(rubrics && rubrics.length > 0) {
                emptyElementsToAdd = rubrics ? emptyElementsToAdd - rubrics.length : emptyElementsToAdd;
                rubrics.forEach(function (item) {
                    toReturn.push(new Skilltron.model.assignment.AssignmentRubrics(item));
                })
            }
            for(var i = 0 ; i<emptyElementsToAdd;i++) {
                toReturn.push(new Skilltron.model.assignment.AssignmentRubrics({questionId:this.questionId}));
            }
            return toReturn;
        },

        setRubrics: function (rubrics) {
            this.questionRubrics = this.initRubrics(rubrics) || [];
        }
    });

    return AssignmentQuestionClass;

})();

module.exports = Skilltron.model.assignment.AssignmentQuestion;
