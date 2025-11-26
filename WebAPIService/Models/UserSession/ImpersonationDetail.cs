using System;

namespace WebApiService.Models.UserSession
{
    /// <summary>
    /// This class is used to represent the impersonation details.
    /// </summary>
    public class ImpersonationDetail
    {
        /// <summary>
        /// Display name of the impersonated user.
        /// </summary>
        public string DisplayName { get; set; }
        /// <summary>
        /// access token generated on.
        /// </summary>
        public DateTime AccessTokenGeneratedOn { get; set; }
        /// <summary>
        /// access token expiry in minutes. 
        /// </summary>
        public int AccessTokenExpiry { get; set; }
    }
}