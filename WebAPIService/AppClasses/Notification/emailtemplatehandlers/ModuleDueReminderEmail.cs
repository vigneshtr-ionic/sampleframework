using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;
using WebApiService.DTOs.Corporate;

namespace WebApiService.AppClasses.Notification.emailtemplatehandlers
{
    public class ModuleDueReminderEmail : IEmailTemplateHandler
    {
        public object getSampleDataForPreviewGeneration()
        {
            ModuleCompletionReminderDTO moduleCompletionReminderDTO = new ModuleCompletionReminderDTO
            {
                learnerName = "John",
                moduleList = getSampleModuleList(),
                moduleTerminology = "Module",
                clientWebUrl = "https://corporate.disprz.com",
                UserName = "john",
                Password = "john123"
            };
            return moduleCompletionReminderDTO;
        }

        private List<dynamic> getSampleModuleList()
        {
            return new List<dynamic>
            {
                new
                {
                    name = "Module 1 - 1.0",
                    moduleLink = "#",
                        moduleType="Self Paced",
                    moduleDueDate = DateTime.UtcNow.ToString("dd MMM,yyyy hh:mm tt")
                },
                 new
                {
                    name = "Module 2 - 1.0",
                    moduleLink = "#",
                        moduleType="Self Paced",
                    moduleDueDate = DateTime.UtcNow.ToString("dd MMM,yyyy hh:mm tt")
                },
                  new
                {
                    name = "Module 3",
                    moduleLink = "#",
                        moduleType="Classroom",
                    moduleDueDate = DateTime.UtcNow.ToString("dd MMM,yyyy hh:mm tt")
                }
            };
        }
    }
}