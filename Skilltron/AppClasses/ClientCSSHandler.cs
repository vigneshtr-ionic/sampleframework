using System;
using System.Collections.Generic;
using System.Configuration;
using System.Linq;
using System.Net;
using System.Web;
using Newtonsoft.Json;

namespace Skilltron.AppClasses
{
    public class ClientCSSHandler : IHttpHandler
    {
        public void ProcessRequest(HttpContext context)
        {
            var host = context.Request.Url.Host;
            string responsetoSend = "";
            try
            {
                using (var webClient = new WebClient())
                {
                    webClient.Headers.Add("Content-Type", "application/json;charset=UTF-8");
                    var responseFromAPI = webClient.UploadString(
                         $"{ConfigurationManager.AppSettings["cssLoaderService"]}api/css/loadcss", JsonConvert.SerializeObject(new
                         {
                             host = host
                         }));
                    var response = JsonConvert.DeserializeObject<CSSResponse>(responseFromAPI);
                    responsetoSend = response.cssString;
                }
            }
            catch (Exception ex)
            {
                Console.WriteLine(ex.Message);
            }

            context.Response.ContentType = "text/css";
            context.Response.Write(responsetoSend);
        }

        public bool IsReusable
        {
            get { return true; }
        }
    }

    public class CSSResponse
    {
        public string cssString { get; set; } = "";
    }

}