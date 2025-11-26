using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;
using WebApiService.AppClasses.Enums;
using WebApiService.DTOs.Corporate;

namespace WebApiService.AppClasses.Notification.EmailTemplateHandlers
{
    public class LearnerSelfPacedModulePublishedEmail : IEmailTemplateHandler
    {
        public object getSampleDataForPreviewGeneration()
        {
            LearnerPublishedModuleData learnerPublishedModuleData = new LearnerPublishedModuleData()
            {
                moduleId = 1,
                learnerName = "John",
                skillName = "React JS Basics",
                moduleDescription = "Learning React, that will focus on becoming proficient and effective with Facebook's React library. Before we start building anything meaningful, its important that we cover some base concepts first, so lets get this party started.",
                dueDate = "July 27, 2016",
                selfpacedModuleName = "Responsive Behavior of Carousals - 1.0",
                skillImageUrl = "https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/module/sample.png",
                moduleUrl = "#",
                courseTypeName = "skill",
                moduleTerminology = "module",
                moocCourseProviderName = "MOOC",
                activities = getSampleActivities(),
                addedBy= "Ajay"
            };
            return learnerPublishedModuleData;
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
    }
}