using System;
using System.Collections.Generic;
using WebApiService.DTOs.Admin.EmailSettings;

namespace WebApiService.AppClasses.Notification
{
    public class EmailVerificationDTO
    {
        
        public string firstName { get; set; }
        public string lastName { get; set; }
        public string verificationCode { get; set; } 
    }
     
}