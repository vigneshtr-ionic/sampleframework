using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;

namespace WebApiService.DTOs.Payment
{
    public class InstaMojoPaymentRequest
    {
        public string Name { get; set; }
        public string Email { get; set; }
        public string Phone { get; set; }
        public double Amount { get; set; }
        public PaymentType PaymentType { get; set; }
        public int PaymentEntityId { get; set; }
        public string returnUrl { get; set; }
    }
}