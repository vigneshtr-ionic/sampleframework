using System;
using log4net;
using WebApiService.DTOs.Common;
using System.Net;
using System.Configuration;
using Newtonsoft.Json;
using WebApiService.DTOs.Corporate;
using System.Text;
using System.IdentityModel.Tokens.Jwt;
using Microsoft.IdentityModel.Tokens;
using System.Security.Claims;
using System.Dynamic;
using DisprzLibrary.NetFramework.CustomConfigurationProvider;

namespace WebApiService.AppClasses.Helpers
{
    public static class CosmosLogHelper
    {

        public static bool LogSearchData(dynamic searchLog)
        {
            try
            {
                double timespan = DateTime.UtcNow.Subtract(DateTime.MinValue).TotalMilliseconds;
                searchLog.timestamp = timespan;
                searchLog.partitionKey = 1;
                searchLog.documentType = 6; // for search logs
                string token = GenerateToken(timespan.ToString());
                dynamic searchData = new ExpandoObject();
                searchData.data = searchLog;
                var webClient = new WebClient
                {
                    Headers =
                {
                    ["Content-type"] = "application/json",
                    ["function-token"] = token
                },
                    Encoding = Encoding.UTF8
                };
                string response = webClient.UploadString($"{CustomConfigurationProvider.AppSettings("CosmosLogUrl")}", "POST", JsonConvert.SerializeObject(searchData));
                return true;
            }
            catch(Exception ex)
            {
                //nothing to do here
                return true;
            }
           
        }

        private const string Secret = "Q29zbW9zSGVscGVyQXp1cmVGdW5jdGlvblNlY3JldEtleQ==";

        private static string GenerateToken(string timeStamp, int expireMinutes = 20)
        {
            var symmetricKey = Convert.FromBase64String(Secret);
            string key = System.Text.Encoding.UTF8.GetString(symmetricKey);

            var tokenHandler = new JwtSecurityTokenHandler();

            var now = DateTime.UtcNow;
            var tokenDescriptor = new SecurityTokenDescriptor
            {
                Subject = new ClaimsIdentity(new[]
                        {
                        new Claim(ClaimTypes.SerialNumber,  timeStamp)
                    }),

                Expires = now.AddMinutes(Convert.ToInt32(expireMinutes)),

                SigningCredentials = new SigningCredentials(new SymmetricSecurityKey(symmetricKey), SecurityAlgorithms.HmacSha256Signature),
            };

            var stoken = tokenHandler.CreateToken(tokenDescriptor);
            var token = tokenHandler.WriteToken(stoken);

            return token;
        }

        
    }
}