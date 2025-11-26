using System.Collections.Generic;
using System.Linq;
using System.Net.Http;
using System.Text.RegularExpressions;

namespace System.Web.Http
{
    public static class HttpRequestExtentions
    {
        public static string GetQueryString(this HttpRequestMessage request, string key, string fallback = "")
        {
            Dictionary<string,string> qsDictionary = new Dictionary<string, string>();

            var queryStringValues = request.GetQueryNameValuePairs();
            queryStringValues.ToList().ForEach(item => 
            {
                if(qsDictionary.ContainsKey(item.Key))
                {
                    qsDictionary[item.Key] = qsDictionary[item.Key] + "," + item.Value;
                }
                else
                {
                    qsDictionary.Add(item.Key, item.Value);
                }
            });
                
            return qsDictionary.TryGetValue(key, out string val) ? val : fallback;
        }

        public static IEnumerable<KeyValuePair<string, string>> GetMatchingQueryStrings(this HttpRequestMessage request, string keyRegx)
        {
            var regex = new Regex(keyRegx);
            return request.GetQueryNameValuePairs()
                .Where(kv => regex.Match(kv.Key).Length > 0)
                .ToList();
        }
    }
}
