using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;

namespace WebApiService.DTOs.Payment
{
    public class InstaMojoPaymentResponse
    {
        public string payment_id { get; set; }
        public string payment_status { get; set; }
        public string id { get; set; }
        public string transaction_id { get; set; }
    }
}