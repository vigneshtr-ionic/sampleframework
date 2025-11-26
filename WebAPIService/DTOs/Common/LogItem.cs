using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;

namespace WebApiService.DTOs.Common
{
    public class LogItem
    {
        public string logText { get; set; }
        public DateTime logTime { get; set; } = DateTime.UtcNow;
        public LogType logType { get; set; } = LogType.INFO;
        public object additionalInfo { get; set; }
        public string loggingFrom { get; set; } = "SkilltronAPI"; //We can use this property to filter the logs in the web portal
        public string dbPointer { get; set; }
    }

    public enum LogType
    {
        INFO = 1,
        WARNING = 2,
        ERROR = 3
    }
}