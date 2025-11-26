Utils.namespace("Skilltron.model");

Skilltron.model.TopicResource = (function () {
    var TopicObjectiveClass = function (topicResourceData) {
        topicResourceData = topicResourceData || {};
        this.resourceId = topicResourceData.resourceId || 0;
        this.init(topicResourceData.resourceDescription)
        this.resourceType = topicResourceData.resourceType || 1;
    };

    Utils.extend(TopicObjectiveClass.prototype, {
        getResourceId: function () {
            return this.resourceId;
        },
        init:function(data){
            var descriptionData = JSON.parse(data);
            this.resourceName = descriptionData.resourceName;
            this.resourceValue = descriptionData.resourceValue;
        },
        getResourceName: function(){
            return this.resourceName;
        },
        getResourceValue: function(){
            return this.resourceValue;
        },
        updateResourceDescription:function(resourceData){
            this.init(resourceData);
        }
    });

    return TopicObjectiveClass;
})();

module.exports = Skilltron.model.TopicObjective;
