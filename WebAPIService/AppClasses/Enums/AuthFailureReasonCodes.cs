namespace WebApiService.AppClasses.Enums
{
    public enum AuthFailureReasonCodes
    {
        INCORRECT_USER_CREDENTIALS = 1,
        MULTIPLE_USERS_FOUND = 2,
        ACCESS_NOT_ALLOWED_ON_USER_DEVICE = 3,
        UNKNOWN_SOURCE_FOR_URLBASED_AUTH = 4,
        DEVICE_ASSOCIATED_WITH_OTHER_USER = 5,
        INCORRECT_USERNAME_OR_EMAIL = 6,
        EMAIL_NOT_FOUND = 7,
        USER_ACCOUNT_LOCKED = 8,
        USER_ACCOUNT_INACTIVE = 9,
        BAGIC_SERVER_IS_BUSY = 10,
        GUEST_NOT_ALLOWED = 11,
        IPADDESS_NOT_ALLOWED = 12,
        USER_PASSWORD_EXPIRED = 13,
        TOKEN_EXPIRED = 14,
        USER_NOT_FOUND = 15,
        UNLICENSED_USER = 16
    }

    public enum GuestSignUpFailureCodes
    {
        USER_EXIST_IN_SYSTEM = 1,
        GUEST_NOT_ALLOWED = 2
    }
}