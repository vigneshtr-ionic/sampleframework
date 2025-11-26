using System;
using System.Collections.Generic;
using System.Web;

namespace WebApiService.Models
{
	public class CommonResultSetParameters 
	{
		public int limit { get; set; }
		public int offset { get; set; }
		public List<string> sortBy { get; set; }
		public string order { get; set; }
		public string createdBy { get; set; }
		public string searchText { get; set; }
        public bool includeFiltersInResponse { get; set; }
        public bool isFilterTriggered { get; set; }
        public bool toFetchSkillFamilies { get; set; }


    }

    public class SkillDetailQuerySetparameters 
    {
        public CommonResultSetParameters commonResultSetParams { get; set; }
        public int skillId { get; set; }
        public string roleName { get; set; }
    }
}
