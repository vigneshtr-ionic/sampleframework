using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;

namespace WebApiService.AppClasses.Notification.emailtemplatehandlers
{
    public class JourneyRemainderNotification : IEmailTemplateHandler
    {
        public object getSampleDataForPreviewGeneration()
        {
            return new JourneyRemainderNotificationData
            {
                isAllAtOnce = true,
                isRigid = false,
                journeyName = "Mastering ReactJS",
                journeyDescription = "This 12-month learning journey will expose you to a variety of aspects that are important to know if you want to become an expert in ReactJS.",
                journeyDuration = 12,
                learnerName = "John",
                modulesTerminology = "Modules",
                moduleTerminology = "Module",
                skillsTerminology = "Skills",
                skillTerminology = "Skill",
                journeyTerminology = "Journey",
                journeysTerminology = "Journeys",
                journeyCompletionPercent = "45%",
                journeyStartDate = "24th Oct 2021",
                trainerName = "William",
                moduleList = getModulesList()
            };
        }
        private List<LearnerPublishedModuleData> getModulesList()
        {
            return new List<LearnerPublishedModuleData>
            {
                new LearnerPublishedModuleData()
                {
                    moduleId = 1,
                    learnerName = "John",
                    skillName = "React JS Basics",
                    moduleDescriptionTitle = "Learning React, that will focus on becoming proficient and effective with Facebook's React library. Before we start building anything meaningful, its important that we cover some base concepts first, so lets get this party started.",
                    moduleDescription = "Learning React, that will focus on becoming proficient and effective with Facebook's React library. Before we start building anything...",
                    dueDate =  DateTime.UtcNow.AddDays(2).ToString("MMMM dd, yyyy (dddd)"),
                    selfpacedModuleName = "Responsive Behavior of Carousals - 1.0",
                    moduleImageUrl = "https://disprzblobindia.blob.core.windows.net/skilltronassetspublic/Images/SelfpacedModulePoster.jpg",
                    moduleUrl = "#",
                    courseTypeName = "Selfpaced Module",
                    completionStatus = "Completed",
                    completionStatusIconName = "completed.png"

                },
                new LearnerPublishedModuleData(){
                    moduleId = 1,
                    learnerName = "John",
                    skillName = "React JS Hooks",
                    moduleDescriptionTitle = "Learning React, that will focus on becoming proficient and effective with Facebook's React library. Before we start building anything meaningful, its important that we cover some base concepts first, so lets get this party started.",
                    moduleDescription = "Learning React, that will focus on becoming proficient and effective with Facebook's React library. Before we start building anything...",
                    dueDate =  DateTime.UtcNow.AddDays(3).ToString("MMMM dd, yyyy (dddd)"),
                    selfpacedModuleName = "Responsive Behavior of Carousals",
                    moduleImageUrl = "https://disprzblobindia.blob.core.windows.net/skilltronassetspublic/Images/SelfpacedModulePoster.jpg",
                    moduleUrl = "#",
                    courseTypeName = "Live Module",
                    completionStatus = "In-progress",
                    completionStatusIconName = "inProgress.png"
                },
                new LearnerPublishedModuleData(){
                    moduleId = 1,
                    learnerName = "John",
                    skillName = "React JS Experiments",
                    moduleDescriptionTitle = "Learning React, that will focus on becoming proficient and effective with Facebook's React library. Before we start building anything meaningful, its important that we cover some base concepts first, so lets get this party started.",
                    moduleDescription = "Learning React, that will focus on becoming proficient and effective with Facebook's React library. Before we start building anything...",
                    dueDate =  DateTime.UtcNow.AddDays(5).ToString("MMMM dd, yyyy (dddd)"),
                    selfpacedModuleName = "Responsive Behavior of Carousals",
                    moduleImageUrl = "https://disprzblobindia.blob.core.windows.net/skilltronassetspublic/Images/SelfpacedModulePoster.jpg",
                    moduleUrl = "#",
                    courseTypeName = "Classroom Module",
                    completionStatus = "Not started",
                    completionStatusIconName = "notStarted.png"
                }
        };
        }
    }

    public class JourneyRemainderNotificationData
    {
        public string learnerName { get; set; }
        public string trainerName { get; set; }
        public string modulesTerminology { get; set; }
        public string skillsTerminology { get; set; }
        public bool isAllAtOnce { get; set; }
        public bool isRigid { get; set; }
        public double journeyDuration { get; set; }
        public string journeyName { get; set; }
        public string journeyDescription { get; set; }
        public string journeyStartDate { get; set; }
        public string moduleTerminology { get; set; }
        public string skillTerminology { get; set; }
        public string journeyTerminology { get; set; }
        public string journeysTerminology { get; set; }
        public string journeyCompletionPercent { get; set; }
        public List<LearnerPublishedModuleData> moduleList { get; set; }
    }

}