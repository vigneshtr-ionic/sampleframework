using DisprzLibrary.NetFramework.CustomConfigurationProvider;
using System;
using System.Collections.Generic;
using System.Configuration;
using System.Linq;
using System.Web;
using WebApiService.DTOs.Corporate;

namespace WebApiService.AppClasses.Notification.emailtemplatehandlers
{
    public class ClassroomEmailNotification : IEmailTemplateHandler
    {
        public object getSampleDataForPreviewGeneration()
        {
            ClassroomEmailNotifications genericTemplateEmail = new ClassroomEmailNotifications
            {
                classroomModuleName = "React JS Basics",
                classroomModuleUrl = "#",
                moduleDescription = "Responsive Behavior of Carousals",
                endDateAndTime = DateTime.UtcNow.AddDays(5).ToString("MMMM dd, yyyy"),
                startDateAndTime = DateTime.UtcNow.ToString("MMMM dd, yyyy"),
                learnerFirstName = "John",
                learnerLastName = "Doe",
                moduleTypeName = "classroom module",
                batchName = "Introduction batch",
                instructors = "Jim Davis, Sarah Paul",
                skillName = "React JS",
                status = "Confirmed",
                trainerFirstName = "John",
                trainerLastName = "Doe",
                venue = "Corporate Office - Meeting Room 1",
                locationName = "Anna Centenary Library, Gandhi Mandapam Road, Surya Nagar, Kotturpuram, Chennai, Tamil Nadu, India",
                locationUrl = $"{CustomConfigurationProvider.AppSettings("GoogleMapSearchUrl")}&query={HttpUtility.UrlEncode("Anna Centenary Library, Gandhi Mandapam Road, Surya Nagar, Kotturpuram, Chennai, Tamil Nadu, India")}",
            fromStatus = "Waitlisted",
                toStatus = "Confirmed",
                registrationClosingDate = $"Last date of registration: {DateTime.UtcNow.AddDays(5).ToString("MMMM dd, yyyy")}",
            moduleUrl = "#",
                clientTimeZone = "India Standard Time",
                skillImageUrl = "https://disprzblobindia.blob.core.windows.net/skilltronassetspublic/Images/ClassroomModulePoster.jpg",
                skillTerminology = "Skill",
                preReadModules = getModulesList(),
                activities = getSampleActivities(),
                modulesTerminology = "Modules",
                addedBy="Ajay"
            };
            return genericTemplateEmail;
        }

        public List<ActivityEntityDTO> getSampleActivities()
        {
            List<ActivityEntityDTO> moduleActivities = new List<ActivityEntityDTO>
            {
                new ActivityEntityDTO(1,1,2,string.Empty)
                {
                    name = "Stacking images horizontally",
                    activityType = 1,
                    volume = 3,
                    metaInformation = "",
                    activityTypeName = "Document",
                    activityTypeIconName = "white-paper.png",
                    activityUnitName = "Pages",
                    activityVolumeFormatted = "1"
                },
                new ActivityEntityDTO(1,100,2,string.Empty)
                {
                    name = "David's take on the Topic",
                    activityType = 8,
                    volume = 3,
                    metaInformation = "",
                     activityTypeName = "Video",
                    activityTypeIconName = "video.png",
                    activityUnitName = "Runtime",
                    activityVolumeFormatted = "05:00"
                },
                new ActivityEntityDTO(1,1,2,string.Empty)
                {
                    name = "Notes on responsive centering",
                    activityType = 3,
                    volume = 3,
                    metaInformation = "",
                     activityTypeName = "Quiz",
                    activityTypeIconName = "quiz.png",
                    activityUnitName = "Questions",
                    activityVolumeFormatted = "1"
                }
            };

            return moduleActivities;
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
                    dueDate = DateTime.UtcNow.AddDays(5).ToString("MMMM dd, yyyy (dddd)"),
                    selfpacedModuleName = "Responsive Behavior of Carousals",
                    moduleImageUrl = "https://disprzblobindia.blob.core.windows.net/skilltronassetspublic/Images/SelfpacedModulePoster.jpg",
                    moduleUrl = "#",
                    courseTypeName = "skill"
                },
                new LearnerPublishedModuleData(){
                    moduleId = 1,
                    learnerName = "John",
                    skillName = "React JS Hooks",
                    moduleDescriptionTitle = "Learning React, that will focus on becoming proficient and effective with Facebook's React library. Before we start building anything meaningful, its important that we cover some base concepts first, so lets get this party started.",
                    moduleDescription = "Learning React, that will focus on becoming proficient and effective with Facebook's React library. Before we start building anything...",
                    dueDate = DateTime.UtcNow.AddDays(2).ToString("MMMM dd, yyyy (dddd)"),
                    selfpacedModuleName = "Responsive Behavior of Carousals",
                    moduleImageUrl = "https://disprzblobindia.blob.core.windows.net/skilltronassetspublic/Images/SelfpacedModulePoster.jpg",
                    moduleUrl = "#",
                    courseTypeName = "skill"
                },
                new LearnerPublishedModuleData(){
                    moduleId = 1,
                    learnerName = "John",
                    skillName = "React JS Experiments",
                    moduleDescriptionTitle = "Learning React, that will focus on becoming proficient and effective with Facebook's React library. Before we start building anything meaningful, its important that we cover some base concepts first, so lets get this party started.",
                    moduleDescription = "Learning React, that will focus on becoming proficient and effective with Facebook's React library. Before we start building anything...",
                    dueDate = DateTime.UtcNow.AddDays(15).ToString("MMMM dd, yyyy (dddd)"),
                    selfpacedModuleName = "Responsive Behavior of Carousals",
                    moduleImageUrl = "https://disprzblobindia.blob.core.windows.net/skilltronassetspublic/Images/SelfpacedModulePoster.jpg",
                    moduleUrl = "#",
                    courseTypeName = "skill"
                }
        };
        }

        public object getSampleDataForPreviewGeneration(int emailTypeId)
        {
            throw new NotImplementedException();
        }
    }
}