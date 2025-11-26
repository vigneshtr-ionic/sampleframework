using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;
using WebApiService.DTOs.Corporate;

namespace WebApiService.AppClasses.Notification.emailtemplatehandlers
{
    public class ContentRetirementTrainerEmail : IEmailTemplateHandler
    {
        public object getSampleDataForPreviewGeneration()
        {
            return new ContentRetirementTrainerEmailData
            {
                trainerDisplayName = "John Wick",
                modulesTerminology = "Modules",
                moduleTerminology = "Module",
                journeyTerminology = "Journey",
                learnersTerminology = "Learners",
                dependentContents = new List<RetiredDependentContent>
                {
                    new RetiredDependentContent
                    {
                        moduleName = "What millennial workers have that everyone else is ignoring",
                        dependencyDetails = new List<DependencyDetail>
                        {
                            new DependencyDetail
                            {
                                isJourney = true,
                                dependencyName = "Beginners Journey",
                                dependencyLink = "#"
                            },
                            new DependencyDetail
                            {
                                isJourney = false,
                                dependencyName = "Data Content Collection",
                                dependencyLink = "#"
                            },
                            new DependencyDetail
                            {
                                isJourney = true,
                                dependencyName = "Intermediate Journey",
                                dependencyLink = "#"
                            },
                            new DependencyDetail
                            {
                                isJourney = false,
                                dependencyName = "Collection draft",
                                dependencyLink = "#"
                            }
                        }
                    },
                    new RetiredDependentContent
                    {
                        moduleName = "Advanced strategies to secure better upWork clients",
                        dependencyDetails = new List<DependencyDetail>
                        {
                            new DependencyDetail
                            {
                                isJourney = false,
                                dependencyName = "Data Content Collection",
                                dependencyLink = "#"
                            },
                            new DependencyDetail
                            {
                                isJourney = true,
                                dependencyName = "Intermediate Journey",
                                dependencyLink = "#"
                            }
                        }
                    }
                }
            };
        }
    }
}