using DisprzCommonLibrary.Models.Enums;
using DisprzLibrary.NetFramework.CustomConfigurationProvider;
using DocumentManagerService.Classes.Model;
using Microsoft.WindowsAzure.MediaServices.Client;
using Microsoft.WindowsAzure.Storage;
using Microsoft.WindowsAzure.Storage.Blob;
using Microsoft.WindowsAzure.Storage.Queue;
using Newtonsoft.Json;
using System;
using System.Collections.Generic;
using System.IO;
using System.IO.Compression;
using System.Linq;
using System.Net;
using System.Text;
using System.Text.RegularExpressions;
using System.Threading;
using System.Web;
using System.Web.Http;
using System.Xml;
using WebApiService.AppClasses.Authentication;
using WebApiService.DbModels;
using WebApiService.DTOs.Common;
using WebApiService.DTOs.Corporate;
using static System.String;
using MediaServicesConfiguration = DisprzCommonLibrary.Models.MediaServicesConfiguration;

namespace WebApiService.AppClasses.Helpers
{
    public class CloudHelper : IIoHelper
    {

        private CloudBlobClient _cloudBlobClient;
        private CloudBlobContainer _blobContainer;

        public string saveFile(string fileName, Stream fileContent, string contentType, bool isPrivate)
        {
            doBasics(isPrivate);
            fileName = Regex.Replace(fileName, @"\t|\n|\r", "");
            bool isCompressable = this.isCompressable(fileName);

            fileContent.Seek(0, SeekOrigin.Begin);
            CloudBlockBlob blob = _blobContainer.GetBlockBlobReference(fileName);
            byte[] bytes = getByteArray(fileContent);
            if (isCompressable)
            {
                bytes = GetCompressedArray(bytes);
            }
            blob.UploadFromByteArray(bytes, 0, bytes.Length);
            blob.Properties.ContentType = contentType;
            if (isCompressable)
            {
                blob.Properties.ContentEncoding = "gzip";
            }
            blob.SetProperties();
            string containerName = isPrivate
                ? CustomConfigurationProvider.AppSettings("privateContainer")
                : CustomConfigurationProvider.AppSettings("publicContainer");
            string baseUrl = $"{CustomConfigurationProvider.AppSettings("blobURL")}/{containerName}/";
            string cdnUrl = $"{CustomConfigurationProvider.AppSettings("cdnUrl")}/{containerName}/";
            return blob.Uri.ToString().Replace(baseUrl, "").Replace(cdnUrl, "");
        }

        public string[] getContentFolderPath(string subFolder, bool withGuid, string clientShortName, bool isTempFolder)
        {
            doBasics();
            string baseFolder = isTempFolder ? "TempStorage" : "Content";
            string contentFolder = $"{baseFolder}/{clientShortName}/Files" + (IsNullOrEmpty(subFolder) ? "" : "/" + subFolder);
            string guid = Guid.NewGuid().ToString();
            if (withGuid)
            {
                contentFolder = contentFolder + "/" + guid;
            }
            string[] returnValue = new string[3];
            returnValue[0] = contentFolder;
            returnValue[1] = contentFolder;
            returnValue[2] = guid;
            return returnValue;
        }

        public List<string> uploadZipFile(string path, Stream file, string fileName)
        {
            var fileNameWithOutExtension = fileName.Split('.').First().ToLowerInvariant();
            List<string> filePathtoReturn = new List<string>();
            List<string> xmlFiles = new List<string>();
            List<string> filePaths = new List<string>();
            doBasics();
            string absolutePathToContentFolder = AppDomain.CurrentDomain.BaseDirectory + "temp\\" + Guid.NewGuid();
            var modifiedPath = path + @"\" + fileName.Substring(0, fileName.LastIndexOf(@".", StringComparison.Ordinal));
            if (!Directory.Exists(absolutePathToContentFolder))
            {
                Directory.CreateDirectory(absolutePathToContentFolder);
            }
            var filePath = Path.Combine(absolutePathToContentFolder, fileName);
            using (FileStream outfile = new FileStream(filePath, FileMode.Create))
            {
                byte[] bytes = ReadFully(file);
                outfile.Write(bytes, 0, bytes.Length);
            }
            using (ZipArchive archive = ZipFile.Open(filePath, ZipArchiveMode.Read))
            {
                foreach (ZipArchiveEntry entry in archive.Entries)
                {
                    string completeFileName = Path.Combine(absolutePathToContentFolder, entry.FullName);
                    if (completeFileName.LastIndexOf(@"/", StringComparison.Ordinal) != -1)
                    {
                        string directoryPath = completeFileName.Substring(0, completeFileName.LastIndexOf(@"/", StringComparison.Ordinal));
                        if (!Directory.Exists(directoryPath))
                        {
                            Directory.CreateDirectory(directoryPath);
                        }
                    }

                    if (entry.Name == "")
                    {// Assuming Empty for Directory
                        Directory.CreateDirectory(Path.GetDirectoryName(completeFileName));

                        continue;
                    }
                    entry.ExtractToFile(completeFileName, true);
                    FileStream fs = File.OpenRead(completeFileName);
                    byte[] fileBytes = new byte[fs.Length];
                    fs.Read(fileBytes, 0, fileBytes.Length);
                    fs.Close();

                    string cloudPath = $"{modifiedPath}/{entry.FullName}";
                    CloudBlockBlob blob = _blobContainer.GetBlockBlobReference(cloudPath);
                    blob.UploadFromByteArray(fileBytes, 0, fileBytes.Length);
                    blob.Properties.ContentType = MimeMapping.GetMimeMapping(entry.FullName);
                    blob.SetProperties();
                    var storageUri = blob.StorageUri.PrimaryUri.ToString();
                    if (Path.GetExtension(entry.FullName) == ".html")
                    {
                        filePathtoReturn.Add(storageUri);
                    }
                    else if (entry.Name.ToLower().IndexOf("imsmanifest.xml", StringComparison.Ordinal) != -1)
                    {
                        xmlFiles.Add(storageUri);
                    }
                    if (entry.Name.ToLower().IndexOf($"{fileNameWithOutExtension}.html", StringComparison.Ordinal) != -1)
                    {
                        storageUri = blob.StorageUri.PrimaryUri.ToString();
                        filePaths.Add(storageUri);
                    }
                }
            }
            if (xmlFiles.Count > 0)
            {
                string xmlString;
                using (var webClient = new WebClient())
                {
                    xmlString = webClient.DownloadString(xmlFiles[0]);
                }
                string htmlFileToReturn = "abcdefgh";
                using (var xmlreader = XmlReader.Create(new StringReader(xmlString)))
                {
                    while (xmlreader.Read())
                    {
                        if (xmlreader.NodeType != XmlNodeType.Element)
                            continue;
                        if (xmlreader.Name.ToLower() == "resource")
                        {
                            htmlFileToReturn = xmlreader.GetAttribute("href");
                            break;
                        }
                    }
                }
                foreach (string htmlpath in filePathtoReturn)
                {
                    if (htmlpath.IndexOf(htmlFileToReturn, StringComparison.Ordinal) != -1)
                    {
                        string scormPlayerUrl = uploadScormTemplate(htmlpath, path);
                        filePathtoReturn.Clear();
                        filePathtoReturn.Add(scormPlayerUrl);
                        break;
                    }
                }
            }
            if (filePaths.Count != 0)
            {
                filePathtoReturn = filePaths;
            }
            if (filePathtoReturn.Count > 1)
            {
                string urlToReturn = "";
                int len = -1;
                foreach (string url in filePathtoReturn)
                {
                    if (url.Length >= len && len != -1) continue;
                    urlToReturn = url;
                    len = url.Length;
                }
                filePathtoReturn.Clear();
                filePathtoReturn.Add(urlToReturn);
            }
            File.Delete(filePath);
            return filePathtoReturn;
        }

