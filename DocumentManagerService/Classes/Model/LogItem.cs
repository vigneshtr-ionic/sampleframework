using System;

namespace DocumentManagerService.Classes.Model
{
    public class LogItem
    {
        public string logText { get; set; }
        public DateTime logTime { get; set; } = DateTime.UtcNow;
        public LogType logType { get; set; } = LogType.INFO;
        public object additionalInfo { get; set; }
        public string loggingFrom { get; set; } = "DocumentManagerService"; //We can use this property to filter the logs in the web portal
    }

    public enum LogType
    {
        INFO = 1,
        WARNING = 2,
        ERROR = 3
    }
}