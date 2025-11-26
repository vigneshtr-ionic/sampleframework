Utils.namespace("Skilltron.model");

Skilltron.model.ManagerJourney = (function (parentClass) {
    var ManagerJourneyClass = function (journeyData) {
        journeyData = journeyData || {};
        parentClass.call(this, journeyData);
        this.learnerName = journeyData.learnerName;
        this.learnerId = journeyData.learnerId;
        this.learnerImageUrl = journeyData.learnerImageUrl;
        this.learnerUserName = journeyData.learnerUserName;
        this.completedModulesCount = journeyData.completedModulesCount;
    };

    Utils.extendClass(parentClass, ManagerJourneyClass);

    Utils.extend(ManagerJourneyClass.prototype, {
        goToJourney: function () {
            if (this.journeyMetaData !== "") {
                Skilltron.app.AppHelper.navigateToUrl("/idapjourney/{0}/{1}".format(this.learnerId, btoa(this.learnerUserName)));
            } else {
                Skilltron.app.AppHelper.navigateToUrl("/journey/{0}/{1}".format(this.journeyId, this.learnerId));
            }
        },
        getCompletionPercentage: function () {
            if (this.moduleCount === 0) {
                return 0;
            }
            return (this.completedModulesCount / this.moduleCount) * 100;
        }
    });

    return ManagerJourneyClass;
})(Skilltron.model.Journey);

module.exports = Skilltron.model.ManagerJourney;