        private string uploadScormTemplate(string htmlPath, string cloudBasePath)
        {
            string pathtoReturn = "";
            string pathToScormTemplate = AppDomain.CurrentDomain.BaseDirectory + "Scorm\\";
            string[] files = Directory.GetFiles(pathToScormTemplate);
            foreach (string file in files)
            {
                byte[] contentTouploadtoCloud;
                if (file.IndexOf("ScromPlayer.js", StringComparison.Ordinal) != -1)
                {
                    string fileContent = File.ReadAllText(file);
                    fileContent = fileContent.Replace("<enterFileName>", htmlPath);
                    contentTouploadtoCloud = Encoding.ASCII.GetBytes(fileContent);
                }
                else
                {
                    FileStream fs = File.OpenRead(file);
                    contentTouploadtoCloud = new byte[fs.Length];
                    fs.Read(contentTouploadtoCloud, 0, contentTouploadtoCloud.Length);
                    fs.Close();
                }
                string fileName = Path.GetFileName(file);
                string cloudPath = $"{cloudBasePath}/{fileName}";
                CloudBlockBlob blob = _blobContainer.GetBlockBlobReference(cloudPath);
                blob.UploadFromByteArray(contentTouploadtoCloud, 0, contentTouploadtoCloud.Length);
                blob.Properties.ContentType = MimeMapping.GetMimeMapping(fileName);
                blob.SetProperties();
                if (Path.GetExtension(file) == ".html")
                {
                    pathtoReturn = blob.StorageUri.PrimaryUri.ToString();
                }
            }
            return pathtoReturn;
        }

        public bool setConversionToken(string conversionTokem, string path)
        {
            doBasics();
            string cloudPath = $"{path}/conversionStatus.txt";
            byte[] toBytes = Encoding.ASCII.GetBytes(conversionTokem);
            CloudBlockBlob blob = _blobContainer.GetBlockBlobReference(cloudPath);
            blob.UploadFromByteArray(toBytes, 0, toBytes.Length);
            blob.Properties.ContentType = "text/plain";
            blob.SetProperties();
            return true;
        }

        public void createQueue(string queueId, DocumentParserMeta documentMeta)
        {
            this.createQueue(queueId, JsonConvert.SerializeObject(documentMeta));
        }

        public void createQueue(QueueProcessMeta exportMeta)
        {
            this.createQueue(exportMeta.exportToken, JsonConvert.SerializeObject(exportMeta));
        }
        private void createQueue(string queueId, string queueMessage)
        {
            CloudQueueClient queueClient = getCloudQueueClient();
            CloudQueue queue = queueClient.GetQueueReference(queueId);
            queue.CreateIfNotExists();
            CloudQueueMessage message = new CloudQueueMessage(queueMessage);
            queue.AddMessage(message);
        }
        public void updateQueueProcessStatus(QueueProcessMeta information)
        {
            CloudQueueClient queueClient = getCloudQueueClient();
            CloudQueue queue = queueClient.GetQueueReference(information.exportToken);
            if (queue.Exists())
            {
                CloudQueueMessage message = queue.GetMessage(); //Returns null at times, so handled in code.
                var messageContent = JsonConvert.SerializeObject(information);
                if (message == null)
                {
                    return;
                }
                message.SetMessageContent(messageContent);
                queue.UpdateMessage(message, TimeSpan.FromSeconds(0.0),
                    MessageUpdateFields.Content | MessageUpdateFields.Visibility);
            }
        }


        public T getQueueProcessStatus<T>(T request) where T : QueueProcessMeta
        {
            CloudQueueClient queueClient = getCloudQueueClient();
            CloudQueue queue = queueClient.GetQueueReference(request.exportToken);
            CloudQueueMessage message = queue.PeekMessage();
            //Message will be null if the convertor is updating the same
            if (message == null)
            {
                return request;
            }
            T meta = JsonConvert.DeserializeObject<T>(message.AsString);
            return meta;

        }

        public FileResponse getConversionStatus(FileResponse request)
        {
            CloudQueueClient queueClient = getCloudQueueClient();
            CloudQueue queue = queueClient.GetQueueReference(request.conversionToken);
            CloudQueueMessage message = queue.PeekMessage();
            //Message will be null if the convertor is updating the same
            if (message == null)
            {
                return request;
            }
            DocumentParserMeta meta = JsonConvert.DeserializeObject<DocumentParserMeta>(message.AsString);
            if (meta.FileResponse.pagesConverted == meta.FileResponse.noOfPages && meta.FileResponse.conversationStatus == ConvertionStatus.COMPLETED)
            {
                using (var clientDb = new Skilltron_ClientConnection(request.clientIdentifier))
                {
                    FileOperationsContext context = FileOperationsContext.getContext(request.contextId, request.contextType, clientDb, meta.FileResponse.uploadedBy, meta.FileResponse.uploadedFor);
                    if (context == null)
                    {
                        throw new HttpResponseException(HttpStatusCode.NotAcceptable);
                    }
                    var convertedPagesInfo = context.getConvertedPages(clientDb);
                    meta.FileResponse.convertedPagesInfo = convertedPagesInfo;
                    if (meta.FileResponse.convertedPagesInfo != null)
                    {
                        foreach (var page in meta.FileResponse.convertedPagesInfo)
                        {
                            page.previewUrl = getSharedAccessUrl(page.previewUrl);
                            page.pageUrl = getSharedAccessUrl(page.pageUrl);
                        }
                    }
                }
            }

            return meta.FileResponse;
        }

