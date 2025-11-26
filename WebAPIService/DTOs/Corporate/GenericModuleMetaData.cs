using DisprzCommonLibrary.Models.Enums;
using System;
using System.Collections.Generic;
using WebApiService.AppClasses.Enums;
using WebApiService.AppClasses.Helpers;
using WebApiService.DbModels;
using WebApiService.DTOs.Corporate.Versioning;

namespace WebApiService.DTOs.Corporate
{
    public class ClassRoomMetaData
    {
        public string venue { get; set; }
        public string capacity { get; set; } = "0";
        public string waitlistCapacity { get; set; } = "0";
        public bool allowWaitList { get; set; }
        public bool autoConfirmWaitlist { get; set; }
        public bool allowSelfEnrollment { get; set; }
        public int allowedEnrollmentType { get; set; }
        public string surveyId { get; set; }
        public string previewUrl { get; set; }
        public bool isOneTime { get; set; }
        public bool isNominationBatch { get; set; }
        public Nullable<DateTime> registrationClosingDate { get; set; }
        public int costPerLearner { get; set; }
        public int trainingType { get; set; }
        public string cancellationReason { get; set; }
        public GameinarDetails gameinarDetails { get; set; }
        public bool linkSessionAttendanceToGameinar { get; set; } = true;

        // for Selfpaced module
        public int moduleCourseType { get; set; }
        public bool isCertificateAvailable { get; set; }
        public bool isDueLockNeeded { get; set; }
        public int selectedCertificateDesign { get; set; }
        public int selectedTheme { get; set; }
        public bool maintainSequence { get; set; }
        public bool isQuizMandatoryForCompletion { get; set; }
        public int fromSkillId { get; set; }
        public VersionSetting versionSetting { get; set; } = new VersionSetting();
        public Nullable<DateTime> launchDate { get; set; }
        public int copiedFromModuleId { get; set; }
        public bool isPrivate { get; set; }
        public bool isFixedDueDate { get; set; }
        public int targetAudienceFor { get; set; }
        public bool isReopened { get; set; }
        public bool isTrainerCompletion { get; set; }
        public bool isOptedPublishLater { get; set; }
        public string scheduleJobId { get; set; }
        public bool isAutoResetEnabled { get; set; }
        public int resetDelayInDays { get; set; } = 1;
        public DateTime? resetCreatedDate { get; set; }
        public bool syncedToEvaluations { get; set; }
        public bool isSurveyEnabled { get; set; }
        public bool isPhotoProofRequired { get; set; }
        public bool isStrictAdherence { get; set; }
        public BatchLocation location { get; set; } = new BatchLocation();
        public bool isBuzzEnabled { get; set; }
        public bool isCreatedByBulkUpload { get; set; } = false;
        public bool isUnenrollRestricted { get; set; } = false;
        public bool isStrictAdherenceForLearners { get; set; } = false;
        /// <summary>
        /// Certificate Expiry - this contains validity days of the certificate
        /// </summary>
        public int? certificateExpiry { get; set; } = 0;
        public dynamic setParticipantMode(List<Classroom_Module_Users> batchParticipantsOfNewBatch, ClassroomAudienceMeta tempMeta)
        {
            if (this.allowedEnrollmentType == (int)AllowedModuleEnrollmentType.ENROLL_AGAINST_CAPACITY)
            {
                if (Int32.Parse(this.capacity) > 0)
                {
                    if (Int32.Parse(this.capacity) > DBEntityHelper.getCountUnderEnrollment(batchParticipantsOfNewBatch, (int)AudienceEnrollmentMode.CONFIRMED))
                    {
                        tempMeta.participantMode = (int)AudienceEnrollmentMode.CONFIRMED;
                    }
                    else
                    {
                        if (this.allowWaitList)
                        {
                            if (Int32.Parse(this.waitlistCapacity) > 0)
                            {
                                if (Int32.Parse(this.waitlistCapacity) > DBEntityHelper.getCountUnderEnrollment(batchParticipantsOfNewBatch, (int)AudienceEnrollmentMode.WAITING))
                                {
                                    tempMeta.participantMode = (int)AudienceEnrollmentMode.WAITING;
                                }
                                else
                                {
                                    return new { status = false, messageCode = 1 };
                                }
                            }
                            else
                            {
                                tempMeta.participantMode = (int)AudienceEnrollmentMode.WAITING;
                            }
                        }
                        else
                        {
                            return new { status = false, messageCode = 2 };
                        }
                    }
                }
                else
                {
                    tempMeta.participantMode = (int)AudienceEnrollmentMode.CONFIRMED;
                }
            }
            else
            {
                if (Int64.Parse(waitlistCapacity) > 0)
                {
                    if (Int64.Parse(waitlistCapacity) > DBEntityHelper.getCountUnderEnrollment(batchParticipantsOfNewBatch, (int)AudienceEnrollmentMode.WAITING))
                    {
                        tempMeta.participantMode = (int)AudienceEnrollmentMode.WAITING;
                    }
                    else
                    {
                        return new { status = false, messageCode = 3 };
                    }
                }
                else
                {
                    tempMeta.participantMode = (int)AudienceEnrollmentMode.WAITING;
                }
            }
            return null;
        }
    }
}