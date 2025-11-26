using System;
using System.Collections.Generic;
using WebApiService.DbModels;

namespace WebApiService.DTOs.Corporate
{
    public class SkillDetailsSummary
    {
        public List<SkillModule> skillModules { get; set; } = new List<SkillModule>();
        //public List<int> users { get; set; }
        public LiveClassConfig liveClassConfig { get; set; }

    }

    [Serializable]
    public class LiveClassConfig
    {
        public string communicationServerUrl { get; set; }
        public string clientShortName { get; set; }
    }
  
}