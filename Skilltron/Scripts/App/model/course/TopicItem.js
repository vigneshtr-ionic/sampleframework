Utils.namespace("Skilltron.model");

Skilltron.model.TopicItem = (function () {
    var TopicItemClass = function (topicItemData) {
        topicItemData = topicItemData || {};
        this.planItemId = topicItemData.planItemId || 0;
        this.topicItemId = topicItemData.topicItemId || 0;
        this.topicItemType = topicItemData.topicItemType || TopicItemClass.TopicItemTypes.ACTIVITY;
        this.topicItemSequence = topicItemData.topicItemSequence || 0;
        this.isPersonalized = topicItemData.isPersonalized || false;
        this.topicItemObject = topicItemData.topicItem ? this.initTopicItemObject(topicItemData.topicItem) : null;

        this.isLaunched = topicItemData.isLaunched === true;
        this.completionCount = topicItemData.completionCount || 0;

        this.tr_inEditMode = false;

        this.groupName = topicItemData.groupName || "";
    };

    Utils.extend(TopicItemClass.prototype, {
        initTopicItemObject: function (topicItemObject) {
            topicItemObject.isPersonalized = this.isPersonalized; // So that this can get set on the TopicItemObject's
            var object = null;
            switch (this.topicItemType) {
                case TopicItemClass.TopicItemTypes.INCLASSACTIVITY:
                case TopicItemClass.TopicItemTypes.ACTIVITY :
                    object = new Skilltron.model.Activity(topicItemObject);
                    break;
                case TopicItemClass.TopicItemTypes.CLASS:
                    object = new Skilltron.model.TopicLiveClass(topicItemObject);
                    break;
            }
            return object;
        },

        isTopicItemClass: function(){
            return (this.groupName.length > 0);
        },

        getTopicItemClassTitle: function(){
            return this.groupName;
        },

        setTopicItemClassTitle: function(itemGroupName){
            this.groupName = itemGroupName;
        },

        isTopicItemClassContainerHeader: function(){
            return false;
        },
        isTopicItemClassContainerButton: function(){
            return false;
        },

        setPlanItemId: function (planItemId) {
            if (!this.planItemId && planItemId > 0) { // This value is being set for newly created Topic
                this.setEditMode(false);
            }
            this.planItemId = planItemId;
        },

        getPlanItemId:function (){
            return this.planItemId;
        },

        getTopicItemId:function () {
            return this.topicItemId;
        },

        setTopicItemId: function (topicItemId) {
            this.topicItemId = topicItemId;
            switch (this.topicItemType) {
                case TopicItemClass.TopicItemTypes.INCLASSACTIVITY:
                case TopicItemClass.TopicItemTypes.ACTIVITY:
                    this.topicItemObject.setActivityId(topicItemId); // in Skilltron.model.Activity
                    break;
                case TopicItemClass.TopicItemTypes.CLASS:
                    this.topicItemObject.setClassId(topicItemId); // calling setName on Skilltron.model.TopicLiveClass
                    break;
            }
        },

        setTopicItemSequence: function (topicItemSequence) {
            this.topicItemSequence = topicItemSequence;
        },

        setTopicItemName: function (name) {
            switch (this.topicItemType) {
                case TopicItemClass.TopicItemTypes.INCLASSACTIVITY:
                case TopicItemClass.TopicItemTypes.ACTIVITY:
                    this.topicItemObject.setName(name); // calling setName on Skilltron.model.Activity
                    break;
                case TopicItemClass.TopicItemTypes.CLASS:
                    this.topicItemObject.setName(name); // calling setName on Skilltron.model.TopicLiveClass
                    break;
            }
        },

        isLiveClass: function () {
            return this.topicItemType === TopicItemClass.TopicItemTypes.CLASS;
        },

        isInclassActivity: function () {
            return this.topicItemType === TopicItemClass.TopicItemTypes.INCLASSACTIVITY;
        },

        setLiveClassConfig: function (config) {
            this.topicItemObject.liveSessionId = config.liveSessionId;
            this.topicItemObject.prepareUrl = config.prepareUrl;
        },

        getLiveClassConfig: function () {
            return {
                liveSessionId: this.topicItemObject.liveSessionId,
                prepareUrl: this.topicItemObject.prepareUrl
            };
        },

        getActivityType: function () {
            return this.topicItemObject.activityType;
        },

        getActivityId:function () {
            return this.topicItemObject.activityId;
        },
        getTopicItemType: function(){
            return this.topicItemType;
        },
        setTopicItemType: function(type){
            this.topicItemType = type;
        },
        canReorder: function(){
            // Clients want to re-order after launch
            return true; // !this.isLaunched;
        },

        getDisplayConfig: function (isOnlineEdu) {
            var typeName, iconCls, name, itemTypeCls;
            // to check can be removed
            if(this.topicItemObject == null){
                return {
                    name: "",
                    typeName: "",
                    iconCls: "icon-home",
                    itemTypeCls: "icon-home"
                };
            }
            switch (this.topicItemType) {
                case TopicItemClass.TopicItemTypes.INCLASSACTIVITY:
                case TopicItemClass.TopicItemTypes.ACTIVITY:
                    var displayMeta = this.topicItemObject.getActivityTypeDisplayMeta();
                    typeName = displayMeta.typeName;
                    iconCls = displayMeta.iconCls;
                    itemTypeCls = this.topicItemType === TopicItemClass.TopicItemTypes.ACTIVITY ?
                        "icon-home" : "icon-activities";
                    name = this.topicItemObject.name;
                    break;
                case TopicItemClass.TopicItemTypes.CLASS:
                    typeName = "Class";
                    iconCls = "icon-whiteboard";
                    // itemTypeCls should present in case of online delivery model
                    if(isOnlineEdu){
                        itemTypeCls = "icon-live-interaction";
                    }else{
                        itemTypeCls = "icon-activities";
                    }
                    name = this.topicItemObject.className;
                    break;
            }
            return {
                name: name,
                typeName: typeName,
                iconCls: iconCls,
                itemTypeCls: itemTypeCls
            };
        },

        setEditMode: function (inEditMode) {
            this.tr_inEditMode = inEditMode;
        },

        isEditMode: function () {
            return this.tr_inEditMode;
        },

        isCompleted: function () {
            return this.topicItemObject.isCompleted;
        },

        getCompletionDate: function () {
            return new Date(this.topicItemObject.completionDate);
        },

        isTopicItemLaunched:function(){
            return this.isLaunched;
        }

    });


    //// ENUM

    TopicItemClass.TopicItemTypes = {
        ACTIVITY: 1,
        CLASS: 2,
        INCLASSACTIVITY:3
    };

    return TopicItemClass;
})();

module.exports = Skilltron.model.TopicItem;
