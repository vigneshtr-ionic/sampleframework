Utils.namespace("Skilltron.model.video");

Skilltron.model.video.VideoActivity = (function (parentClass) {

    var VideoActivityClass = function (config, user) {
        config = config || {};

        this.interactiveQuestions = this.initInteractiveQuestions(config.interactiveQuestions || []);
        //answers if previously submitted
        var restrictedViewConfigObj = {};
        if (user) {
            var restrictedViewsConfig = user.getSettingValue(Skilltron.model.ApplicationSettingTypes.RESTRICT_VIDEO_VIEWS);
            if (restrictedViewsConfig) {
                restrictedViewConfigObj = JSON.parse(restrictedViewsConfig);
            }
        }
        this.activityMetaInformation = config.activityMetaInformation ? JSON.parse(config.activityMetaInformation) : restrictedViewConfigObj;
        this.userAnsweredQuestionIds = config.userAnsweredQuestionIds || [];
        this.allowedViewCount = config.allowedViewCount || 0;
        this.cumulativeFileSize = config.cumulativeFileSize || 0;
        this.activityType = Skilltron.model.Activity.ActivityTypes.VIDEO;
        this.isAudioActivity = Skilltron.model.FileProcessing.SupportedAudioFileExtensions.some( ext => config.extension?.toLowerCase() === ext )  || false;
        this.cumulativeTimeSpent = config.cumulativeTimeSpent || 0;
        parentClass.call(this, config);
    };

    Utils.extendClass(parentClass, VideoActivityClass);

    Utils.extend(VideoActivityClass.prototype, {
        initInteractiveQuestions: function (interactiveQuestions) {
            var toReturn = [];
            interactiveQuestions.forEach(function (questionData) {
                var videoInteractiveQuestion =
                    Skilltron.model.video.VideoInteractiveQuestion.deserializeFromSavedData(questionData);
                toReturn.push(videoInteractiveQuestion);
            }, this);
            return toReturn;
        },
        toAllowLimitedViewsConfiguration: function () {
            return this.activityMetaInformation.allowedViewCount != undefined;
        },
        hasExceededViewingLimit: function (viewedCount) {
            if (this.allowedViewCount > 0 && viewedCount >= this.activityMetaInformation.allowedViewCount) {
                return true;
            } else {
                return false;
            }
        },

        getInteractiveQuestionLocations: function () {
            return this.interactiveQuestions.map(function (quizQuestion) {
                return quizQuestion.timeToProjectQuestion / 1000;
            });
        }
    });

    return VideoActivityClass;

})(Skilltron.model.document.DocumentActivity);

module.exports = Skilltron.model.video.VideoActivity;
