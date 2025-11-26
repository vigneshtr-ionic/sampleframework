using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;

namespace WebApiService.DTOs.LiveAPI
{
    public class GameinarCreationResponse
    {
        public string sessionId { get; set; }
        public string clientId { get; set; }
        public string sessionName { get; set; }
        public DateTime createdOn { get; set; }
        public DateTime plannedStartDate { get; set; }
        public DateTime plannedEndDate { get; set; }
        public int plannedDuration { get; set; }
        public int actualDuration { get; set; }
        public int expectedUsersCount { get; set; }
        public int actualUsersCount { get; set; }
        public object[] actuals { get; set; }
        public string status { get; set; }
    }
}