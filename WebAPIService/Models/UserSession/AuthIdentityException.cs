using System;

namespace WebApiService.Models.UserSession
{
    public class AuthIdentityException : Exception
    {
        public AuthIdentityException(string msg) : base(msg)
        {
            
        }
    }
}