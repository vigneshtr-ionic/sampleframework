using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;
using WebApiService.DTOs.Corporate;

namespace WebApiService.DTOs.Common
{
    public class SurveyDetailsOfModule
    {
        public bool isSurveyAvailable { get; set; } 
        public List<EvaluationUserRunStatus> userSubmissionStatus { get; set; }
    }
}