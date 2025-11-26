namespace WebApiService.AppClasses.Enums
{
    public enum ActivityMappingTypes
    {
        NORMAL = 0,
        PRE_MODULE = 1,
        TRAINING_MATERIAL = 2,
        POST_MODULE = 3,
        LIVE_MODULE = 4
    }

    public enum AudienceEnrollmentTypes
    {
        SELF = 1,
        PUSH = 2
    }

 

    public enum AllowedModuleEnrollmentType
    {
        ENROLL_AGAINST_CAPACITY = 0,
        ALWAYS_WAITLIST = 1
    }

    public enum TrainingTypes
    {
        INTERNAL = 1,
        EXTERNAL = 2
    }

    public enum UnEnrollmentContexts
    {
        TRAINER_UNENROLL = 1,
        LEARNER_UNENROLL = 2,
        SKILL_REMOVE = 3
    }

    public enum syncTypes
    {
        MANUAL = 1,
        LIVE_PROVIDER = 2
    }

    public enum syncStatus
    {
        INITIATED = 1,
        REPORT_RECEIVED = 2,
        SYNC_COMPLETED = 3,
        ERROR_ON_MS_TEAMS = 4,
        ERROR = 4,
        EMPTY_REPORT_FROM_MS_TEAMS = 5,
        AUTH_ERROR = 6
        
    }
}