using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;

namespace WebApiService.DTOs.MyJourney
{
    public class JourneyNotification
    {
        public int userId { get; set; }
        public string learnerName { get; set; }
        public string email { get; set; }
        public int journeyId { get; set; }
        public string journeyName { get; set; }
        public string dbPointer { get; set; }
        public int enrollmentType { get; set; }
    }
}