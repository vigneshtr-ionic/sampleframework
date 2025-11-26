using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;

namespace WebApiService.AppClasses.Notification
{
	public class ModuleSummaryReminderDTO
	{
		public string learnerName { get; set; }
		public string moduleTerminology { get; set; }
		public string skillTerminology { get; set; }
		public string skillMasterTerminology { get; set; }
		public string clientWebUrl { get; set; }
		public string UserName { get; set; }
		public string Password { get; set; }
		public string companyName { get; set; }
		public List<dynamic> moduleStats { get; set; }
		public List<dynamic> compulsoryCourses { get; set; }
		public List<dynamic> selfEnrolledCourses { get; set; }
		public string emailFooterImageUrl { get; set; }
        public bool hasStrictDeadlineModules { get; set; }
    }
}