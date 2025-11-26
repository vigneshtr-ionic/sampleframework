using DisprzCommonLibrary.Models.Enums;
using System.Collections.Generic;
using System;

namespace WebApiService.DTOs.Admin
{
    /// <summary>
    /// Request model for retrieving user import progress information
    /// </summary>
    public class UserImportProgressRequest
    {
        /// <summary>
        /// Token that identifies the import process
        /// </summary>
        public string ProcessToken { get; set; }
    }

    /// <summary>
    /// Response model containing user import progress details
    /// </summary>
    public class UserImportProgressResponse
    {
        /// <summary>
        /// Token that identifies the import process
        /// </summary>
        public string ProcessToken { get; set; }

        /// <summary>
        /// Current status of the conversion process
        /// </summary>
        public ConvertionStatus ProcessStatus { get; set; }

        /// <summary>
        /// Detailed progress information about the import process
        /// </summary>
        public UserImportProgress ProgressedData { get; set; }

        /// <summary>
        /// Indicates whether the import process has completed
        /// </summary>
        public bool IsComplete { get; set; }

        /// <summary>
        /// Error message if the import process failed
        /// </summary>
        public string ErrorMessage { get; set; }
    }

    /// <summary>
    /// Contains detailed information about the progress of a user import operation
    /// </summary>
    public class UserImportProgress
    {
        /// <summary>
        /// Total number of users to be imported
        /// </summary>
        public int TotalUsersCount { get; set; }

        /// <summary>
        /// Number of users successfully imported
        /// </summary>
        public int ImportedUsersCount { get; set; }

        /// <summary>
        /// Number of users that failed to import
        /// </summary>
        public int FailedUsersCount { get; set; }

        /// <summary>
        /// List of identifiers for users that failed to import
        /// </summary>
        public List<string> FailedUsers { get; set; } = new List<string>();

        /// <summary>
        /// Unique identifier for this import process
        /// </summary>
        public Guid UniqueIdentifier { get; set; }
        /// <summary>
        /// Excel file URL for the failed users
        /// </summary>
        public string FileUrl { get; set; }

        /// <summary>
        /// Percentage of completion for the import process
        /// </summary>
        public decimal ProgressPercentage => TotalUsersCount > 0 ?
            (decimal)(ImportedUsersCount + FailedUsersCount) / TotalUsersCount * 100 : 0;

        /// <summary>
        /// Indicates whether the import process has completed
        /// </summary>
        public bool IsComplete => TotalUsersCount > 0 &&
            (ImportedUsersCount + FailedUsersCount) >= TotalUsersCount;
    }
}
