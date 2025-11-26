Utils.namespace("Skilltron.model.skill");

Skilltron.model.skill.ClassRoomSession = (function() {
    class ClassRoomSessionClass {
        constructor(sessionData) {
            sessionData = sessionData || {};
            this.moduleId = sessionData.moduleId || 0;
            this.moduleSessionRecordId = sessionData.moduleSessionRecordId || new Date().valueOf();
            this.sessionEndDate = (sessionData.sessionEndDate) ? new Date(sessionData.sessionEndDate) : "";
            this.sessionStartDate = (sessionData.sessionStartDate) ? new Date(sessionData.sessionStartDate) : "";
            this.batchId = sessionData.batchId || 0;
            this.sessionName = sessionData.sessionName || "";
            this.iltBatchSessionMeta = sessionData.iltBatchSessionMeta || "";
            this.additionalNote = sessionData.additionalNote || "";
            this.liveProviderDetail = Object.assign({}, sessionData.liveProviderDetail) || {};
            this.joinUrl = sessionData.joinUrl || "";
            this.isNew = (sessionData.moduleSessionRecordId) ? false : sessionData.isNew;
            this.status = sessionData.status || ClassRoomSessionClass.SessionStatus.DRAFT;
            this.isRecurring = sessionData.isRecurring;
            this.parentSessionId = sessionData.parentSessionId;
            this.jobId = sessionData.jobId;
            this.autoRecord = sessionData.autoRecord;
            this.isCreatedByBulkUpload = this.isCreatedByBulkUpload || false;
            this.creator = sessionData.creator || {};
            this.presenters = sessionData.presenters || [];
            this.isAttendanceMarked = false;
            this.syncStatus = sessionData.syncStatus || 0;
            this.syncType = sessionData.syncType || 0;
            this.syncInitiatedTime = sessionData.syncInitiatedTime || null;
            this.syncCompletedTime = sessionData.syncCompletedTime || null;
            this.attendanceMarkedOn = sessionData.attendanceMarkedOn || null;
            this.attendanceMarkedBy = sessionData.attendanceMarkedBy || null;
            this.init();
        }
    }

    Utils.extend(ClassRoomSessionClass.prototype, {
        init: function() {
            var metaInfo = this.iltBatchSessionMeta;
            if (metaInfo !== "") {
                var metaDataInfo = JSON.parse(metaInfo);
                if (typeof metaDataInfo.additionalNote !== "undefined") {
                    this.additionalNote = metaDataInfo.additionalNote;
                }
                if(typeof metaDataInfo.status !== "undefined")
                {
                    this.status = metaDataInfo.status;
                }
                if(typeof metaDataInfo.isRecurring !== "undefined")
                {
                    this.isRecurring = metaDataInfo.isRecurring;
                }
                if(typeof metaDataInfo.parentSessionId !== "undefined")
                {
                    this.parentSessionId = metaDataInfo.parentSessionId;
                }
                if(typeof metaDataInfo.autoRecord !== "undefined")
                {
                    this.autoRecord = metaDataInfo.autoRecord;
                }
                if(typeof metaDataInfo.jobId !== "undefined")
                {
                    this.jobId = metaDataInfo.jobId;
                }
                if(typeof metaDataInfo?.isCreatedByBulkUpload !== "undefined")
                {
                    this.isCreatedByBulkUpload = metaDataInfo.isCreatedByBulkUpload;
                }
            }
        },

        getSessionMetaData: function() {
            return {
                additionalNote: this.additionalNote,
                isRecurring: this.isRecurring,
                parentSessionId: (this.isRecurring ? this.parentSessionId : 0),
                autoRecord: this.autoRecord,
                jobId: this.jobId,
                status: this.status,
                isCreatedByBulkUpload: this.isCreatedByBulkUpload
            }
        },

        setModuleSessionRecordId: function(moduleSessionRecordId) {
            this.moduleSessionRecordId = moduleSessionRecordId;
            this.isNew = false;
        },

        setName: function (o, event) {
            this.sessionName = event.currentTarget.value;
        },

        setStartDate: function (event, startDate) {
            this.sessionStartDate = startDate;
        },

        setEndDate: function (event, endDate) {
            this.sessionEndDate = endDate;
        },

        isProviderMeetingDelivered: function() {
          var meta = this.getLiveProviderMeta();
          if(meta && meta.sessionPresenterStartTime != null){
             return true;
          }
          return  false;
        },

        isProviderMeetingSynced: function() {
            var meta = this.getLiveProviderMeta();
            if(meta && meta.meetingEndTime != null){
                return true;
            }
            return  false;
        },

        getProviderDeliveredDate: function() {
            var meta = this.getLiveProviderMeta();
            return meta?.sessionPresenterStartTime;
        },

        getLiveProviderMeta: function() {
          if(this.liveProviderDetail && this.liveProviderDetail.mappingMetaData){
              return JSON.parse(this.liveProviderDetail.mappingMetaData);
          }
          return null;
        },

        setNote: function(o, event) {
            this.additionalNote = event.currentTarget.value;
        },

        isGameinarSession: function() {
            return this.liveProviderDetail && this.liveProviderDetail.providerType === Skilltron.model.MOOCPartners.Partners.DISPRZ_LIVE_V2;
        },

        isMsTeamsSession: function() {
            return this.liveProviderDetail && this.liveProviderDetail.providerType === Skilltron.model.MOOCPartners.Partners.MS_TEAMS;
        },

        isZoomSession: function() {
            return this.liveProviderDetail && this.liveProviderDetail.providerType === Skilltron.model.MOOCPartners.Partners.ZOOM;
        },

        isDelegatedMsSession: function() {
            return this.liveProviderDetail && this.liveProviderDetail.providerType === Skilltron.model.MOOCPartners.Partners.MS_TEAMS_D;
        },

        isGMeetSession: function() {
            return this.liveProviderDetail && this.liveProviderDetail.providerType === Skilltron.model.MOOCPartners.Partners.GMEET;
        },

        isSingleDatedSession: function() {
            return moment(this.sessionEndDate).isSame(moment(this.sessionStartDate),'date');
        },

        isValidSession: function () {
            const { SessionInstructorType } = Skilltron.model.skill.ClassRoomSession;
            return (
                this.sessionName.trim() !== "" &&
                this.sessionStartDate !== "" &&
                this.sessionEndDate !== "" &&
                this.presenters != null &&
                this.presenters.length > 0 &&
                this.presenters.some(presenter => presenter.type === SessionInstructorType.PRIMARY)
            );
        },
    });

    ClassRoomSessionClass.SessionStatus = {
        DRAFT : 1,
        DELIVERED : 2,
        COMPLETED : 3
    }

    ClassRoomSessionClass.SessionInstructorType = {
        PRIMARY : "Primary",
        SECONDARY : "Secondary"
    }

    return ClassRoomSessionClass;
})();

export default Skilltron.model.skill.ClassRoomSession;
