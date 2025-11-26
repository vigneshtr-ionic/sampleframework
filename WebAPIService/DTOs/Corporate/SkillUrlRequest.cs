using DisprzCommonLibrary.Models.Enums;
using WebApiService.AppClasses.Enums;

namespace WebApiService.DTOs.Corporate
{
    public class SkillUrlRequest : baseObject
    {
        public int skillId { get; set; }
    }

    public class baseObject
    {
        public string userName { get; set; }
    }

    public class ModuleUrlRequest : baseObject
    {
        public int moduleId { get; set; }
        public UserContexts userContext { get; set; } = UserContexts.LEARNER;
    }
}