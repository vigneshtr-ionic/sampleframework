using System;
using System.Collections.Generic;

namespace WebApiService.DTOs.Common
{
    public class LiveModuleAccessConfiguration
    {
        public int liveModuleId { get; set; }
        public int accessibilityStatus { get; set; }
        public List<int> audience { get; set; }
        public int availabilityStatus { get; set; }
        public String availableFrom { get; set; }
        public String availableUntil { get; set; }
        public bool isModuleVisibleToNewLearners { get; set; }

        public LiveModuleAccessConfiguration()
        {
            this.audience = new List<int>();
            this.isModuleVisibleToNewLearners = true;
        }

    }
     
    public class LiveClassInfo
    {
        public int liveClassId { get; set; }
        public int courseId { get; set; }
        public string courseName { get; set; }

        public int programId { get; set; }
        public string programName { get; set; }

        public int lessonId { get; set; }

        public string lessonName { get; set; }

        public int batchId { get; set; }

        public int planItemId { get; set; }

        public string liveSessionName { get; set; }

        public string batchName { get; set; }

        public DateTime launchDate { get; set; }

        public List<UserRoleMap> userRoles { get; set; }
        public int moduleId { get; set; }

    }

    public class UserRoleMap
    {
        public int userId { get; set; }
        public string userRole { get; set; }
    }

    public enum AccessibilityStatus
    {
        ALL_LEARNERS = 1,
        SELECTED_LEARNERS = 2,
        NOT_ACCESSIBLE = 3
    }

    public enum AvailabilityStatus
    {
        ANYTIME = 1,
        DATERANGE = 2
    }

}