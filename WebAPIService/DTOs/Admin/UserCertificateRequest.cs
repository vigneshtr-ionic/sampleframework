using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;

namespace WebApiService.DTOs.Admin
{
    public class UserCertificateRequest
    {
        public int offset { get; set; }
        public int limit { get; set; }
        public string filterCriteria { get; set; }
        public string searchText { get; set; }
        public string certificateType { get; set; }
        public string issuedBy { get; set; }
        public string issuedOn { get; set; }
        public string validUntil { get; set; }
        public string userId { get; set; }
        public string email { get; set; }
        public string firstName { get; set; }
        public string lastName { get; set; }
        public string uniqueId { get; set; }
        public int timeZoneOffset { get; set; }
        public bool isZipReport { get; set; }
    }
}