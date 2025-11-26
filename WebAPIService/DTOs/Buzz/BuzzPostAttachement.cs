using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;

namespace WebApiService.DTOs.Buzz
{
    public class BuzzPostAttachement
    {
        public int buzzPostId { get; set; }
        public int attachmentId { get; set; }
        public string fileUrl { get; set; }
        public string fileExtension { get; set; }
        public string attachmentMetaData { get; set; }
        public bool isDownloadable { get; set; }
    }
    public class BuzzPostAttachementPages
    {
        public int buzzPostId { get; set; }
        public int attachmentId { get; set; }
        public string pageUrl { get; set; }
    }
}