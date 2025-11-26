using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;

namespace WebApiService.DTOs.Common
{
    public class ErrorCodes
    {
        public const int MODULE_NOT_FOUND = 1000;
        public const int MODULE_ID_NOT_SUPPLIED = 1001;
        public const int USER_CANNOT_CREATE_MEETING = 1002;
        public const int EXCEPTION_WHILE_CREATING_LIVE_CLASS = 1003;
        public const int TEAMS_CONFIG_INVALID_CLIENT_SECRET = 1004;
        public const int TEAMS_CONFIG_INVALID_APPID = 1005;
        public const int TEAMS_CONFIG_INVALID_TENANTID = 1006;
        public const int TEAMS_CONFIG_EXPIRED_CLIENT_SECRET = 1007;
        public const int EXCEPTION_WHILE_CHECKING_PRESENTER_CAN_CREATE = 1008;
    }
}