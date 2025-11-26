using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;
using WebApiService.AppClasses.Enums;
using WebApiService.DTOs.Common;

namespace WebApiService.AppClasses.Helpers
{
    public class ILTLogHelper
    {
        public List<ILTLoggerDetails> userLoggerList = new List<ILTLoggerDetails>();
        public bool isNotificationServiceMethodExec = false;


        public void AddorUpdateUserLog (int userId,ILTLoggerType type,bool isExecuted, float totalCumilativeTimepSpent = 0)
        {
            ILTLoggerDetails existingUserLog = userLoggerList.Find(userLog => userLog.UserId == userId);
            if (existingUserLog == null)
            {
                existingUserLog = new ILTLoggerDetails {UserId = userId};
                userLoggerList.Add(existingUserLog);
            }
            switch(type)
            {
                case ILTLoggerType.CHECK_TIME_SENT_METHOD_EXEC:
                    existingUserLog.isCheckTimeSpendMethodExecuted = isExecuted;
                    existingUserLog.totalCumilativeTimeSpent = totalCumilativeTimepSpent;
                    break;
                case ILTLoggerType.LEADERBOARD_METHOD_EXEC:
                    existingUserLog.isAwardLeardBoardMethodExecuted = isExecuted;
                    break;
                case ILTLoggerType.CERTIFICATE_ISSUED_METHOD_EXEC:
                    existingUserLog.isCertificateIssuedMethodExecuted = isExecuted;
                    break;
            }
        }
        public void LoguserLogs(string dbPointer,int moduleId, int batchId)
        {
            int Offest = 0;
            int Limit = 500;
            while (Offest < userLoggerList.Count)
            {
                var selectedUserLogs = userLoggerList.Skip(Offest).Take(Limit).ToList();
                LogHelper.logDebug($"ILT classroom execution for ModuleId - {moduleId} and with batchId - {batchId}", new { selectedUserLogs,isNotificationServiceMethodExec }, dbPointer);
                Offest += Limit;
            }
        }
    }
}

