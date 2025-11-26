using Microsoft.CognitiveServices.Speech;
using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using System.Net.Http.Headers;
using System.Net.Http;
using System.Net;
using System.Web;
using WebApiService.DTOs.SpeechServices;
using System.Configuration;
using WebApiService.AppClasses.Helpers;
using DisprzLibrary.NetFramework.CustomConfigurationProvider;

namespace WebApiService.AppClasses.SpeechServices
{
    public class AzureSpeechService : ISpeechServices
    {
        public dynamic convertTextToSpeech(TextToSpeechRequest textToSpeechRequest,string dbPointer)
        {
            var speechConfigSetting = DBEntityHelper.getTextToSpeechConfig(dbPointer);
            string subscriptionKey = !string.IsNullOrEmpty(speechConfigSetting.secretKey) ? speechConfigSetting.secretKey : CustomConfigurationProvider.AppSettings("AzureSpeechSubscriptionKey");
            string subscriptionRegion = !string.IsNullOrEmpty(speechConfigSetting.region) ? speechConfigSetting.region : CustomConfigurationProvider.AppSettings("AzureSpeechSubscriptionRegion");
            var speechConfig = SpeechConfig.FromSubscription(subscriptionKey, subscriptionRegion);
            // Set either the `SpeechSynthesisVoiceName` or `SpeechSynthesisLanguage`.
            speechConfig.SpeechSynthesisLanguage = textToSpeechRequest.languageCode;
            speechConfig.SpeechSynthesisVoiceName = textToSpeechRequest.voiceId;
            var synthesizer = new SpeechSynthesizer(speechConfig, null);
            var result = synthesizer.SpeakTextAsync(textToSpeechRequest.text).GetAwaiter().GetResult();
            var stream = new MemoryStream(result.AudioData);
            stream.Flush();
            stream.Position = 0;
            var response = new HttpResponseMessage(HttpStatusCode.OK)
            {
                Content = new StreamContent(stream)
            };
            response.Content.Headers.Add("Content-Type", "application/octet-stream");
            response.Content.Headers.ContentDisposition = new ContentDispositionHeaderValue("attatchment")
            {
                FileName = $"TextToSpeech.mp3"
            };
            return response;
        }
    }
}