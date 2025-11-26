using System;
using System.Collections.Generic;
using WebApiService.Models;

namespace WebApiService.DTOs.Common
{ 
    public class DocumentActivityDetails
    {
        public int activityId { get; set; }
        public int activityType { get; set; }
        public string originalUrl { get; set; } = "";
        public List<ConvertedPageInfo> convertedPagesInfo { get; set; }
        public string activityMetaInformation { get; set; }
        public bool isDownloadable { get; set; }
        public int analyticsId { get; set; }
        public List<string> usageAnalytics { get; set; }
        public bool isComplete { get; set; }
        public bool isPublished { get; set; }
        public bool isPersonalized { get; set; } // APPLIES ONLY FOR EDUCATION WORKFLOW
        public string activityName { get; set; }
        public bool isMandatory { get; set; }

        public long cumulativeFileSize { get; set; }
        public string extension { get; set; }

        public int allowedViewCount { get; set; }

        public bool isScrom { get; set; }
        public bool isXAPI { get; set; }
        public bool isAnimatedPpt { get; set; }
        public LRSConfigurations lrsConfig { get; set; } = new LRSConfigurations();
        public bool isValid { get; set; }
        public string downloadUrl { get; set; }
        public string learnerUsageAnalytics { get; set; }
        /// <summary>
        /// Selected pages of document
        /// </summary>
        public List<int> selectedPages { get; set; }

        public decimal cumulativeTimeSpent { get; set; }  
        public DocumentActivityDetails()
        {
            convertedPagesInfo = new List<ConvertedPageInfo>();
            usageAnalytics = new List<string>();
            learnerUsageAnalytics = "";
        }
    }

    public class VideoActivityDetails : DocumentActivityDetails
    {


        public VideoActivityDetails(DocumentActivityDetails documentActivityDetails)
        {
            if(documentActivityDetails != null)
            {
                this.activityId = documentActivityDetails.activityId;
                this.activityMetaInformation = documentActivityDetails.activityMetaInformation;
                this.analyticsId = documentActivityDetails.analyticsId;
                this.convertedPagesInfo = documentActivityDetails.convertedPagesInfo;
                this.isComplete = documentActivityDetails.isComplete;
                this.isDownloadable = documentActivityDetails.isDownloadable;
                this.isMandatory = documentActivityDetails.isMandatory;
                this.isPublished = documentActivityDetails.isPublished;
                this.usageAnalytics = documentActivityDetails.usageAnalytics;
                this.cumulativeFileSize = documentActivityDetails.cumulativeFileSize;
                this.interactiveQuestions = new List<QuestionItem>();
                this.isPersonalized = documentActivityDetails.isPersonalized;
                this.isValid = documentActivityDetails.isValid;
                this.originalUrl = documentActivityDetails.originalUrl;
                this.extension = documentActivityDetails.extension;
                this.learnerUsageAnalytics = documentActivityDetails.learnerUsageAnalytics;
            } 
        }

        public List<QuestionItem> interactiveQuestions { get; set; }

        public List<int> userAnsweredQuestionIds;
    }
}