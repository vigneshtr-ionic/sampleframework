using Newtonsoft.Json.Linq;
using System;
using System.Collections.Generic;
using WebApiService.DTOs.Common;

namespace WebApiService.DTOs.Corporate
{
    [Serializable]
    public class IltParticipantAttendanceRequest
    {
        public int batchId { get; set; }
        public int moduleId { get; set; }
        public int offset { get; set; }
        public int fetchCount { get; set; }
        public string orderBy { get; set; }
        public string orderByType { get; set; } 
        public int sessionId {get; set; }
        public int filter { get; set; } = -1;  // setting default value as -1 since 0 has been reserved for absent filter
        public bool toGetUnmarkedUsersCount { get; set; }
    }
}