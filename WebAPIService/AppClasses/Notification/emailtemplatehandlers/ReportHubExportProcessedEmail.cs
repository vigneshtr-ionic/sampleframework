using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;

namespace WebApiService.AppClasses.Notification.emailtemplatehandlers
{
    public class ReportHubExportProcessedEmail : IEmailTemplateHandler
    {
        public object getSampleDataForPreviewGeneration()
        {
            return new ReportHubExportProcessedData
            {
                displayName = "John",
                date = "Sep 3,2025 at 12:14 PM",
                reportName = "Completion funnel report",
                reportHubScreenUrl = "#",
            };
        }
    }

    public class ReportHubExportProcessedData
    {
        public string displayName { get; set; }
        public string date { get; set; }
        public string reportName { get; set; }
        public string reportHubScreenUrl { get; set; }
    }
}