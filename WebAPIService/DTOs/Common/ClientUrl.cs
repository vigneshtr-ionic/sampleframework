using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;

namespace WebApiService.DTOs.Common
{
    public class ClientUrl
    {
        public string url { get; set; }

        public bool isSameAs(string origintoCheck)
        {
            return url.Equals(origintoCheck, StringComparison.InvariantCultureIgnoreCase);
        }
    }
}