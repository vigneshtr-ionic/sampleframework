using System;
using WebApiService.DTOs.Common;

namespace WebApiService.Models.UserSession
{
    [Serializable]
    public class UserSessionIdentity
    {
        public MinimalisticUser User { get; set; }
        //public TerminologyMaster Terminology { get; set; }
        public DateTime lastActive { get; set; } = DateTime.UtcNow;
        //public string UserSearchWidgetConfigString { get; set; }

        public DateTime lastRedisStoreUpdate { get; set; } = DateTime.UtcNow;
        public DateTime lastUserSessionsUpdated { get; set; } = DateTime.UtcNow;


    }
}