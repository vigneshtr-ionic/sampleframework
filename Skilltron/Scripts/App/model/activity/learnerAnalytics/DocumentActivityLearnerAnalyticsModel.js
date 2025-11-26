Utils.namespace("Skilltron.activity.model");

Skilltron.activity.model.DocumentActivityLearnerAnalyticsModel = (function () {
    var DocumentActivityLearnerAnalyticsModelClass = function (config) {
        config = config || {};

        this.documentOverAllAnalytics = this.parseViewerExperienceDetails(config);
    };

    Utils.extend(DocumentActivityLearnerAnalyticsModelClass.prototype, {
        getDocumentOverAllAnalytics: function () {
            return this.documentOverAllAnalytics;
        },

        parseViewerExperienceDetails: function (config) {
            var documentViewAnalytics = config.viewerExperienceDetails || [];
            var documentPageCount = config.activityVolume || 0;

            var documentOverAllAnalytics = [];
            //Constructing an empty analytic info object for all pages.
            for (var i = 0; i < documentPageCount; i++) {
                documentOverAllAnalytics.push({
                    totalTimeSpent: 0,
                    averageTimeSpent: 0,
                    viewersCount: 0,
                    viewers: []
                });
            }

            // parsing json data and populating info for each document page.
            for (var i = 0; i < documentViewAnalytics.length; i++) {
                if (documentViewAnalytics[i].viewerExperienceData != '' && documentViewAnalytics[i].viewerExperienceData != "[]") {
                    var pageLevelDurationInfo = JSON.parse(documentViewAnalytics[i].viewerExperienceData);
                    for (j = 0; j < documentPageCount; j++) {
                        documentOverAllAnalytics[j].totalTimeSpent += pageLevelDurationInfo[j];
                        if (pageLevelDurationInfo[j] != 0) {
                            documentOverAllAnalytics[j].viewersCount++;
                            documentOverAllAnalytics[j].viewers.push({
                                userId: documentViewAnalytics[i].userId,
                                userName: documentViewAnalytics[i].userName,
                                firstName: documentViewAnalytics[i].firstName,
                                lastName: documentViewAnalytics[i].lastName,
                                userStatus: documentViewAnalytics[i].userStatus,
                                startDate: new Date(documentViewAnalytics[i].startDate + " UTC"),
                                endDate: new Date(documentViewAnalytics[i].endDate + " UTC"),
                                timeSpent: pageLevelDurationInfo[j]
                            });
                        }
                    }
                }
            }

            // calculating average for each document page.
            for (var i = 0; i < documentPageCount; i++) {
                documentOverAllAnalytics[i].averageTimeSpent = documentOverAllAnalytics[i].totalTimeSpent / documentViewAnalytics.length;
            }
            return documentOverAllAnalytics;
        }
    });
    return DocumentActivityLearnerAnalyticsModelClass;
})();

module.exports = Skilltron.activity.model.DocumentActivityLearnerAnalyticsModel;