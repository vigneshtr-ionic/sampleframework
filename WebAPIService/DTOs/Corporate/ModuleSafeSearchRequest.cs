using System.Collections.Generic;

namespace WebApiService.DTOs.Corporate
{
    /// <summary>
    /// Represents a data transfer object (DTO) for handling module safe search requests.
    /// </summary>
    public class ModuleSafeSearchRequest
    {
        /// <summary>
        /// Gets or sets a list of integers representing skill IDs.
        /// </summary>
        public List<int> skillIds { get; set; }

        /// <summary>
        /// Gets or sets a list of integers representing module states.
        /// </summary>
        public List<int> moduleStates { get; set; }

        /// <summary>
        /// Gets or sets a list of strings representing search strings for keywords.
        /// </summary>
        public List<string> searchStringsForKeyword { get; set; }

        /// <summary>
        /// Gets or sets a list of strings representing general search strings.
        /// </summary>
        public List<string> searchString { get; set; }

        /// <summary>
        /// Gets or sets a boolean indicating whether filtering is to be applied.
        /// </summary>
        public bool isTobeFiltered { get; set; }

        /// <summary>
        /// Gets or sets a boolean indicating whether self-authored modules should be excluded.
        /// </summary>
        public bool excludeSelfAuthoredModules { get; set; }

        /// <summary>
        /// Gets or sets a boolean indicating whether enrolled modules should be excluded.
        /// </summary>
        public bool toExcludeEnrolledModules { get; set; }

        /// <summary>
        /// Gets or sets a boolean indicating whether the search is considered empty.
        /// </summary>
        public bool isEmptySearch { get; set; }
    }
}
