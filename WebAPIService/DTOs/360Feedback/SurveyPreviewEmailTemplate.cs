using System;
using WebApiService.AppClasses.Extensions;
using WebApiService.AppClasses.Notification;

namespace WebApiService.DTOs._360Feedback
{
    public class SurveyPreviewEmailTemplate : IEmailTemplateHandler
    {
        public object getSampleDataForPreviewGeneration()
        {
            SurveyEvaluationData evaluationData = new SurveyEvaluationData
            {
                evaluatorName = "John",
                evaluationUrl = "#",
                evaluationName = "ReactJS - Essentials",
                evaluationDueDate = DateTime.UtcNow.ToDisprzDateFormat()
            };
            return evaluationData;
        }
    }
}