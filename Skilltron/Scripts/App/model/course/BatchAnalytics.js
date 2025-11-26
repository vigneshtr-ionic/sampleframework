Utils.namespace("Skilltron.model");

Skilltron.model.BatchAnalytics = (function () {
    var BatchAnalyticsClass = function (batchAnalyticsData) {
        batchAnalyticsData = batchAnalyticsData || {};
        this.batchId = batchAnalyticsData.batchId,
        this.batchName = batchAnalyticsData.batchName,
        this.size = batchAnalyticsData.size||batchAnalyticsData.batchSize || 1,
        this.batchTeachers = this.teacherInit(batchAnalyticsData.batchTeachers || []),
        this.topicItems = (batchAnalyticsData.topicItems || []).map(function (topicItemData) {
            return new Skilltron.model.TopicItemAnalytics(topicItemData);
        });
        this.isBatchSelectedInAnalytics = true;
    };

    Utils.extend(BatchAnalyticsClass.prototype, {
        teacherInit:function (batchTeacherCollection) {
            batchTeacherCollection.forEach(function(teacherUser){
                teacherUser.label = "{0} {1}".format(teacherUser.firstName,teacherUser.lastName);
            });
            if(batchTeacherCollection.length > 0){
                batchTeacherCollection.push({
                    userId:"allTeachers",
                    label:"All Teachers",
                    userName:"All Teachers",
                    value:"allTeachers",
                    isSelected:true
                })
            }
            return batchTeacherCollection;
        },

        addTopicItemsForNewlyAddedElement: function(topicItemAnalyticsObject){
            this.topicItems.push(new Skilltron.model.TopicItemAnalytics(topicItemAnalyticsObject));
        },

        getTopicItemExecutionInfo: function(planItemId){
            return this.topicItems.find(function (topicItemExecution) {
                return topicItemExecution.planItemId === planItemId;
            });
        },

        includeInAnalytics: function(){
            this.isBatchSelectedInAnalytics = false;
        },

        excludeInAnalytics: function(){
            this.isBatchSelectedInAnalytics = true;
        },

        isBatchShown:function(){
            return this.isBatchSelectedInAnalytics;
        },
        checkAndIncludeBatch:function(selectedTeacherIds){

            if(selectedTeacherIds.contains("allTeachers")){
                if(selectedTeacherIds[selectedTeacherIds.length - 1] === "allTeachers"){
                    // newly selected option is All Teacher
                    this.batchTeachers.forEach(function(teacherUser){
                        if(teacherUser.userId === "allTeachers"){
                            teacherUser.isSelected = true;
                        }else{
                            teacherUser.isSelected= false;
                        }

                    });
                }else{
                    // previously selected teacher is ALLTEACHER
                    // so REmove ALLTEACHER and display Selected teachers only
                    this.batchTeachers.forEach(function(teacherUser){
                        if(teacherUser.userId === "allTeachers"){
                            teacherUser.isSelected = false;
                        }else{
                            if(selectedTeacherIds.contains(teacherUser.userId)){
                                teacherUser.isSelected= true;
                            }
                        }

                    });
                }
            }else{
                this.batchTeachers.forEach(function(teacherUser){
                    if(selectedTeacherIds.contains(teacherUser.userId)){
                        teacherUser.isSelected = true;
                    }else{
                        teacherUser.isSelected = false;
                    }
                });
            }

            var index = this.batchTeachers.findIndex(function(item){
                return (item.userId !=="allTeachers") && selectedTeacherIds.contains(item.userId);
            });

            if(selectedTeacherIds.contains("allTeachers")){
                if(selectedTeacherIds[selectedTeacherIds.length - 1] === "allTeachers"){
                    index = this.batchTeachers.findIndex(function(item){
                        return selectedTeacherIds.contains(item.userId);
                    });
                }
            }

            if(index === -1){
                // this batch does not contains any selected teacher
                this.includeInAnalytics();
            }else{
                this.excludeInAnalytics();
            }
        },

        decrementCompletionCountForTopicItem:function(topicItemId){
            var topicItem = this.topicItems.find(function (topicItemExecution) {
                return topicItemExecution.topicItemId === topicItemId;
            });
            if (topicItem) {
                topicItem.decrementCompletionCount();
            }
        }

    });

    return BatchAnalyticsClass;
})();

module.exports = Skilltron.model.BatchAnalytics;