        public DocumentActivityDetails movetoPermanentPath(DocumentActivityDetails pages, bool isPrivate = true)
        {
            doBasics(isPrivate);
            DocumentActivityDetails returnValue = new DocumentActivityDetails
            {
                activityId = pages.activityId,
                convertedPagesInfo = new List<ConvertedPageInfo>()
            };
            string containerName = isPrivate
                ? CustomConfigurationProvider.AppSettings("privateContainer")
                : CustomConfigurationProvider.AppSettings("publicContainer");
            string blobUrl = CustomConfigurationProvider.AppSettings("blobURL");
            var cdnUrl = CustomConfigurationProvider.AppSettings("cdnUrl");

            string blobBaseURL =
                $"{blobUrl}/{containerName}/";
            string cdbBaseURL =
                $"{cdnUrl}/{containerName}/";
            var singleUrl = getUrlWithoutQueryString(pages.convertedPagesInfo[0].pageUrl);

            foreach (var page in pages.convertedPagesInfo)
            {
                var cpInfo = new ConvertedPageInfo();
                var sourceURl = getUrlWithoutQueryString(page.pageUrl).Replace(blobBaseURL, "").Replace(cdbBaseURL, "");
                var sourceBlob = _blobContainer.GetBlockBlobReference(sourceURl);
                var targetURL = sourceURl.Replace("TempStorage", "Content");
                var targetBlob = _blobContainer.GetBlockBlobReference(targetURL);
                targetBlob.StartCopy(sourceBlob);
                cpInfo.pageUrl = targetBlob.StorageUri.PrimaryUri.ToString().Replace(blobBaseURL, "").Replace(cdbBaseURL, "");


                sourceURl = getUrlWithoutQueryString(page.previewUrl).Replace(blobBaseURL, "").Replace(cdbBaseURL, "");
                sourceBlob = _blobContainer.GetBlockBlobReference(sourceURl);
                targetURL = sourceURl.Replace("TempStorage", "Content");
                targetBlob = _blobContainer.GetBlockBlobReference(targetURL);
                targetBlob.StartCopy(sourceBlob);
                cpInfo.previewUrl = targetBlob.StorageUri.PrimaryUri.ToString().Replace(blobBaseURL, "").Replace(cdbBaseURL, "");
                cpInfo.pageSize = page.pageSize;
                cpInfo.previewSize = page.previewSize;

                returnValue.convertedPagesInfo.Add(cpInfo);
            }
            singleUrl = singleUrl.Replace(blobBaseURL, "").Replace(cdbBaseURL, "");
            singleUrl = singleUrl.Substring(0, singleUrl.LastIndexOf("/", StringComparison.Ordinal) - 1);
            var blobstoDelete = _blobContainer.ListBlobs(singleUrl, true);
            foreach (var item in blobstoDelete)
            {
                CloudBlockBlob blob = (CloudBlockBlob)item;
                blob.FetchAttributes();
                blob.Delete();
            }
            return returnValue;
        }
        public string cloneFileToPath(string sourceUrl, string destinationUrl, bool isAllFile = false, bool isPrivate = true)
        {
            doBasics(isPrivate);

            string containerName = isPrivate
                ? CustomConfigurationProvider.AppSettings("privateContainer")
                : CustomConfigurationProvider.AppSettings("publicContainer");

            string baseURL =
                  $"{CustomConfigurationProvider.AppSettings("blobURL")}/{containerName}/";
            string cdnUrl = $"{CustomConfigurationProvider.AppSettings("cdnUrl")}/{containerName}/";
            if (isAllFile)
            {
                string sourcePathUrl = sourceUrl.Substring(0, sourceUrl.LastIndexOf("/", StringComparison.Ordinal));
                string destinationPathUrl = destinationUrl.Substring(0, sourceUrl.LastIndexOf("/", StringComparison.Ordinal));
                var blobtoMove = _blobContainer.ListBlobs(sourcePathUrl, true);
                foreach (var item in blobtoMove)
                {
                    CloudBlockBlob blob = (CloudBlockBlob)item;
                    var sourceBlobUrl = blob.StorageUri.PrimaryUri.ToString().Replace(baseURL, "").Replace(cdnUrl, "");
                    var targetURL = destinationPathUrl + sourceBlobUrl.Replace(sourcePathUrl, "").Replace(cdnUrl, "");
                    var targetBlob = _blobContainer.GetBlockBlobReference(targetURL);
                    targetBlob.StartCopy(blob);
                }
                return destinationUrl;
            }
            else
            {
                sourceUrl = getUrlWithoutQueryString(sourceUrl);

                sourceUrl = sourceUrl.Replace(baseURL, "");
                var sourceBlob = _blobContainer.GetBlockBlobReference(sourceUrl);
                var targetURL = destinationUrl;
                var targetBlob = _blobContainer.GetBlockBlobReference(targetURL);
                targetBlob.StartCopy(sourceBlob);
                return targetBlob.StorageUri.PrimaryUri.ToString().Replace(baseURL, "").Replace(cdnUrl, "");
            }
        }


        public string moveFiletoPermanentPath(string sourceUrl, bool isPrivate = true)
        {
            sourceUrl = getUrlWithoutQueryString(sourceUrl);
            doBasics(isPrivate);
            string containerName = isPrivate
                ? CustomConfigurationProvider.AppSettings("privateContainer")
                : CustomConfigurationProvider.AppSettings("publicContainer");
            string baseURL =
                $"{CustomConfigurationProvider.AppSettings("blobURL")}/{containerName}/";
            string cdnUrl = $"{CustomConfigurationProvider.AppSettings("cdnUrl")}/{containerName}/";
            sourceUrl = sourceUrl.Replace(baseURL, "").Replace(cdnUrl, "");
            var sourceBlob = _blobContainer.GetBlockBlobReference(sourceUrl);
            var targetURL = sourceUrl.Replace("TempStorage", "Content");
            var targetBlob = _blobContainer.GetBlockBlobReference(targetURL);
            targetBlob.StartCopy(sourceBlob);
            sourceBlob.Delete();
            return targetBlob.StorageUri.PrimaryUri.ToString().Replace(baseURL, "");
        }

