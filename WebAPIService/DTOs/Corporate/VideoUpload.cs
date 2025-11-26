using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;

namespace WebApiService.DTOs.Corporate
{
    public class VideoUploadMeta
    {
        public string fileName { get; set; }
        public string uploadToken { get; set; }
    }

    public class VideoFileInfo
    {
        public string videoId { get; set; }
        public string videoUrl { get; set; }
        public string fileName { get; set; }
        public string thumbnail { get; set; } = "";
    }

    public class VideoUploadFileInfo : VideoUploadMeta
    {
        public int contextId { get; set; }
        public int attachmentId { get; set; }
        public int contextType { get; set; }
        public string videoUrl { get; set; }
        public List<ETags> Etags { get; set; }
    }
    /// <summary>
    /// ETags returned by GCS after uploading each chunk
    /// </summary>
    public class ETags
    {
        /// <summary>
        /// Chunk number
        /// </summary>
        public int chunkNumber { get; set; }
        /// <summary>
        /// ETag for the chunk uploaded
        /// </summary>
        public string eTag { get; set; }
    }
}