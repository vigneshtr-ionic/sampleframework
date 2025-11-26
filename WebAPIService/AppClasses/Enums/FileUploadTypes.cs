namespace WebApiService.AppClasses.Enums
{
    public enum FileUploadTypes
    {
        UserProfile = 1,
        Assignment = 2,
        Buzz = 3,
        Activity = 4,
        Flash = 5,
        Import = 6 //xlsx file only
    }

    public enum FileUploadErrorCodes
    {
        MaliciousFile = 1000,
        MultipleExtension = 1001,
        EmptyContextType = 1002,
        EmptyContextId = 1003,
        PasswordProtectedFile = 1004
    }
}