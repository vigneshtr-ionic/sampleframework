using DisprzLibrary.NetFramework.CustomConfigurationProvider;
using System;
using System.Configuration;
using System.Net;
using System.Net.Mail;
using WebApiService;
using WebApiService.AppClasses.Helpers;
using WebApiThrottle;

public class ThrottleRequestLogger : IThrottleLogger
{
    public void Log(ThrottleLogEntry entry)
    {
        LogHelper.logInfo("RateLimitExceeded", new
        {
            entry.Request, 
            Message = $"[{entry.LogDate}]: Request {entry.RequestId} from {entry.ClientIp} has been throttled (blocked), quota {entry.RateLimit}/{entry.RateLimitPeriod} exceeded by {entry.TotalRequests}",
            entry.LogDate,
            entry.RequestId,
            entry.ClientIp,
            entry.RateLimit,
            entry.RateLimitPeriod,
            entry.TotalRequests
        });

    }

    public void Error(Exception ex)
    {
        //Notify Prasanna and Arun for now
        try
        {
            var smtpHost = CustomConfigurationProvider.AppSettings("smtpHost");
            var smtpPort = Convert.ToInt32(CustomConfigurationProvider.AppSettings("smtpPort"));
            var smtpMailPwd = CustomConfigurationProvider.AppSettings("smtpPassword");
            var smtpMailUser = CustomConfigurationProvider.AppSettings("smtpUserName");
            var smtp = new SmtpClient(smtpHost, smtpPort)
            {
                UseDefaultCredentials = true,
                Credentials = new NetworkCredential(smtpMailUser, smtpMailPwd),
                EnableSsl = true
            };
            var mail = new MailMessage
            {
                From = new MailAddress("noreply@disprz.com")
            };
            //mail.To.Add("arun.j@disprz.com");
            mail.To.Add("disprzdevops@disprz.com");
            mail.Subject = $"FAILED! Skilltron WebAPI throttling failure - {DateTime.UtcNow.ToLongDateString()}";
            mail.Body = $@"
                Reason for failure: {ex.Message}
                Stacktrace: 
                ------------
                {ex.ToString()}
            ";
            smtp.Send(mail);
        }
        catch (Exception mailEx)
        {
            LogHelper.logError("FailedThrottlingRequestNotification", mailEx);
        }
        LogHelper.logError("FailedThrottlingRequest", ex);
    }
} 