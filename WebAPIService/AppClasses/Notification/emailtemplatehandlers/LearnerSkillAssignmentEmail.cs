using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;

namespace WebApiService.AppClasses.Notification.emailtemplatehandlers
{
    public class LearnerSkillAssignmentEmail : IEmailTemplateHandler
    {
        public object getSampleDataForPreviewGeneration()
        {
            return new LearnerSkillAssignedData
            {
                learnerName = "John",
                skillId = 1,
                modulesTerminology = "Modules",
                skillTerminology = "Skill",
                skillImageUrl = "https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/module/sample.png",
                skillUrl = "#",
                skillName = "React JS Complete Guide",
                description = "Learning React, that will focus on becoming proficient and effective with Facebook's React library. Before we start building anything meaningful, its important that we cover some base concepts first, so lets get this party started.",
                moduleList = getModulesList(),
                addedBy = "skill mapping"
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
    }

    public class LearnerSkillAssignedData
    {
        public string learnerName { get; set; }
        public string email { get; set; }
        public int skillId { get; set; }
        public string skillName { get; set; }
        public string description { get; set; }
        public string skillImageUrl { get; set; }
        public string skillUrl { get; set; }
        public string skillTerminology { get; set; }
        public string modulesTerminology { get; set; }
        public List<LearnerPublishedModuleData> moduleList { get; set; }
        
        /// <summary>
        /// Gets or sets the username of the person who added a user to the module.
        /// </summary>
        public string addedBy { get; set; }
    }
}