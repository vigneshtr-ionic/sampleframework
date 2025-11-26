using Newtonsoft.Json.Linq;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;

namespace WebApiService.DTOs.Corporate
{
    public class EvaluationDTO
    {
        public int EvaluationId { get; set; }
    }

    public class AddAudienceToEvaluationRequest
    {
        public int EvaluationRunId { get; set; }
        public int EvaluationId { get; set; }
        public List<EvaluationAudience> EvaluationAudiences { get; set; }
    }

    public class EvaluationAudience
    {
        public int EvaluationAudienceId { get; set; }
        public int EvaluationId { get; set; }
        public int EvaluationRunId { get; set; }
        public int EvaluatorUserId { get; set; }
        public int EvaluateeUserId { get; set; }
        public EvaluationCategory EvaluationCategory { get; set; }
        public int EvaluationStatus { get; set; }
        public bool sendNotifications { get; set; }
        public DateTime? EvaluationEndDate { get; set; }
    }

    public class EvaluationRun
    {
        public int EvaluationRunId { get; set; }
        public int EvaluationId { get; set; }
        public int EvaluationEntityId { get; set; }
        public int? EvaluationRunEntityId { get; set; }
        public string EvaluationRunDescription { get; set; }
        public EvaluationRunType EvaluationRunType { get; set; }
        public DateTime EvaluationRunLaunchDate { get; set; }
        public int AudienceCount { get; set; }
        public int AudienceCompleted { get; set; }
        public JObject UserAttributes { get; set; }
        public string LocaleText { get; set; }
        public DateTime? EvaluationEndDate { get; set; }
    }

    public enum EvaluationCategory
    {
        SELF = 1,
        PEER,
        REPORTEE,
        MANAGER
    }
    public enum EvaluationRunType
    {
        FULL = 1, //this is for single run
        MICRO //this is for multiple run
    }
}