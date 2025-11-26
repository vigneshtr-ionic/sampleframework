using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;

namespace WebApiService.AppClasses.Notification
{
    public class AssignementResponseReceived : IEmailTemplateHandler
    {
        public object getSampleDataForPreviewGeneration()
        {
            AssignmentResponseReceivedData assignmentResponseReceivedData = new AssignmentResponseReceivedData
            {
                trainerName = "Jim Davis",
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