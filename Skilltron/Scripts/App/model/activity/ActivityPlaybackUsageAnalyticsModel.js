Utils.namespace("Skilltron.activity.model");

Skilltron.activity.model.ActivityPlaybackUsageAnalyticsModel = (function () {
    var ActivityPlaybackUsageAnalyticsModelClass = function (config) {
        config = config || {};

        this.playbackDuration = config.playbackDuration || 0;
        this.viewedCount = config.viewedCount || 0;
        this.activityMetaInformation = config.activityMetaInformation;
        this.previousUsageAnalytics = this.curateBadDataInPreviousUsageAnalytics(config.previousUsageAnalytics) || [];  // Array of int arrays
        this.viewCountAnalyticsData = JSON.parse(JSON.stringify(this.previousUsageAnalytics));
        this.aggregatedPreviousUsageAnalytics = this.aggregateAnalytics(this.previousUsageAnalytics);
        this.currentUsageAnalytics = config.currentUsageAnalytics || this.getBaseUsageAnalyticsObject(); // int array
        if(this.activityMetaInformation){
            this.initViewCountWithDurationThreshold();
        }
        
    };

    Utils.extend(ActivityPlaybackUsageAnalyticsModelClass.prototype, {
        curateBadDataInPreviousUsageAnalytics:function(prevUsageAnalytics){
            var curatedAnalytics=[];
            if(prevUsageAnalytics instanceof Array){
                prevUsageAnalytics.forEach(function(analytics){
                    var curatedAnalyticsItem=[];
                    if(analytics instanceof Array){
                        analytics.forEach(function(analyticsItem){
                            var canInclude=typeof analyticsItem==="object" && analyticsItem.hasOwnProperty("start") 
                                        && analyticsItem.hasOwnProperty("end");
                            if(canInclude){
                                curatedAnalyticsItem.push(analyticsItem);
                            }
                        });
                    }
                    curatedAnalytics.push(curatedAnalyticsItem);
                });
                return curatedAnalytics;
            }
        },
        setPlaybackDuration: function (duration) {
            this.playbackDuration = duration;
        },

        getPlaybackDuration: function () {
            return this.playbackDuration;
        },

        getViewedCount:function () {
            return this.viewedCount;
        },
        initViewCountWithDurationThreshold:function () {
            var restrictedViewConfigJson;
            var allAnalyticsItems = [];
            var overallAnalytics= [];
            var segmentDuration = 5;
            //Constructing empty analytics data.
            for (var i = 0; i <= Math.floor(this.playbackDuration / segmentDuration); i++) {
                overallAnalytics[i] = 0;
            }
            if(this.viewCountAnalyticsData instanceof Array){
                this.viewCountAnalyticsData.forEach(function(chunks, i){
                    var lastUpdatedSegment = -1;
                    if(chunks instanceof Array){
                        chunks.forEach(function(chunk, j){
                            for (var segment = Math.floor(Math.round(chunk.start / 1000) / segmentDuration); segment <= Math.floor(Math.round(chunk.end / 1000) / segmentDuration); segment++) {
                                if (chunk.start == chunk.end) continue; // this ensure trivial views are not recorded
                                if (segment != lastUpdatedSegment) {  // to ensure the same segment does not get updated again
                                    overallAnalytics[segment]++;
                                    lastUpdatedSegment = segment;
                                }
                            }
                        }, this);
                    }
                },this);
            }
            
            for(var viewCount = 1; viewCount <= this.activityMetaInformation.allowedViewCount; viewCount++){
                var currentViewedSegments = 0;
                for(var analytics = 0; analytics < overallAnalytics.length; analytics++){
                    if(overallAnalytics[analytics] >= viewCount){
                        currentViewedSegments++;
                    }
                }
                if((currentViewedSegments/overallAnalytics.length) * 100 >= this.activityMetaInformation.durationThresholdPercentage){
                    this.viewedCount++;
                }
            }
        },

        aggregateAnalytics: function (analyticsCollection) {
            var allAnalyticsItems = [];
            if(analyticsCollection instanceof Array){
                analyticsCollection.forEach(function (analyticsCollectionItem) {
                    allAnalyticsItems.splice.apply(allAnalyticsItems, [allAnalyticsItems.length, 0].concat(analyticsCollectionItem));
                });
            }
            
            if (allAnalyticsItems.length <= 1) { // Just a safety check, for 0 items in allAnalyticsItems array
                return allAnalyticsItems;
            }

            // First, Arrange in increasing order of each item's start property
            allAnalyticsItems.sort(function (item1, item2) {
                return item1.start - item2.start;
            });


            // Push the first item from allAnalyticsItems into the result collection
            var aggregatedAnalyticsItems = [allAnalyticsItems[0]];
            /* var toString = function (o) {
                return "{ " + o.start + " to " + o.end + " }";
            }; */

            // Define a routine to check and merge analytics items
            var checkAndMergeAnalyticsItemIntoResultCollection = function (analyticsItem) {
                var merged = false, currentItem;
                for (var i = 0; i < aggregatedAnalyticsItems.length; i++) {
                    currentItem = aggregatedAnalyticsItems[i];

                    // If analyticsItem's start falls between currentItem's start and end, then merge
                    if (currentItem.start <= analyticsItem.start && analyticsItem.start <= currentItem.end) {
                        currentItem.start = Math.min(currentItem.start, analyticsItem.start);
                        currentItem.end = Math.max(currentItem.end, analyticsItem.end);
                        merged = true;
                        // console.log("currentItem {0} merged with analyticsItem {1}".format(toString(currentItem), toString(analyticsItem)));
                        break;
                    }  else {
                        // Do nothing, proceed to assess the next item in aggregatedAnalyticsItems
                        // console.log("currentItem {0} NOT merged with analyticsItem {1}".format(toString(currentItem), toString(analyticsItem)));
                    }
                }

                if (!merged) {
                    aggregatedAnalyticsItems.push(analyticsItem);
                }
            };

            // Iterate over all remaining items from allAnalyticsItems, and merge with result collection
            var remainingItems = allAnalyticsItems.slice(1);
            remainingItems.forEach(checkAndMergeAnalyticsItemIntoResultCollection);

            /* console.log("aggregatedAnalyticsItems : ");
            aggregatedAnalyticsItems.forEach(function (o) {
                console.log(toString(o));
            }); */
            return aggregatedAnalyticsItems;
        },

        getBaseUsageAnalyticsObject: function () {
            return [];
        },

        getCurrentUsageAnalytics: function () {
            return this.currentUsageAnalytics;
        },
        getTotalPlaybackPercentage:function () {
            var duration = 0;
            this.currentUsageAnalytics.forEach(function (usageData, i) {
                duration += (usageData.end - usageData.start);
            });
           return  parseInt(duration / this.playbackDuration * 100) ;
        },
        updateCurrentUsageAnalytics: function (newUsagePacket, usageMetric) {
            usageMetric = parseInt(usageMetric * 1000);
            // If currentUsageAnalytics array is empty, add an item to it, when newUsagePacket value is false
            // Such a case seems to be triggered on flowplayer in a mobile device (viz Android chrome).
            if (newUsagePacket || this.currentUsageAnalytics.length === 0) {
                this.currentUsageAnalytics.push({start: usageMetric, end: usageMetric});
            } else {
                /*if (this.currentUsageAnalytics.length === 0) {
                    console.log("ActivityPlaybackUsageAnalyticsModel.updateCurrentUsageAnalytics() " +
                        "called on an empty array, to update 'end' to " + usageMetric);
                    return;
                }*/
                this.currentUsageAnalytics[this.currentUsageAnalytics.length - 1].end = usageMetric;
            }
        },

        isUsageAlreadyComplete: function () {
            // Changing completion threshold to 95 percent to avoid users reporting issues related to 
            // completion (due to potential seconds to milliseconds mismatch)
            return this.getUsageCompletionPercentage(false) >= 95; // === 100;
        },

        isUsageComplete: function () {
            // Changing completion threshold to 95 percent to avoid users reporting issues related to 
            // completion (due to potential seconds to milliseconds mismatch)
            return this.getUsageCompletionPercentage(true) >= 95; // === 100;
        },

        hasUsageBegun: function () {
            return this.getUsageCompletionPercentage(true) === 0;
        },

        hasLocationBeenSeen: function (playbackLocation) {
            playbackLocation = playbackLocation || 0;
            var locationPercentage = 100 * playbackLocation / this.playbackDuration;
            return this.getUsageCompletionPercentage(true) >= locationPercentage;
        },

        getUsageCompletionPercentage: function (overallUsage) {
            var aggregatedTimeSpent = 0, analyticsCollectionToEvaluate;
            if (overallUsage) {
                analyticsCollectionToEvaluate = this.aggregateAnalytics(
                    [this.aggregatedPreviousUsageAnalytics, this.currentUsageAnalytics]
                );
            } else {
                analyticsCollectionToEvaluate = this.aggregatedPreviousUsageAnalytics;
            }

            analyticsCollectionToEvaluate.forEach(function (analyticsItem) {
                aggregatedTimeSpent += analyticsItem.end - analyticsItem.start;
            });

            return Math.ceil(100 * aggregatedTimeSpent / this.playbackDuration);
        },

        getPlaybackAnalytics: function () {
            return this.aggregateAnalytics(
                [this.aggregatedPreviousUsageAnalytics, this.currentUsageAnalytics]
            );
        },

        getLastPlayedTimelineMarkerInMs: function() {
            var lastPlayedTimelineMarkerInMs = 0;
            this.previousUsageAnalytics.forEach(function (item) {
                item.forEach(function (obj) {
                    if (lastPlayedTimelineMarkerInMs < obj.end) {
                        lastPlayedTimelineMarkerInMs = obj.end;
                    }
                })
            });
            return lastPlayedTimelineMarkerInMs;
        }

    });

    return ActivityPlaybackUsageAnalyticsModelClass;
})();

module.exports = Skilltron.activity.model.ActivityPlaybackUsageAnalyticsModel;
