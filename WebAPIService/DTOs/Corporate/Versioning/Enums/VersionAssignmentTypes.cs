using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;

namespace WebApiService.DTOs.Corporate.Versioning.Enums
{
    /// <summary>
    /// Version assignment Types
    /// </summary>
    public enum VersionAssignmentTypes
    {
        /// <summary>
        /// Learners will be assigned to the enrolled version only
        /// </summary>
        CURRENT_ONLY = 1,
        /// <summary>
        /// Learners will be assigned to enrolled and the future versions
        /// </summary>
        CURRENT_AND_FUTURE
    }
}