        public void moveFilestoDeletedStorage(string url, bool allFiles)
        {
            try
            {
                url = getUrlWithoutQueryString(url);
                doBasics();
                string baseURL =
                    $"{CustomConfigurationProvider.AppSettings("blobURL")}/{CustomConfigurationProvider.AppSettings("privateContainer")}/";
                string cdnUrl = $"{CustomConfigurationProvider.AppSettings("cdnUrl")}/{CustomConfigurationProvider.AppSettings("privateContainer")}/";

                string sourceUrl = url.Replace(baseURL, "").Replace(cdnUrl, "");
                if (!allFiles)
                {
                    var sourceBlob = _blobContainer.GetBlockBlobReference(sourceUrl);
                    bool isFileExists;
                    try
                    {
                        sourceBlob.FetchAttributes();
                        isFileExists = true;
                    }
                    catch (Exception)
                    {
                        isFileExists = false;
                    }
                    if (isFileExists)
                    {
                        var targetURL = $"DeletedFiles/{sourceUrl}";
                        var targetBlob = _blobContainer.GetBlockBlobReference(targetURL);
                        targetBlob.StartCopy(sourceBlob);
                        sourceBlob.Delete();
                    }
                }
                else
                {
                    string sourcePathUrl = sourceUrl.Substring(0, sourceUrl.LastIndexOf("/", StringComparison.Ordinal) - 1);
                    var blobltoMove = _blobContainer.ListBlobs(sourcePathUrl, true);
                    foreach (var item in blobltoMove)
                    {
                        CloudBlockBlob blob = (CloudBlockBlob)item;
                        var sourceBlobUrl = blob.StorageUri.PrimaryUri.ToString().Replace(baseURL, "").Replace(cdnUrl, "");
                        var targetURL = $"DeletedFiles/{sourceBlobUrl}";
                        var targetBlob = _blobContainer.GetBlockBlobReference(targetURL);
                        targetBlob.StartCopy(blob);
                        blob.Delete();
                    }
                }
            }
            catch (Exception ex)
            {
                LogHelper.logError("Error while deleting file", ex);
            }
        }

        public long getCumulativeSizeOfFiles(List<string> urls)
        {
            long cumulativeSize = 0;

            foreach (var url in urls)
            {
                cumulativeSize += getBlobSize(url);
            }
            return cumulativeSize;
        }

        public long getBlobSize(string url, bool isPrivate = true)
        {
            doBasics(isPrivate);
            string containerName = isPrivate
                ? CustomConfigurationProvider.AppSettings("privateContainer")
                : CustomConfigurationProvider.AppSettings("publicContainer");
            string baseUrl =
                $"{CustomConfigurationProvider.AppSettings("blobURL")}/{containerName}/";
            string cdnUrl = $"{CustomConfigurationProvider.AppSettings("cdnUrl")}/{containerName}/";
            string urltoCheck = getUrlWithoutQueryString(url);
            urltoCheck = urltoCheck.Replace(baseUrl, "").Replace(cdnUrl, "");
            var blobtoCheck = _blobContainer.GetBlobReference(urltoCheck);
            if (this.checkBlobExistance(blobtoCheck))
            {
                return blobtoCheck.Properties.Length; //Returns size in Bytes
            }
            return 0;
        }

        public
            void deleteFilesFromBlobPath(string url, bool deleteAllFiles = true, bool isPrivate = true)
        {
            url = getUrlWithoutQueryString(url);
            doBasics(isPrivate);
            string containerName = isPrivate
                ? CustomConfigurationProvider.AppSettings("privateContainer")
                : CustomConfigurationProvider.AppSettings("publicContainer");
            string baseURL =
                            $"{CustomConfigurationProvider.AppSettings("blobURL")}/{containerName}/";
            string cdnUrl = $"{CustomConfigurationProvider.AppSettings("cdnUrl")}/{containerName}/";
            url = url.Replace(baseURL, "").Replace(cdnUrl, "");

            if (deleteAllFiles)
            {
                url = url.Substring(0, url.LastIndexOf("/", StringComparison.Ordinal) - 1);
                var blobstoDelete = _blobContainer.ListBlobs(url, true);
                foreach (var item in blobstoDelete)
                {
                    CloudBlockBlob blob = (CloudBlockBlob)item;
                    if (this.checkBlobExistance(blob))
                    {
                        blob.Delete();
                    }
                }
            }
            else
            {
                var blobtoDelete = _blobContainer.GetBlobReference(url);
                if (this.checkBlobExistance(blobtoDelete))
                {
                    blobtoDelete.Delete();
                }
            }
        }

        private bool checkBlobExistance(CloudBlob blob)
        {
            var isBlobFound = false;
            try
            {
                blob.FetchAttributes();
                isBlobFound = true;
            }
            catch (Exception)
            {
                //do nothing
            }
            return isBlobFound;
        }

        public void deleteQueue(string queueId)
        {
            doBasics();
            CloudQueueClient queueClient = getCloudQueueClient();
            CloudQueue queue = queueClient.GetQueueReference(queueId);
            queue.Delete();
        }

        private Stream getFileFromVideosServiceAsStream(string url, string dbPointer)
        {
            var videoFile = getVideoFromVideoService(url, dbPointer, 60 * 60, true);
            return getFileFromUrlAsStream(videoFile.videoUrl);
        }

        public Stream getFileFromUrlAsStream(string url)
        {
            using (var client = new WebClient())
            {
                var content = client.DownloadData(url);
                return new MemoryStream(content);
            }
        }

        public Stream getFileAsStream(string url, string dbPointer, bool isPrivate = true)
        {
            if (AppHelpers.isVideoServiceAsset(url))
            {
                return getFileFromVideosServiceAsStream(url, dbPointer);
            }
            doBasics(isPrivate);
            var container = isPrivate
                ? CustomConfigurationProvider.AppSettings("privateContainer")
                : CustomConfigurationProvider.AppSettings("publicContainer");

            string relativePath = url.Replace($"{CustomConfigurationProvider.AppSettings("blobURL")}/", "").Replace($"{CustomConfigurationProvider.AppSettings("cdnUrl")}/", "");
            relativePath = relativePath.Replace($"{container}/", "");
            var blobtoDownload = _blobContainer.GetBlobReference(relativePath);
            Stream ms = new MemoryStream();
            if (blobtoDownload.Exists())
            {
                blobtoDownload.DownloadToStream(ms);
                ms.Seek(0, SeekOrigin.Begin);
                byte[] fileBytes = getByteArray(ms);
                var isCompressed = isCompressedFile(blobtoDownload);

                if (isCompressed)
                {
                    fileBytes = GetDecompressedArray(fileBytes);
                }

                Stream stream = new MemoryStream(fileBytes);
                return stream;
            }
            return ms;
        }

        public static bool isCompressedFile(CloudBlob blob)
        {
            if (blob != null)
            {
                if (blob.Properties.ContentEncoding != null)
                {
                    if (blob.Properties.ContentEncoding.Equals("gzip", StringComparison.InvariantCultureIgnoreCase))
                    {
                        return true;
                    }
                }
            }
            return false;
        }

