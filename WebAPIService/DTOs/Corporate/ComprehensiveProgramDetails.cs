using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;

namespace WebApiService.DTOs.Corporate
{

    public class ComprehensiveProgramDetails
    {
        public ComprehensiveProgramDetails()
        {
            programs = new List<ProgramDetails>();
        }

        public List<ProgramDetails> programs { get; set; }

        public List<LiveModuleParticipants> liveModuleParticipants { get; set; }
    }

    public class LiveModuleParticipants
    {
        public int moduleId { get; set; }

        public int userId { get; set; }

        public DateTime startDate { get; set; }

        public DateTime registrationDate { get; set; }

        public DateTime? completionDate { get; set; }

        public bool isCompleted { get; set; }

        public int participantDuration { get; set; }

        public string participationLog { get; set; }

        public DateTime publishedOn { get; set; }
    }

    public class ProgramDetails
    {
        public ProgramDetails()
        {
            skills = new List<SkillItemDetails>();
        }
        public string programName { get; set; }

        public int programId { get; set; }

        public List<SkillItemDetails> skills { get; set; }
    }

    public class SkillItemDetails
    {
        public SkillItemDetails()
        {
            modules = new List<ModuleItemDetails>();
        }
        public int skillId { get; set; }

        public string skillName { get; set; }

        public List<ModuleItemDetails> modules { get; set; }
    }

    public class ModuleItemDetails
    {
        public int moduleId { get; set; }

        public string moduleName { get; set; }

        public int moduleType { get; set; }
    }
}