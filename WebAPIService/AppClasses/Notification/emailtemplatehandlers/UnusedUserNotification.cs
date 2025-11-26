using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;
using WebApiService.DTOs.Common;

namespace WebApiService.AppClasses.Notification.emailtemplatehandlers
{
    public class UnusedUserNotification : IEmailTemplateHandler
    {
        public object getSampleDataForPreviewGeneration()
        {
            return new UnusedUserDTO()
            {
                firstName = "John",
                lastName = "",
                userName = "John_Brayne",
                activeUserCount = 254678,
                firstTimePasswordResetLink = "#",
                clientAndroidAppUrl = "https://play.google.com/store/apps/details?id=net.learntron.skilltron"
            };
        }
    }
}