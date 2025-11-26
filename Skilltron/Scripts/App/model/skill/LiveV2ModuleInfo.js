Utils.namespace("Skilltron.model.skill");

Skilltron.model.skill.DisprzLiveV2ModuleInfo = (function () {
    var DisprzLiveV2ModuleInfoClass = function (moduleData) {
        this.moduleState = moduleData.moduleState;
        this.skillId=moduleData.skillId;
        this.moduleMeta = moduleData.moduleMeta;
    }
    Utils.extend(DisprzLiveV2ModuleInfoClass.prototype, {
        isDraft:function () {
            return this.moduleState === Skilltron.model.skill.SkillModule.States.DRAFT
        },
        getScheduledDate: function () {
            return this.moduleMeta.scheduledDate;
        },
        getSessionDuration:function () {
            return this.moduleMeta.sessionDuration;
        },
        getJoinUrl:function () {
            return this.moduleMeta.gameinarDetails.joinUrl;
        },
        getModuleCourseType:function () {
            return this.moduleMeta.moduleCourseType;
        },
        getGameinarSessionId:function () {
           return this.moduleMeta.gameinarDetails.gameinarSessionId;
        },
        isMSTeams:function () {
          return (this.moduleMeta.moduleCourseType && this.moduleMeta.moduleCourseType === Skilltron.model.MOOCPartners.Partners.MS_TEAMS);
        },
        getLiveSessionEndTime:function () {
            return this.moduleMeta.liveSessionEndTime;
        }
    })
    return DisprzLiveV2ModuleInfoClass;
})();

module.exports = Skilltron.model.skill.DisprzLiveV2ModuleInfo;