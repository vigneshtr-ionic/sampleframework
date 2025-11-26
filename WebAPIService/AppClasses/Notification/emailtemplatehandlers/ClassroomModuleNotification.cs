using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;

namespace WebApiService.AppClasses.Notification.emailtemplatehandlers
{
    public class ClassroomModuleNotification : IEmailTemplateHandler
    {
        public object getSampleDataForPreviewGeneration()
        {
            return new ModuleCertificateDTO()
            {
                moduleName = "Class Analytics",
                moduleTerminology = "Classroom Module",
                moduleCompletionDate = DateTime.UtcNow.ToString("dd-MMM-yyyy"),
                userFullName = "John Brayne"
            };
        }
    }
}