        public string getSharedAccessUrl(string url)
        {

            if (IsNullOrEmpty(url)) //|| url.StartsWith("http", StringComparison.InvariantCultureIgnoreCase)
            {
                return url;
            }
            bool isPrivate = url.IndexOf(CustomConfigurationProvider.AppSettings("publicContainer"), StringComparison.InvariantCultureIgnoreCase) == -1;
            doBasics(isPrivate);

            //NOTE: This is temporarily increased from 20 to 60 to handle expiry for content in non loaded flashcard pages
            //This has to be reverted back to 20 once the fix is made in flashcard
            int timeSpan = 60;

            if (url.IndexOf(".mp4", StringComparison.InvariantCultureIgnoreCase) != -1 || url.IndexOf(".webm", StringComparison.InvariantCultureIgnoreCase) != -1)
            {
                timeSpan = 180;
            }
            var readPolicy = new SharedAccessBlobPolicy()
            {
                Permissions = SharedAccessBlobPermissions.Read,
                SharedAccessExpiryTime = DateTime.UtcNow + TimeSpan.FromMinutes(timeSpan)

            };
            string containerName = CustomConfigurationProvider.AppSettings("privateContainer");
            if (!isPrivate)
            {
                containerName = CustomConfigurationProvider.AppSettings("publicContainer");
            }
            string baseUrl = CustomConfigurationProvider.AppSettings("blobURL");
            string cdnUrl = CustomConfigurationProvider.AppSettings("cdnUrl");
            string relativePath = url.Replace(
              $"{baseUrl}/{containerName}/", "").Replace(
              $"{cdnUrl}/{containerName}/", "");
            var requestedBlob = _blobContainer.GetBlobReference(relativePath);
            string returnUrl = requestedBlob.Uri.AbsoluteUri;
            if (isPrivate)
            {
                returnUrl = $"{requestedBlob.Uri}{requestedBlob.GetSharedAccessSignature(readPolicy)}";
            }
            if (!string.IsNullOrEmpty(cdnUrl))
            {
                returnUrl = returnUrl.Replace(baseUrl, cdnUrl);
            }
            return returnUrl;

            /*
            var containerPermissions = _blobContainer.GetPermissions();
            containerPermissions.SharedAccessPolicies.Add("something", readPolicy);
            _blobContainer.SetPermissions(containerPermissions);
            string accessToken = _blobContainer.GetSharedAccessSignature()
            return  _blobContainer.GetSharedAccessSignature(null, "something");*/

        }

        public string getAbsoluteUrl(string fileUrl, bool isPrivate)
        {
            if (string.IsNullOrEmpty(fileUrl) || fileUrl.StartsWith("http", StringComparison.InvariantCultureIgnoreCase))
            {
                return fileUrl;
            }
            if (!isPrivate)
            {
                var baseUrl = CustomConfigurationProvider.AppSettings("blobURL");
                var cdnUrl = CustomConfigurationProvider.AppSettings("cdnUrl");
                if (!string.IsNullOrEmpty(cdnUrl))
                {
                    baseUrl = cdnUrl;
                }
                return
                    $"{baseUrl}/{CustomConfigurationProvider.AppSettings("publicContainer")}/{fileUrl}";
            }
            return "";
        }

        public string getRelativeUrl(string fileUrl, bool isPrivate)
        {
            if (IsNullOrEmpty(fileUrl))
            {
                return fileUrl;
            }
            string blobUrl = CustomConfigurationProvider.AppSettings("blobURL");
            var cdnUrl = CustomConfigurationProvider.AppSettings("cdnUrl");
            var baseUrl = !isPrivate ? $"{blobUrl}/{CustomConfigurationProvider.AppSettings("publicContainer")}/" : $"{blobUrl}/{CustomConfigurationProvider.AppSettings("privateContainer")}/";
            cdnUrl = !isPrivate ? $"{cdnUrl}/{CustomConfigurationProvider.AppSettings("publicContainer")}/" : $"{cdnUrl}/{CustomConfigurationProvider.AppSettings("privateContainer")}/";

            return fileUrl.Replace(baseUrl, "").Replace(cdnUrl, "");
        }


        public bool removeSharedAccess(string identifier)
        {
            doBasics();
            var containerPermissions = _blobContainer.GetPermissions();
            containerPermissions.SharedAccessPolicies.Remove(identifier);
            _blobContainer.SetPermissions(containerPermissions);
            return true;
        }

        #region utils
        private void doBasics(bool isPrivate = true)
        {
            if (_cloudBlobClient == null)
            {
                _cloudBlobClient = getCloudBlobClient();

            }
            _blobContainer = _cloudBlobClient.GetContainerReference(isPrivate ? CustomConfigurationProvider.AppSettings("privateContainer") : CustomConfigurationProvider.AppSettings("publicContainer"));
        }

        private CloudQueueClient getCloudQueueClient()
        {
            CloudStorageAccount storageAccount = CloudStorageAccount.Parse(CustomConfigurationProvider.AppSettings("StorageConnectionString"));
            return storageAccount.CreateCloudQueueClient();
        }

        private CloudBlobClient getCloudBlobClient()
        {
            CloudStorageAccount storageAccount = CloudStorageAccount.Parse(CustomConfigurationProvider.AppSettings("StorageConnectionString"));
            return storageAccount.CreateCloudBlobClient();
        }
        private byte[] getByteArray(Stream input)
        {
            byte[] buffer = new byte[16 * 1024];
            using (MemoryStream ms = new MemoryStream())
            {
                int read;
                while ((read = input.Read(buffer, 0, buffer.Length)) > 0)
                {
                    ms.Write(buffer, 0, read);
                }
                return ms.ToArray();
            }
        }

        private byte[] ReadFully(Stream input)
        {
            byte[] buffer = new byte[16 * 1024];
            using (MemoryStream ms = new MemoryStream())
            {
                int read;
                while ((read = input.Read(buffer, 0, buffer.Length)) > 0)
                {
                    ms.Write(buffer, 0, read);
                }
                return ms.ToArray();
            }
        }
        private bool isCompressable(string fileName)
        {
            string[] unsupportedMimeTypes = { "video/mp4", "video/webm", "video/quicktime", "application/octet-stream", "audio/mpeg", "application/json" };
            string mimeType = MimeMapping.GetMimeMapping(fileName);
            return Array.IndexOf(unsupportedMimeTypes, mimeType) == -1;
        }
        public byte[] GetCompressedArray(byte[] bytes)
        {
            using (MemoryStream comp = new MemoryStream())
            {
                using (GZipStream gzip = new GZipStream(comp, CompressionLevel.Optimal))
                {
                    gzip.Write(bytes, 0, bytes.Length);
                }
                bytes = comp.ToArray();
            }
            return bytes;
        }
        public byte[] GetDecompressedArray(byte[] data)
        {
            using (var compressedStream = new MemoryStream(data))
            using (var zipStream = new GZipStream(compressedStream, CompressionMode.Decompress))
            using (var resultStream = new MemoryStream())
            {
                zipStream.CopyTo(resultStream);
                return resultStream.ToArray();
            }
        }
        private string getUrlWithoutQueryString(string url)
        {
            if (url.IndexOf("https://", StringComparison.Ordinal) == -1)
            {
                return url;
            }
            Uri parsedUri = new Uri(url);
            return HttpUtility.UrlDecode(parsedUri.GetLeftPart(UriPartial.Path));
        }

