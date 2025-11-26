using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;
using Newtonsoft.Json;
using Newtonsoft.Json.Serialization;

namespace WebApiService.DTOs.SSO
{
    public class SmartMoneyRequest
    {
        [JsonProperty(PropertyName = "g-info")]
        public string ginfo { get; set; }
        public string name { get; set; }
        public string slug { get; set; }
        public string source { get; set; } = "ilearn";
    }


    public class SmartMoneyResponse
    {
        public string user { get; set; }
        public string login { get; set; }
        public string redirect_url { get; set; }
    }

}