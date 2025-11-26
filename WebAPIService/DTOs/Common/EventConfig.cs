using DisprzEventCore.Models;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;

namespace WebApiService.DTOs.Common
{
    public class EventConfig
    {
        public string EventGridEndpoint { get; set; }
        public string EventGridKey { get; set;}
        public List<ServiceBusDetails> ServiceBusDetails { get; set; }
    }
}