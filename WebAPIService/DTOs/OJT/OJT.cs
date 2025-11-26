using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;

namespace WebApiService.DTOs.OJT
{
    public class OJT
    {
        public int ojtId  {get;set;}
        public string ojtName { get; set; }
        public string ojtDescription { get; set; }
        public string ojtStatus { get; set; }
        public string ojtLink { get; set; }
    }
    public class OJTAssignedRequest
    {
        public int managerType { get; set; }
        public int evaluationId { get; set; }
        public int specificUser { get; set; }
        public bool isEnrolled { get; set; }
        public List<int> evaluationAudience { get; set; }
    }

    public class OJTMetaData
    {
        public bool isCertificateEnabled { get; set; }
        public int certificateDesignId { get; set; }
        /// <summary>
        /// Certificate expiry - contains days of the certificate validity
        /// </summary>
        public int? certificateExpiry { get; set; }
    }

    public class OJTUserCompletion
    {
        public string ojtName { get; set; }
        public DateTime completedOn { get; set; }
        public string  metaData { get; set; }
    }

    public class OJTUserCertificate : OJTUserCompletion
    {
        public int ojtId { get; set; }
    }

}