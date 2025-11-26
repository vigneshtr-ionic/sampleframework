Utils.namespace("Skilltron.model.skill");

Skilltron.model.skill.ClassRoomParticipant = (function () {
    var ClassRoomParticipantClass = function (participantData) {
        participantData = participantData || {};

        this.moduleId = participantData.moduleId || 0;
        this.participantName = participantData.participantName || "";
        this.emailId = participantData.emailId || "";
        this.email = participantData.email || "";
        this.userName = participantData.userName || "";
        this.userStatus = participantData.userStatus || "";
        this.participantId = participantData.participantId || 0;
        this.userId = participantData.userId || 0;
        this.enrollmentType = "";
        this.enrolledDate = "";
        this.participantMode = "";
        this.webhookResponse = "";
        this.isSurveyTaken = participantData.isSurveyTaken;
        this.metaInfo = participantData.metaInfo || "";
        this.participationLog = participantData.participationLog || "{\"attendance\":{0},\"comments\":\"\",\"batchId\":{1}}".format(ClassRoomParticipantClass.AttendanceStatus.UNMARKED, participantData.batchId);
        this.sessionParticipationLog = [];
        this.attendance = ClassRoomParticipantClass.AttendanceStatus.UNMARKED;
        this.batchId = participantData.batchId;
        this.comments = "";
        this.totalCount = participantData.totalCount || 0;
        this.isCompleted = participantData.isCompleted || false;
        this.mappingType = participantData.mappingType || 0;
        this.preModuleCompletionCount = participantData.preModuleCompletionCount || 0;
        this.postModuleCompletionCount = participantData.postModuleCompletionCount || 0;
        this.materialCompletionCount = participantData.materialCompletionCount || 0;
        this.additionalBatches = [];
        this.isByQrCode = participantData.isByQrCode;
        this.scannedOn = participantData.scannedOn;
        this.buzzPostId = participantData.buzzPostId;
        this.setMetaValues();
        this.setLogInfo();
    };
    Utils.extend(ClassRoomParticipantClass.prototype, {
        setMetaValues: function () {
            var metaInfo = this.metaInfo;
            if (metaInfo !== "") {
                var metaData = JSON.parse(metaInfo);
                if (typeof metaData.enrollmentType !== "undefined") {
                    this.enrollmentType = metaData.enrollmentType;
                }
                if (typeof metaData.participantMode !== "undefined") {
                    this.participantMode = metaData.participantMode;
                }
                if (typeof metaData.webhookResponse !== "undefined") {
                    this.webhookResponse = metaData.webhookResponse;
                }
                if (typeof metaData.batchId !== "undefined") {
                    this.batchId = metaData.batchId;
                }
                if (typeof metaData.additionalBatches !== "undefined") {
                    this.additionalBatches = metaData.additionalBatches;
                }
            }
        },

        setParticipantMode: function (participantMode) {
          this.participantMode = participantMode;
        },

        setLogInfo: function () {
            var participationLog = this.participationLog;
            if (participationLog !== "") {
                var participantData = JSON.parse(participationLog);
                if (typeof participantData.attendance !== "undefined") {
                    this.attendance = (participantData.attendance === null) ? ClassRoomParticipantClass.AttendanceStatus.UNMARKED : participantData.attendance;
                }
                if (typeof participantData.comments !== "undefined") {
                    this.comments = participantData.comments;
                }
                if (typeof participantData.sessionParticipationLog !== "undefined") {
                    if(typeof participantData.sessionParticipationLog === "string"){
                        this.sessionParticipationLog = JSON.parse(participantData.sessionParticipationLog);
                    }
                    else{
                        this.sessionParticipationLog = participantData.sessionParticipationLog;
                    }
                }
                if (typeof participantData.isByQrCode !== "undefined") {
                    this.isByQrCode = participantData.isByQrCode;
                }
                if (typeof participantData.scannedOn !== "undefined") {
                    this.scannedOn = participantData.scannedOn;
                }
            }
        },

        isConfirmed: function () {
            return this.participantMode === Skilltron.model.skill.SkillModule.ParticipantMode.CONFIRMED;
        },

        getUserStatus: function () {
            return Skilltron.model.User.getUserStatus(this.userStatus);
        }
    });


    ClassRoomParticipantClass.getBatchAudienceMeta = function (audienceMetaString, batchId) {
        var metaObject = JSON.parse(audienceMetaString);
        if (batchId !== metaObject.batchId) {
            metaObject = metaObject.additionalBatches.find(function (batch) {
                return batch.batchId === batchId;
            });
        }
        if (metaObject) {
            return {
                enrollmentType: metaObject.enrollmentType,
                participantMode: metaObject.participantMode,
                webhookResponse: metaObject.webhookResponse,
                batchId: metaObject.batchId,
                additionalBatches: metaObject.additionalBatches
            }
        }
    };

    ClassRoomParticipantClass.getTrackingDetails = function (learerModuleCompletiondata, moduleBatches, selectedBatchId, isSessionMirrorNeeded) {
        var audiences = [], trackingDetails = {};
        learerModuleCompletiondata?.forEach(function (audience) {
            var audienceData = new Skilltron.model.skill.ClassRoomParticipant(audience);
            if (audienceData.isConfirmed()) {
                var audienceIndex = audiences.findIndex(function (audienceRecord) {
                    return audienceRecord.participantId === audience.participantId;
                });
                if (audienceIndex === -1 || selectedBatchId === 0) {
                    var currentBatch = moduleBatches.find(function (batch) {
                        return batch.batchId === audienceData.batchId;
                    }, this);
                    if (currentBatch && currentBatch.iltBatchSessions.length > 0) {
                        currentBatch.iltBatchSessions.forEach(function (session) {
                            var currentSessionLog = audienceData.sessionParticipationLog?.find(function (log) {
                                return log.sessionId === session.moduleSessionRecordId;
                            }, this);
                            if (currentSessionLog) {
                                // Do nothing
                            } else {
                                audienceData?.sessionParticipationLog?.push({
                                    sessionId: session.moduleSessionRecordId,
                                    attendance: Skilltron.model.skill.ClassRoomParticipant.AttendanceStatus.UNMARKED,
                                    comments: ""
                                });
                            }
                        });
                        audienceData.participationLog = JSON.stringify({
                            attendance: audienceData.attendance === null ? Skilltron.model.skill.ClassRoomParticipant.AttendanceStatus.UNMARKED : audienceData.attendance,
                            comments: audienceData.comments,
                            batchId: audienceData.batchId,
                            isByQrCode: audienceData.isByQrCode,
                            scannedOn: audienceData.scannedOn,
                            sessionParticipationLog: audienceData.sessionParticipationLog
                        });
                    }
                    audienceData.identifierColumn = audienceData.participantId + "" + audienceData.batchId;
                    audienceData.batchName = currentBatch?.batchName;
                    audiences.push(audienceData);
                }
            }
        });
        trackingDetails.audiences = audiences;
        if (isSessionMirrorNeeded) {
            var sessionParticipantsMirror = audiences.map(function (participant) {
                return Object.assign({}, participant);
            });
            trackingDetails.sessionParticipantsMirror = sessionParticipantsMirror;
        }
        return trackingDetails;
    };

    ClassRoomParticipantClass.getAttendanceStatus = function (attendanceStatus) {
        var attendanceStatusLbl = "";
        switch (attendanceStatus) {
            case ClassRoomParticipantClass.AttendanceStatus.PRESENT:
                attendanceStatusLbl = S.getLocaleText("skillDetailedView.creation.presentLabel");
                break;
            case ClassRoomParticipantClass.AttendanceStatus.ABSENT:
                attendanceStatusLbl = S.getLocaleText("skillDetailedView.creation.absentLabel");
                break;
            case ClassRoomParticipantClass.AttendanceStatus.UNMARKED:
            default:
                attendanceStatusLbl = S.getLocaleText("skillDetailedView.creation.unmarkLabel");
                break;
        }
        return attendanceStatusLbl;
    };

    //ENUM
    ClassRoomParticipantClass.AttendanceStatus = {
        PRESENT: 0,
        ABSENT: 1,
        UNMARKED: 2
    };
    return ClassRoomParticipantClass;
})();

module.exports = Skilltron.model.skill.ClassRoomParticipant;
