using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;

namespace WebApiService.DTOs.LiveAPI
{
    public class LiveSessionDetailsResponseModel
    {
        public List<LiveSessionDetail> liveSessionDetailList { get; set; } = new List<LiveSessionDetail>();

        public List<int> continueLiveSessionIds { get; set; } = new List<int>();
    }

    public class LiveSessionDetail
    {
        public int liveSessionId { get; set; }

        public List<DeliveryLog> deliveryLogs { get; set; } = new List<DeliveryLog>();
      
    }

    public class DeliveryLog
    {
        public int participantsCount { get; set; }
        public DateTime startTime { get; set; }

        public DateTime endTime { get; set; }
        public string instructorFirstName { get; set; }
        public string instructorLastName { get; set; }
    }
}