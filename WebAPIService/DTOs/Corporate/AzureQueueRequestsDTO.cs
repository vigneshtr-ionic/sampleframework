using System;
using System.Collections.Generic;
using System.Configuration;
using System.Linq;
using System.Reflection;
using System.Web;
using WebApiService.DTOs.Admin;
using WebApiService.DTOs.FileAttachment;

namespace WebApiService.DTOs.Corporate
{
    public class ServiceBusRequestDTO
    {
        public string dbPointer { get; set; }
        public string region { get; set; } = ConfigurationManager.AppSettings["DeploymentRegion"];

        public Dictionary<string, object> toDictionary()
        {
            return this.GetType()
      .GetProperties(BindingFlags.Instance | BindingFlags.Public)
           .ToDictionary(prop => prop.Name, prop => prop.GetValue(this, null));
        }
    }

    public class ActivityScoreUpdateMessage : ServiceBusRequestDTO
    {
        public int activityType { get; set; }
        public int activityId { get; set; }
        public int userId { get; set; }
        public int moduleId { get; set; }
    }

    public class SkillAnalyticsRecomputeRequest : ServiceBusRequestDTO
    {
        public int skillId { get; set; }
    }

    public class SelfpacedModuleProgressRecomputeRequest: ServiceBusRequestDTO
    {
        public int userId { get; set; }
        public int moduleId { get; set; }
    }
    public class ModuleArchiveRequest: ServiceBusRequestDTO
    {
        public List<int> moduleIds { get; set; }
        public int adminUserId { get; set; }
    }

    public class SyncTypeFormDataToEvaluationsRequest : ServiceBusRequestDTO
    {
        public string dbPointer { get; set; }
        public int contextId { get; set; }
        public int contextType { get; set; }
        public string responseFilePath { get; set; }
    }

        public class FileZipDownloadRequest: ServiceBusRequestDTO
    {
        public int adminUserId { get; set; }
        public int downloadEntityType { get; set; }
        public int downloadEntityId { get; set; }
        public string downloadEntityName { get; set; }
        public bool canIncludeExternalCertificate { get; set; }
        public UserCertificateRequest userCertificateRequest { get; set; }

    }

    public class ILTBatchSessionStartedPayload : ServiceBusRequestDTO
    {
        public int moduleId { get; set; }
        public int moduleSessionRecordId { get; set; }
        public string sessionName { get; set; }
        public DateTime sessionStartDate { get; set; }
        public DateTime sessionEndDate { get; set; }
        public int batchId { get; set; }
        public string iltBatchSessionMeta { get; set; }
        public string joinUrl { get; set; }
        public int trainerUserId { get; set; }
    }

    public class CertificateCreationPayload : ServiceBusRequestDTO
    {
        public string dbPointer { get; set; }
        public int addedBy { get; set; }
        public int userId { get; set; }
        public int userCertificateId { get; set; }
    }

    public enum ZipDownloadTypes
    {
        ASSIGNMENT = 1,
        CERTIFICATES = 2
    }

}