using DisprzCommonLibrary.Models.Enums;
using Newtonsoft.Json;
using System;
using System.Collections;
using System.Collections.Generic;
using System.Configuration;
using System.IO;
using System.Linq;
using System.Net;
using System.Net.Http;
using System.Net.Http.Headers;
using System.Net.Mime;
using System.Reflection;
using System.Text;
using System.Threading.Tasks;
using System.Web;
using WebApiService.DTOs.Common;
using WebApiService.DTOs.Corporate;

namespace WebApiService.AppClasses.Helpers
{
    public static class VideoServiceHelper
    {
        public static VideoUploadMeta GetTokenForVideoUpload(string fileName, string dbPointer)
        {
            AppHelpers.validateMultiExtension(fileName);
            AppHelpers.IsUriEncoded(fileName);
            var webClient = new WebClient
            {
                Headers =
                {
                    ["Content-type"] = "application/json",
                    ["x-api-key"] = AppHelpers.getExternalConfigUrl(ExternalConfigs.VIDEOSERVICEAPIKEY,dbPointer)
                },
                Encoding = Encoding.UTF8
            };
            string response = webClient.UploadString($"{getVideoSeviceUrl(dbPointer)}videos/multipart/create", "POST", JsonConvert.SerializeObject(new { fileName, dbPointer }));
            var videoUploadMeta = JsonConvert.DeserializeObject<VideoUploadMeta>(response);
            videoUploadMeta.fileName = fileName;
            return videoUploadMeta;
        }

        public static VideoFileInfo CompleteFileUpload(VideoUploadFileInfo videoUploadFileInfo, string dbPointer)
        {
            var webClient = new WebClient
            {
                Headers =
                {
                    ["Content-type"] = "application/json",
                    ["x-upload-token"] = videoUploadFileInfo.uploadToken
                },
                Encoding = Encoding.UTF8
            };

            string response = webClient.UploadString($"{getVideoSeviceUrl(dbPointer)}videos/multipart/complete", "POST", JsonConvert.SerializeObject(videoUploadFileInfo.Etags));
            return JsonConvert.DeserializeObject<VideoFileInfo>(response);
        }

        public static HttpResponseMessage UploadVideoPart(string uploadToken, string filename, int partIndex, byte[] content, string dbPointer)
        {
            var client = new HttpClient();
            client.DefaultRequestHeaders.Add("x-upload-token", uploadToken);

            var multipartReq = new MultipartFormDataContent();
            multipartReq.Add(new StringContent(partIndex.ToString()), "resumableChunkNumber");
            var fileContent = new ByteArrayContent(content);
            fileContent.Headers.ContentType = MediaTypeHeaderValue.Parse("multipart/form-data"); ;
            multipartReq.Add(fileContent, "file", filename);
            var response = client.PostAsync($"{getVideoSeviceUrl(dbPointer)}videos/multipart/upload", multipartReq).Result;
            return response;
        }

        private static string getVideoSeviceUrl(string dbPointer)
        {
            string videoServiceAPIUrl = AppHelpers.getExternalConfigUrl(ExternalConfigs.REGIONALVIDEOSERVICEURL, dbPointer);
            if (string.IsNullOrEmpty(videoServiceAPIUrl))
            {
                videoServiceAPIUrl = AppHelpers.getExternalConfigUrl(ExternalConfigs.VIDEOSERVICEAPIURL, dbPointer);
            }
            return videoServiceAPIUrl;
        }
    }
}