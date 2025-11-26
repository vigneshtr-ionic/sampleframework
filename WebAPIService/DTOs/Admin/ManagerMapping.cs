using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;

namespace WebApiService.DTOs.Admin
{
    public class ManagerMapping
    {
        public string userName { get; set; }
        public List<ManagerDetail> managerMappings { get; set; }
    }
    public class ManagerDetail
    {
        public int managerTypeId { get; set; }
        public string managerName { get; set; }
    }

    public class ManagerMappingResponse : ManagerDetail
    {
        public bool isMapped { get; set; }
        public string errorResponse { get; set; } = "";
    }


}