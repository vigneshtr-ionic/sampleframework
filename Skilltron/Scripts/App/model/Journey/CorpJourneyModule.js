Utils.namespace("Skilltron.model");

Skilltron.model.CorpJourneyModule = (function (parentClass) {
    var JourneyModuleClass = function (moduleData) {
        moduleData = moduleData || {};
        parentClass.call(this, moduleData);
        this.isAssigned = moduleData.isAssigned;
        this.moduleMeta = (moduleData.metaInformation && moduleData.metaInformation !== "") ? JSON.parse(moduleData.metaInformation) : "";   
        this.completionDueDate = typeof moduleData.completionDueDate === "string" ? new Date(moduleData.completionDueDate) : null;
        this.startedOn = moduleData.startedOn;
        this.completedOn = moduleData.completedOn;
        this.completedActivitiesCount = moduleData.completedActivitiesCount || 0;
        this.peersCount = moduleData.peersCount || 0;
        this.peersAheadCount = moduleData.peersAheadCount || 0;
        this.allLearnerModules = [];
        this.activityIdToTrigger = moduleData.activityIdToTrigger || 0;
        this.liveModuleAttendanceStatus = 0;
        this.canViewReplay = moduleData.canViewReplay === true;
        this.audienceMeta = moduleData.audienceMeta || "";
        this.participationLog = moduleData.participationLog || "";
        this.isRecordingAvailable = moduleData.isRecordingAvailable || false;
        this.isLiveNow = false;
        this.isInWaitlist = moduleData.isInWaitlist || false; //this is for classroom module
        this.completionPercentage = moduleData.completionPercentage || 0;
        this.moduleCompletionPoints = moduleData.moduleCompletionPoints || null;
        this.preReadModules = (moduleData.preReadModules || []).map(function (a) {
            return new Skilltron.model.skill.LearnerSkillModule(a);
        });

        this.enrolledOn = moduleData.enrolledOn;
        this.dueDate = moduleData.dueDate;
        this.learningHours = moduleData.learningHoursCompleted;
        this.batchMeta = JSON.parse(moduleData.batchMeta);
        this.batchEndDate = moment(moduleData.batchEndDate);
        this.batchStartDate = moment(moduleData.batchStartDate);
        this.participantBatchStatus = moduleData.participantBatchStatus;
        this.batchStatus = moduleData.batchStatus;
        this.moduleState = moduleData.moduleState;
        this.launchDay = moduleData.launchDay;
        this.eSignatureMapped = moduleData.eSignatureMapped || 0;
        this.pendingWithESign = moduleData.pendingWithESign || 0;
    }

    Utils.extendClass(parentClass, JourneyModuleClass);

    Utils.extend(JourneyModuleClass.prototype, {

        setLiveModuleAttendanceStatus: function (liveModuleAttendanceStatus) {
            this.liveModuleAttendanceStatus = liveModuleAttendanceStatus;
        },
        
        isSelfPaced: function () {
            return this.moduleType === Skilltron.model.skill.SkillModule.ModuleTypes.SELFPACED;
        },

        isLiveModule: function () {
            return this.moduleType === Skilltron.model.skill.SkillModule.ModuleTypes.LIVE;
        },

        isMOOCMOdule: function () {
            return this.moduleType === Skilltron.model.skill.SkillModule.ModuleTypes.MOOC;
        },

        isClassRoomModule: function () {
            return this.moduleType === Skilltron.model.skill.SkillModule.ModuleTypes.CLASSROOM;
        }
    });
    return JourneyModuleClass;
})(Skilltron.model.skill.SkillModule);

module.exports = Skilltron.model.CorpJourneyModule;