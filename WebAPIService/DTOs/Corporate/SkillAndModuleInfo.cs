using System;

namespace WebApiService.DTOs.Corporate
{
    [Serializable]
    public class SkillAndModuleInfo
    {
        public SkillInfo skillInfo { get; set; }
        public SkillModuleInfo moduleInfo { get; set; }
    }
}