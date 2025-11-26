using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;

namespace WebApiService.DTOs
{
    public class ScheduleEmailRequestDTO
    {
        public string dbPointer { get; set; }

        public ScheduleEmailRequest scheduleData { get; set; }
    }

    public class ScheduleEmailRequest
    {
        public int contextType { get; set; }

        public int contextId { get; set; }

        public int emailTypeId { get; set; }
    }
}