        public bool getBlobExist(string url, bool isPrivate = true)
        {
            url = getUrlWithoutQueryString(url);
            doBasics(isPrivate);
            string containerName = isPrivate
            ? CustomConfigurationProvider.AppSettings("privateContainer")
            : CustomConfigurationProvider.AppSettings("publicContainer");
            string baseURL =
                $"{CustomConfigurationProvider.AppSettings("blobURL")}/{containerName}/";
            string cdnUrl = $"{CustomConfigurationProvider.AppSettings("cdnUrl")}/{containerName}/";
            string sourceUrl = url.Replace(baseURL, "").Replace(cdnUrl, "");
            bool isFileExists;
            var sourceBlob = _blobContainer.GetBlockBlobReference(sourceUrl);
            try
            {
                sourceBlob.FetchAttributes();
                isFileExists = true;
            }
            catch (Exception)
            {
                isFileExists = false;
            }
            return isFileExists;
        }


        public string prepareInteractiveFiles(string originalFileUrl, string pageUrl)
        {

            var authRepo = new AuthRepository();
            var currentSessionIdentifier = authRepo.getCurrentSessionIdentifier(HttpContext.Current);

            var dateFolderName = DateTime.Today.ToString("yyyy-MM-dd");
            string url =
                $"{CustomConfigurationProvider.AppSettings("blobURL")}/{CustomConfigurationProvider.AppSettings("publicContainer")}/interactiveTemp/{dateFolderName}/{currentSessionIdentifier}/";


            var tempPath = Path.GetTempPath();
            var directoryPath = Path.GetDirectoryName(originalFileUrl);
            var basePath = Path.Combine(tempPath, "interactiveTemp");
            var folderPath = Path.Combine(basePath, dateFolderName, currentSessionIdentifier, directoryPath);

            if (this.getBlobExist(url + $"{pageUrl}".Replace("\\", "/"), isPrivate: false))
            {
                return url;
            }
            if (Directory.Exists(folderPath))
            {
                Directory.Delete(folderPath, true);
            }
            Directory.CreateDirectory(folderPath);
            var fileStream = new ZipArchive(this.getFileAsStream(originalFileUrl, ""));
            fileStream.ExtractToDirectory(folderPath);
            var downloadFileName = originalFileUrl.Split('/').Last();
            var scromZipFile = originalFileUrl.Replace(downloadFileName, "learnTron_scrom.zip");
            if (this.getBlobExist(scromZipFile))
            {
                var scromFileStream = new ZipArchive(this.getFileAsStream(scromZipFile, ""));
                scromFileStream.ExtractToDirectory(folderPath);
                // ScromPlayer
                var scromPlayerFile = Directory.GetFiles(folderPath, "*.js", SearchOption.TopDirectoryOnly)
                    .FirstOrDefault(file => file.IndexOf("ScromPlayer.js", StringComparison.Ordinal) != -1);
                if (!string.IsNullOrEmpty(scromPlayerFile))
                {
                    string fileContent = File.ReadAllText(scromPlayerFile);
                    fileContent = fileContent.Replace("<enterFileName>", url);
                    fileContent = fileContent.Replace("/TempStorage/", "/Content/");
                    File.WriteAllText(scromPlayerFile, fileContent);
                }
            }
            var files = Directory.GetFiles(folderPath, "*.*", SearchOption.AllDirectories);

            foreach (var file in files)
            {
                FileStream fs = File.OpenRead(file);
                string fileName = Path.GetFileName(file);
                this.saveFile(file.Replace(basePath, "interactiveTemp").Replace("\\", "/"), fs,
                    MimeMapping.GetMimeMapping(fileName), false);

            }

            Timer deleteTimer = new Timer(_ => DeleteInteractiveFiles(url + $"{pageUrl}".Replace("\\", "/")), null,
                TimeSpan.FromMinutes(20), // Delay by 20mins
                TimeSpan.FromMilliseconds(-1)); // Never repeat

            return url;
        }

        public void uploadtoMediaServices(DocumentParserClient client, MediaInfo mediaInfo)
        {
            client.uploadToMediaServices(mediaInfo);
        }

        public VideoFileInfo getVideoFromVideoService(string videoIdentifier, string dbPointer, int expiryDuration = 15 * 60, bool original = false, bool secure = false)
        {
            var videoId = AppHelpers.getVideoIdFromVideoAssetId(videoIdentifier);
            string videserviceUrl = AppHelpers.getExternalConfigUrl(ExternalConfigs.VIDEOSERVICEAPIURL, dbPointer);
            if (videoIdentifier.StartsWith("bs:vid", StringComparison.InvariantCultureIgnoreCase))
            {
                videserviceUrl = AppHelpers.getExternalConfigUrl(ExternalConfigs.REGIONALVIDEOSERVICEURL, dbPointer);
            }
            var webClient = new WebClient
            {
                Headers =
                {
                    ["Content-type"] = "application/json",
                    ["x-api-key"] = AppHelpers.getExternalConfigUrl(ExternalConfigs.VIDEOSERVICEAPIKEY,dbPointer)
                },
                Encoding = Encoding.UTF8
            };

            webClient.QueryString.Add("urlExpiryInSec", expiryDuration.ToString());
            webClient.QueryString.Add("secure", secure.ToString());
            if (original)
            {
                webClient.QueryString.Add("original", original.ToString());
            }
            string response = webClient.DownloadString($"{videserviceUrl}videos/{videoId}");
            var videoFile = JsonConvert.DeserializeObject<VideoFileInfo>(response);

            return videoFile;
        }

        private List<string> getVideoUrlFromVideoService(string videoIdentifier, string dbPointer, bool secure = false)
        {
            var urls = new List<string>();
            var videoFile = getVideoFromVideoService(videoIdentifier, dbPointer, secure: secure);
            urls.Add(videoFile.videoUrl);
            urls.Add(videoFile.thumbnail);

            return urls;
        }

