using DisprzEventCore.Models;
namespace WebApiService.Errors
{
    public static partial class APIResponseErrors
    {
        public static readonly DisprzError DIS_PasswordReset_001 = new DisprzError
        {
            LanguageCode = "en",
            Message = "The password can't be the same as the default password.",
            ErrorCode = "DIS_PasswordReset_001"
        };
    }
}