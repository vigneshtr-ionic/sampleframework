using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;

namespace WebApiService.DTOs.SMS
{
    public class Sms
    {
        public string message { get; set; }
        public List<string> to { get; set; }
    }
    public class SmsInfo
    {
        public int userId { get; set; }
        private string _mobile;
        public string mobiles { get; set; }
        public string mobileNumber
        {
            get
            {
                return _mobile;
            }
            set
            {
                mobiles = value;
                _mobile = value;
            }
        }
        public string firstName { get; set; }
        public string lastName { get; set; }
        public string displayName { get; set; }
    }
    public class UserWelcomeSmsInfo : SmsInfo
    {
        public string appName { get; set; }
        public string userName { get; set; }
        public string password { get; set; }
        public string appUrl { get; set; }
    }
    public class UserWelcomeSmsWithResetPasswordUrl : SmsInfo
    {
        public string appName { get; set; }
        public string userName { get; set; }
        public string resetPasswordUrl { get; set; }
    }
    public class UserModuleAssignmentSmsInfo : SmsInfo
    {
        public int dueDays { get; set; }
        public string dueDate { get; set; }
        public string moduleName { get; set; }
        public string moduleUrl { get; set; }
        public int moduleId { get; set; }
    }
    public class UserModuleReminderSmsInfo : SmsInfo
    {
        public int dueDays { get; set; }
        public string dueDate { get; set; }
        public string moduleName { get; set; }
        public string moduleUrl { get; set; }
        public int moduleId { get; set; }
        public string appName { get; set; }
        public double completionPercentage { get; set; }
    }
    public class LiveSmsInfo : SmsInfo
    {
        public string moduleName { get; set; }
        public string startDate { get; set; }
        public string sessionUrl { get; set; }
        public string moduleTerminology { get; set; }
        public string passwordResetLink { get; set; }
    }
    public class ForgotUserNameSmsInfo : SmsInfo
    {
        public string userName { get; set; }
    }
    public class ForgotPasswordSmsInfo : SmsInfo
    {
        public string passwordResetLink { get; set; }
        public string appName { get; set; }
    }
    public class LiveModuleStartSmsInfo : SmsInfo
    {
        public string moduleName { get; set; }
        public string sessionUrl { get; set; }
    }
}