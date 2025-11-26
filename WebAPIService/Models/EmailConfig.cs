using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;

namespace WebApiService.Models
{
    /// <summary>
    /// AWS Configuration model
    /// </summary>
    public class EmailConfig
    {
        /// <summary>
        /// Region - Aws Region
        /// </summary>
        public string Region { get; set; }
        /// <summary>
        /// Sender Email Id 
        /// </summary>
        public string SenderEmailId { get; set; }
        /// <summary>
        /// SMTP Credentials
        /// </summary>
        public string SmtpCredentials { get; set; }
        /// <summary>
        /// DbPointer
        /// </summary>
        public string DbPointer { get; set; }
    }
    /// <summary>
    /// SMTP Credentials
    /// </summary>
    public class SmtpCredential
    {
        /// <summary>
        /// Host Url
        /// </summary>
        public string Host { get; set; }
        /// <summary>
        /// Port Number as string
        /// </summary>
        public string Port { get; set; }
        /// <summary>
        /// UserName of SMTP Credential
        /// </summary>
        public string UserName { get; set; }
        /// <summary>
        /// Password of SMTP Credential
        /// </summary>
        public string Password { get; set; }
    }
}