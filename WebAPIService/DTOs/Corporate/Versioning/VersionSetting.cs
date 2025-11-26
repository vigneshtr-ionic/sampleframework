using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;
using WebApiService.DTOs.Corporate.Versioning.Enums;

namespace WebApiService.DTOs.Corporate.Versioning
{
    /// <summary>
    /// Version setting Object 
    /// </summary>
    public class VersionSetting
    {
        /// <summary>
        /// Version enabled or not for the Module
        /// </summary>
        public bool isVersionEnabled { get; set; }
        /// <summary>
        /// Version Assginment Type
        /// </summary>
        public VersionAssignmentTypes versionAssignmentType { get; set; }
    }
}