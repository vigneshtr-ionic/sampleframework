using System;
using System.Configuration;
using System.Diagnostics;
using System.IO;
using System.Linq;
using System.Threading;
using System.Threading.Tasks;
using DocumentManagerService.Classes.Helpers;
using DocumentManagerService.Classes.Model;
using Microsoft.WindowsAzure.MediaServices.Client;
using Microsoft.WindowsAzure.Storage.Auth;
using Microsoft.WindowsAzure.Storage.Blob;
using Newtonsoft.Json;

namespace DocumentManagerService.Classes.DocumentParser
{
    public static class MediaServiceParser
    {
        private static CloudMediaContext _context;
        private static MediaInfo _incomingRequest;
        private static INotificationEndPoint endpoint = null;
        public static void uploadandGetUrl(MediaInfo request, IIoHelper helper)
        {
            try
            {
                _incomingRequest = request;
                var lastPostion = request.mediaSrc.LastIndexOf("/", StringComparison.InvariantCultureIgnoreCase);
                var path = request.mediaSrc.Substring(0, lastPostion);
                var fileName = request.mediaSrc.Substring(lastPostion + 1);
                string encodingFormat = Path.Combine(AppDomain.CurrentDomain.BaseDirectory, "EncodingFormats",
                    "BuzzMediaEncodingConfig.json");
                if (request.contextType == 1)
                {
                    var fstream = helper.downloadFile(path, fileName);
                    string tempPath = Path.Combine(AppDomain.CurrentDomain.BaseDirectory, "Temp",
                        Guid.NewGuid().ToString());
                    if (!Directory.Exists(tempPath))
                    {
                        Directory.CreateDirectory(tempPath);
                    }

                    fstream.Seek(0, SeekOrigin.Begin);
                    string filePath = Path.Combine(tempPath, fileName);
                    using (Stream file = File.Create(filePath))
                    {
                        CopyStream(fstream, file);
                    }
                    var proc = new Process
                    {
                        StartInfo = new ProcessStartInfo
                        {
                            FileName = Path.Combine(AppDomain.CurrentDomain.BaseDirectory, "Utils", "ffmpeg", "ffprobe.exe"),
                            Arguments = $" -v error -select_streams v:0 -show_entries stream=width,height -of json {filePath}",
                            UseShellExecute = false,
                            RedirectStandardOutput = true,
                            RedirectStandardError = true,
                            CreateNoWindow = true
                        }
                    };
                    string outPut = "";
                    proc.Start();
                    while (!proc.StandardOutput.EndOfStream)
                    {
                        outPut += proc.StandardOutput.ReadLine();
                        // do something with line
                    }

                    FFProbeInfo probeInfo = null;
                    if (!string.IsNullOrEmpty(outPut))
                    {
                        probeInfo = JsonConvert.DeserializeObject<FFProbeInfo>(outPut);
                    }
                    File.Delete(filePath);
                    string encodingFile = "480PEncoding.json";
                    if (probeInfo != null && probeInfo.streams.Count > 0)
                    {
                        int height = probeInfo.streams[0].height;
                        if (height >= 1080)
                        {
                            encodingFile = "1080PEncoding.json";
                        }
                        else if (height >= 720 && height < 1080)
                        {
                            encodingFile = "720PEncoding.json";
                        }
                        else if (height >= 480 && height < 720)
                        {
                            encodingFile = "480PEncoding.json";
                        }
                        else if (height >= 360 && height < 480)
                        {
                            encodingFile = "360PEncoding.json";
                        }
                        else if (height < 360)
                        {
                            encodingFile = "180PEncoding.json";
                        }
                    }

                    encodingFormat = Path.Combine(AppDomain.CurrentDomain.BaseDirectory, "EncodingFormats",
                        encodingFile);
                }

                var blobReference = helper.getCloudBlob(path, fileName);
                /* byte[] mediaFile = helper.downloadFileasByts(path, fileName);
                 LogHelper.loginfo("Steam Downloaded", request);
                 string localpath = AppDomain.CurrentDomain.BaseDirectory;
                 localpath = Path.Combine(localpath, fileName);
                 File.WriteAllBytes(localpath, mediaFile);*/

                var tokenCredentials = new AzureAdTokenCredentials("subbuvlearntron.onmicrosoft.com",
                    new AzureAdClientSymmetricKey(request.mediaServicesDetail.mediaservicesAppId, request.mediaServicesDetail.mediaservicesAppKey),
                    AzureEnvironments.AzureCloudEnvironment);
                var tokenProvider = new AzureAdTokenProvider(tokenCredentials);
                _context = new CloudMediaContext(new Uri(request.mediaServicesDetail.mediaservicesRestUrl), tokenProvider);
                var existingEndpoint = _context.NotificationEndPoints.Where(e => e.Name == ConfigurationManager.AppSettings["endpointName"]).FirstOrDefault();
                if (existingEndpoint != null)
                {
                    Console.WriteLine("webhook endpoint already exists");
                    endpoint = (INotificationEndPoint)existingEndpoint;
                }
                else
                {
                    endpoint = _context.NotificationEndPoints.Create(ConfigurationManager.AppSettings["endpointName"],
                        NotificationEndPointType.WebHook, ConfigurationManager.AppSettings["mediaservicesCallBack"]);

                }

                //_context = new CloudMediaContext(_cachedCredentials);
                var inputAsset = UploadFile(blobReference, AssetCreationOptions.None);
                LogHelper.loginfo("Asset Created", request);
                blobReference.Delete();
                /*File.Delete(localpath);*/


                EncodeToAdaptiveBitrateMP4s(inputAsset, AssetCreationOptions.None, request, encodingFormat);

                // LogHelper.loginfo("Encoding Completed", request);

                //string finalUrl =  PublishAssetGetURLs(encodedAsset);
                //Debug.WriteLine(finalUrl);
                /* WebClient webClient = new WebClient
                 {
                     Headers = { ["Content-type"] = "application/json" },
                     Encoding = Encoding.UTF8
                 };
                 request.mediaIdentifier = encodedAsset.Id;
                 LogHelper.loginfo("Encoded Asset ID", request);


                 webClient.UploadString(ConfigurationManager.AppSettings["mediaServiceCallBackUrl"], "POST",
                     JsonConvert.SerializeObject(request));*/
                LogHelper.loginfo("Asset Updated to DB", request);

            }
            catch (Exception ex)
            {
                LogHelper.loginfo($"Error Occured - {request.contextId}", ex);
            }


        }

