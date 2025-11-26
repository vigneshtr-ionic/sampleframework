Utils.namespace("Skilltron.model");

Skilltron.model.TopicItemAnalytics = (function () {
    var TopicItemAnalyticsClass = function (topicItemAnalyticsData) {
        topicItemAnalyticsData = topicItemAnalyticsData || {};
        this.topicId = topicItemAnalyticsData.topicId;
        this.topicItemId = topicItemAnalyticsData.topicItemId;
        this.planItemId = topicItemAnalyticsData.planItemId;
        this.isLaunched = topicItemAnalyticsData.isLaunched || false;
        this.launchedOn = topicItemAnalyticsData.launchedOn ? moment(topicItemAnalyticsData.launchedOn) : null;
        this.isCompleted = topicItemAnalyticsData.isCompleted || false;
        this.completionCount = topicItemAnalyticsData.completionCount || 0;
        this.completionDate = topicItemAnalyticsData.completionDate;
        this.publishedDate = topicItemAnalyticsData.publishedDate;
        this.topicItemType = topicItemAnalyticsData.topicItemType;
        this.liveSessionId = topicItemAnalyticsData.liveSessionId || 0; // Relates to the Execution-level session id for a live class
        this.isLiveClass = (TopicItemAnalyticsClass.TopicItemTypes.CLASS === topicItemAnalyticsData.topicItemType);

        this.replayUrl = null;
        this.dueDate = topicItemAnalyticsData.dueDate;
        this.availableFromDate = topicItemAnalyticsData.availableFromDate;
        this.itemMetaData = topicItemAnalyticsData.itemMetaData ? JSON.parse(topicItemAnalyticsData.itemMetaData) : {};
    };

    Utils.extend(TopicItemAnalyticsClass.prototype, {
        isLaunched: function () {
            return this.isLaunched;
        },

        getLaunchDate: function () {
            return this.launchedOn;
        },

        isLiveClass: function () {
            return (TopicItemAnalyticsClass.TopicItemTypes.CLASS === this.topicItemType);
        },


        getCompletionCount: function (){
            return this.completionCount;
        },

        decrementCompletionCount:function(){
            this.completionCount -= 1;
        },

        getCompletionDate: function (){
            return this.completionDate;
        },

        isLiveClassScheduled: function(){
            return this.itemMetaData.sessionStartDate != null;
        },

        getScheduledDateForLiveClass: function(){
            return this.itemMetaData.sessionStartDate;
        },

        getLiveClassScheduledDurationInMinutes: function(){
            return this.itemMetaData.sessionDuration;
        },

        getReplayUrl: function(){
            return this.itemMetaData.replayUrl;
        },

        getGuestUrl: function(){
            return this.itemMetaData.guestUrl;
        },

        setGuestUrl: function (guestUrl){
            this.itemMetaData.guestUrl = guestUrl;
        },

        setScheduleForLiveClass: function(classDate, classDuration){
            this.itemMetaData.sessionStartDate = classDate;
            this.itemMetaData.sessionDuration = classDuration;
        },

        getDueDate: function() {
            return this.dueDate;
        },

        getAvailableFromDate:function(){
            return this.availableFromDate;
        },

        updateDueDate: function(dueDateValue) {
            return this.dueDateValue;
        },

        isLiveClassPreparedOrStarted: function(){
            return this.liveSessionId !== 0;
        },

        setPrepareData:function(data){
            this.liveSessionId = data.sessionId;
            this.itemMetaData = data;
        }

    });

    TopicItemAnalyticsClass.TopicItemTypes = {
        ACTIVITY: 1,
        CLASS: 2,
        INCLASSACTIVITY:3
    };



    return TopicItemAnalyticsClass;
})();

module.exports = Skilltron.model.TopicItemAnalytics;
