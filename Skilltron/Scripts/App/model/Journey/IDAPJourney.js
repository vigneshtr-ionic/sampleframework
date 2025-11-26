Utils.namespace("Skilltron.model");

Skilltron.model.IDAPJourney = (function () {
    var IDAPJourneyClass = function (journeyData) {
        this.documentType = journeyData.documentType || 10;
        this.clientIdentifier = journeyData.clientIdentifier || "";
        this.partitionKey = journeyData.partitionKey || 1002;
        this.journeyId = journeyData.journeyId || 0;
        this.managerComments = journeyData.managerComments || [];
        this.surveyId = journeyData.surveyId || "";
        this.managerComment = journeyData.managerComment || "";
        this.idapData = journeyData.idapData || {
            aspiration: {
                shortTerm: {
                    message: ""
                },
                longTerm: {
                    message: ""
                },
                managerComments: {
                    message: ""
                }
            },
            developmentAreasFeedback: {
                surveyId: "",
                invitedUsers: []
            },
            isNew: true,
            idapStatus: Skilltron.model.Journey.Status.DRAFT, // 0 - Draft 1 - Submitted 2 - Approved
            experienceActivities: [],
            exposureActivities: [],
            educationActivities: [],
            developmentAreas: []
        };
        this.timestamp = journeyData.timestamp;
        this.userId = journeyData.userId || "";
        this.userName = journeyData.userName || "";
        this.fullName = journeyData.fullName || "";
        this.id = journeyData.id || "";
        this.init();
    };
    Utils.extend(IDAPJourneyClass.prototype, {
        init: function () {
            var idapData = this.idapData;
            idapData.experienceActivities = idapData.experienceActivities.map(function (activity) {
                return new Skilltron.model.IDAPJourneyActivity(activity);
            });
            idapData.exposureActivities = idapData.exposureActivities.map(function (activity) {
                return new Skilltron.model.IDAPJourneyActivity(activity);
            });
        }
    });

    return IDAPJourneyClass;
})();

module.exports = Skilltron.model.IDAPJourney;