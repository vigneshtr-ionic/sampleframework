using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;

namespace WebApiService.DTOs.Common
{
    public class TrainingModuleItem
    {
    
        public int moduleId { get; set; }

        public string name { get; set; }

        public string imageUrl { get; set; }

        public int moduleType { get; set; }

        public string description { get; set; }

        public string skillName { get; set; }

        public int skillId { get; set; }

        public string startDate { get; set; }

        public string endDate { get; set; }

    }
}