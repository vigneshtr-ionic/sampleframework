using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;

namespace WebApiService.DTOs.Corporate
{
    public class SPOCConfiguration
    {
        public string skillDetailsUrl { get; set; }
        public string spocAdminUrl { get; set; }
        public List<FreeAndPaidSkillsInfo> freeAndPaidSkillsInfo { get; set; } = new List<FreeAndPaidSkillsInfo>();
    }

    public class FreeAndPaidSkillsInfo
    {
        public int freeSkillId { get; set; }
        public int paidSkillId { get; set; }
        public string paidSkillSpocUrl { get; set; }
        public int freeSkillOrder { get; set; } = 0;
        public int paidSkillOrder { get; set; } = 0;
    }

}