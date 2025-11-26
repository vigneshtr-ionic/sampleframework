using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;

namespace WebApiService.DTOs.Common
{
    /// <summary>
    /// Profile Update Settings DTO
    /// </summary>
    public class ProfileUpdateSettings
    {
        /// <summary>
        /// Checks if user can update password
        /// </summary>
        public bool IsPasswordUpdateRestricted { get; set; }
        /// <summary>
        /// Checks if user can update basic profile information
        /// </summary>
        public bool IsBasicProfileUpdateRestricted { get; set; }
        /// <summary>
        /// Checks if user can update UDFs
        /// </summary>
        public bool IsUdfUpdateRestricted { get; set; }
    }
}