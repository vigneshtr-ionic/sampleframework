Utils.namespace("Skilltron.model.analytics");

Skilltron.model.analytics.AttendanceReport = (function () {
    var AttendanceReportClass = function (config) {
        config = config || {};
        this.analyticsData = config.analyticsData;
        this.metaDataList = null;
        this.students = [];
        this.init();
    };
    Utils.extend(AttendanceReportClass.prototype, {
        init: function () {
            // Separating activeStudents and inactiveStudents
            this.analyticsData.sessionParticipants.forEach(function (sessionParticipant, index) {
                sessionParticipant.identifier = index;
                sessionParticipant.displayName = sessionParticipant.firstName + " " + sessionParticipant.lastName;
                if (sessionParticipant.isGuest) {
                    sessionParticipant.displayName = sessionParticipant.displayName + " ({0}) ".format(S.getLocaleText("common.guest"));
                }
                /*if (sessionParticipant.participationLogs.length > 0 && sessionParticipant.recordingViews.length > 0 ) {
                    this.students.liveAndReplayAttended.push(sessionParticipant);
                } else if(sessionParticipant.participationLogs.length > 0 && sessionParticipant.recordingViews.length == 0) {
                    this.students.liveOnlyAttended.push(sessionParticipant);
                }
                else if(sessionParticipant.participationLogs.length == 0 && sessionParticipant.recordingViews.length  > 0) {
                    this.students.replayOnlyAttended.push(sessionParticipant);
                }
                else if(sessionParticipant.participationLogs.length ==  0 && sessionParticipant.recordingViews.length == 0) {
                    this.students.liveNorReplayAttended.push(sessionParticipant);
                }*/
                var replayData = {
                    recordingViews: sessionParticipant.recordingViews,
                    totalDuration: this.getRecordingDuration() / 1000,
                    startTime: this.getSessionStartTime(),
                    segmentDuration: 5
                };
                if (sessionParticipant.recordingViews.length > 0) {
                    var analyticsData = [];
                    for (var i = 0; i < sessionParticipant.recordingViews.length; i++) {
                        analyticsData.push(JSON.parse(sessionParticipant.recordingViews[i].viewedMetaData));
                    }
                    sessionParticipant.replayAnalytics = this.getAggregatedAnalytics(analyticsData);
                }
                else {
                    sessionParticipant.replayAnalytics = {
                        totalViewedDuration: 0,
                        analytics: []
                    };
                }
                this.students.push(sessionParticipant);
            }, this);
        },
        getAggregatedAnalytics: function (analyticsCollection) {
            var allAnalyticsItems = [];
            analyticsCollection.forEach(function (analyticsCollectionItem) {
                allAnalyticsItems.splice.apply(allAnalyticsItems, [allAnalyticsItems.length, 0].concat(analyticsCollectionItem));
            });
            if (allAnalyticsItems.length < 1) { // Just a safety check, for 0 items in allAnalyticsItems array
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
                    } else {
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
            var updatedWithTime = [];
            var totalViewedDuration = 0;
            for (var i = 0; i < aggregatedAnalyticsItems.length; i++) {
                totalViewedDuration += (aggregatedAnalyticsItems[i].end - aggregatedAnalyticsItems[i].start) / 1000;
                updatedWithTime.push({
                    startTime: moment(this.getSessionStartTime()).add(aggregatedAnalyticsItems[i].start / 1000, "seconds"),
                    endTime: moment(this.getSessionStartTime()).add(aggregatedAnalyticsItems[i].end / 1000, "seconds")
                })
            }
            /* console.log("aggregatedAnalyticsItems : ");
            aggregatedAnalyticsItems.forEach(function (o) {
                console.log(toString(o));
            }); */
            return {
                totalViewedDuration: totalViewedDuration,
                analytics: updatedWithTime
            };
        },

        getStudents: function (status) {
            var students = this.students.filter(function (sessionParticipant) {
                var result = true;
                switch (status) {
                    case AttendanceReportClass.AttendanceStatus.LIVE_AND_REPLAY:
                        result = (sessionParticipant.participationLogs.length > 0 && sessionParticipant.recordingViews.length > 0);
                        break;
                    case AttendanceReportClass.AttendanceStatus.LIVE_ONLY:
                        result = sessionParticipant.participationLogs.length > 0 && sessionParticipant.recordingViews.length === 0;
                        break;
                    case AttendanceReportClass.AttendanceStatus.REPLAY_ONLY:
                        result = (sessionParticipant.participationLogs.length === 0 && sessionParticipant.recordingViews.length > 0);
                        break;
                    case AttendanceReportClass.AttendanceStatus.NONE:
                        result = (sessionParticipant.participationLogs.length === 0 && sessionParticipant.recordingViews.length === 0);
                        break;
                }
                return result;
            });
            return students;
        },
        getRecordingDuration: function () {
            return this.analyticsData.recordingDuration;
        },
        getSessionStartTime: function () {
            return this.analyticsData.deliveredOn;
        },
        getClassDurationLogs: function () {
            return this.analyticsData.classDurationLogs;
        },
        getStudentCount: function () {
            return this.analyticsData.studentCount;
        },
        getGuestCount: function () {
            return this.analyticsData.guestCount;
        },
        getData: function () {
            return this.analyticsData;
        }
    });

    AttendanceReportClass.AttendanceStatus = {
        LIVE_AND_REPLAY: 1,
        LIVE_ONLY: 2,
        REPLAY_ONLY: 3,
        NONE: 4
    };

    return AttendanceReportClass;
})();
module.exports = Skilltron.model.analytics.AttendanceReport;