using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;

namespace WebApiService.DTOs.SMS
{
    public class Msg91SmsRequest
    {
        public string sender { get; set; }
        public string flow_id { get; set; }
        public List<dynamic> recipients { get; set; }
    }
}