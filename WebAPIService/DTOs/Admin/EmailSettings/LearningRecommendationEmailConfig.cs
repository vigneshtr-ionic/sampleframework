using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;

namespace WebApiService.DTOs.Admin.EmailSettings
{
    public class LearningRecommendationEmailConfig
    {
        public string timerConfig { get; set; }
        public bool toIncludeMandatoryModules { get; set; }
        public List<int> moduleTypes { get; set; }
        public List<int> enrollmentTypes { get; set; }
        public List<int> managerTypesToCc { get; set; }
        public bool toIncludeModuleTypes { get; set; }
        public bool toIncludeEnrollmentTypes { get; set; }

    }
}