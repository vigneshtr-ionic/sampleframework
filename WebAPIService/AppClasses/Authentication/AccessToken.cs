using System;

namespace WebApiService.AppClasses.Authentication
{
    public class AccessToken : AdditionalAuthAccessToken
    {
        public string referrer { get; set; }
        public DateTime generatedOn { get; set; }
        public int expiry { get; set; } = 0;
        public bool isK12Segment { get; set; }
        public string origin { get; set; }
        public string region { get; set; }
        public bool isSystemLogin { get; set; }
    }

    public class AdditionalAuthAccessToken
    {
        public string uniqueId { get; set; }
        public int userId { get; set; }
        public string dbPointer { get; set; }
        public string currLanguage { get; set; } = "en"; // Default language is English
        public DateTime generatedOn = DateTime.UtcNow;
        public int impersonatedBy { get; set; }
    }
}