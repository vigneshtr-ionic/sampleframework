using DisprzEventCore.Models;

namespace WebApiService.Errors
{
    public static partial class APIResponseErrors
    {
   

        public static readonly DisprzError DIS_Activity_003 = new DisprzError
        {
            LanguageCode = "en",
            Message = "Invalid Activity ID",
            ErrorCode = "DIS_Activity_003"
        };
    }
}