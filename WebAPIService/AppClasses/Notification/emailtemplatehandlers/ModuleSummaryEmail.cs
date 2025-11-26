using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;

namespace WebApiService.AppClasses.Notification.emailtemplatehandlers
{
	public class ModuleSummaryEmail : IEmailTemplateHandler
	{
		public object getSampleDataForPreviewGeneration()
		{
			var moduleStats = getSampleModuleStats();
			var selfEnrolledCourses = getSelfEnrolledCourses();
			var compulsoryCourses = getCompulsoryCourses();
			ModuleSummaryReminderDTO moduleSummaryReminderDTO = new ModuleSummaryReminderDTO
			{
				learnerName = "John",
				skillTerminology="Skill",
				moduleTerminology = "Module",
                skillMasterTerminology = "Trainer",
                clientWebUrl = "https://corporate.disprz.com",
				UserName = "john",
				Password = "john123",
				companyName="Disprz",
				moduleStats=moduleStats,
				selfEnrolledCourses= selfEnrolledCourses,
				compulsoryCourses= compulsoryCourses,
                hasStrictDeadlineModules = true
            };
			return moduleSummaryReminderDTO;
		}

		private List<dynamic> getSampleModuleStats()
		{
			return new List<dynamic>
			{
				new
				{
					statsFor = "You",
					moduleCount ="230",
					moduleTypeName="Self Paced",
					moduleCompletionCount="23",
					completionPercentage = "10"
				},
				 new
				{
					statsFor = "All Learner’s Avg",
					moduleCount ="1200",
					moduleTypeName="Classroom",
					moduleCompletionCount="144",
					completionPercentage = "12"
				},
			};

		}
		private List<dynamic> getCompulsoryCourses()
		{
			return new List<dynamic>
			{
				new
				{
					moduleName = "Crisis Management - 2.0",
					skillName ="Organizational Leadership",
					moduleTypeName="Self Paced",
					completionDueDate=DateTime.Now.AddDays(1).ToString("dd MMM,yyyy hh:mm tt"),
					timeLeft = "24 hrs",
					isStrictDeadline=true,
					moduleLink="#",
					partnerName="Udemy",
                    isModuleLocked = true,
                    lastAccessed=DateTime.Now.AddDays(-1).ToString("dd MMM,yyyy hh:mm tt"),
					averageCompletionPercentage="20"
                },
				 new
				{
					moduleName = "Leading People",
					skillName ="Organizational Leadership",
					moduleTypeName="Classroom",
					completionDueDate=DateTime.Now.AddDays(1).ToString("dd MMM,yyyy hh:mm tt"),
					timeLeft = "24 hrs",
					isStrictDeadline=true,
					moduleLink="#",
					partnerName="Udemy",
                    isModuleLocked = true,
                    lastAccessed=DateTime.Now.AddDays(-1).ToString("dd MMM,yyyy hh:mm tt"),
					averageCompletionPercentage="20"
                },
				  new
				{
					moduleName = "Writing a Professional Business Plan: the Do's and Dont's",
					skillName ="Business Planning",
					moduleTypeName="Self Paced",
					completionDueDate=DateTime.Now.AddDays(1).ToString("dd MMM,yyyy hh:mm tt"),
					timeLeft = "24 hrs",
					isStrictDeadline=true,
                    isModuleLocked = false,
                    moduleLink="#",
					partnerName="Udemy",
					lastAccessed=DateTime.Now.AddDays(-1).ToString("dd MMM,yyyy hh:mm tt"),
					averageCompletionPercentage="20"
                }
			};
		}

		private List<dynamic> getSelfEnrolledCourses()
		{
			return new List<dynamic>
			{
				new
				{
					moduleName = "Get Abstract",
					skillName ="Continuous Learning",
					moduleTypeName="Self Paced",
					completionDueDate=DateTime.Now.AddDays(1).ToString("dd MMM,yyyy hh:mm tt"),
					timeLeft = "24 hrs",
					isStrictDeadline=true,
					moduleLink="#",
					partnerName="Udemy",
					lastAccessed=DateTime.Now.AddDays(-1).ToString("dd MMM,yyyy hh:mm tt"),
					averageCompletionPercentage="20"
				},
				 new
				{
					moduleName = "Customer Focus",
					skillName ="Consumer Service",
					moduleTypeName="Classroom",
					completionDueDate=DateTime.Now.AddDays(1).ToString("dd MMM,yyyy hh:mm tt"),
					timeLeft = "24 hrs",
					isStrictDeadline=true,
					moduleLink="#",
					partnerName="Udemy",
					lastAccessed=DateTime.Now.AddDays(-1).ToString("dd MMM,yyyy hh:mm tt"),
					averageCompletionPercentage="20"
				},
				  new
				{
					moduleName = "Digital Customer Service - 2.0",
					skillName ="Consumer Service",
					moduleTypeName="Self Paced",
					completionDueDate=DateTime.Now.AddDays(1).ToString("dd MMM,yyyy hh:mm tt"),
					timeLeft = "24 hrs",
					isStrictDeadline=true,
					moduleLink="#",
					partnerName="Udemy",
					lastAccessed=DateTime.Now.AddDays(-1).ToString("dd MMM,yyyy hh:mm tt"),
					averageCompletionPercentage="20"
                }
			};
		}
	}
}