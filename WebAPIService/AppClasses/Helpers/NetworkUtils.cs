using Aspose.Words.Lists;
using NetTools;
using System.Collections.Generic;
using System.Linq;
using System.Net;
namespace WebApiService.AppClasses.Helpers
{
    public static class NetworkUtils
    {
        public static bool isIPAllowedInRange(string ip, List<string> allowedList)
        {
            var nonCidrIPAddresses = allowedList.Where(f => !f.Contains("/"));
            if (nonCidrIPAddresses.Contains(ip))
            {
                return true;
            }
            var cidrIPAddresses = allowedList.Where(f => f.Contains("/"));
            var ipaddress = IPAddress.Parse(ip);
            foreach (var cidrIPAddress in cidrIPAddresses)
            {
                if (checkWhetherIPWithInRange(ipaddress, cidrIPAddress))
                {
                    return true;
                }
            }
            return false;
        }
        public static bool checkWhetherIPWithInRange(IPAddress ip, string CIDRRange)
        {

            var ipRange = IPAddressRange.Parse(CIDRRange);
            return ipRange.Contains(ip);

        }
    }
}