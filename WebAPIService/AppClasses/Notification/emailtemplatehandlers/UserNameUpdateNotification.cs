using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;
using WebApiService.DTOs.Common;

namespace WebApiService.AppClasses.Notification.emailtemplatehandlers
{
    public class UserNameUpdateNotification : IEmailTemplateHandler
    {
        public object getSampleDataForPreviewGeneration()
        {
            return new UserNameChangeDTO
            {
                Email = "#",
                FirstName = "John",
                LastName = "Doe",
                oldUserName = "johndoe",
                newUserName = "userjohndoe"
            };
        }
    }
}