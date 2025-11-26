using System;
using WebApiService.AppClasses.Helpers;

namespace WebApiService.DTOs.Common
{
    public class RefreshToken
    {
        public int userId { get; set; }
        public string dbPointer { get; set; }
        public DateTime generatedOn { get; set; }
        public string uniqueId { get; set; }
        public string origin { get; set; }
        
        public string getEncryptedString()
        {
            return CryptoHelper.Encrypt(this);
        }
    }
    
}