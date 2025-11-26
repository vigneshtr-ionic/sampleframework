using DisprzCommonLibrary.Models.Enums;
using System;
using System.Collections.Generic;
using WebApiService.Controllers.Common;

namespace WebApiService.DTOs.Common
{
    [Serializable]
    public class FileResponse
    {
        public string fileName { get; set; }
        // public List<string> actualContentPaths { get; set; }

        public ConvertionStatus conversationStatus { get; set; }
        public FileTypes fileType { get; set; }
        public int noOfPages { get; set; }

        public bool isConversionRequired { get; set; }
        public string conversionToken { get; set; }
        public string tempPath { get; set; }
        public int pagesConverted { get; set; }
        public string basePath { get; set; }
        public List<ConvertedPageInfo> convertedPagesInfo { get; set; }
        public string clientIdentifier { get; set; }
        public ContextTypes contextType { get; set; }
        public int contextId { get; set; }
        public int attachmentId { get; set; }
        public int errorCode { get; set; }
        public int uploadedBy { get; set; }
        public int uploadedFor { get; set; }
        public bool isPrivate { get; set; } = true;
    }

    public class ConvertedPageInfo
    {
        public string pageUrl { get; set; }
        public string previewUrl { get; set; }
        public PageSize pageSize { get; set; }
        public PageSize previewSize { get; set; }
        public string thumbnailUrl { get; set; } = "";
    }

    public class PageSize
    {
        public int width { get; set; }
        public int height { get; set; }
    }

    public class ExportReportResponse
    {
        public string conversionToken { get; set; }
        public ConvertionStatus conversationStatus { get; set; }
    }

    public class ExportMetaData
    {
        public string outputFolderPath { get; set; }
        public string outputContentPath { get; set; }
        public ExportReportResponse fileResponse { get; set; } 
    }
}