        public List<string> getMediaServiceUrl(string url, MediaServicesConfiguration mediaServiceConfig, string dbPointer, bool secure = false)
        {
            List<string> mediaUrls = new List<string>();
            if (!url.StartsWith("nb:cid", StringComparison.InvariantCultureIgnoreCase)
                && !AppHelpers.isVideoServiceAsset(url))
            {
                mediaUrls.Add(getSharedAccessUrl(url));
                mediaUrls.Add("");
                return mediaUrls;
            }
            if (AppHelpers.isVideoServiceAsset(url))
            {
                return getVideoUrlFromVideoService(url, dbPointer, secure);
            }
            var tokenCredentials = new AzureAdTokenCredentials("subbuvlearntron.onmicrosoft.com",
                new AzureAdClientSymmetricKey(mediaServiceConfig.MediaservicesAppId, mediaServiceConfig.MediaservicesAppKey),
                AzureEnvironments.AzureCloudEnvironment);
            var tokenProvider = new AzureAdTokenProvider(tokenCredentials);
            CloudMediaContext _context = new CloudMediaContext(new Uri(mediaServiceConfig.MediaservicesRestUrl), tokenProvider);
            IAsset _asset = (from asset in _context.Assets
                             where asset.Id == url
                             select asset).FirstOrDefault();
            if (_asset == null)
            {
                mediaUrls.Add(getSharedAccessUrl(url));
                mediaUrls.Add("");
                return mediaUrls;
            }
            var myLocator = _context.Locators.GetOrCreate(LocatorType.OnDemandOrigin, _asset, AccessPermissions.Read,
                TimeSpan.FromDays(30));
            Uri hlsurl = myLocator.GetHlsUri(); // This will always create a new url if the existing locator url is expired.
            string urltoReturn = hlsurl + ".m3u8";
            var template = new UriTemplate("{contentAccessComponent}/");
            var streamingEndpoint = _context.StreamingEndpoints
                            .AsEnumerable()
                            .Where(x => x.State == StreamingEndpointState.Running)
                            .Select(x => new Uri("https://" + x.HostName))
                            .First();

            var nonStreamingEndpoinntCollection = _context.StreamingEndpoints
                .AsEnumerable()
                .Where(x => x.State == StreamingEndpointState.Stopped)
                .Select(x => new Uri("http://" + x.HostName)).ToList();
            if (nonStreamingEndpoinntCollection.Any())
            {
                var nonStreamingEndPoint = nonStreamingEndpoinntCollection.First();
                urltoReturn = urltoReturn.Replace(nonStreamingEndPoint.AbsoluteUri, streamingEndpoint.AbsoluteUri);
            }
            else
            {
                urltoReturn = urltoReturn.Replace("http://", "https://");
            }
            mediaUrls.Add(urltoReturn);
            var jpgAsset = _asset.AssetFiles.ToList().FirstOrDefault(f => f.Name.Contains(".jpg"));
            if (jpgAsset != null)
            {
                string hlsUrlstring = hlsurl.ToString();
                hlsUrlstring = hlsUrlstring.Substring(0,
                    hlsUrlstring.LastIndexOf(".ism", StringComparison.InvariantCultureIgnoreCase));

                string jpgurl = hlsUrlstring.Substring(0, hlsUrlstring.LastIndexOf("/")) + "/" + jpgAsset.Name;

                if (nonStreamingEndpoinntCollection.Any())
                {
                    var nonStreamingEndPoint = nonStreamingEndpoinntCollection.First();
                    jpgurl = jpgurl.Replace(nonStreamingEndPoint.AbsoluteUri, streamingEndpoint.AbsoluteUri);
                }
                else
                {
                    jpgurl = jpgurl.Replace("http://", "https://");
                }
                /*var accessPolicy = _context.AccessPolicies.Create(_asset.Name, TimeSpan.FromDays(30),
                    AccessPermissions.Read | AccessPermissions.List);
                var locator = _context.Locators.CreateLocator(LocatorType.OnDemandOrigin, _asset, accessPolicy);

                Uri jpegUri = new Uri(locator.Path + jpgAsset.Name);
                string jpgUrl = jpegUri.ToString();
                if (nonStreamingEndpoinntCollection.Any())
                {
                    var nonStreamingEndPoint = nonStreamingEndpoinntCollection.First();
                    jpgUrl = jpegUri.ToString()
                        .Replace(nonStreamingEndPoint.AbsoluteUri, streamingEndpoint.AbsoluteUri);
                }
                mediaUrls.Add(jpgUrl);*/
                mediaUrls.Add(jpgurl);
            }
            else
            {
                mediaUrls.Add("");
            }
            return mediaUrls;
        }

        public void deleteAssetFromVideoService(string videoIdentifier, string dbPointer)
        {
            var videoId = AppHelpers.getVideoIdFromVideoAssetId(videoIdentifier);
            var videserviceUrl = AppHelpers.getExternalConfigUrl(ExternalConfigs.VIDEOSERVICEAPIURL, dbPointer);
            if (videoIdentifier.StartsWith("bs:vid", StringComparison.InvariantCultureIgnoreCase))
            {
                videserviceUrl = AppHelpers.getExternalConfigUrl(ExternalConfigs.REGIONALVIDEOSERVICEURL, dbPointer);
            }
            var request = WebRequest.Create($"{videserviceUrl}videos/{videoId}");
            var apiKey = AppHelpers.getExternalConfigUrl(ExternalConfigs.VIDEOSERVICEAPIKEY, dbPointer);
            request.Method = "DELETE";
            request.Headers.Add("x-api-key", apiKey);
            var response = (HttpWebResponse)request.GetResponse();
        }

        public void deleteAssetFromMediaServices(string assetId)
        {
            var tokenCredentials = new AzureAdTokenCredentials("subbuvlearntron.onmicrosoft.com",
                new AzureAdClientSymmetricKey(CustomConfigurationProvider.AppSettings("mediaservicesAppId"), CustomConfigurationProvider.AppSettings("mediaservicesAppKey")),
                AzureEnvironments.AzureCloudEnvironment);
            var tokenProvider = new AzureAdTokenProvider(tokenCredentials);
            CloudMediaContext _context = new CloudMediaContext(new Uri(CustomConfigurationProvider.AppSettings("mediaservicesRestUrl")), tokenProvider);
            IAsset asset = (from assets in _context.Assets
                            where assets.Id == assetId
                            select assets).FirstOrDefault();
            if (asset == null)
            {
                return;
            }
            foreach (var parentasset in asset.ParentAssets)
            {
                parentasset.Delete();
            }
            asset.Delete();
        }

        private void DeleteInteractiveFiles(string path)
        {
            this.deleteFilesFromBlobPath(path, deleteAllFiles: true, isPrivate: false);
        }

        public string getScromPlayerUrl(string pathUrl)
        {
            string baseUrl = CustomConfigurationProvider.AppSettings("blobURL");
            string cdnUrl = CustomConfigurationProvider.AppSettings("cdnUrl");
            if (!string.IsNullOrEmpty(cdnUrl))
            {
                baseUrl = cdnUrl;
            }
            if (pathUrl.IndexOf("imsmanifest.xml", StringComparison.Ordinal) != -1)
            {
                return $"{baseUrl}/{CustomConfigurationProvider.AppSettings("publicContainer")}/ScromPlayer/player.html?cp=" + pathUrl.Replace("imsmanifest.xml", "");
            }
            else if (pathUrl.IndexOf("animatedpptmanifest.json", StringComparison.InvariantCultureIgnoreCase) != -1)
            {
                return $"{baseUrl}/{CustomConfigurationProvider.AppSettings("publicContainer")}/AnimatedPPTPlayer/player.html?cp="
                    + Regex.Replace(pathUrl, "animatedpptmanifest.json", "", RegexOptions.IgnoreCase);
            }
            else if (pathUrl.IndexOf("HTML5ConverterManifest.json", StringComparison.InvariantCultureIgnoreCase) != -1)
            {
                return $"{baseUrl}/{CustomConfigurationProvider.AppSettings("publicContainer")}/HTML5ConverterPPTPlayer/player.html?cp="
                    + Regex.Replace(pathUrl, "HTML5ConverterManifest.json", "", RegexOptions.IgnoreCase);
            }
            else
            {
                return pathUrl;
            }
        }


