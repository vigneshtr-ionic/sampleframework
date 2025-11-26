using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;

namespace WebApiService.AppClasses.Enums
{
    public enum SpeechServiceProviders
    {
        AMAZON_POLLY = 1,
        AZURE_SPEECH_SERVICE = 2,
        GOOGLE_SPEECH_SERVICE = 3
    }
}