using Newtonsoft.Json;
using System;

namespace WebApiService.Models
{
    /// <summary>
    /// Model for total and imported users count
    /// </summary>
    public class UserImportStatus
    {
        /// <summary>
        /// Total no. of users to be imported
        /// </summary>
        public int TotalUsersCount { get; set; }

        /// <summary>
        /// Imported users count
        /// </summary>
        public int ImportedUsersCount { get; set; }

        /// <summary>
        /// Failed users count
        /// </summary>
        public int FailedUsersCount { get; set; }
        /// <summary>
        /// Unique id for the process
        /// </summary>
        public Guid UniqueIdentifier { get; set; }

        /// <summary>
        /// Determines if the import is complete
        /// </summary>
        [JsonIgnore]
        public bool IsComplete => TotalUsersCount > 0 && TotalUsersCount <= ImportedUsersCount + FailedUsersCount;
    }
}