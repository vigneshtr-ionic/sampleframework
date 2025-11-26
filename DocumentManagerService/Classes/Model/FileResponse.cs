using System;
using System.Collections.Generic;
using System.Drawing;
using System.Runtime.Serialization;

namespace DocumentManagerService.Classes.Model
{
    [DataContract]
    public class FileResponse
    {
        [DataMember]
        public string fileName { get; set; }
        [DataMember]
        public List<string> actualContentPaths { get; set; }
        [DataMember]
        public ConvertionStatus conversationStatus { get; set; }
        [DataMember]
        public FileTypes fileType { get; set; }
        [DataMember]
        public bool isConversionRequired { get; set; }
        [DataMember]
        public int noOfPages { get; set; }
        [DataMember]
        public string conversionToken { get; set; }
        [DataMember]
        public string tempPath { get; set; }
        [DataMember]
        public string clientIdentifier { get; set; }
        [DataMember]
        public int pagesConverted { get; set; }
        [DataMember]
        public string basePath { get; set; }
        [DataMember]
        public List<ConvertedPageInfo> convertedPagesInfo { get; set; }
        [DataMember]
        public ContextTypes contextType { get; set; }
        [DataMember]
        public int contextId { get; set; }
        [DataMember]
        public int attachmentId { get; set; }
        [DataMember]
        public int errorCode { get; set; }
        [DataMember]
        public int uploadedBy { get; set; }
        [DataMember]
        public bool isPrivate { get; set; }
    }
    [DataContract]
    public class ConvertedPageInfo
    {
        [DataMember]
        public string pageUrl { get; set; }
        [DataMember]
        public string previewUrl { get; set; }
        [DataMember]
        public PageSize pageSize { get; set; }
        [DataMember]
        public PageSize previewSize { get; set; }
    }

    [DataContract]
    public class PageSize
    {
        [DataMember]
        public int width { get; set; }
        [DataMember]
        public int height { get; set; }
    }
    public enum FileTypes
    {
        PPT = 1,
        DOC = 2,
        PDF = 3,
        IMAGE = 4,
        VIDEO_HTML5 = 5,
        AUDIO_HTML5 = 6,
        HTML = 7,
        FILENOTSUPPORTED = 8
    }

    public enum ConvertionStatus
    {
        NOTSTARTED = 1,
        INPROGRESS = 2,
        COMPLETED = 3
    }
    public enum ContextTypes
    {
        ACTIVITY = 1,
        BUZZ = 2,
        ASSIGNMENT_QUESTION = 3,
        ASSIGNMENT_QUESTION_RESPONSE = 4,
        BUZZ_COMMENT_ATTACHMENT = 5,
        ASSIGNMENT_ATTACHMENT = 6
    }
}
