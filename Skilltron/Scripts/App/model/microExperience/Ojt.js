Utils.namespace("Skilltron.model");

Skilltron.model.Ojt = (function (parentClass) {
    const OjtClass = function (config) {
        config = config || {};
        parentClass.call(this, config);
        this.id = config?.id || 0;
        this.ojtId = config?.ojtId || 0;
        this.name = config?.name || "";
        this.description = config?.description || "";
        this.status = config?.status || false;
        this.createdBy = config?.createdBy || 0;
        this.image = config?.imageUrl || "";
        this.venue = config?.venue || "";
        this.location = config?.location || {
            locationName: "",
            latitude: 0,
            longitude: 0
        };
        this.objectives = config?.objectives || "";
        this.dueInDays = config?.dueInDays || 0;
        this.status = config?.status || 0;
        this.skills = config.skills || [];
        this.skillIds = config.skills?.map(skill => skill.skillId) || [];
        this.isOpenToPeers = config?.isOpenToPeers || false;
        this.duration = config?.duration || "";
        this.certificateDetails = config?.certificateDetails || {
            isCertificateEnabled: false,
            certificateDesignId: 0
        };
        this.passSetting = config?.passSetting || {
            passCriteria: 0,
            reAttemptAfter: 0,
            watchDuration: 0,
            isGrading: false
        }
        this.mentorId = config?.mentorId || 0;
        this.audienceCount = config?.audienceCount || 0;
        this.ojtStatus = config?.ojtStatus || OjtClass.OjtStatus.NOT_STARTED;
        this.isEnrolled = config?.isEnrolled || false;
        this.completedOn = config?.completedOn || null;
        this.startedOn = config?.startedOn || null;
        this.cloneMeta = config?.cloneMetaData || {
            parentId : 0 ,
            cloneStatus : OjtClass.CloneStatus.NOT_CLONED
         };
    };

    Utils.extendClass(parentClass, OjtClass);
    Utils.extend(OjtClass.prototype, {
        isPublished: function () {
            return this.status === true;
        },
        isCloning : function() {
            return this.cloneMeta.cloneStatus == OjtClass.CloneStatus.CLONE_INPROGRESS ;
        },
        isCreatedByOthers: function (user) {
            return this.createdBy !== user.userId;
        }
    });

    OjtClass.CloneStatus ={
        NOT_CLONED : 0,
        CLONE_INPROGRESS : 1,
        CLONE_COMPLETED : 2
    }
    OjtClass.OjtStatus = {
        NOT_STARTED: 1,
        IN_PROGRESS: 2,
        OBSERVATION:  3,
        CONCLUDED: 4,
        READY_REATTEMPT: 5,
        AWAIT_REATTEMPT: 6,
        COMPLETED: 7
    }

    return OjtClass;
})(Skilltron.model.skill.SkillModule);

module.exports = Skilltron.model.Ojt;
