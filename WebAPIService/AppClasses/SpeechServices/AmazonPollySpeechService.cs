using Amazon.Polly.Model;
using Amazon.Polly;
using Amazon.Runtime;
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
    public class AmazonPollySpeechService : ISpeechServices
    {
        public dynamic convertTextToSpeech(TextToSpeechRequest textToSpeechRequest,string dbPointer)
        {
            var speechConfig = DBEntityHelper.getTextToSpeechConfig(dbPointer);
            var secretKey = !string.IsNullOrEmpty(speechConfig.secretKey) ? speechConfig.secretKey : CustomConfigurationProvider.AppSettings("AWSSecretKey");
            var accessKey = !string.IsNullOrEmpty(speechConfig.accessKey) ? speechConfig.accessKey : CustomConfigurationProvider.AppSettings("AWSAccessKey");
            AWSCredentials credentials = new BasicAWSCredentials(accessKey, secretKey);
            AmazonPollyClient cli = new AmazonPollyClient(credentials, Amazon.RegionEndpoint.APSoutheast2);

            //DescribeVoicesRequest describeVoicesRequest = new DescribeVoicesRequest();
            //DescribeVoicesResponse describeVoicesResult = cli.DescribeVoicesAsync(describeVoicesRequest).GetAwaiter().GetResult();
            //var voice = describeVoicesResult.Voices.Find(v => v.Id == pollyReq.voiceId && v.LanguageCode == pollyReq.languageCode);
            var synthesizeSpeechPresignRequest = new SynthesizeSpeechRequest
            {
                Text = textToSpeechRequest.text,
                VoiceId = textToSpeechRequest.voiceId,
                LanguageCode = textToSpeechRequest.languageCode,
                TextType = TextType.Ssml,
                OutputFormat = OutputFormat.Mp3
            };
            var presignedSynthesizeSpeechUrl = cli.SynthesizeSpeechAsync(synthesizeSpeechPresignRequest).GetAwaiter().GetResult();
            var stream = new MemoryStream();
            presignedSynthesizeSpeechUrl.AudioStream.CopyTo(stream);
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