using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;

namespace WebApiService.DTOs.Activity
{
    public class PreRequisiteModuleDetails
    {
        public int moduleId { get; set; }
        public int moduleType { get; set; }
        public int lessonId { get; set; }
        public string moduleName { get; set; }
        public int userId { get; set; }
        public bool isComplete { get; set; }

        /// <summary>
        /// Parent Id of the module
        /// Used to group modules (version's of a module)
        /// </summary>
        public int parentModuleId { get; set; }
    }
}