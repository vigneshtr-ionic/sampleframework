using DisprzEventCore.Models;

namespace WebApiService.Errors
{
    public static partial class APIResponseErrors
    {
        public static readonly DisprzError DIS_Certificate_001 = new DisprzError
        {
            LanguageCode = "en",
            Message = "Duplicate template names found",
            ErrorCode = "DIS_Certificate_001"
        };

        public static readonly DisprzError DIS_Certificate_002 = new DisprzError
        {
            LanguageCode = "en",
            Message = "Maximum length allowed for template name is 30",
            ErrorCode = "DIS_Certificate_002"
        };

        public static DisprzError CustomCertificateError (string message, string errorCode) 
        {
            return new DisprzError
            {
                LanguageCode = "en",
                Message = message,
                ErrorCode = errorCode
            };
        } 
    }
}