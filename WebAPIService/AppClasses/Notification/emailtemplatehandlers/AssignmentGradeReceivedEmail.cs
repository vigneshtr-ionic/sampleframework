using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;

namespace WebApiService.AppClasses.Notification
{
    public class AssignmentGradeReceivedEmail : IEmailTemplateHandler
    {
        public object getSampleDataForPreviewGeneration()
        {
            AssignmentGradeReceivedData assignmentResponseReceivedData = new AssignmentGradeReceivedData
            {
                trainersTerminology = "Trainers",
                assignmentName = "Plenary test on Javascript",
                courseTypeName = "Selfpaced module",
                learnerName = "John",
                selfpacedModuleName = "Responsive Behavior of Carousals - 1.0",
                moduleUrl = "#"
            };
            return assignmentResponseReceivedData;
        }
    }
}