using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;

namespace WebApiService.DTOs.Corporate.Versioning
{
    /// <summary>
    /// Version detail for API responses
    /// </summary>
    public class VersionDetail
    {
        /// <summary>
        /// Module Id
        /// </summary>
        public int moduleId { get; set; }
        /// <summary>
        /// Version Number
        /// </summary>
        public int? versionNumber { get; set; }
        /// <summary>
        /// Parent module Id
        /// </summary>
        public int? parentModuleId { get; set; }
        /// <summary>
        /// Version Name
        /// </summary>
        public string versionName { get; set; }
        /// <summary>
        /// Module State for that version
        /// </summary>
        public int versionModuleState { get; set; } = 0;
        /// <summary>
        /// Module Reopen status for that version
        /// </summary>
        public bool isVersionReopened { get; set; } = false;
        /// <summary>
        /// Latest version status
        /// </summary>
        public bool isLatestVersion { get; set; } = false;
    }
}