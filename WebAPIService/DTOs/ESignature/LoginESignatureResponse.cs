using System;

namespace WebApiService.DTOs.ESignature
{
    public class LoginESignatureResponse
    {
        public Guid SignatureId { get; set; }
        public int UserContext { get; set; }
        public int EntityType { get; set; }
    }
}