        public static IAsset UploadFile(CloudBlockBlob blobReference, AssetCreationOptions options)
        {

            using (Task<IAsset> task = _context.Assets.CreateFromBlobAsync(blobReference, new StorageCredentials(ConfigurationManager.AppSettings["AzureStorageAcountName"], ConfigurationManager.AppSettings["AzureStorageAcountKey"])
                , options, CancellationToken.None))
            {
                return task.Result;
            }
        }

        public static void EncodeToAdaptiveBitrateMP4s(IAsset asset, AssetCreationOptions options, MediaInfo request, string encodingFormat)
        {

            // Prepare a job with a single task to transcode the specified asset
            // into a multi-bitrate asset.
            string jobName = $"{request.clientIdentifier}-{request.contextId}-{request.contextType}-{ConfigurationManager.AppSettings["Region"]}";
            IJob job = _context.Jobs.Create(jobName);
            IMediaProcessor processor = GetLatestMediaProcessorByName("Media Encoder Standard");
            string configuration = "";
            configuration = File.ReadAllText(encodingFormat);

            ITask task = job.Tasks.AddNew("My encoding task",
                processor,
                configuration,//"Adaptive Streaming",
                TaskOptions.None);
            task.InputAssets.Add(asset);
            task.OutputAssets.AddNew(asset.Name, AssetCreationOptions.None);
            if (endpoint != null)
            {
                task.TaskNotificationSubscriptions.AddNew(NotificationJobState.All, endpoint, true);
                Console.WriteLine("Created Notification Subscription for endpoint: {0}", endpoint.Name);
            }
            else
            {
                Console.WriteLine("No Notification Endpoint is being used");
            }

            job.Submit();
            /*            
                          job = _context.Jobs.CreateWithSingleTask(
                              "Media Encoder Standard",
                              "Adaptive Streaming",
                              asset,
                              "Adaptive Bitrate MP4",
                              options);*/



            // Submit the job and wait until it is completed.
            //job.Submit();
            LogHelper.loginfo("Encoding Started", _incomingRequest);
            /*job = job.StartExecutionProgressTask(
                j =>
                {
                    Console.WriteLine("Progress " + j.GetOverallProgress());
                },
                CancellationToken.None).Result;
            if (job.State == JobState.Error)
            {
                LogHelper.logError($"Job resulted in error {job.Id}", _incomingRequest);
                return null;
            }
            LogHelper.loginfo("Encoding Completed", _incomingRequest);
            IAsset outputAsset = job.OutputMediaAssets[0];

            return outputAsset;*/
        }

        /*public static string PublishAssetGetURLs(IAsset asset)
        {

            _context.Locators.Create(
                LocatorType.OnDemandOrigin,
                asset,
                AccessPermissions.Read,
                TimeSpan.FromDays(30));

            Uri mpegDashUri = asset.GetMpegDashUri();
            return mpegDashUri.AbsoluteUri;
        }*/

        private static IMediaProcessor GetLatestMediaProcessorByName(string mediaProcessorName)
        {
            var processor = _context.MediaProcessors.Where(p => p.Name == mediaProcessorName).
                ToList().OrderBy(p => new Version(p.Version)).LastOrDefault();

            if (processor == null)
                throw new ArgumentException(string.Format("Unknown media processor", mediaProcessorName));

            return processor;
        }

        public static void CopyStream(Stream input, Stream output)
        {
            byte[] buffer = new byte[8 * 1024];
            int len;
            while ((len = input.Read(buffer, 0, buffer.Length)) > 0)
            {
                output.Write(buffer, 0, len);
            }
        }
    }
}