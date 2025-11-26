Utils.namespace("Skilltron.model.skill");

Skilltron.model.skill.LearnerSkillModule = (function (parentClass) {

    var LearnerSkillModuleClass = function (moduleData) {
        moduleData = moduleData || {};
        parentClass.call(this, moduleData);

        this.completionDueDate = typeof moduleData.completionDueDate === "string" ? new Date(moduleData.completionDueDate) : null;
        this.completedOn = typeof moduleData.completedOn === "string" ? new Date(moduleData.completedOn) : null;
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
        this.startedOn = typeof moduleData.startedOn === "string" ? new Date(moduleData.startedOn) : null;
        this.preReadModules = (moduleData.preReadModules || []).map(function (a) {
            return new Skilltron.model.skill.LearnerSkillModule(a);
        });
        this.isMappedUnderJourney = moduleData.isMappedUnderJourney || false;
        this.moduleRating = moduleData.moduleRating || 0;
    };

    Utils.extendClass(parentClass, LearnerSkillModuleClass);

    Utils.extend(LearnerSkillModuleClass.prototype, {
        isModuleCompleted: function () {
            if (this.isLiveModule()) {
                return (!this.isDraft() && !this.isLiveNow);
            }
            else if (this.isClassRoomModule()) {
                if (this.batchInfo) {
                    return this.batchInfo.batchStatus === Skilltron.model.skill.SkillModule.States.COMPLETED;
                }
                else {
                    return false;
                }
            }
            else {
                return ((this.completedOn !== null && this.completedOn !== "") || (this.completedActivitiesCount === this.activityCount));
            }
        },
        getLaunchingActivityId: function () {
            return this.activityIdToTrigger;
        },

        setLiveModuleAttendanceStatus: function (liveModuleAttendanceStatus) {
            this.liveModuleAttendanceStatus = liveModuleAttendanceStatus;
        },

        setAllLearnerModules: function (allLearnerModules) {
            this.allLearnerModules = allLearnerModules;
        },

        setLiveNow: function (isLiveNow) {
            this.isLiveNow = isLiveNow;
        },


        isMOOCMOdule: function () {
            return this.moduleType === Skilltron.model.skill.SkillModule.ModuleTypes.MOOC;
        },

        isClassRoomModule: function () {
            return this.moduleType === Skilltron.model.skill.SkillModule.ModuleTypes.CLASSROOM;
        },

        isClassRoomModulePublished: function () {
            return (this.state === Skilltron.model.skill.SkillModule.States.PUBLISHED || this.isClassRoomModuleCompleted());
        },

        isClassRoomModuleCompleted: function () {
            return this.state === Skilltron.model.skill.SkillModule.States.COMPLETED;
        },
        isUserSelfEnrolledToModule: function () {
            return this.enrollmentType === Skilltron.model.skill.SkillModule.ModuleEnrollmentTypes.SELF;
        },

        canBegin: function () {
            if (this.allLearnerModules.length === 0) {
                throw "Cannot assess canBegin(), without info about allLearnerModules."
            }
            return (this.moduleType !== Skilltron.model.skill.SkillModule.ModuleTypes.SELFPACED) || this.preRequisiteModules.length === 0;
        },

        canShowStarRating: function (){   
            let isSelfPacedModule = this.moduleType === Skilltron.model.skill.SkillModule.ModuleTypes.SELFPACED;
            return (isSelfPacedModule && this.isModuleCompleted());
        },

        isUserPresentInModule: function (batchId) {
            var isPresent = false;
            var me = this;
            if (this.participationLog) {
                var participationLogObject = JSON.parse(me.participationLog);
                if (participationLogObject.batchId !== batchId) {
                    if(participationLogObject?.sessionParticipationLog?.length > 0)
                    {
                        var presentSessions = participationLogObject?.sessionParticipationLog?.filter(function (log) {
                            return log.attendance === 0;
                        });
                        isPresent = (presentSessions?.length > 0);
                    }
                    participationLogObject = participationLogObject?.additionalParticipationLogs?.find(function (log) {
                        return log.batchId === batchId;
                    });
                }
                if (participationLogObject) {
                    if (participationLogObject.sessionParticipationLog && participationLogObject.sessionParticipationLog.length > 0) {
                        var presentSessions = participationLogObject.sessionParticipationLog.filter(function (log) {
                            return log.attendance === 0;
                        });
                        isPresent = (presentSessions.length > 0);
                    } else {
                        isPresent = (participationLogObject.attendance === 0);
                    }
                }
            }
            return isPresent;
        },

        isUserSelfEnrolledToBatch: function (batchId) {
            var isSelfEnrolled = false;
            if (this.audienceMeta) {
                var metaObject = JSON.parse(this.audienceMeta);
                if (metaObject.batchId === batchId) {
                    isSelfEnrolled = metaObject.enrollmentType === Skilltron.model.skill.SkillModule.ModuleEnrollmentTypes.SELF;
                } else {
                    var additionalBatches = metaObject.additionalBatches || [];
                    var batchMetaObject = additionalBatches.find(function (batch) {
                        return batch.batchId === batchId;
                    });
                    if (batchMetaObject) {
                        isSelfEnrolled = batchMetaObject.enrollmentType === Skilltron.model.skill.SkillModule.ModuleEnrollmentTypes.SELF;
                    }
                }
            }
            return isSelfEnrolled;
        },

        // Method returns an Array of LearnerSkillModule items
        getPreRequisitesOfModule: function () {
            var preRequisiteModuleIds = this.getPreRequisiteModuleIds();
            var preRequisiteModuleEntities = this.allLearnerModules.filter(function (m) {
                return preRequisiteModuleIds.contains(m.moduleId)
            });
            return preRequisiteModuleEntities;
        },

        getDateMomentForOrdering: function () {
            var date = null;
            if (this.moduleType === Skilltron.model.skill.SkillModule.ModuleTypes.SELFPACED) {
                if (!this.isDraft()) {
                    date = moment(this.completionDueDate);
                }
            } else if (this.moduleType === Skilltron.model.skill.SkillModule.ModuleTypes.LIVE) {
                if (!this.isDraft()) {
                    date = moment(this.publishDate);
                } else {
                    if (this.metaInformation) {
                        var meta = JSON.parse(this.metaInformation);
                        if (meta.scheduledDate) {
                            date = moment(meta.scheduledDate);
                        }
                    }
                }
            }
            else if (this.moduleType === Skilltron.model.skill.SkillModule.ModuleTypes.CLASSROOM) {
                if (!this.isDraft()) {
                    if (this.batchInfo) {
                        date = moment(this.batchInfo.batchStartDate);
                    } else {
                        date = moment(this.publishDate);
                    }
                }
            }
            return date;
        }

    });


    //// Static methods

    /* Use a Postorder traversal technique to make a list of the modules based in their
     * Pre-requisite dependencies.
     * 1. Traverse the left subtree, i.e., call Postorder(left-subtree)
     * 2. Traverse the right subtree, i.e., call Postorder(right-subtree)
     * 3. Visit the root.
     */
    LearnerSkillModuleClass.reorderModules = function (modulesList) {
        var traversedModulesList = [];
        var traverse = function (moduleToTraverse) {
            moduleToTraverse.getPreRequisitesOfModule().forEach(function (preRequisiteModule) {
                traverse(preRequisiteModule);
            });
            if (!traversedModulesList.contains(moduleToTraverse)) {
                // Add only if not already added
                traversedModulesList.push(moduleToTraverse);
            }
        };
        modulesList.forEach(function (module) {
            if (!traversedModulesList.contains(module)) {
                traverse(module);
            }
        });

        return traversedModulesList;
    };


    //// ENUMs

    LearnerSkillModuleClass.LiveModuleAttendanceStatus = {
        ATTENDED: 1,
        ABSENT: 2,
        UNKNOWN: 3
    };

    LearnerSkillModuleClass.accessabilityErrorCodes = {
        NOT_ENROLLED: 1,
        NOT_ACCESSIBLE: 2,
        PRE_REQUISITES_PENDING: 3,
        WAIT_LISTED_ENROLLMENT: 4,
        OVER_DUE_ERROR: 5,
        APPROVAL_MANAGER_EMAIL_UNAVAILABLE: 6,
        NO_LEARNER_PERMISSION: 7,
        EVALUATORS_NOT_ALLOWED_TO_SELFENROLL:8
    };

    return LearnerSkillModuleClass;

})(Skilltron.model.skill.SkillModule);

module.exports = Skilltron.model.skill.LearnerSkillModule;