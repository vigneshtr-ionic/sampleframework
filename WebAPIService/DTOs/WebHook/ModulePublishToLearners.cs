using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;
using WebApiService.AppClasses.Enums;

namespace WebApiService.DTOs.WebHook
{
	public class ModulePublishToLearners
	{
		public int moduleId { get; set; }
		public string dbPointer { get; set; }
		public List<int> userIds { get; set; }
		public bool sendEmail { get; set; } = true;
		public bool isJourneyMode { get; set; } = false;
		public int batchId { get; set; }
		public bool assignUserToSkillIfNotMapped { get; set; } = false;
        public string logoIdentifier { get; set; }
        public ModuleEnrollmentTypes enrollmentType { get; set; } = ModuleEnrollmentTypes.PUSH_ENROLLMENT;

    }
	public class ArtifactsPublishToLearners
	{
		public int userId { get; set; }
		public List<string> artifactIds { get; set; }
		public string dbPointer { get; set; }
	}
}