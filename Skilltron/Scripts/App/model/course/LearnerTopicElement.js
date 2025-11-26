Utils.namespace("Skilltron.model");

Skilltron.model.LearnerTopicItem = (function (parentClass) {

    var LearnerTopicItemClass = function (config) {
        config = config || {};
        parentClass.call(this, config);
        if (config.topicItem) {
            this.dueDate = config.topicItem.dueDate || "";
            this.availableFromDate = config.topicItem.availableFromDate || "";
        }
    };

    Utils.extendClass(parentClass, LearnerTopicItemClass);

    Utils.extend(LearnerTopicItemClass.prototype, {
        initTopicItemObject: function (topicItemObject) {
            var object = null;
            switch (this.topicItemType) {
                case LearnerTopicItemClass.TopicItemTypes.INCLASSACTIVITY:
                case LearnerTopicItemClass.TopicItemTypes.ACTIVITY:
                    object = new Skilltron.model.LearnerActivity(topicItemObject);
                    break;
                case LearnerTopicItemClass.TopicItemTypes.CLASS:
                    //to-do learnertopicliveclass remaining
                    object = new Skilltron.model.TopicLiveClass(topicItemObject);
                    break;
            }
            return object;
        },

        isCompleted: function () {
            return this.topicItemObject.isCompleted;
        },

        // Overridden
        getLiveClassConfig: function () {
            return {
                liveSessionId: this.topicItemObject.liveSessionId,
                prepareUrl: this.topicItemObject.classUrl // student URL for class
            };
        },

        getCompletionDate: function () {
            return new Date(this.topicItemObject.completionDate);
        },

        getDueDate: function () {
            if (this.dueDate.length > 0) {
                return new Date(this.dueDate);
            } else {
                return null;
            }

        },
        isLiveClass: function () {
            return this.topicItemType === LearnerTopicItemClass.TopicItemTypes.CLASS;
        },
        isLiveClassLaunched: function () {
            return this.isLaunched;
        },

        getOfflineHelperUrl: function () {
            return this.topicItemObject.classUrl.replace("joinsession.html", "offlinehelper.html");
        },

        getApiMethodByActivityType: function (forceActivityTracking, isLearner) {
            forceActivityTracking = forceActivityTracking === true;
            switch (this.topicItemObject.activityType) {
                case Skilltron.model.Activity.ActivityTypes.QUIZ:
					return "api/quiz/getQuizForParticipant?quizId={0}&isLearner={1}".format(this.topicItemObject.activityId, isLearner);
                case Skilltron.model.Activity.ActivityTypes.DIGITAL_WHITEBOARD:
                    return "api/activity/getDocumentActivityDetails/{0}/{1}/{2}".format(this.topicItemObject.activityId, forceActivityTracking, isLearner);
                case Skilltron.model.Activity.ActivityTypes.VIDEO:
                    return "api/activity/getVideoActivityDetails/{0}/{1}/{2}?secure=true".format(this.topicItemObject.activityId, forceActivityTracking, isLearner);
                case Skilltron.model.Activity.ActivityTypes.WEBLINK:
                case Skilltron.model.Activity.ActivityTypes.YOUTUBE_VIDEO:
                    return "api/activity/getActivityById/{0}/{1}/{2}".format(this.topicItemObject.activityId, forceActivityTracking, isLearner);
                default:
                    return "api/activity/getActivityById/{0}/{1}/{2}".format(this.topicItemObject.activityId, forceActivityTracking, isLearner);
            }
        },

        isTopicItemAvailableToStudent: function () {
            return (this.availableFromDate === "") || (moment(this.availableFromDate).isSameOrBefore(moment(), 'day'));
        }

    });

    //// ENUM
    LearnerTopicItemClass.TopicItemTypes = {
        ACTIVITY: 1,
        CLASS: 2,
        INCLASSACTIVITY: 3
    };

    return LearnerTopicItemClass

})(Skilltron.model.TopicItem);

module.exports = Skilltron.model.LearnerTopicItem;
