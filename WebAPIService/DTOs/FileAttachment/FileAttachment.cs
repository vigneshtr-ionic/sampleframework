using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;
using WebApiService.DTOs.Common;

namespace WebApiService.DTOs.FileAttachment
{
    public class FileAttachment
    {
        public int attachmentContextType { get; set; }
        public int attachmentContextId { get; set; }
        public int attachmentId { get; set; }
        public string fileUrl { get; set; }
        public string fileExtension { get; set; }
        public string attachmentMetaData { get; set; }
        public bool isDownloadable { get; set; }
        public DateTime updatedOn { get; set; }
        // Filesize in Bytes
        public long fileSize { get; set; }
        public string mediaServiceUrl { get; set; }
        public int uploadedBy { get; set; }
    }

    public class AttachmentMeta
    {
        public string mediaServiceVideoUrl { get; set; }
    }
}