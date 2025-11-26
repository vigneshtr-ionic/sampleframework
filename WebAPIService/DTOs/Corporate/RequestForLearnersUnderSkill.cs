using System;
using System.Collections.Generic;

namespace WebApiService.DTOs.Corporate
{
    [Serializable]
    public class RequestForLearnersUnderSkill
    {
        public int skillId { get; set; }
        public List<int> learnerIdsToExclude { get; set; }

        public RequestForLearnersUnderSkill()
        {
            this.learnerIdsToExclude = new List<int>();
        }
    }
}