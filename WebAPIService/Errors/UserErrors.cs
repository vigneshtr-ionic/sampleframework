
using DisprzEventCore.Models;

namespace WebApiService.Errors
{
    public static partial class APIResponseErrors
    {
        public static readonly DisprzError DIS_User_001 = new DisprzError
        {
            LanguageCode = "en",
            Message = "Provided email did not meet the requirment, Invalid Email!",
            ErrorCode = "DIS_User_001"
        };

        public static readonly DisprzError DIS_User_002 = new DisprzError
        {
            LanguageCode = "en",
            Message = "Provided mobile number did not meet the requirment, Invalid MobileNumber!",
            ErrorCode = "DIS_User_002"
        };

        public static readonly DisprzError DIS_User_003 = new DisprzError
        {
            LanguageCode = "en",
            Message = "Provided firstName did not meet the requirment, Invalid FirstName!",
            ErrorCode = "DIS_User_003"
        };

        public static readonly DisprzError DIS_User_004 = new DisprzError
        {
            LanguageCode = "en",
            Message = "Provided lastName did not meet the requirment, Invalid LastName",
            ErrorCode = "DIS_User_004"
        };

        public static readonly DisprzError DIS_User_005 = new DisprzError
        {
            LanguageCode = "en",
            Message = "Provided firstName or lastName is Invalid",
            ErrorCode = "DIS_User_005"
        };

        public static readonly DisprzError DIS_User_006 = new DisprzError
        {
            LanguageCode = "en",
            Message = "Approver does not have permission to approve this request",
            ErrorCode = "DIS_User_006"
        };

        public static readonly DisprzError DIS_User_007 = new DisprzError
        {
            LanguageCode = "en",
            Message = "No active rule exists",
            ErrorCode = "DIS_User_007"
        };
        public static readonly DisprzError DIS_User_008 = new DisprzError
        {
            LanguageCode = "en",
            Message = "Mobile number already exist",
            ErrorCode = "DIS_User_008"
        };
        public static readonly DisprzError DIS_User_009 = new DisprzError
        {
            LanguageCode = "en",
            Message = "Email already exists",
            ErrorCode = "DIS_User_009"
        };


    }
}