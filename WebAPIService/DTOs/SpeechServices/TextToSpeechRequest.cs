using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;
using WebApiService.AppClasses.Enums;

namespace WebApiService.DTOs.SpeechServices
{
    public class TextToSpeechRequest
    {
        public string text { get; set; }
        public string voiceId { get; set; }
        public string languageCode { get; set; }
        public SpeechServiceProviders? providerType { get; set; }
    }
}