Utils.namespace("Skilltron.model");

Skilltron.model.IDAPJourneyActivity = (function () {
    var IDAPJourneyActivityClass = function (journeyActivity) {
        journeyActivity = journeyActivity || {};
        this.activityId = journeyActivity.activityId || 0;
        this.goalElement = journeyActivity.goalElement || 0;
        this.description = journeyActivity.description || "";
        this.measureOfSuccess = journeyActivity.measureOfSuccess || "";
        this.startDate = journeyActivity.startDate || "";
        this.endDate = journeyActivity.endDate || "";
        this.statusUpdates = journeyActivity.statusUpdates || {
            isComplete: false,
            messages: []
        };
    };
    Utils.extend(IDAPJourneyActivityClass.prototype, {
        setGoalElement: function (goalElement) {
            this.goalElement = goalElement;
        },

        setDescription: function (goalDescription) {
            this.description = goalDescription;
        },

        setMeasure: function (measureOfSuccess) {
            this.measureOfSuccess = measureOfSuccess;
        },

        setStartDate: function (startDate) {
            this.startDate = startDate;
        },

        setEndDate: function (endDate) {
            this.endDate = endDate;
        }
    });
    return IDAPJourneyActivityClass;
})();

module.exports = Skilltron.model.IDAPJourneyActivity;