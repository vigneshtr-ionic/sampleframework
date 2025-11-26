using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;

namespace WebApiService.DTOs._360Feedback
{
    public class Feedback360EvaluationData : SurveyEvaluationData
    {
        public string evaluateeName { get; set; }
    }
    public class SurveyEvaluationData
    {
        public int evaluationId { get; set; }
        public string evaluatorName { get; set; }
        public string evaluationName { get; set; }
        public string evaluationUrl { get; set; }
        public string evaluationDueDate { get; set; }
    }
}