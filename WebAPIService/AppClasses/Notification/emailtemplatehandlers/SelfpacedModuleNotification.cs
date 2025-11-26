using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;

namespace WebApiService.AppClasses.Notification.emailtemplatehandlers
{
    public class SelfpacedModuleNotification : IEmailTemplateHandler
    {
        public object getSampleDataForPreviewGeneration()
        {
            return new ModuleCertificateDTO()
            {
                moduleName = "Weblink Module - 1.0",
                moduleTerminology = "Selfpaced Module",
                moduleCompletionDate = DateTime.UtcNow.ToString("dd-MMM-yyyy"),
                userFullName = "John Brayne"
            };
        }
    }
}