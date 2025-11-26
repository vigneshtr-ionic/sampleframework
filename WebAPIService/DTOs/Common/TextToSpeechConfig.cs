using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;

namespace WebApiService.DTOs.Common
{
    public class TextToSpeechConfig
    {
        public bool enabled { get; set; }
        public List<string> allowedLanguages { get; set; }
        public int speechProvider { get; set; }
        public string secretKey { get; set; }
        public string accessKey { get; set; }
        public string region { get; set; }
    }
}