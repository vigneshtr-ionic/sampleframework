Utils.namespace("Skilltron.model");

Skilltron.model.TrainingModuleItem = (function () {
    var TrainingModuleClass = function (moduleData) {
        moduleData = moduleData || {};
        //fullcalendar required fields.
        this.name = moduleData.name || "";
        this.start = moment.utc(moment(moduleData.startDate).toDate()).local().toDate();
        this.end = moment.utc(moment(moduleData.endDate).toDate()).local().toDate(); //moduleData.startDate and moduleData.endDate are parsed as utc string.
		this.allday = true;

        this.moduleId = moduleData.moduleId || "";
        this.itemData = moduleData.itemData || {};
        this.userId = moduleData.userId || 0;
        this.drillDownData = moduleData.drillDownData || {};
        //considering all the event to be all day event. when we bring day view then this needs to be modified.
        this.moduleType = moduleData.moduleType;
        this.imageUrl = moduleData.imageUrl || "";
        this.description = moduleData.description || "";
        this.skillName = moduleData.skillName || "";
        this.skillId = moduleData.skillId || "";

        //Data for elements in journey Item
        this.journeyId = moduleData.journeyId || 0;
        this.journeyName = moduleData.journeyName || "";
        this.elementId = moduleData.elementId || "";
        this.elementType = moduleData.elementType || 0;
        this.mandatoryId = moduleData.mandatoryId || 0;
        this.launchDate = moduleData.launchDate || "";
    };

    Utils.extend(TrainingModuleClass.prototype, {
        getThumbnailUrl: function () {
            var thumbnailUrl = this.imageUrl;
            if (thumbnailUrl) {
                var filePathInParts = this.imageUrl.split(".");
                filePathInParts[filePathInParts.length - 2] += "_th";
                thumbnailUrl = filePathInParts.join(".");
            }
            return thumbnailUrl;
        }
    });

    return TrainingModuleClass;
})();

module.exports = Skilltron.model.TrainingModuleItem;
