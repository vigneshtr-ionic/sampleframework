Utils.namespace("Skilltron.model");

Skilltron.model.TopicObjective = (function () {
    var TopicObjectiveClass = function (topicObjectiveData) {
        topicObjectiveData = topicObjectiveData || {};
        this.objectiveId = topicObjectiveData.objectiveId || 0;
        this.objectiveDescription = topicObjectiveData.objectiveDescription || "";
    };

    Utils.extend(TopicObjectiveClass.prototype, {
        getObjectiveId: function () {
            return this.objectiveId;
        },
        getObjectiveDescription: function(){
            return this.objectiveDescription;
        },
        updateObjectiveDescription:function(userInput){
            this.objectiveDescription = userInput;
        }
    });

    return TopicObjectiveClass;
})();

module.exports = Skilltron.model.TopicObjective;
