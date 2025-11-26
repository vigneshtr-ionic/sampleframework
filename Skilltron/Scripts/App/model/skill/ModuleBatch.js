Utils.namespace("Skilltron.model.skill");

Skilltron.model.skill.ModuleBatch = (function () {
    var ModuleBatchClass = function (batch) {
        batch = batch || {};
        this.batchId = batch.batchId || new Date().valueOf();
        this.moduleId = batch.moduleId || 0;
        this.batchAuthorName = batch.batchAuthorName || "";
        this.batchAuthorId = batch.batchAuthorId || 0;
        this.batchName = batch.batchName || "";
        this.batchStartDate = typeof batch.batchStartDate === "string" && batch.batchStartDate !== ""
            ? new Date(batch.batchStartDate)
            : (batch.batchStartDate || "") || "";
        this.batchEndDate = typeof batch.batchEndDate === "string" && batch.batchEndDate !== ""
            ? new Date(batch.batchEndDate)
            : (batch.batchEndDate || "") || "";
        this.registrationClosingDate = "";
        this.batchMetaData = batch.batchMetaData || "";
        this.batchStatus = batch.batchStatus || 1;
        this.batchMetaData = batch.batchMetaData || "";
        this.allowWaitList = false;
        this.capacity = 0;
        this.mincapacity = 1;
        this.costperlearner = 0;
        this.venue = "";
        this.waitlistCapacity = 0;
        this.isNominationBatch = false;
        this.allowedEnrollmentType = 0;
        this.isNewBatch = batch.isNewBatch;
        this.availableEnrollmentMode = batch.availableEnrollmentMode || 0;
        this.batchParticipants = (batch.batchParticipants || []).map((p)=>new Skilltron.model.skill.ClassRoomParticipant(p));
        this.batchInstructors = (batch.batchInstructors || []).map((p)=>new Skilltron.model.skill.ClassRoomParticipant(p));
        this.isNew = (!batch.batchId);
        this.attachments = batch.attachments || [];
        this.iltBatchSessions = (batch.iltBatchSessions || []).map((s)=>new Skilltron.model.skill.ClassRoomSession(s));
        this.iltBatchSessionsCount = batch.iltBatchSessionsCount || 0;
        this.gameinarDetails = {};
        this.linkSessionAttendanceToGameinar = batch.linkSessionAttendanceToGameinar === undefined ? true : batch.linkSessionAttendanceToGameinar;
        this.isSelfEnrollmentAllowed = batch.isSelfEnrollmentAllowed === true;
        this.batchNominationCounts = batch.batchNominationCounts || null;
        this.batchParticipantCountDetail = batch.batchParticipantCountDetail || null;
        this.isAttendanceMarked = batch.isAttendanceMarked === true;
        this.autoConfirmWaitlist = batch.autoConfirmWaitlist === true;
        this.isPhotoProofRequired = batch.isPhotoProofRequired === true;
        this.isStrictAdherenceForLearners = batch.isStrictAdherenceForLearners === true;
        this.isStrictAdherence = batch.isStrictAdherence === true;
        this.location = batch.location || {};
        this.locationName = batch.locationName;
        this.lat = batch.lat;
        this.lng = batch.lng;
        this.waitlistSeatsCount = batch.waitlistSeatsCount;
        this.availableSeatsCount = batch.availableSeatsCount;
        this.isCreatedByBulkUpload = this.isCreatedByBulkUpload || false;
        this.isUnenrollRestricted = batch.isUnenrollRestricted || false;
        this.initialize();
    };

    Utils.extend(ModuleBatchClass.prototype, {
        setBatchId: function (batchId, isNewBatch) {
            this.batchId = batchId;
            this.isNew = false;
            this.isNewBatch = isNewBatch;
            if(this.batchInstructors?.length > 0){
                this.batchInstructors?.forEach((instructor)=>{
                    instructor.batchId = batchId
                })
            }
        },

        setBatchAuthorId: function(authorId)
        {
            this.batchAuthorId = authorId;
        },

        initialize: function () {
            var metaInfo = this.batchMetaData;
            if (metaInfo !== "") {
                var metaDataInfo = JSON.parse(metaInfo);
                if (typeof metaDataInfo.allowWaitList !== "undefined") {
                    this.allowWaitList = metaDataInfo.allowWaitList;
                }
                if (typeof metaDataInfo.venue !== "undefined") {
                    this.venue = metaDataInfo.venue;
                }
                if (typeof metaDataInfo.waitlistCapacity !== "undefined") {
                    this.waitlistCapacity = metaDataInfo.waitlistCapacity !== null ? metaDataInfo.waitlistCapacity : 0;
                }
                if (typeof metaDataInfo.capacity !== "undefined") {
                    this.capacity = metaDataInfo.capacity !== null ? metaDataInfo.capacity : 0;
                }
                if (typeof metaDataInfo.mincapacity !== "undefined") {
                    this.mincapacity = metaDataInfo.mincapacity;
                }
                if (typeof metaDataInfo.allowedEnrollmentType !== "undefined") {
                    this.allowedEnrollmentType = metaDataInfo.allowedEnrollmentType;
                }
                if (typeof metaDataInfo.registrationClosingDate !== "undefined") {
                    this.registrationClosingDate = metaDataInfo.registrationClosingDate;
                }
                if (typeof metaDataInfo.costperlearner !== "undefined") {
                    this.costperlearner = metaDataInfo.costperlearner;
                }

                if (typeof metaDataInfo.isNominationBatch !== "undefined") {
                    this.isNominationBatch = metaDataInfo.isNominationBatch;
                }
                if(metaDataInfo.gameinarDetails){
                    this.gameinarDetails = metaDataInfo.gameinarDetails;
                }
                if(metaDataInfo.linkSessionAttendanceToGameinar !== undefined){
                    this.linkSessionAttendanceToGameinar = metaDataInfo.linkSessionAttendanceToGameinar;
                }
                if(typeof metaDataInfo.autoConfirmWaitlist !== "undefined"){
                    this.autoConfirmWaitlist = metaDataInfo.autoConfirmWaitlist;
                }
                if(typeof metaDataInfo.isPhotoProofRequired !== "undefined"){
                    this.isPhotoProofRequired = metaDataInfo.isPhotoProofRequired;
                }
                if(typeof metaDataInfo.isStrictAdherence !== "undefined"){
                    this.isStrictAdherence = metaDataInfo.isStrictAdherence;
                }
                if(typeof metaDataInfo.isStrictAdherenceForLearners !== "undefined"){
                    this.isStrictAdherenceForLearners = metaDataInfo.isStrictAdherenceForLearners;
                }
                if(typeof metaDataInfo.location !== "undefined" && metaDataInfo.location !== null){
                    this.location = metaDataInfo.location;
                    this.locationName = metaDataInfo.location.locationName;
                    this.lat = metaDataInfo.location.lat;
                    this.lng = metaDataInfo.location.lng;
                }
                if(typeof metaDataInfo?.isCreatedByBulkUpload !== "undefined"){
                    this.isCreatedByBulkUpload = metaDataInfo.isCreatedByBulkUpload
                }
                if(typeof metaDataInfo?.isUnenrollRestricted !== "undefined"){
                    this.isUnenrollRestricted = metaDataInfo.isUnenrollRestricted
                }
            }
        },

        isDraft: function () {
            return (this.batchStatus === Skilltron.model.skill.SkillModule.States.DRAFT);
        },

        setIsNominationBatch: function (isNominationBatch) {
            this.isNominationBatch = isNominationBatch;
        },

        isBatchNameValid: function () {
            return this.batchName.trim() !== "";
        },

        isBatchIsNominationBatch: function () {
            return this.isNominationBatch;
        },

        setGameinarDetails:function (gameinarDetails) {
            var metaData = this.getMetaInformationObject();
            metaData.gameinarDetails = gameinarDetails;
            this.gameinarDetails = gameinarDetails;
            this.batchMetaData = JSON.stringify(metaData);
        },
        setLinkAttendanceToGameinar:function () {
            var metaData =  this.getMetaInformationObject();
            metaData.linkSessionAttendanceToGameinar = !metaData.linkSessionAttendanceToGameinar;
            this.linkSessionAttendanceToGameinar = metaData.linkSessionAttendanceToGameinar;
            this.batchMetaData = JSON.stringify(metaData);

        },

        updatebatchParticipantCountDetail: function(count, mode) {
            this.batchParticipantCountDetail[mode] = count;
        },

        setLocation: function (locationObject) {
            this.location = locationObject;
        },

        getMetaInformationObject: function () {
            if (typeof this.capacity !== "undefined") {
                this.capacity = this.capacity !== null ? parseInt(this.capacity) : 0;
            }
            if (typeof this.mincapacity !== "undefined") {
                this.mincapacity = this.mincapacity !== null ? parseInt(this.mincapacity) : 1;
            }
            return {
                venue: this.venue,
                capacity: parseInt(this.capacity),
                waitlistCapacity: this.waitlistCapacity,
                allowWaitList: this.allowWaitList,
                allowedEnrollmentType: this.allowedEnrollmentType,
                registrationClosingDate: this.registrationClosingDate,
                autoConfirmWaitlist: this.autoConfirmWaitlist,
                costperlearner: this.costperlearner,
                mincapacity: parseInt(this.mincapacity),
                isNominationBatch: this.isNominationBatch,
                gameinarDetails: this.gameinarDetails,
                linkSessionAttendanceToGameinar:this.linkSessionAttendanceToGameinar,
                isPhotoProofRequired: this.isPhotoProofRequired,
                isStrictAdherence: this.isStrictAdherence,
                isStrictAdherenceForLearners: this.isStrictAdherenceForLearners,
                location: this.location,
                isCreatedByBulkUpload: this.isCreatedByBulkUpload || false,
                isUnenrollRestricted: this.isUnenrollRestricted || false
            };
        },

        isCompleted: function () {
            return (this.batchStatus === Skilltron.model.skill.SkillModule.States.COMPLETED);
        },

        isCancelled: function () {
            return (this.batchStatus === Skilltron.model.skill.SkillModule.States.CANCELLED);
        },

        isPublished: function () {
            return (this.batchStatus === Skilltron.model.skill.SkillModule.States.PUBLISHED);
        },
        isScheduled:function () {
            return this.batchStartDate != "" && !this.isNew;
        },
        getParticipantsInMode: function (mode) {
            var participantsInMode = [];
            this.batchParticipants.forEach(function (participant) {
                if (participant.batchId === this.batchId) {
                    if (participant.participantMode === mode) {
                        participantsInMode.push(participant);
                    }
                } else {
                    var metaObject = JSON.parse(participant.metaInfo);
                    if (metaObject.additionalBatches) {
                        var currentBatchMeta = metaObject.additionalBatches.find(function (batch) {
                            return batch.batchId === this.batchId;
                        }, this);
                        if (currentBatchMeta && currentBatchMeta.participantMode === mode) {
                            participantsInMode.push(participant);
                        }
                    }
                }
            }, this);
            return participantsInMode;
        },

        getInvalidSessions: function () {
            var invalidSessions = [];
            this.iltBatchSessions.forEach(function (session) {
                if (this.isValidSession(session) && (moment(this.batchStartDate).isAfter(session.sessionStartDate) || moment(this.batchEndDate).isBefore(session.sessionEndDate))) {
                    invalidSessions.push(session);
                }
            }, this);
            return invalidSessions;
        },

        isValidSession: function (session) {
            return (session.sessionName !== "" && session.sessionStartDate !== "" && session.sessionEndDate !== "");
        },

        isMsAuthNeeded: function() {
            return this.iltBatchSessions.some(s => this.isValidSession(s) && s.isDelegatedMsSession());
        },

        isGMeetAuthNeeded: function() {
            return this.iltBatchSessions.some(s => this.isValidSession(s) && s.isGMeetSession());
        },

        isExternalAuthenticationNeeded: function() {
            return this.isMsAuthNeeded() || this.isGMeetAuthNeeded();
        },

        isCurrentUserBatchAuthor: function(userId) {
            return this.batchAuthorId === userId;
        },

        canOthersEditThisBatch: function(userId) {
            return (!this.isExternalAuthenticationNeeded() || (this.isExternalAuthenticationNeeded() && this.isCurrentUserBatchAuthor(userId)));
        },

        isRegistrationDatePassed() {
            return this.registrationClosingDate && moment(this.registrationClosingDate).isBefore(moment());
        },

        onlyWaitListedEnrollmentAvailable() {
            return this.allowWaitList && !this.autoConfirmWaitlist && this.allowedEnrollmentType !== 0;
        },

        hasWaitlistCapacity(learnerCount = 1) {
            const waitListedParticipants = this.getParticipantsInMode(Skilltron.model.skill.SkillModule.ParticipantMode.WAITING);
            return this.allowWaitList
                && (this.waitlistCapacity === 0
                    || this.waitlistCapacity >= (waitListedParticipants.length + learnerCount));
        },

        hasCapacity(learnerCount = 1) {
            const confirmedParticipants = this.getParticipantsInMode(Skilltron.model.skill.SkillModule.ParticipantMode.CONFIRMED);
            return this.capacity === 0 || this.capacity >= (confirmedParticipants.length + learnerCount);
        },

        canUnEnroll() {
            return (!this.isBatchIsNominationBatch()
                && moment(this.batchStartDate).isAfter(moment())
                && (!this.isUnenrollRestricted || !this.isRegistrationDatePassed()));
        },

        canEnrollBulk(learnerCount) {
            if (this.isBatchIsNominationBatch() || this.isRegistrationDatePassed()) {
                return false;
            }

            if (this.onlyWaitListedEnrollmentAvailable()) {
                return this.hasWaitlistCapacity(learnerCount);
            }

            return this.hasCapacity(learnerCount) || this.hasWaitlistCapacity(learnerCount);
        },

        canEnroll() {
            return this.canEnrollBulk(1);
        },

    });

    ModuleBatchClass.getParticipantModeText = function(mode)
    {
        var modeText = "";
        switch(mode)
        {
            case Skilltron.model.skill.SkillModule.ParticipantMode.CONFIRMED:
                modeText = "confirmed";
                break;
            case Skilltron.model.skill.SkillModule.ParticipantMode.WAITING:
                modeText = "waitListed";
                break;
        }
        return modeText;
    },

    ModuleBatchClass.ParticipantAttendanceStatus = {
        PRESENT: 0,
        ABSENT: 1,
        UNMARKED: 2
    };

    ModuleBatchClass.AdditionalCompletionSettings = {
      PHOTO_PROOF: 1,
      LOCATION: 2
    };

    return ModuleBatchClass;
})();

module.exports = Skilltron.model.skill.ModuleBatch;
