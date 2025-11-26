using System;

namespace WebApiService.DTOs.Corporate
{
    [Serializable]
    public class SkillModuleAndActivityInfo
    {
        public SkillInfo skillInfo { get; set; }
        public SkillModuleInfo moduleInfo { get; set; }
        public ActivityInfo activityInfo { get; set; }
    }
}