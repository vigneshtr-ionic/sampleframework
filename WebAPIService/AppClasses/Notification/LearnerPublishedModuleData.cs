using System;
using System.Collections.Generic;
using WebApiService.DTOs.Corporate;

namespace WebApiService.AppClasses.Notification
{
    public class LearnerPublishedModuleData
    {
        public int moduleId { get; set; }
        public int moduleType { get; set; }
        public int? lessonId { get; set; }
        public string learnerName { get; set; }
        public string date { get; set; }
        public string selfpacedModuleName { get; set; }
        public string moduleDescription { get; set; }
        public string moduleDescriptionTitle { get; set; }
        public string skillName { get; set; }
        public string dueDate { get; set; }
        public string skillImageUrl { get; set; }
        public string moduleUrl { get; set; }
        public string moduleImageUrl { get; set; }
        public string courseTypeName { get; set; }
        public string moocCourseProviderName { get; set; }
        public string moduleTerminology { get; set; }
        public string completionStatus { get; set; }
        public string completionStatusIconName { get; set; }

        public List<ActivityEntityDTO> activities;
        
        /// <summary>
        /// Gets or sets the username of the person who added a user to the module.
        /// </summary>
        public string addedBy { get; set; }
    }

    public class LearnerCompletionStatus
    {
        public string completionStatus { get; set; }
        public string completionStatusResKey { get; set; }
        public string completionStatusIcon { get; set; }
    }
}