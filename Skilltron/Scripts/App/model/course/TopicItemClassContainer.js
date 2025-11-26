Utils.namespace("Skilltron.model");

Skilltron.model.TopicItemClassContainer = (function (parentClass) {
    var TopicItemClassContainerClass = function (item) {
        this.isClassEndDiv = item.isClassEndDiv || false;
        this.groupName = item.groupName || "";
        this.isClassHeaderDiv = item.isClassHeaderDiv || false;
        parentClass.call(this, item);


    };
    Utils.extendClass(parentClass, TopicItemClassContainerClass);

    Utils.extend(TopicItemClassContainerClass.prototype, {
        isTopicItemClassContainerHeader: function(){
            return this.isClassHeaderDiv;
        },
        isTopicItemClassContainerButton: function(){
            return this.isClassEndDiv;
        }
    });


    return TopicItemClassContainerClass;
})(Skilltron.model.TopicItem);

module.exports = Skilltron.model.TopicItemClassContainer;
