using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;

namespace WebApiService.DTOs.K12.Analytics
{
	public class TeacherAnalyticsRequest
	{
		public int courseId { get; set; }
		public List<int> batchIds { get; set; }
	}
}