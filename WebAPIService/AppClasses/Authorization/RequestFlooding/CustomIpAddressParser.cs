using System;
using System.Collections.Generic;
using System.Linq;
using System.Net;
using System.Net.Http;
using System.Web;
using WebApiService.AppClasses.Helpers;
using WebApiThrottle.Net;

namespace WebApiService.AppClasses.Authorization.RequestFlooding
{
    public class CustomIpAddressParser : DefaultIpAddressParser
    {
        public override IPAddress GetClientIp(HttpRequestMessage request)
        {
            Dictionary<string, string> receivedHeaders = new Dictionary<string, string>();
            var identifer = Guid.NewGuid().ToString();
            try
            {
                var headers = request.Headers;
                foreach (var key in headers)
                {
                    receivedHeaders.Add(key.Key, key.Value.FirstOrDefault());
                }
                string ipAddress = "";

                if (headers.Contains("X-Forwarded-For"))
                {
                    var forwaredFor = headers.GetValues("X-Forwarded-For").ToList();
                    if (forwaredFor.Any())
                    {
                        ipAddress = forwaredFor[0];
                        if (ipAddress.Contains(","))
                        {
                            var ipaddresss = ipAddress.Split(',');
                            ipAddress = ipaddresss.Length > 1 ? ipaddresss[1].Trim().TrimEnd().TrimStart() : ipaddresss[0].TrimStart().TrimEnd().Trim();
                        }
                    }

                }
                LogHelper.logTrace($"IP Address received is {ipAddress}");

                if (!string.IsNullOrEmpty(ipAddress))
                {
                    LogHelper.logTrace("ipAddress", new { logId = identifer });
                    base.ParseIp(ipAddress);
                }

                return base.GetClientIp(request);
            }
            catch (Exception ex)
            {
                LogHelper.logInfo(identifer, receivedHeaders);
                LogHelper.logError($"error getting IP address {identifer}", ex);
                return IPAddress.Parse("127.0.0.1");
            }
        }

    }
}