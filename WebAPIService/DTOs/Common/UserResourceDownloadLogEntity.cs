using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;

namespace WebApiService.DTOs.Common
{
    public class UserResourceDownloadLogEntity
    {
        public int userId { get; set; }
        public int downloadContextType { get; set; }
        public int downloadContextId { get; set; }
        public string originalFileUrl { get; set; }
    }
}