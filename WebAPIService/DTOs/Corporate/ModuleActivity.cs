using System;
using System.Collections.Generic;
using WebApiService.AppClasses;
using WebApiService.AppClasses.Enums;
using WebApiService.DTOs.Common;

namespace WebApiService.DTOs.Corporate
{
    [Serializable]
    public class ActivityInfo
    {
        public int activityId { get; set; }
        [FormulaInjectionValidtor]
        public string name { get; set; }
        public string metaInformation { get; set; }
        public int activityType { get; set; }
    }

    [Serializable]
    public class ModuleActivity : ActivityInfo
    {
        public int activityOrder { get; set; }
        public int volume { get; set; }
        public int estimatedDuration { get; set; } = 0; // Will be set in seconds
        public int analyticsId { get; set; }
        public bool isMandatory { get; set; }
        public bool isDownloadable { get; set; }
        public string documentFileExtension { get; set; }

        public bool isPublished { get; set; }
        public bool isPersonalized { get; set; } // APPLIES ONLY FOR EDUCATION WORKFLOW
        public bool isValid { get; set; }

        public bool isConsumed { get; set; }
        public int mappingType { get; set; }
        public bool isGraded { get; set; }

        public bool isReattemptAllowed { get; set; } = false; // Quiz related

        public int reattemptsPending { get; set; } = 0; // Quiz related

        public string mappingMetadata { get; set; }
        public string groupId { get; set; }
        public string contentLanguage { get; set; }

        public bool hasInteractiveQuestion { get; set; } = false; // Video related
        public ConversionStatus conversionStatus { get; set; } = ConversionStatus.NOT_STARTED; // Interactive Activity Related

        /// <summary>
        /// key for gen ai parse status
        /// </summary>
        public string activityParsingStatus { get; set; } = null;
    }

    public class ModuleActivityInfoWithUserContext
    {
        public string userContext { get; set; }
        public string sharedAccessUrl { get; set; }
        public bool isDownloadable { get; set; }
        public bool isPrivate { get; set; }
        public int author { get; set; }
        public int activityTypeId { get; set; }
        public bool userStatus { get; set; }
    }

    public class LearnerModuleActivity : ModuleActivity
    {
        public bool isInProgress { get; set; }
        public bool isCompleted { get; set; }
        public DateTime? completionDate { get; set; }
        public DateTime? lastAccessedDate { get; set; }
        public bool isRevealed { get; set; }
        public int userStatus { get; set; }
        /// <summary>
        /// This will contain the latest analytics meta data
        /// </summary>
        /// <remarks>
        /// Currently used for Youtube activity
        /// </remarks>
        public string analyticsMetaData { get; set; } = string.Empty;
        public decimal cumulativeTimeSpent { get; set; }
        public List<SkillUserDetails> skillUserDetails { get; set; } = new List<SkillUserDetails>();
    }

    public class SkillUserDetails
    {
        public int SkillId { get; set; }
        public string SkillName { get; set; } = string.Empty;
        public bool IsMapped { get; set; }   // true if user is mapped to the skill
    }

    public class ModuleActivityRequest : ModuleActivity
    {
        public int moduleId { get; set; }
        public bool suppressModuleProgressUpdate { get; set; } = false;

        public string generateGroupId()
        {
            var activityIdentifier = Guid.NewGuid().ToString();
            return $"{moduleId}-{activityType}-{activityIdentifier}";
        }
    }

    public class ModuleActivityMappingMeta
    {
        public string groupId { get; set; }
        public string contentLanguage { get; set; }
    }

    public class ModuleActivitySortOrder
    {
        public int activityId { get; set; }

        public int activityOrder { get; set; }
    }

    public class ActivityIdentifierInfo
    {
        public int activityId { get; set; }
        public string activityName { get; set; }
        public string activityMetaInfo { get; set; }
        public int moduleId { get; set; }
        public string moduleName { get; set; }
        public int moduleType { get; set; }
        public int moduleAuthor { get; set; }
        public string imageUrl { get; set; }
        public int skillId { get; set; }
        public string skillName { get; set; }
        public int programId { get; set; }
        public string programName { get; set; }
        public int versionNumber { get; set; } = 1;
        public string moduleMetadata { get; set; }
        public int moduleStatus { get; set; }
    }

    public class ActivitySettings : ModuleActivity
    {
        public bool isDownloadable { get; set; }
    }

    public class WeblinkMetaData
    {
        public string url { get; set; }
        public string title { get; set; }
        public bool hideURL { get; set; }
        public string iosUrl { get; set; }
        public string androidUrl { get; set; }
    }

    public class ExportModuleMapToJourney : FileDetail
    {
        public int moduleId { get; set; }
        public string workSheetName { get; set; }
        public int timezoneOffsetInMins { get; set; }
    }

    public class CloudEventPayload
    {
        public string cloudEventSubject { get; set; }
        public string cloudEventType { get; set; }
        public string cloudEventSource { get; set; }
        public EventPayload eventPayload { get; set; }
    }
    public class EventPayload : BaseEventPayload
    {
        public string ContentType { get; set; }
        public string ContentId { get; set; }
        public int UserId { get; set; }
    }

    public class ModuleEventPayload : EventPayload
    {
        public int BatchId { get; set; }
    }

    public class BaseEventPayload
    {

        public string Region { get; set; }
        public string DbPointer { get; set; }
    }

    public class DocumentActivityMetaData : FileResponse
    {
        public string activityParsingStatus { get; set;}
    }

}