using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;
using WebApiService.DTOs.Corporate;

namespace WebApiService.AppClasses.Notification.emailtemplatehandlers
{
    public class ContentRetirementAdminEmail : IEmailTemplateHandler
    {
        public object getSampleDataForPreviewGeneration()
        {
            return new ContentRetirementAdminEmailData
            {
                adminDisplayName = "John Wick",
                modulesTerminology = "Modules",
                moduleTerminology = "Module",
                contentRetirementScreenUrl = "#"
            };
        }
    }
}