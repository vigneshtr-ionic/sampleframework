using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;
using WebApiService.DTOs.quiz;

namespace WebApiService.AppClasses.Notification.emailtemplatehandlers
{
    public class QuizScoreChangedEmail : IEmailTemplateHandler
    {
        public object getSampleDataForPreviewGeneration()
        {
            return new QuizScoreUpdatedNotification
            {
                userFullName = "John Doe",
                email = "#",
                moduleName = "ReactJs Basics - 1.0",
                skillName = "Front End Development",
                isFailed = true,
                isReattemptAllowed = true,
                completedOn = DateTime.UtcNow.AddDays(-5).ToString("MMMM dd, yyyy"),
                moduleTerminology = "Module",
                skillTerminology = "Skill",
                trainerTerminology = "Trainer",
                moduleUrl = "#",
                newResult = "Fail",
                oldResult = "Pass"
            };
        }
    }
}