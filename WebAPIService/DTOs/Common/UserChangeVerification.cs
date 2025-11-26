using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;

namespace WebApiService.DTOs.Common
{
    public class UserChangeVerification
    {
        public bool IsUserInfoChanged { get; set; }
        public bool IsUdfChanged { get; set; }
    }
}