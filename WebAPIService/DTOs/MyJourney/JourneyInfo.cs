using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;

namespace WebApiService.DTOs.MyJourney
{
    /// <summary>
    /// Represents the journey information.
    /// </summary>
    public class JourneyInfo
    {
        /// <summary>
        /// Gets or sets the unique identifier for the journey.
        /// </summary>
        public int journeyId { get; set; }

        /// <summary>
        /// Gets or sets the name of the journey.
        /// </summary>
        public string journeyName { get; set; }

        /// <summary>
        /// Gets or sets the enrollment type for the periodic reminder.
        /// </summary>
        public PeriodicReminderEnrollmentType enrollmentType { get; set; }
    }
}