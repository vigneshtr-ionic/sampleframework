Utils.namespace("Skilltron.model");

Skilltron.model.JourneySkill = (function () {
    var JourneySkillClass = function (journeySkill) {
        journeySkill = journeySkill || {};
        this.skillId = journeySkill.skillId || 0;
        this.disprzSkillId = journeySkill.disprzSkillId || 0;
        this.skillName = journeySkill.skillName || "";
        this.avgSkillScore = journeySkill.avgSkillScore || 0;
        this.avgLearningHours = journeySkill.avgLearningHours || 0;
        this.metaData = journeySkill.metaData || "";
        this.isSelected = journeySkill.isSelected || false;
        this.mandatoryModules = JSON.parse(journeySkill.mandatoryModules) || [];
        this.mandatoryArtifacts = JSON.parse(journeySkill.mandatoryArtifacts) || [];
        this.isArtefactsAllowed = journeySkill.isArtefactsAllowed || true;
        this.isModulesAllowed = journeySkill.isModulesAllowed || true;
        this.skillUserScores = JSON.parse(journeySkill.skillUserScores) || [];
        this.init();
    }

    Utils.extend(JourneySkillClass.prototype, {
        init: function () {
            var metaInfo = this.metaData;
            if (metaInfo !== "") {
                var metaDataInfo = JSON.parse(metaInfo);
                if (typeof metaDataInfo.isArtefactsAllowed !== "undefined") {
                    this.isArtefactsAllowed = metaDataInfo.isArtefactsAllowed;
                }
                if (typeof metaDataInfo.isModulesAllowed !== "undefined") {
                    this.isModulesAllowed = metaDataInfo.isModulesAllowed;
                }
            }
        }
    });

    return JourneySkillClass;
})();

module.exports = Skilltron.model.JourneySkill;