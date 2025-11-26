using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;
using WebApiService.DTOs.Corporate;

namespace WebApiService.AppClasses.Notification
{
    public class ContentRetirementAdminEmailData 
    {
        public string adminDisplayName { get; set; }
        public string modulesTerminology { get; set; }
        public string moduleTerminology { get; set; }
        public string contentRetirementScreenUrl { get; set; }
    }

    public class ContentRetirementTrainerEmailData
    {
        public string trainerDisplayName { get; set; }
        public string modulesTerminology { get; set; }
        public string moduleTerminology { get; set; }
        public string journeyTerminology { get; set; }
        public string learnersTerminology { get; set; }
        public List<RetiredDependentContent> dependentContents { get; set; }
    }

    public class RetiredDependentContent
    {
        public string moduleName { get; set; }
        public List<DependencyDetail> dependencyDetails { get; set; }
    }

    public class DependencyDetail
    {
        public bool isJourney { get; set; }
        public string dependencyName { get; set; }
        public string dependencyLink { get; set; }
    }

}