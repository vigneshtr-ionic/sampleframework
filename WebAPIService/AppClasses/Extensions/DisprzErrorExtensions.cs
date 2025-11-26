using Newtonsoft.Json.Serialization;
using Newtonsoft.Json;
using System.Net.Http;
using System.Net;
using System.Text;
using System.Web.Http;
using DisprzEventCore.Models;

namespace WebApiService.AppClasses.Extensions
{
    public static class DisprzErrorExtensions
    {
        public static string ToJson(this DisprzError error)
        {
            return JsonConvert.SerializeObject(error, new JsonSerializerSettings
            {
                ContractResolver = new CamelCasePropertyNamesContractResolver()
            });
        }

        public static HttpResponseException CustomException(this DisprzError error, HttpStatusCode statusCode)
        {
            return new HttpResponseException(new HttpResponseMessage
            {
                Content = new StringContent(error.ToJson(), Encoding.UTF8, "application/json"),
                StatusCode = statusCode
            });
        }
    }
}