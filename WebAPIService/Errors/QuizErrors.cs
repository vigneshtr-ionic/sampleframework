using DisprzEventCore.Models;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;

namespace WebApiService.Errors
{
    public static partial class APIResponseErrors
    {
        public static readonly DisprzError DIS_Quiz_001 = new DisprzError
        {
            LanguageCode = "en",
            Message = "Your attempts are exhausted so this quiz cannot be submitted",
            ErrorCode = "DIS_Quiz_001"
        };

        public static readonly DisprzError DIS_Quiz_002 = new DisprzError
        {
            LanguageCode = "en",
            Message = "The correct answer or correct option value field is missing or invalid for few questions. Please check and upload again.",
            ErrorCode = "DIS_Quiz_002"
        };
        public static readonly DisprzError DIS_Quiz_003 = new DisprzError
        {
            LanguageCode = "en",
            Message = "Multi select action is not permitted. Please connect with your Customer Success Managerd",
            ErrorCode = "DIS_Quiz_003"
        };
        public static readonly DisprzError DIS_Quiz_004 = new DisprzError
        {
            LanguageCode = "en",
            Message = "The difficulty field is invalid for few questions. Please check and upload again.",
            ErrorCode = "DIS_Quiz_004"
        };
        public static readonly DisprzError DIS_Quiz_005 = new DisprzError
        {
            LanguageCode = "en",
            Message = "Please answer all questions in order to submit your response.",
            ErrorCode = "DIS_Quiz_005"
        };
        public static readonly DisprzError DIS_Quiz_006 = new DisprzError
        {
            LanguageCode = "en",
            Message = "The quiz has already been submitted in another language.",
            ErrorCode = "DIS_Quiz_006"
        };
        public static readonly DisprzError DIS_Quiz_007 = new DisprzError
        {
            LanguageCode = "en",
            Message = "The quiz has already started in another language.",
            ErrorCode = "DIS_Quiz_007"
        };
        public static readonly DisprzError DIS_Quiz_008 = new DisprzError
        {
            LanguageCode = "en",
            Message = "You seem to have attempted this quiz on another device / tab.",
            ErrorCode = "DIS_Quiz_008"
        };
        public static readonly DisprzError DIS_Quiz_009 = new DisprzError
        {
            LanguageCode = "en",
            Message = "This quiz attempt has already been submitted. Further changes cannot be saved.",
            ErrorCode = "DIS_Quiz_009"
        };
        public static readonly DisprzError DIS_Quiz_010 = new DisprzError
        {
            LanguageCode = "en",
            Message = "This quiz attempt has already been submitted. You cannot submit it again.",
            ErrorCode = "DIS_Quiz_010"
        };
    }
}