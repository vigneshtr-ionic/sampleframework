using System;

namespace WebApiService.DTOs.Common
{
    public class PasswordResetData : PasswordResetCommon
    {

        public DateTime generatedOn { get; set; }
    }

    public class PasswordResetCommon
    {
        public int userId { get; set; } = 0;
        public string dbPointer { get; set; }
    }

    public class PasswordResetResponse : PasswordResetCommon
    {
        public string userName { get; set; }
        public string FirstName { get; set; }
        public string LastName { get; set; }
        public string errorResponse { get; set; }
        public string passwordComplexity { get; set; }
    }
}