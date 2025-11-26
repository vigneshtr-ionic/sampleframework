using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;
using WebApiService.DTOs.Common;

namespace WebApiService.AppClasses.Notification.EmailTemplateHandlers
{
    public class EmailVerification: IEmailTemplateHandler
    {
        public Object getSampleDataForPreviewGeneration()
        {
            EmailVerificationDTO emailVerificationData = new EmailVerificationDTO 
            { 
                firstName = "John",
                lastName = "Doe",
                verificationCode = "4324d286-42d1-4858-8e67-0c4d8112a128"
            };
            return emailVerificationData;
        }
    }
}