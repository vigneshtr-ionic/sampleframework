using System.Collections.Generic;

namespace WebApiService.DTOs.Corporate.Versioning
{
    /// <summary>
    /// Represents a versioned collection of learner module activities with associated version details.
    /// </summary>
    public class VersionedLearnerModuleActivity
    {
        /// <summary>
        /// Gets or sets the list of learner module activities.
        /// </summary>
        public List<LearnerModuleActivity> Activities { get; set; } = new List<LearnerModuleActivity>();

        /// <summary>
        /// Gets or sets the list of version details associated with the learner modules.
        /// </summary>
        public List<VersionDetail> VersionList { get; set; } = new List<VersionDetail>();
    }
}
