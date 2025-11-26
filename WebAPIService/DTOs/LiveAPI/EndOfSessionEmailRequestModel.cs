using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;

namespace WebApiService.DTOs.K12
{
    public class EndOfSessionEmailRequestModel
    {
        public string courseName { get; set; }

        public string lessonName { get; set; }

        public string batchName { get; set; }

        public int sessionId { get; set; }

        public string skillName { get; set; }
        public string moduleName { get; set; }
    }
}