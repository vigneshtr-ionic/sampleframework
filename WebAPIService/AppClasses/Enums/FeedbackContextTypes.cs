namespace WebApiService.AppClasses.Enums
{
    public enum FeedbackContextTypes
    {
        LESSON = 1,
        CLASSROOM_MODULE = 2,
        SELFPACED_MODULE = 3,
        PROGRAM = 4,
        LIVE_MODULE = 5,
        JOURNEY = 6
    }

    public enum EvaluationContextTypes
    {
        MODULE = 1,
        JOURNEY = 4
    }

    public enum FeedbackSharingTypes
    {
        BATCH = 1,
        MODULE_BATCH = 2, // For Classroom Module and Live Module
        MODULE_AUDIENCE = 3, // For Self-Paced Module and MOOC Module
        PROGRAM = 4
    }
}