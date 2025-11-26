using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;

namespace WebApiService.DTOs.LiveAPI
{
    public class LiveSessionDetailsRequestModel
    {
        public List<int> liveSessionIds { get; set; } = new List<int>();

        public DateTime StartDate { get; set; }

        public DateTime EndDate { get; set; }
    }
}