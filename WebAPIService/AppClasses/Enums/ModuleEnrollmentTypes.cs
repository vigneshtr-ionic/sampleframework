namespace WebApiService.AppClasses.Enums
{
    public enum ModuleEnrollmentTypes
    {
        PUSH_ENROLLMENT = 1,
        SELF_ENROLLED = 2,
        MANAGER_ENROLLED = 3
    }

    public enum LearningContextTypes
    {
        SCHEDULED_MODULE_PUBLISH = 1,
        SCHEDULED_MODULE_RESET = 2
    }

    public enum ModuleResetTypes
    {
        AUTO_RESET = 1,
        MODULE_ARCHIVE = 2,
        MANUAL_RESET = 3
    }
}