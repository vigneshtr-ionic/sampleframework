using System.Collections.Generic;
using WebApiService.DTOs.Common;

namespace WebApiService.Models.UserSession
{
    public class ForgotPasswordResponse
    {
        public AddionalAuth additionalStep { get; set; } = 0;
        public string intermediateToken { get; set; } = "";
        public List<Availableadditionalauthstep> availableAdditionalAuthSteps { get; set; }
    }

}