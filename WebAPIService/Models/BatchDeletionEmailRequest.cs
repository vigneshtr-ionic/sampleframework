using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;

namespace WebApiService.Models
{
    /// <summary>
    ///  Request model for batch deletion email
    /// </summary>
    public class BatchDeletionEmailRequest
    {
        /// <summary>
        /// Learners to send email
        /// </summary>
        public LearnersByEnrollment Learners { get; set; }
        /// <summary>
        /// Instructor Ids to send email
        /// </summary>
        public List<int> InstructorIds { get; set; }
        /// <summary>
        /// Module detail
        /// </summary>
        public ModuleInformation ModuleInformation { get; set; }
        /// <summary>
        /// Deleted Batch Information
        /// </summary>
        public BatchData BatchInformation { get; set; }
        /// <summary>
        /// Deleted Session Information
        /// </summary>
        public List<SessionData> SessionsInformation { get; set; }
        /// <summary>
        /// DB pointer with exact case
        /// </summary>
        public string EventIdentifierPrefix { get; set; }
    }

    /// <summary>
    /// List of learners in Confirmed / Wait listed
    /// </summary>
    public class LearnersByEnrollment
    {
        /// <summary>
        /// List of LearnerIds in Confirmed mode
        /// </summary>
        public List<int> ConfirmedLearnerIds { get; set; }
        /// <summary>
        /// List of Learner Ids in Wait listing
        /// </summary>
        public List<int> WaitListedLearnerIds { get; set; }
    }

    /// <summary>
    /// Represents a data transfer object for module details.
    /// </summary>
    public class ModuleInformation
    {
        /// <summary>
        /// Gets or sets the ModuleId ID.
        /// </summary>
        public int ModuleId { get; set; }
        /// <summary>
        /// Gets or sets the Skill ID.
        /// </summary>
        public int SkillId { get; set; }

        /// <summary>
        /// Gets or sets the Program ID.
        /// </summary>
        public int ProgramId { get; set; }

        /// <summary>
        /// Gets or sets the name of the program.
        /// </summary>
        public string ProgramName { get; set; }

        /// <summary>
        /// Gets or sets the name of the module.
        /// </summary>
        public string ModuleName { get; set; }

        /// <summary>
        /// Gets or sets the description of the module.
        /// </summary>
        public string ModuleDescription { get; set; }

        /// <summary>
        /// Gets or sets the URL of the module's image.
        /// </summary>
        public string ModuleImageURL { get; set; }

        /// <summary>
        /// Gets or sets the URL of the skill's image.
        /// </summary>
        public string SkillImageURL { get; set; }

        /// <summary>
        /// Gets or sets the name of the skill.
        /// </summary>
        public string SkillName { get; set; }
    }

    /// <summary>
    /// Represents data for a batch.
    /// </summary>
    public class BatchData
    {
        /// <summary>
        /// Gets or sets the batch ID.
        /// </summary>
        public int BatchId { get; set; }

        /// <summary>
        /// Gets or sets the module ID.
        /// </summary>
        public int ModuleId { get; set; }

        /// <summary>
        /// Gets or sets the batch name (nullable).
        /// </summary>
        public string BatchName { get; set; }

        /// <summary>
        /// Gets or sets the ID of the user who created the batch.
        /// </summary>
        public int CreatedBy { get; set; }

        /// <summary>
        /// Gets or sets the date and time when the batch was created.
        /// </summary>
        public DateTime CreatedOn { get; set; }

        /// <summary>
        /// Gets or sets the start date of the batch.
        /// </summary>
        public DateTime BatchStartDate { get; set; }

        /// <summary>
        /// Gets or sets the end date of the batch.
        /// </summary>
        public DateTime BatchEndDate { get; set; }
        /// <summary>
        /// Get ot set the Batch status
        /// </summary>
        public int BatchStatus { get; set; }
        /// <summary>
        /// Meta data json for Batch
        /// </summary>
        public string BatchMetaData { get; set; }
    }
    /// <summary>
    /// Represents a record for an Instructor-Led Training (ILT) batch session.
    /// </summary>
    public class SessionData
    {

        /// <summary>
        /// Gets or sets the module ID.
        /// </summary>
        public int ModuleId { get; set; }

        /// <summary>
        /// Gets or sets the batch ID.
        /// </summary>
        public int BatchId { get; set; }
        /// <summary>
        /// Gets or sets the session ID.
        /// </summary>
        public int SessionId { get; set; }

        /// <summary>
        /// Gets or sets the session name.
        /// </summary>
        public string SessionName { get; set; }

        /// <summary>
        /// Gets or sets the start date of the session.
        /// </summary>
        public DateTime SessionStartDate { get; set; }

        /// <summary>
        /// Gets or sets the end date of the session.
        /// </summary>
        public DateTime SessionEndDate { get; set; }

        /// <summary>
        /// Gets or Sets the session Meta data info
        /// </summary>
        public string SessionMetaData { get; set; }
    }

    /// <summary>
    /// To get batch participant Ids with enrollment mode
    /// </summary>
    public class BatchParticipantWithEnrollmentMode
    {
        /// <summary>
        /// Batch Id
        /// </summary>
        public int BatchId { get; set; }
        /// <summary>
        /// Enrollment mode
        /// </summary>
        public int EnrollmentMode { get; set; }
        /// <summary>
        /// User Id
        /// </summary>
        public int UserId { get; set; }
    }
}