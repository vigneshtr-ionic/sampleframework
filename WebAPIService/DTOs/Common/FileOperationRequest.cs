using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;
using WebApiService.Controllers.Common;

namespace WebApiService.DTOs.Common
{
    public class FileOperationRequest
    {
        public int contextId { get; set; }
        public int attachmentId { get; set; }
         public string extension { get; set; }
        public string fileUrl { get; set; }
        public int userId { get; set; }
        public string clientIdentifier { get; set; }
        public PageSize size { get; set; }
        public int contextType { get; set; }
        public  bool createDocumentPage { get; set; }
        public int learnerId { get; set; }
    }
}