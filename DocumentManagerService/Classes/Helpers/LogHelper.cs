using DocumentManagerService.Classes.Model;
using log4net;

namespace DocumentManagerService.Classes.Helpers
{
    public static class LogHelper
    {

        public static void loginfo(string logText, object logObject = null)
        {
            var logger = getLogger();
            logger.Info(new LogItem
            {
                logText = logText,
                additionalInfo = logObject
            });
        }

        public static void logError(string logText, object logObject=null)
        {
            var logger = getLogger();
            logger.Error(new LogItem
            {
                logText = logText,
                additionalInfo = logObject
            });
        }

        public static ILog getLogger()
        {
            return LogManager.GetLogger(typeof(LogHelper));
        }
    }
}