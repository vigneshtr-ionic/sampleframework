using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;

namespace WebApiService.AppClasses.Notification.EmailTemplateHandlers
{
    public class ForgotPasswordNotification :IEmailTemplateHandler
    {
        public Object getSampleDataForPreviewGeneration()
        {
            ForgotPasswordDTO forgotPasswordNotificationData = new ForgotPasswordDTO 
            {
                userName = "abc",
                password = "xyz" ,
                firstName = "John",
                lastName = "Doe",
                passwordResetLink = "#"
            };
            return forgotPasswordNotificationData;  
        }
    }
}