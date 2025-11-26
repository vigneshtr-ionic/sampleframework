Utils.namespace("Skilltron.model");

Skilltron.model.Topic = (function () {
    var TopicClass = function (topicData) {
        topicData = topicData || {};
        this.topicId = topicData.topicId || 0;
        this.topicName = topicData.topicName || "";
        this.objectives = this.initObjectivesCollection (topicData.objectives || []);
        this.topicItems = this.init(topicData.topicItems || []);
        this.isPersonalized = topicData.isPersonalized || false;
        this.topicExecutionSummary = [];
        this.teacherResources = this.initResourceCollection(topicData.resources || []);
    };

    Utils.extend(TopicClass.prototype, {
        setName: function (topicName) {
            this.topicName = topicName;
        },
        init: function(topicItems){
            var items = [],currentClassName = "";
            topicItems.forEach(function(topicItemData,i){
                var topicItem =  new Skilltron.model.TopicItem(topicItemData);
                var newClassName = topicItem.getTopicItemClassTitle();
                var isCurrentTopicItemIsClass = topicItem.isTopicItemClass();
                if(currentClassName !== "" && currentClassName !== newClassName){
                    // add footer for previous item
                    var specialClassAdditionButton = new Skilltron.model.TopicItemClassContainer({
                        isClassEndDiv : true,
                        groupName : currentClassName
                    });
                    items.push(specialClassAdditionButton);
                    currentClassName = "";
                }

                if(isCurrentTopicItemIsClass && currentClassName !== newClassName){
                    // add header for current item
                    var specialClassLabel = new Skilltron.model.TopicItemClassContainer({
                        groupName : newClassName,
                        isClassHeaderDiv:true
                    });
                    items.push(specialClassLabel);
                    currentClassName = newClassName;
                }
                items.push(topicItem);
                if(isCurrentTopicItemIsClass && i+1 == topicItems.length){
                    // add footer only if this is last item
                    var specialClassAdditionButton = new Skilltron.model.TopicItemClassContainer({
                        isClassEndDiv : true,
                        groupName : newClassName
                    });
                    items.push(specialClassAdditionButton);
                }
            });
            return items;
        },
        initObjectivesCollection :function(objectiveDataCollection){
            return objectiveDataCollection.map(function(objectiveObject){
                return new Skilltron.model.TopicObjective(objectiveObject)
            });
        },
        initResourceCollection :function(resourceDataCollection){
            return resourceDataCollection.map(function(resourceObject){
                return new Skilltron.model.TopicResource(resourceObject)
            });
        },
        addObjective: function (objectiveData) {
            this.objectives.push(new Skilltron.model.TopicObjective(objectiveData));
        },
        addResource: function(resourceData){
            this.teacherResources.push(new Skilltron.model.TopicResource(resourceData));
        },
        removeObjective:function(toRemoveObjective){
            this.objectives.findAndRemove(function(objectiveItem){
                return objectiveItem.objectiveId === toRemoveObjective.objectiveId;
            });
        },
        removeResource:function(toRemoveResource){
            this.teacherResources.findAndRemove(function(resourceItem){
                return resourceItem.resourceId === toRemoveResource.resourceId;
            });
        },
        isTopicPersonalized: function(){
            return this.isPersonalized;
        },
        getTopicItemClassContainerNumber: function () {
            //getting latest class numberr
            var classTitles = [];
            if(this.topicItems.length === 0){
                return 0;
            }
            this.topicItems.forEach(function(item){
                var classTitle = item.getTopicItemClassTitle();
                if(!classTitles.contains(classTitle)){
                    if(classTitle.length > 0){
                        classTitles.push(classTitle);
                    }
                }
            });
            if(classTitles.length === 0){
                return 0;
            }
            return parseInt(classTitles[classTitles.length - 1].slice(-1));

        },

        addEmptyTopicItem: function (topicItemType, topicItem, itemGroupName) {
            topicItemType = topicItemType || Skilltron.model.TopicItem.TopicItemTypes.ACTIVITY;

            var newTopicItem;
            if (itemGroupName) {
                // insert activity inside special class
                var lastActivityInsideSpecialClassIndex = this.topicItems.findIndex(function(item) {
                    return (item.getTopicItemClassTitle() === itemGroupName && item.isTopicItemClassContainerButton());
                });
                newTopicItem = new Skilltron.model.TopicItem({
                    topicItemType: topicItemType,
                    topicItemSequence: this.topicItems.length,
                    topicItem: topicItem,
                    groupName: itemGroupName,
                    isPersonalized : this.isTopicPersonalized()
                });
                this.topicItems.splice(lastActivityInsideSpecialClassIndex, 0, newTopicItem);
            } else {
                newTopicItem = new Skilltron.model.TopicItem({
                    topicItemType: topicItemType,
                    topicItemSequence: this.topicItems.length,
                    topicItem: topicItem,
                    groupName: itemGroupName,
                    isPersonalized : this.isTopicPersonalized()
                });
                this.topicItems.push(newTopicItem);
            }
            return newTopicItem;
        },

        addEmptyAbstractClassContainerTopicItem: function(classCount){
            var abstractClassHeader = new Skilltron.model.TopicItemClassContainer({
                groupName : S.getLocaleText("common.class")+" "+classCount,
                isClassHeaderDiv:true
            });
            var abstractClassFooter = new Skilltron.model.TopicItemClassContainer({
                isClassEndDiv : true,
                groupName : S.getLocaleText("common.class")+" "+classCount
            });
            this.topicItems.push(abstractClassHeader,abstractClassFooter);
        },

        setTopicExecutionSummary: function(topicExecutionSummaryData){
            this.topicExecutionSummary = topicExecutionSummaryData;
        },

        setEmptyTopicExecutionSummary:function(data){
            this.topicExecutionSummary = data;
        },

        getBatchesForExecution:function(){
            return this.topicExecutionSummary.map(function(batchObject){
                var newbatch = new Skilltron.model.BatchAnalytics({batchId:batchObject.batchId,batchName:batchObject.batchName});
                return newbatch;
            });
        },

        addLaunchButtonsForNewlyAddedEntity: function(TopicItemAnalyticsClassObject){
            this.topicExecutionSummary.forEach(function(batch){
                batch.addTopicItemsForNewlyAddedElement(TopicItemAnalyticsClassObject);
            });
        },


        getTopicItemExecutionInfo: function(batchId,planItemId){
            if(this.topicExecutionSummary.length === 0){
                return;
            }
            var currentBatch = this.topicExecutionSummary.find(function(batch){
                return batch.batchId === batchId;
            });

            return currentBatch.getTopicItemExecutionInfo(planItemId);
        },

        setTopicAsPersonalized: function () {
            this.isPersonalized = true;
        },

        updateActivityCompletionDataLocally: function (batchId, topicItemId) {
            if(this.topicExecutionSummary.length === 0){
                return;
            }
            var currentBatch = this.topicExecutionSummary.find(function(batch){
                return batch.batchId === batchId;
            });

            currentBatch.decrementCompletionCountForTopicItem(topicItemId);
        }


    });

    return TopicClass;
})();

module.exports = Skilltron.model.Topic;
