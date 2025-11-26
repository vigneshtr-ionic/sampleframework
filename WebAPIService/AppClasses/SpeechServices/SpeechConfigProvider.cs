using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;
using WebApiService.AppClasses.Enums;
using WebApiService.DTOs.SpeechServices;

namespace WebApiService.AppClasses.SpeechServices
{
    public class SpeechConfigProvider
    {
        private readonly ISpeechServices speechServices;
        public SpeechConfigProvider(SpeechServiceProviders speechProvider)
        {
            switch(speechProvider)
            {
                case SpeechServiceProviders.AMAZON_POLLY:
                    speechServices = new AmazonPollySpeechService();
                    break;
                case SpeechServiceProviders.AZURE_SPEECH_SERVICE:
                    speechServices = new AzureSpeechService();
                    break;
                default:
                    speechServices = new AmazonPollySpeechService();
                    break;
            }
        }

        public dynamic convertTextToSpeech(TextToSpeechRequest textToSpeechRequest,string dbPointer)
        {
            return speechServices.convertTextToSpeech(textToSpeechRequest, dbPointer);
        }
    }
}