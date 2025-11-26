Utils.namespace("Skilltron.activity.model");

Skilltron.activity.model.VideoActivityLearnerAnalyticsModel = (function () {
    var VideoActivityLearnerAnalyticsModelClass = function (config) {
        config = config || {};

        this.videoAnalyticData = this.parseViewerExperienceDetails(config);
    };

    Utils.extend(VideoActivityLearnerAnalyticsModelClass.prototype, {
        getVideoAnaluticData : function () {
            return this.videoAnalyticData;
        },

        parseViewerExperienceDetails: function (config) {
            var videoViewAnalytics = config.viewerExperienceDetails || [];
            var videoDuration = config.activityVolume || 0;
            var segmentDuration = config.segmentDuration || 0;

            var overallAnalytics = [];
            //Constructing empty analytics data.
            for (var i = 0; i <= Math.floor(videoDuration / segmentDuration); i++) {
                overallAnalytics[i] = 0;
            }

            if (videoViewAnalytics.length > 0) {
                for (i = 0; i < videoViewAnalytics.length; i++) {
                    if (videoViewAnalytics[i].viewerExperienceData != '' && videoViewAnalytics[i].viewerExperienceData != '[]') {
                        var viewAnalytics = JSON.parse(videoViewAnalytics[i].viewerExperienceData);
                        for (var j = 0; j < viewAnalytics.length; j++) {
                            var lastUpdatedSegment = -1;
                            //converting milliseconds to seconds first with math.round and then separating with 5 secs chunk.
                            for (var segment = Math.floor(Math.round(viewAnalytics[j].start / 1000) / segmentDuration); segment <= Math.floor(Math.round(viewAnalytics[j].end / 1000) / segmentDuration); segment++) {
                                if (viewAnalytics[j].start == viewAnalytics[j].end) continue; // this ensure trivial views are not recorded
                                if (segment != lastUpdatedSegment) {  // to ensure the same segment does not get updated again
                                    overallAnalytics[segment]++;
                                    lastUpdatedSegment = segment;
                                }
                            }
                        }
                    }
                }
            }
            return overallAnalytics;
        }
    });
    return VideoActivityLearnerAnalyticsModelClass;
})();

module.exports = Skilltron.activity.model.VideoActivityLearnerAnalyticsModel;