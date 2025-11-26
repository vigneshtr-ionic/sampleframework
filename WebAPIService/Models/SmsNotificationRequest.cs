using DisprzCommonLibrary.Models.Enums;
using System.Collections.Generic;

namespace WebApiService.Models
{
    public class SmsNotificationRequest
    {
        public List<dynamic> smsList { get; set; }

        public SMSType smsType { get; set; }
    }
}