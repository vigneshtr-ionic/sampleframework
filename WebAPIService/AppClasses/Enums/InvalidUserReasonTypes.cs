namespace WebApiService.AppClasses.Enums
{
    public enum InvalidUserReasonTypes
    {
        validUser = 0,
        notExists = 1,
        deactivated = 2,
        locked = 3,
        noLearnerAccess = 4,
        restrictedUser = 5,
        alreadyInvitedToBatch = 6,
        alreadyPresentInModule = 7
    }

}