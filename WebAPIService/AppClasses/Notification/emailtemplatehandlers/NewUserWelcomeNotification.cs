using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;
using WebApiService.DTOs.Common;

namespace WebApiService.AppClasses.Notification.EmailTemplateHandlers
{
    public class NewUserWelcomeNotification: IEmailTemplateHandler
    {
        public Object getSampleDataForPreviewGeneration()
        {
            WelcomeUserEmailDTO newUserWelcomeNotificationData = new WelcomeUserEmailDTO("TestPassword")
            {
                UserId = 114,
                UserName = "UserName",
                FirstName = "FirstName",
                LastName = "LastName",
                clientName = "clientName",
                Email = "Email",
                clientAndroidAppUrl = "https://play.google.com/store/apps/details?id=net.learntron.skilltron",
                clientWebUrl = "https://skilltron.learntron.net",
                firstTimePasswordResetLink="#"
            };
            return newUserWelcomeNotificationData; // object of type LearnerLiveSessionIntimationData
        }
    }
}