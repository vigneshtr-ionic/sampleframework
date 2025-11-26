using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;

namespace WebApiService.DTOs.Corporate
{
    /// <summary>
    ///   <para>
    ///    Class constraints to form the workflow event object</para>
    /// </summary>
    public class RaiseEventRequest
    {
        /// <summary>Denotes what type of event to be trigger.</summary>
        /// <value>user_created, selfpacedmoduled_completed</value>
        public string eventName { get; set; }
        /// <summary>Denotes the unique id for the trigger request.</summary>
        /// <value>The trigger identifier.
        /// (GUID)</value>
        public string triggerId { get; set; }
        /// <summary>The request data passed to the workflow event.</summary>
        /// <value>dynamic request object</value>
        public object data { get; set; }
    }

    public class ModuleData
    {
        public int moduleId { get; set; }
        public string moduleName { get; set; }
        public int skillId { get; set; }
        public string skillName { get; set; }
        public int programId { get; set; }
        public string programName { get; set; }
        public Nullable<int> categoryId { get; set; }
        public string categoryName { get; set; }
        public DateTime? moduleCompletionDueDate { get; set; }
        public DateTime? moduleEnrollmentDate { get; set; }
        public DateTime? moduleCompletionDate { get; set; }

    }
}