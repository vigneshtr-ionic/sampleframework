using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;
using WebApiService.AppClasses.Notification;

namespace WebApiService.DTOs._360Feedback
{
    public class Feedback360EmailTemplate : IEmailTemplateHandler
    {
        public object getSampleDataForPreviewGeneration()
        {
            Feedback360EvaluationData evaluationData = new Feedback360EvaluationData
            {
                 evaluatorName = "Mathew",
                 evaluationUrl="#",
                 evaluateeName = "John",
                 evaluationName = "Competency Evaluation"
            };
            return evaluationData;
        }
    }
  
}