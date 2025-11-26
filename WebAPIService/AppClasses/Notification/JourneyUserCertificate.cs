using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;

namespace WebApiService.AppClasses.Notification
{
    public class JourneyUserCertificate
    {
        public string journeyName { get; set; }
        public string journeyTerminology { get; set; }
        public string journeyCompletionDate { get; set; }
        public string userFullName { get; set; }
        public string email { get; set; }
        public bool isCertificateEnable { get; set; }
        /// <summary>
        /// Language preference by the user
        /// </summary>
        public string userPreferredLanguage { get; set; }
    }
}