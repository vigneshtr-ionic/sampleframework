using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;

namespace WebApiService.AppClasses.Notification
{
    /// <summary>
    /// DTO object for Impersonate user
    /// </summary>
    public class ImpersonateUserDTO
    {
        /// <summary>
        /// Display Name of the user
        /// </summary>
        public string DisplayName { get; set; }
        /// <summary>
        /// Name of the super admin
        /// </summary>
        public string SuperAdminName { get; set; }
        /// <summary>
        /// Email of the super admin
        /// </summary>
        public string SuperAdminEmail { get; set; }
        /// <summary>
        /// organisation email
        /// </summary>
        public string OrganisationName { get; set; }
    }
}