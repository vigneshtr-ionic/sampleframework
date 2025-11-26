using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;

namespace WebApiService.DTOs.K12.Batches
{

    public class ParticipantDetail
    {
        public string userName { get; set; }
        public int userContext { get; set; }
        public string userRole { get; set; }
    }
    public class MapUsertoBatches : ParticipantDetail
    {
        public List<int> batchIds { get; set; } = new List<int>();
        public DateTime? availableUntil { get; set; }
    };

    public class MapUsertoSkills : ParticipantDetail
    {
        public List<int> skillIds { get; set; } = new List<int>();
    }


    public class MapUsertoBatchesResponse
    {
        public List<int> batchIdsMapped { get; set; } = new List<int>();
        public List<int> batchIdsAlreadyMapped { get; set; } = new List<int>();
        public List<int> batchNotFound { get; set; } = new List<int>();
    }

    public class MapUsertoSkillsResponse
    {
        public List<int> skillIdsMapped { get; set; } = new List<int>();
        public List<int> skillsAlreadyMapped { get; set; } = new List<int>();
        public List<int> skillNotFound { get; set; } = new List<int>();
    }

    public class UnMapUsertoBatchesResponse
    {
        public List<int> batchNotFound { get; set; } = new List<int>();
        public List<int> batchIdsnotMapped { get; set; } = new List<int>();
        public List<int> batchIdsUnmapped { get; set; } = new List<int>();
    }

    public class UnMapUsertoSkillsResponse
    {
        public List<int> skillsNotFound { get; set; } = new List<int>();
        public List<int> skillsnotMapped { get; set; } = new List<int>();
        public List<int> skillsUnmapped { get; set; } = new List<int>();
    }

    public class SkillModulesChangeRequest
    {
        public int skillId { get; set; }
        public string userName { get; set; }
        public DateTime? newDueDate { get; set; }
        public List<int> specificModuleIds { get; set; } = new List<int>();
    }

    public class SkillModulesChangeResponse {
        public int totalModulesAssignedCount { get; set; }
        public int updatedModulesCount { get; set; }
        public int completedModulesCount { get; set; }
    }
}