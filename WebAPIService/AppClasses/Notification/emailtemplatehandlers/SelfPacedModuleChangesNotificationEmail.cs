using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;

namespace WebApiService.AppClasses.Notification.emailtemplatehandlers
{
    public class SelfPacedModuleChangesNotificationEmail : IEmailTemplateHandler
    {
        public int userId { get; set; }
        public string emailId { get; set; }
        public string moduleName { get; set; }
        public string moduleTypeName { get; set; }
        public string skillName { get; set; }
        public string skillImageUrl { get; set; }
        public string learnerFirstName { get; set; }
        public string learnerLastName { get; set; }
        public string dueDate { get; set; }
        public string moduleUrl { get; set; }
        public string moduleImageUrl { get; set; }
        public string moduleDescription { get; set; }
        public string providerName { get; set; }
        public List<ActivityEntityDTO> activities;

        public object getSampleDataForPreviewGeneration()
        {
            return new SelfPacedModuleChangesNotificationEmail
            {
                learnerFirstName = "John",
                learnerLastName = "Doe",
                skillName = "React JS Basics",
                dueDate = DateTime.UtcNow.AddDays(5).ToString("MMMM dd, yyyy"),
                moduleName = "Responsive Behavior of Carousals - 1.0",
                moduleTypeName = "Course",
                providerName = "Udemy",
                moduleUrl = "#",
                skillImageUrl = "https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/module/sample.png"
            };
        }
    }
}