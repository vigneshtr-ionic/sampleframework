using Newtonsoft.Json;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;
using WebApiService.DTOs.SSO;

namespace WebApiService.DTOs.Corporate
{
    public class TrainerContentSearchRequest : SafeHttpStringParameterWrapper
    {

    }

    public class TrainerContentSearchResponse
    {
        public List<ProgramTrainerSearchingResult> programs { get; set; }
        public List<SkillTrainerSearchingResult> skills { get; set; }
        public List<TrainerModuleSearchResult> modules { get; set; }
    }

    public class TrainerModuleSearchResult : ModuleSearchingResult
    {        
        public string matchedActivityName { get; set; }
    }

}