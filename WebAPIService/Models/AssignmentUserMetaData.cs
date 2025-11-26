using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;

namespace WebApiService.Models
{
    public class AssignmentUserMetaData
    {
        /// <summary>
        /// The ID of the assignment
        /// </summary>
        public int AssignmentId { get; set; }

        /// <summary>
        /// The ID of the participant user
        /// </summary>
        public int ParticipantUserId { get; set; }

        /// <summary>
        /// The ID of the evaluator
        /// </summary>
        public int EvaluatorId { get; set; }

        /// <summary>
        /// Indicates whether the assignment has been evaluated
        /// </summary>
        public bool IsEvaluated { get; set; }

        /// <summary>
        /// The UTC timestamp when this record was last updated
        /// </summary>
        public DateTime UpdatedOn { get; set; }
    }
}