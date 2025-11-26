using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;

namespace WebApiService.DTOs.Corporate
{
    public class UserEventLog
    {
        public DateTime time { get; set; } = DateTime.UtcNow;
        public int userId { get; set; }
        public string dbPointer { get; set; }
        public string eventType { get; set; }
        public object eventData { get; set; }
    }
}