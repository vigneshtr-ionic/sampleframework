using Amazon.Polly;
using DisprzEventCore.Models;

namespace WebApiService.Errors
{
    public static partial class APIResponseErrors
    {
        public static DisprzError DynamicMessage(string message)
        {
            return new DisprzError
            {
                LanguageCode = "en",
                Message = message,
                ErrorCode = "DIS_Common_000" // DE - DisprzEvaluation Repo
            };
        }

        public static readonly DisprzError DIS_Common_001 = new DisprzError
        {             
            LanguageCode= "en",
            Message= "The file has invalid contents",
            ErrorCode= "DIS_Common_001"
        };

        public static readonly DisprzError DIS_Common_002 = new DisprzError
        {
            LanguageCode = "en",
            Message = "Malicious file found.",
            ErrorCode = "DIS_Common_002"
        };

        public static readonly DisprzError DIS_Common_003 = new DisprzError
        {
            LanguageCode = "en",
            Message = "File is empty",
            ErrorCode = "DIS_Common_003"
        };
        public static readonly DisprzError DIS_Common_004 = new DisprzError
        {
            LanguageCode = "en",
            Message = "The payload format in the request is in an unsupported media type",
            ErrorCode = "DIS_Common_004"
        };

        public static readonly DisprzError DIS_Common_007 = new DisprzError
        {
            LanguageCode = "en",
            Message = "User dont have permission to add these users",
            ErrorCode = "DIS_Common_007"
        };

        public static readonly DisprzError DIS_Common_008 = new DisprzError
        {
            LanguageCode = "en",
            Message = "Temperory path was found instead of original Path",
            ErrorCode = "DIS_Common_008"
        };

        public static readonly DisprzError DIS_Common_009 = new DisprzError
        {
            LanguageCode = "en",
            Message = "User dont have permission to alter reporting hierarchy",
            ErrorCode = "DIS_Common_009"
        };

        public static readonly DisprzError DIS_Common_010 = new DisprzError
        {
            LanguageCode = "en",
            Message = "An invalid image URL was provided.",
            ErrorCode = "DIS_Common_010"
        };
        /// <summary>
        /// This will occur in Periodic journey summary remainder call
        /// </summary>
        public static readonly DisprzError DIS_Common_011 = new DisprzError
        {
            LanguageCode = "en",
            Message = "Incoming message string length exceeds the column capacity",
            ErrorCode = "DIS_Common_011"
        };


    }
}