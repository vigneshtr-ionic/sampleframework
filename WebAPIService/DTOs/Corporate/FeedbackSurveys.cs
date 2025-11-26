using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;

namespace WebApiService.DTOs.Corporate
{
    public class ProviderSurveyRequest
    {
        public string title { get; set; }
        public object settings { get; set; }
        public List<string> hidden { get; set; }
        public List<dynamic> logic { get; set; }
        public List<dynamic> fields { get; set; }
    }

    public class ProviderSurvey : ProviderSurveyRequest
    {
        public string id { get; set; }
        public string previewUrl { get; set; }
    }

    public class IDAPSurveyRequest:ProviderSurveyRequest
    {
        public List<int> userIdsToInvite { get; set; }
        public int journeyId { get; set; }
        public dynamic idapDocument { get; set; }
    }

    public class ProviderSurveyQuestionRequest
    {
        public string title { get; set; }
        public object validations { get; set; }
        public string type { get; set; }
        public dynamic properties { get; set; }
    }

    public class ProviderSurveyQuestion : ProviderSurveyQuestionRequest
    {
        public string id { get; set; }
    }

    public class WebhookPayload
    {
        public string url { get; set; }
        public bool enabled { get; set; }
    }

    public class WebhookResponse
    {
        public string event_id { get; set; }
        public string event_type { get; set; }
        public dynamic form_response { get; set; }
    }

    public class WebhookParams
    {
        public int userId { get; set; }
        public int entityId { get; set; }
        public string dbPointer { get; set; }
        public int shareEntityId { get; set; }
        public string userName { get; set; }
        public string userFullName { get; set; }
        public string batchName { get; set; }
        public DateTime launchedDate { get; set; }
        public int contextType { get; set; }
    }

    public class SurveyResponses
    {
        public int total_items { get; set; }
        public int page_count { get; set; }
        public List<SurveyResponse> items { get; set; } = new List<SurveyResponse>();
    }

    public class SurveyResponse
    {
        public List<dynamic> answers { get; set; } = new List<dynamic>();
        public string token { get; set; }
        public string landing_id { get; set; }
        public string landed_at { get; set; }
        public string submitted_at { get; set; }
        public dynamic definition { get; set; }
        public dynamic hidden { get; set; } // This will have the encrypted value of WebhookParams
        public WebhookParams webhookParams { get; set; }
        public int audienceCompleted { get; set; } = 0;
    }
    public class ModuleSurveyQuestion
    {
        public string questionId { get; set; }
        public string questionText { get; set; }
    }
    public class ModuleBatchInfo
    {
        public int batchId { get; set; }
        public string batchName { get; set; }
        public Nullable<System.DateTime> batchStartDate { get; set; }
        public Nullable<System.DateTime> batchEndDate { get; set; }
        public string instructors { get; set; }
    }
    public class WebhookUpdateRequest
    {
        public string dbPointer { get; set; }
        public string webhookUrl { get; set; }
    }

    public class EmptyPropertyObject
    {
        public string description { get; set; }
        public EmptyPropertyObject()
        {
            description = "";
        }
    }
    


    public class SurveyAssignmentRequest
    {
        public string dbPointer { get; set; }
        public List<int> moduleIds { get; set; }
        public string templateId { get; set; }
    }

    public class RatingUpateRequest
    {
        public List<int> moduleIdsList { get; set; } = new List<int>();
        public string dbPointer { get; set; }
    }

    public class BatchInstructorRating
    {
        public int batchId { get; set; }
        public int instructorRating { get; set; }
    }
}