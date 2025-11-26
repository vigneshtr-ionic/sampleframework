Utils.namespace("Skilltron.model");

Skilltron.model.JourneyModule = (function (parentClass) {
    var JourneyModuleClass = function (journeyModuleData) {
        journeyModuleData = journeyModuleData || {};
        parentClass.call(this, journeyModuleData);
        this.journeyModuleKey = journeyModuleData.journeyModuleKey || 0;
        this.sequenceNumber = journeyModuleData.sequenceNumber || 0;
        this.moduleStartDate = (journeyModuleData.moduleStartDate) ? moment(new Date(journeyModuleData.moduleStartDate)) : null;
        this.moduleEndDate = (journeyModuleData.moduleEndDate) ? moment(new Date(journeyModuleData.moduleEndDate)) : null;
        this.batchIdForClassroom = journeyModuleData.batchIdForClassroom || null;
        this.metaData = (journeyModuleData.metaData && journeyModuleData.metaData !== "") ? JSON.parse(journeyModuleData.metaData) : "";
        this.isAssigned = journeyModuleData.isAssigned;
        this.isCostApproved = false; // for manager user only
        this.isSelected = true;
        this.scheduleDateCollection = [];
        this.learnerStatus = journeyModuleData.learnerStatus || JourneyModuleClass.ModuleStatus.NOT_STARTED;
        this.dateLessBatchPresent = false; // for classroom modules
        this.order = journeyModuleData.order || 0;
        this.moduleCompletionDate = journeyModuleData.moduleCompletionDate ? moment(new Date(journeyModuleData.moduleCompletionDate)) : null;
        this.moduleCompletionDueDate = journeyModuleData.moduleCompletionDueDate ? moment(new Date(journeyModuleData.moduleCompletionDueDate)) : null;
        this.batchStatus = journeyModuleData.batchStatus ? journeyModuleData.batchStatus : JourneyModuleClass.ModuleStatus.NOT_STARTED;
        this.participantBatchStatus = (journeyModuleData.participantBatchStatus !== null &&  typeof (journeyModuleData.participantBatchStatus) !== "undefined") ? journeyModuleData.participantBatchStatus : Skilltron.model.skill.ModuleBatch.ParticipantAttendanceStatus.ABSENT;
        this.isLiveAttended = journeyModuleData.isLiveAttended ? journeyModuleData.isLiveAttended : false;
        this.moduleState = journeyModuleData.moduleState || 0;
        this.moduleImageUrl = journeyModuleData.moduleImageUrl || "";
        this.currUserCompletion = journeyModuleData.currUserCompletion || 0;
        this.moduleMeta = (journeyModuleData.moduleMeta && journeyModuleData.moduleMeta !== "") ? JSON.parse(journeyModuleData.moduleMeta) : "";
        this.batchMeta = journeyModuleData.batchMeta ? JSON.parse(journeyModuleData.batchMeta ) : null;
        this.orderNo = journeyModuleData.orderNo || 0;
        this.moduleBatches = journeyModuleData.moduleBatches || [];
        this.confirmedUsersCount = journeyModuleData.confirmedUsersCount || 0;
        this.waitlistedUsersCount = journeyModuleData.waitlistedUsersCount || 0;
        this.init();
    };

    Utils.extendClass(parentClass, JourneyModuleClass);

    Utils.extend(JourneyModuleClass.prototype, {

        init: function () {
            if (this.metaData !== "" && typeof this.metaData.order !== "undefined") {
                this.order = this.metaData.order;
            }
        },

        setSequenceNumber: function (value) {
            this.sequenceNumber = value;
        },

        setJourneyModuleKey: function (value) {
            this.journeyModuleKey = value;
        },
        setContainDatelessBatch: function () {
            this.dateLessBatchPresent = true;
        },
        setModuleBatches: function (batches) {
          this.moduleBatches =   batches;
        },
        setConfirmedUsersCount: function (count) {
            this.confirmedUsersCount =   count;
        },
        setWaitlistedUsersCount: function (count) {
            this.waitlistedUsersCount =   count;
        },
        isDatelessBatchPresent: function () {
            return this.dateLessBatchPresent;
        },

        setTargetMonth: function (value) {
            this.moduleStartDate = value.clone().date(2);
            this.moduleEndDate = value.clone().endOf('month');
        },

        isTargetMonthSet: function () {
            return (this.moduleStartDate !== null);
        },

        getModuleTypeIcon: function () {
            var moduleTypeInfo = parentClass.getModuleTypesAndNames().find(function (m) {
                return m.moduleType === this.moduleType;
            }, this);
            return moduleTypeInfo.typeIcon;
        },

        removeMonthInfo: function () {
            this.moduleStartDate = null;
            this.moduleEndDate = null;
            this.setSelectedBatchId(0);
        },
        setScheduleDetails: function (info) {
            var isPresent = this.scheduleDateCollection.find(function (batchItem) {
                return (batchItem.batchId === info.batchId)
            });
            if (!isPresent) {
                this.scheduleDateCollection.push(info);
            }
        },
        clearScheduleDetails: function () {
            this.scheduleDateCollection = [];
        },
        getBatchesForMonth: function (monthMoment) {
            var currentMonthBatches = [];
            this.scheduleDateCollection.forEach(function (batchInfo) {
                if (batchInfo.scheduledDate.isBetween(monthMoment.startOf('month'), monthMoment.clone().endOf('month'))) {
                    currentMonthBatches.push(batchInfo);
                }
            });
            return currentMonthBatches;
        },

        setSelectedBatchId: function (value) {
            if (this.metaData === "") {
                this.metaData = {batchId: value};
            } else {
                var meta = this.metaData;
                meta.batchId = value;
                this.metaData = meta;
            }
        },

        setModuleOrder: function (order) {
            this.orderNo = order;
        },

        isNotStarted: function () {
            return this.learnerStatus === JourneyModuleClass.ModuleStatus.NOT_STARTED;
        },

        isInProgress: function () {
            return this.learnerStatus === JourneyModuleClass.ModuleStatus.IN_PROGRESS;
        },

        isCompleted: function () {
            return this.learnerStatus === JourneyModuleClass.ModuleStatus.COMPLETED;
        },

        isLearnerAssignedToModule: function () {
            return (this.isAssigned);
        },

        setManagerCostApproval: function () {
            this.isCostApproved = true;
        },

        setManagerCostRejection: function () {
            this.isCostApproved = false;
        },

        getManagerCostApprovalStatus: function () {
            return this.isCostApproved;
        },

        setSelectedStatus: function (value) {
            this.isSelected = value;
        },

        isJourneyModuleSelected: function () {
            return this.isSelected;
        },

        getModuleOrder: function () {
            return this.order;
        },

        setCompletionPercentage: function (value) {
            this.currUserCompletion = value;
        },

        checkAndSetProgressForMOOCModule: function (callback) {
            if(this.currUserCompletion === 0) {
                var me = this;
                var moduleId = this.moduleId;
                var updateCompletionPercentage = new Heuristix.AjaxCaller({
                    serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/myJourney/updateCompletionProgress?moduleId={0}".format(moduleId)),
                    callType: Heuristix.AjaxCaller.MethodTypes.GET,
                    callback: function (resp) {
                        var response = JSON.parse(resp);
                        if (response) {
                            me.setCompletionPercentage(1);
                            callback();
                        }
                    }
                });
                updateCompletionPercentage.submitRequest();
            }
        },


    });

    //// ENUMs
    JourneyModuleClass.ModuleStatus = {
        NOT_STARTED: 1,
        IN_PROGRESS: 2,
        COMPLETED: 3
    };


    return JourneyModuleClass;
})(Skilltron.model.skill.SkillModule);

module.exports = Skilltron.model.JourneyModule;