        public VideoFileInfo cloneVideo(string videoIdentifier, string dbPointer)
        {
            var videoId = AppHelpers.getVideoIdFromVideoAssetId(videoIdentifier);
            var webClient = new WebClient
            {
                Headers =
                {
                    ["Content-type"] = "application/json",
                    ["x-api-key"] = AppHelpers.getExternalConfigUrl(ExternalConfigs.VIDEOSERVICEAPIKEY, dbPointer)
                },
                Encoding = Encoding.UTF8
            };

            string response = webClient.DownloadString($"{AppHelpers.getExternalConfigUrl(ExternalConfigs.VIDEOSERVICEAPIURL, dbPointer)}videos/{videoId}/clone");
            var videoFile = JsonConvert.DeserializeObject<VideoFileInfo>(response);

            return videoFile;
        }
        public LRSConfigurations getxAPIURl(string pathUrl, MinimalisticUser user, int activityId)
        {
            LRSConfigurations config = new LRSConfigurations();
            Stream ms = getFileAsStream(pathUrl, "", false);
            string launchUrl = "";
            string languageCode = "";
            using (var xmlreader = XmlReader.Create(new StreamReader(ms)))
            {
                while (xmlreader.Read())
                {
                    if (xmlreader.NodeType != XmlNodeType.Element)
                        continue;
                    if (xmlreader.Name.ToLower() == "activity")
                    {
                        config.activityId = xmlreader.GetAttribute("id");
                    }
                    if (xmlreader.Name.ToLower() == "launch")
                    {
                        languageCode = xmlreader.GetAttribute("lang");

                        launchUrl = xmlreader.ReadString();
                        if (launchUrl.IndexOf("https:", StringComparison.InvariantCultureIgnoreCase) == -1)
                        {
                            launchUrl = pathUrl.Replace("tincan.xml", launchUrl);
                        }
                    }
                }
            }
            Regex reg = new Regex("[*'\",$&#^@ ]"); // email safe replacing special characters
            var emailSafeUserName = reg.Replace(user.UserName, "_");
            var accountName = $"{emailSafeUserName}_{user.UserId}_{user.dbPointer}_{activityId}";
            var lrsuserObject = new LRSUserObject
            {
                name = new List<string> { $"{user.FirstName} {user.LastName}" },
                mbox = new List<string> { $"mailto:{accountName}@disprz.com" },
                objectType = "Agent",
                account = new List<LRSAccount>
                {
                    new LRSAccount
                    {
                        accountName = $"{accountName}",
                        accountServiceHomePage = CustomConfigurationProvider.AppSettings("lrsUserHomePage")
                    }
                }
            };
            string urlParamsAppender = "&";
            if (launchUrl.IndexOf("?") == -1)
            {
                urlParamsAppender = "?";
            }
            string endPoint = CustomConfigurationProvider.AppSettings("lrsEndPoint");

            if (config.activityId.IndexOf("knolskape", StringComparison.InvariantCultureIgnoreCase) != -1)
            {
                endPoint = endPoint.Replace("https://lrs.disprz.com/", "http://learninglocker.disprz.com/");
            }
            var urlParams =
                $"{urlParamsAppender}endpoint={AppHelpers.encodeUrlComponent(endPoint)}&auth={AppHelpers.encodeUrlComponent(CustomConfigurationProvider.AppSettings("lrsAuth"))}&actor={AppHelpers.encodeUrlComponent(JsonConvert.SerializeObject(lrsuserObject))}&registration={Guid.NewGuid().ToString()}&activity_id={AppHelpers.encodeUrlComponent(config.activityId)}&lang={AppHelpers.encodeUrlComponent(languageCode)}&content_endpoint={AppHelpers.encodeUrlComponent(CustomConfigurationProvider.AppSettings("lrsContentEndPoint"))}";

            config.activityUrl = $"{launchUrl}{urlParams}";
            return config;
        }

        /// <inheritdoc/>
        public Stream GenerateStream(string stringValue)
        {
            MemoryStream stream = new MemoryStream();
            StreamWriter writer = new StreamWriter(stream);
            writer.Write(stringValue);
            writer.Flush();
            stream.Position = 0;
            return stream;
        }

        #endregion

        #region VideoSerivce

        public VideoFileInfo uploadBlobVideoToVideoService(string videoBlobUrl, string dbPointer, bool isPrivate = true)
        {
            try
            {
                doBasics(isPrivate);
                CloudBlockBlob blob = _blobContainer.GetBlockBlobReference(videoBlobUrl);
                int partSize = 5 * 1024 * 1024; //5MB split
                var fileName = Path.GetFileName(videoBlobUrl);
                var partIndex = 1;
                //get upload token
                var uploadMeta = VideoServiceHelper.GetTokenForVideoUpload(fileName, dbPointer);

                //get video chunks from blob and upload it to video service
                blob.FetchAttributes();
                var contentLength = blob.Properties.Length;
                long startPos = 0;
                do
                {
                    long blockSize = Math.Min(partSize, contentLength);
                    byte[] blobContents = new byte[blockSize];
                    using (MemoryStream ms = new MemoryStream())
                    {
                        blob.DownloadRangeToStream(ms, startPos, blockSize);
                        ms.Position = 0;
                        ms.Read(blobContents, 0, blobContents.Length);
                    }
                    var response = VideoServiceHelper.UploadVideoPart(uploadMeta.uploadToken, fileName, partIndex, blobContents, dbPointer);
                    if (!response.IsSuccessStatusCode)
                    {
                        throw new Exception(response.Content.ReadAsStringAsync().Result);
                    }
                    partIndex++;
                    startPos += blockSize;
                    contentLength -= blockSize;

                } while (contentLength > 0);

                //return VideoServiceHelper.CompleteFileUpload(uploadMeta.uploadToken, dbPointer);
                return new VideoFileInfo();
            }
            catch (Exception ex)
            {
                LogHelper.logError("Error while uploading video from azure blob to video service", ex, new
                {
                    videoBlobUrl
                });
                return null;
            }
        }

        #endregion
    }


}