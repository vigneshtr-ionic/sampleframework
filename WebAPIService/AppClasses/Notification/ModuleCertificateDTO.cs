using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;

namespace WebApiService.AppClasses.Notification
{
    public class ModuleCertificateDTO
    {
        public string moduleName { get; set; }
        public string moduleTerminology { get; set; }
        public string moduleCompletionDate { get; set; }
        public string userFullName { get; set; }
        public bool isCertificateEnabled { get; set; }
        public string email { get; set; }
        /// <summary>
        /// Language preference by the user
        /// </summary>
        public string userPreferredLanguage { get; set; }

        #region version - info
        public int versionNumber { get; set; } = 1;
        public string moduleMetadata { get; set; } = "";
        #endregion
    }
}