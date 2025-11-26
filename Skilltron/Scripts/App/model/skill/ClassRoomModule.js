Utils.namespace("Skilltron.model.skill");

Skilltron.model.skill.ClassRoomModule = (function (parentClass) {

    var ClassRoomModuleClass = function (moduleData) {
        moduleData = moduleData || {};
        parentClass.call(this, moduleData);

        this.metaInformation = moduleData.metaInformation || "";
        this.venue = "";
        this.capacity = moduleData.capacity || "";
        this.waitlistCapacity = moduleData.waitlistCapacity || 0;
        this.allowWaitList = false;
        this.allowSelfEnrollment = false;
        this.isCompleted = false;
        this.preModuleCount = moduleData.preModuleCount || 0;
        this.postModuleCount = moduleData.postModuleCount || 0;
        this.materialCount = moduleData.materialCount || 0;
        this.surveyId = "";
        this.previewUrl = moduleData.previewUrl || "";
        this.allowedEnrollmentType = moduleData.allowedEnrollmentType || 0;
        this.iltUrl = moduleData.iltUrl || "";
        this.iltId = moduleData.iltId || "";
        this.trainingType = moduleData.trainingType || ClassRoomModuleClass.trainingTypes.INTERNAL;
        this.externalConfig = moduleData.externalConfig || null;
        this.isSurveyEnabled = moduleData.isSurveyEnabled === true;
        this.isSurveyMandatory = moduleData.isSurveyMandatory === true;
        this.isOneTime = true;
        // Target audience
        this.targetAudienceFor = this.targetAudienceFor || 0;
        this.isBuzzEnabled =  true;
        this.isCreatedByBulkUpload = this.isCreatedByBulkUpload || false;
        this.qrValiditySetting = null;

        this.initialize();
    };
    Utils.extendClass(parentClass, ClassRoomModuleClass);
    Utils.extend(ClassRoomModuleClass.prototype, {
        initialize: function () {
            var metaInfo = this.metaInformation;
            if (metaInfo !== "") {
                var metaDataInfo = JSON.parse(metaInfo);
                this.venue = metaDataInfo.venue;
                this.capacity = parseInt(metaDataInfo.capacity);
                if (typeof metaDataInfo.waitlistCapacity !== "undefined") {
                    this.waitlistCapacity = parseInt(metaDataInfo.waitlistCapacity);
                }
                if (typeof metaDataInfo.allowWaitList !== "undefined") {
                    this.allowWaitList = metaDataInfo.allowWaitList;
                }
                if (typeof metaDataInfo.allowSelfEnrollment !== "undefined") {
                    this.allowSelfEnrollment = metaDataInfo.allowSelfEnrollment;
                }
                if (typeof  metaDataInfo.isCompleted !== "undefined") {
                    this.isCompleted = metaDataInfo.isCompleted;
                }

                if (typeof  metaDataInfo.surveyId !== "undefined") {
                    this.surveyId = metaDataInfo.surveyId;
                }

                if (typeof metaDataInfo.previewUrl !== "undefined") {
                    this.previewUrl = metaDataInfo.previewUrl;
                }

                if (typeof metaDataInfo.isCertificateAvailable !== "undefined") {
                    this.isCertificateAvailable = metaDataInfo.isCertificateAvailable;
                }

                if (typeof  metaDataInfo.selectedCertificateDesign !== "undefined") {
                    this.selectedCertificateDesign = metaDataInfo.selectedCertificateDesign;
                }

                if (typeof metaDataInfo.isPrivate !== "undefined") {
                    this.isPrivate = metaDataInfo.isPrivate;
                }

                if (typeof metaDataInfo.allowedEnrollmentType !== "undefined") {
                    this.allowedEnrollmentType = metaDataInfo.allowedEnrollmentType;
                }

                if (typeof  metaDataInfo.isOneTime !== "undefined") {
                    this.isOneTime = metaDataInfo.isOneTime;
                }

                if (typeof metaDataInfo.externalConfig !== "undefined" && metaDataInfo.externalConfig !== null) {
                    var externalConfig = metaDataInfo.externalConfig;
                    if (typeof externalConfig.iltUrl !== "undefined") {
                        this.iltUrl = externalConfig.iltUrl;
                    }

                    if (typeof externalConfig.iltId !== "undefined") {
                        this.iltId = externalConfig.iltId;
                    }
                }
                if (typeof  metaDataInfo.isSurveyEnabled !== "undefined") {
                    this.isSurveyEnabled = metaDataInfo.isSurveyEnabled;
                }
                if (typeof  metaDataInfo.isSurveyMandatory !== "undefined") {
                    this.isSurveyMandatory = metaDataInfo.isSurveyMandatory;
                }

                if (typeof  metaDataInfo.targetAudienceFor !== "undefined") {
                    this.targetAudienceFor = metaDataInfo.targetAudienceFor;
                }
                if (typeof  metaDataInfo.targetAudienceFor === "undefined") {

                    // this.targetAudienceFor = SkillModuleClass.TargetAudienceOptions.BOTH; // For old modules, where
                    // this property is not available

                    if (this.discoverabilityData.udfValues.length > 0 && this.discoverabilityData.isSelfEnrollmentAllowed) {
                        this.targetAudienceFor = parentClass.TargetAudienceOptions.SELF_ONLY;
                    } else {
                        this.targetAudienceFor = 0;
                    }
                }
                if (typeof  metaDataInfo.trainingType !== "undefined") {
                    this.trainingType = metaDataInfo.trainingType;
                }
                if (typeof  metaDataInfo.isBuzzEnabled !== "undefined") {
                    this.isBuzzEnabled = metaDataInfo.isBuzzEnabled;
                }
                if (typeof metaDataInfo?.isCreatedByBulkUpload !== "undefined") {
                    this.isCreatedByBulkUpload = metaDataInfo.isCreatedByBulkUpload
                }
                if (typeof metaDataInfo?.qrValiditySetting !== "undefined") {
                    this.qrValiditySetting = metaDataInfo.qrValiditySetting
                }
                // Certificate Expiry
                this.certificateExpiry = (typeof metaDataInfo.certificateExpiry !== "undefined") 
                    ? metaDataInfo.certificateExpiry 
                    : 0;
            }
        },

        isDraft: function () {
            return this.state === parentClass.States.DRAFT;
        },

        isExternal: function (clientShortName) {
            return (clientShortName.toLowerCase() === "mnm");
        },

        setSurveyId: function (surveyId) {
            this.surveyId = surveyId;
        },

        setTargetAudienceFor: function (option) {
            this.targetAudienceFor = option;
        },

        setModuleBuzzConfiguration: function (isBuzzEnabled) {
            this.isBuzzEnabled = isBuzzEnabled;
        },

        setQRValiditySetting: function (value) {
            this.qrValiditySetting = value;
        },
        
        setCertificateExpiry: function (value) {
            this.certificateExpiry = value;
        },

        getMetaInformationObject: function () {
            return {
                venue: this.venue,
                capacity: parseInt(this.capacity),
                waitlistCapacity: this.waitlistCapacity,
                allowWaitList: this.allowWaitList,
                allowSelfEnrollment: this.allowSelfEnrollment,
                surveyId: this.surveyId,
                allowedEnrollmentType: this.allowedEnrollmentType,
                isOneTime: this.isOneTime,
                isCertificateAvailable: this.isCertificateAvailable,
                selectedCertificateDesign: this.selectedCertificateDesign,
                isPrivate: this.isPrivate,
                targetAudienceFor: this.targetAudienceFor,
                trainingType: this.trainingType,
                isSurveyEnabled: this.isSurveyEnabled,
                isSurveyMandatory: this.isSurveyMandatory,
                isBuzzEnabled: this.isBuzzEnabled,
                isCreatedByBulkUpload: this.isCreatedByBulkUpload || false,
                qrValiditySetting: this.qrValiditySetting,
                certificateExpiry: this.certificateExpiry
            };
        },

        getILTMetaInformation: function () {
            return {
                iltUrl: this.iltUrl,
                iltId: this.iltId,
                isExternal: true
            }
        }
    });

    ClassRoomModuleClass.getILTReportDateFormat = function () {
        return "DD/MM/YYYY h:mm A";
    };
    ClassRoomModuleClass.moduleEnrollmentTypes = {
        ENROLL_AGAINST_CAPACITY: 0,
        ALWAYS_WAITLIST: 1
    };

    ClassRoomModuleClass.deliverModel = {
        ONETIME: 1,
        BACTHLEVEL: 2
    };

    ClassRoomModuleClass.trainingTypes = {
        INTERNAL: 1,
        EXTERNAL: 2
    };

    ClassRoomModuleClass.enrollmentMessages =
        {
            1: "You could not be enrolled or waitlisted because this module has reached full enrollment and waitlist capacity",
            2: "You could not be enrolled because this module has reached full capacity and does not accept waitlists",
            3: "You could not be enrolled because this module has reached full waitlist capacity",
            4: "You have been waitlisted in this module since full capacity has been reached",
            5: "You have been waitlisted in this module since it allows to enroll only under waitlisted",
            6: "You have been enrolled in this module",
            7: "Already enrolled in this module..."
        };

    return ClassRoomModuleClass;

})(Skilltron.model.skill.SkillModule);


module.exports = Skilltron.model.skill.ClassRoomModule;