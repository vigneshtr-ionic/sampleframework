using System;

namespace WebApiService.DTOs.Admin.EmailSettings
{
    [Serializable]
    public class FooterImageRequestDTO
    {
        public string emailFooterImageUrl { get; set; }
        public string imageAlignment { get; set; }
    }
}