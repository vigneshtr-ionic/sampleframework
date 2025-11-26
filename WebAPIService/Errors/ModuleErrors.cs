using DisprzEventCore.Models;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;

namespace WebApiService.Errors
{
    public static partial class APIResponseErrors
    {
        public static readonly DisprzError DIS_Module_001 = new DisprzError
        {
            LanguageCode = "en",
            Message = "No one has access to this module",
            ErrorCode = "DIS_Module_001"
        };

        public static readonly DisprzError DIS_Module_002 = new DisprzError
        {
            LanguageCode = "en",
            Message = "one or more users do not have access to this module",
            ErrorCode = "DIS_Module_002"
        };

        public static readonly DisprzError DIS_Module_003 = new DisprzError
        {
            LanguageCode = "en",
            Message = "This user is already mapped as an instructor to this/other batch within this module.",
            ErrorCode = "DIS_Module_003"
        };
    }
}