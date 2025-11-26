using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;
using WebApiService.DTOs.Common;

namespace WebApiService.DTOs.K12
{
    public class AddBatchRequest : BatchInfo
    {
        public int[] students { get; set; }

        public int[] teachers { get; set; }

    }

    [Serializable]
    public class AddUsersToBatchRoleRequest : AddUsersToCourseRoleRequest
    {
        public int batchId { get; set; }
        public DateTime? availableUntil;
    }

    [Serializable]
    public class AddUsersToCourseRoleRequest
    {
        public int courseId { get; set; }
        public List<int> userIds { get; set; }
        public int userContext { get; set; }
        public string userRoleName { get; set; }
    }

    public class ImportUsersToBatchRequest
    {
        public int batchId { get; set; }
        public int courseId { get; set; }
        public int userContext { get; set; }
        public string userRoleName { get; set; }

        public bool isOverride { get; set; }

        public List<UserInfo> users { get; set; }
    }

    
}