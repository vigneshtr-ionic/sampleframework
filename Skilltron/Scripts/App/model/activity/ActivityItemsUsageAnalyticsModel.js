Utils.namespace("Skilltron.activity.model");

Skilltron.activity.model.ActivityItemsUsageAnalyticsModel = (function () {
    var ActivityItemsUsageAnalyticsModelClass = function (config) {
        config = config || {};
        this.activityItemsCount = config.activityItemsCount || 0;
        this.previousUsageAnalytics = this.curateBadDataInPreviousUsageAnalytics(config.previousUsageAnalytics) || []; // Array of equal-sized int arrays
        this.aggregatedPreviousUsageAnalytics = this.aggregateAnalytics(this.previousUsageAnalytics);
        this.currentUsageAnalytics = config.currentUsageAnalytics || this.getBaseUsageAnalyticsObject(); // int array
        
    };

    Utils.extend(ActivityItemsUsageAnalyticsModelClass.prototype, {
        curateBadDataInPreviousUsageAnalytics:function (prevUsageAnalytics){
            if(prevUsageAnalytics instanceof Array){
                return prevUsageAnalytics.filter(function(analytics){
                    var canInclude= analytics instanceof Array && analytics.length===this.activityItemsCount 
                                    && analytics.every(function(item){ return typeof item==="number" });
                    return canInclude;
                },this);
            }
            return [];
            
        },
        aggregateAnalytics: function (analyticsCollection) {
            var aggregatedAnalytics = this.getBaseUsageAnalyticsObject();
            if(analyticsCollection instanceof Array){
                analyticsCollection.forEach(function (analyticsItem) {
                    if(analyticsItem instanceof Array){
                        analyticsItem.forEach(function (analyticsDataPoint, i) {
                            aggregatedAnalytics[i] += analyticsDataPoint;
                        })
                    }
                });
            }
            return aggregatedAnalytics;
        },

        getBaseUsageAnalyticsObject: function () {
            var a = [];
            for (var i = 0; i < this.activityItemsCount; i++) {
                a[i] = 0;
            }
            return a;
        },

        getCurrentUsageAnalytics: function () {
            return this.currentUsageAnalytics;
        },

        getPreviousAggUsageAnalytics: function(){
            return this.aggregatedPreviousUsageAnalytics;
        },

        updateCurrentUsageAnalytics: function (activityItemNumber, usageInMilliSeconds) {
            this.currentUsageAnalytics[activityItemNumber - 1] += usageInMilliSeconds;
        },

        isUsageAlreadyComplete: function () {
            return this.getUsageCompletionPercentage(false) === 100;
        },

        isUsageComplete: function () {
            return this.getUsageCompletionPercentage(true) === 100;
        },

        hasUsageBegun: function () {
            return this.getUsageCompletionPercentage(true) === 0;
        },

        isActivityItemComplete: function (itemNumber, overallUsage) {
            var i = itemNumber - 1;
            return overallUsage === true ? (this.aggregatedPreviousUsageAnalytics[i] + this.currentUsageAnalytics[i] > 0) :
                (this.aggregatedPreviousUsageAnalytics[i] > 0);
        },

        getUsageCompletionPercentage: function (overallUsage) {
            var completedPagesCount = 0, timeSpendOnPage;
            for (var i = 0; i < this.activityItemsCount; i++) {
                if (overallUsage === true) {
                    timeSpendOnPage = this.aggregatedPreviousUsageAnalytics[i] + this.currentUsageAnalytics[i];
                } else {
                    timeSpendOnPage = this.aggregatedPreviousUsageAnalytics[i];
                }
                if (timeSpendOnPage > 0) {
                    completedPagesCount++;
                }
            }
            return Math.ceil(100 * completedPagesCount / this.activityItemsCount);
        }
    });

    return ActivityItemsUsageAnalyticsModelClass;
})();

module.exports = Skilltron.activity.model.ActivityItemsUsageAnalyticsModel;
