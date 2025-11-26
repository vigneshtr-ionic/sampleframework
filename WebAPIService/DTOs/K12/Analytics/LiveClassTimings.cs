using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;

namespace WebApiService.DTOs.K12.Analytics
{
    public class LiveClassTimings
    {
        public double averageDuration { get; set; }
        public double averageDurationPerUserPerSession { get; set; }
    }
}