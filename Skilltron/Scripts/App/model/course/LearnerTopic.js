Utils.namespace("Skilltron.model");

Skilltron.model.LearnerTopic = (function (parentClass) {
    var LearnerTopicClass = function (topicData) {
        topicData = topicData || {};
        parentClass.call(this, topicData);
    };

    Utils.extendClass(parentClass, LearnerTopicClass);

    Utils.extend(LearnerTopicClass.prototype, {
        init: function(topicItems){
            var items = [],currentClassName = "";
            topicItems.forEach(function(topicItemData,i){
                var topicItem =  new Skilltron.model.LearnerTopicItem(topicItemData);
                if(topicItem.isTopicItemClass()){
                    var newClassName = topicItem.getTopicItemClassTitle();
                    if(currentClassName !== newClassName){
                        var specialClassLabel = new Skilltron.model.TopicItemClassContainer({
                            groupName : newClassName,
                            isClassHeaderDiv:true
                        });
                        items.push(specialClassLabel);
                        currentClassName = newClassName;
                    }
                }
                items.push(topicItem);
            });
            return items;
        }
    });

    return LearnerTopicClass;
})(Skilltron.model.Topic);

module.exports = Skilltron.model.LearnerTopic;
