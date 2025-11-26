using System;
using System.Collections.Generic;
using System.Configuration;
using System.IO;
using System.Linq;
using System.Net;
using System.Threading;
using System.Web;
using System.Web.Helpers;
using System.Web.Http;
using Newtonsoft.Json;
using WebApiService.DbModels;
using WebApiService.DTOs;
using WebApiService.DTOs.Common;
using static System.String;
using WebApiService.AppClasses.Authentication;
using System.IO.Compression;
using DocumentManagerService.Classes.Model;
using WebApiService.Models.UserSession;
using WebApiService.DTOs.Corporate;
using DisprzLibrary.NetFramework.CustomConfigurationProvider;
using MediaServicesConfiguration = DisprzCommonLibrary.Models.MediaServicesConfiguration;
using DisprzCommonLibrary.Models.Enums;

namespace WebApiService.AppClasses.Helpers
{
    public class OnPremiseHelper : IIoHelper
    {
        public string saveFile(string fileName, Stream fileContent, string contentType, bool isPrivate)
        {
            //;
            string directoryPath = getBasePath(isPrivate);
            if (!Directory.Exists(directoryPath))
            {
                Directory.CreateDirectory(directoryPath);
            }
            fileName = fileName;
            string[] subdirectories = fileName.Split('/');
            string absPath = directoryPath;
            var dLen = subdirectories.Length - 1;
            for (var d = 0; d < dLen; d++)
            {
                absPath = Path.Combine(absPath, subdirectories[d]);
                if (!Directory.Exists(absPath))
                {
                    Directory.CreateDirectory(absPath);
                }
            }

            string absolutePath = Path.Combine(directoryPath, fileName.Replace(@"/", @"\"));

            using (FileStream fileStream = File.Create(absolutePath, (int)fileContent.Length))
            {
                // Initialize the bytes array with the stream length and then fill it with data
                byte[] bytesInStream = new byte[fileContent.Length];
                fileContent.Read(bytesInStream, 0, bytesInStream.Length);
                // Use write method to write to the file specified above
                fileStream.Write(bytesInStream, 0, bytesInStream.Length);
            }
            return fileName;
        }

        public string[] getContentFolderPath(string subFolder, bool withGuid, string clientShortName, bool isTempFolder)
        {
            string baseFolder = isTempFolder ? "TempStorage" : "Content";
            string contentFolder = $"{baseFolder}/{clientShortName}/files" + (IsNullOrEmpty(subFolder) ? "" : "/" + subFolder);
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
            throw new NotImplementedException();
        }

        public bool setConversionToken(string conversionTokem, string path)
        {
            return true;
        }

        public void createQueue(string queueid, DocumentParserMeta documentMeta)
        {
            this.createQueue(queueid, JsonConvert.SerializeObject(documentMeta));
        }
        public void createQueue(QueueProcessMeta processMeta)
        {
            this.createQueue(processMeta.exportToken, JsonConvert.SerializeObject(processMeta));
        }

        private void createQueue(string queueId, string queueMessage)
        {
            string directoryPath = getBasePath();
            var folderPath = $"{directoryPath}/Content/Queue/";
            var fileName = $"{queueId}.txt";
            if (!Directory.Exists(folderPath))
            {
                Directory.CreateDirectory(folderPath);
            }
            File.WriteAllText(folderPath + fileName, queueMessage);
        }
        public FileResponse getConversionStatus(FileResponse request)
        {
            var message = getMessageDetails(request.conversionToken);
            if (message == null)
            {
                return request;
            }
            DocumentParserMeta meta = JsonConvert.DeserializeObject<DocumentParserMeta>(message);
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
        public void updateQueueProcessStatus(QueueProcessMeta information)
        {
            var basePath = $"{getBasePath()}\\Content\\Queue";
            var filePath = $"{basePath}\\{information.exportToken}.txt";
            if (File.Exists(filePath))
            {
                var messageContent = JsonConvert.SerializeObject(information);
                waitTillFileCanAccess(filePath);
                File.WriteAllText(filePath, messageContent);
            }
        }
        public T getQueueProcessStatus<T>(T request) where T : QueueProcessMeta
        {
            var message = getMessageDetails(request.exportToken);
            if (message == null)
            {
                return request;
            }
            T meta = JsonConvert.DeserializeObject<T>(message);

            return meta;

        }

        public DocumentActivityDetails movetoPermanentPath(DocumentActivityDetails pages, bool isPrivate = true)
        {
            DocumentActivityDetails returnValue = new DocumentActivityDetails
            {
                activityId = pages.activityId,
                convertedPagesInfo = new List<ConvertedPageInfo>()
            };

            string baseUrl = getBaseUrl();
            var singleUrl = getUrlWithoutQueryString(pages.convertedPagesInfo[0].pageUrl);
            string basePath = getBasePath();

            foreach (var page in pages.convertedPagesInfo)
            {
                var cpInfo = new ConvertedPageInfo();
                var sourceURl = getUrlWithoutQueryString(page.pageUrl).Replace(baseUrl, "");
                var sourcePath = $"{basePath}{sourceURl}";
                var targetPath = sourcePath.Replace("TempStorage", "Content");

                string targetFolder = targetPath.Replace(@"\", "/").Substring(0, targetPath.LastIndexOf("/", StringComparison.Ordinal));
                if (!Directory.Exists(targetFolder))
                {
                    Directory.CreateDirectory(targetFolder);
                }
                if (File.Exists(targetPath))
                {
                    File.Delete(targetPath);
                }
                File.Copy(sourcePath, targetPath);
                targetPath = targetPath.Replace(basePath, "");
                cpInfo.pageUrl = $"{targetPath}";

                sourceURl = getUrlWithoutQueryString(page.previewUrl).Replace(baseUrl, "");
                sourcePath = $"{basePath}{sourceURl}";
                targetPath = sourcePath.Replace("TempStorage", "Content");

                targetFolder = targetPath.Replace(@"\", "/").Substring(0, targetPath.LastIndexOf("/", StringComparison.Ordinal));
                if (!Directory.Exists(targetFolder))
                {
                    Directory.CreateDirectory(targetFolder);
                }
                if (File.Exists(targetPath))
                {
                    File.Delete(targetPath);
                }
                File.Copy(sourcePath, targetPath);
                targetPath = targetPath.Replace(basePath, "");
                cpInfo.previewUrl = $"{targetPath}";
                cpInfo.pageSize = page.pageSize;
                cpInfo.previewSize = page.previewSize;

                returnValue.convertedPagesInfo.Add(cpInfo);
            }
            singleUrl = getUrlWithoutQueryString(singleUrl).Replace(baseUrl, "");
            var singleUrlPath = $"{basePath}{singleUrl}";
            var singleUrlFolder = singleUrlPath.Replace(@"\", "/").Substring(0, singleUrlPath.LastIndexOf("/", StringComparison.Ordinal));
            Directory.Delete(singleUrlFolder, true);
            return returnValue;
        }

        public string moveFiletoPermanentPath(string url, bool isPrivate = true)
        {
            url = getUrlWithoutQueryString(url);
            string baseUrl = getBaseUrl();
            url = url.Replace(baseUrl, "");
            string basePath = getBasePath();
            var sourcePath = $"{basePath}{url}";
            var targetPath = sourcePath.Replace("TempStorage", "Content");
            string targetFolder = targetPath.Replace(@"\", "/").Substring(0, targetPath.LastIndexOf("/", StringComparison.Ordinal));
            if (!Directory.Exists(targetFolder))
            {
                Directory.CreateDirectory(targetFolder);
            }
            File.Copy(sourcePath, targetPath);
            targetPath = targetPath.Replace(basePath, "");
            File.Delete(sourcePath);
            return $"{targetPath}";
        }

        public void moveFilestoDeletedStorage(string url, bool allFiles)
        {
            try
            {
                url = getUrlWithoutQueryString(url);
                string directoryPath = getBasePath();

                string sourceUrl = $"{directoryPath}{getRelativeUrl(url, true)}".Replace(@"\", "/");
                if (!allFiles)
                {
                    if (File.Exists(sourceUrl))
                    {
                        var targetURL = sourceUrl.Replace($"{CustomConfigurationProvider.AppSettings("privateContainer")}",
                        $"{CustomConfigurationProvider.AppSettings("privateContainer")}/DeletedFiles");

                        string targetFolder = targetURL.Substring(0, targetURL.LastIndexOf("/", StringComparison.Ordinal));
                        if (!Directory.Exists(targetFolder))
                        {
                            Directory.CreateDirectory(targetFolder);
                        }
                        File.Copy(sourceUrl, targetURL);
                        File.Delete(sourceUrl);
                    }
                }
                else
                {
                    string sourcePathUrl = sourceUrl.Substring(0, sourceUrl.LastIndexOf("/", StringComparison.Ordinal));
                    if (Directory.Exists(sourcePathUrl))
                    {
                        var blobltoMove = Directory.GetFiles(sourcePathUrl);
                        foreach (var item in blobltoMove)
                        {
                            var currentUrl = item.Replace(@"\", "/");
                            var targetURL =
                                currentUrl
                                    .Replace($"{CustomConfigurationProvider.AppSettings("privateContainer")}",
                                        $"{CustomConfigurationProvider.AppSettings("privateContainer")}/DeletedFiles");

                            string targetFolder = targetURL.Substring(0,
                                targetURL.LastIndexOf("/", StringComparison.Ordinal));
                            if (!Directory.Exists(targetFolder))
                            {
                                Directory.CreateDirectory(targetFolder);
                            }
                            File.Copy(item, targetURL);
                            File.Delete(item);
                        }
                    }
                }
            }
            catch (Exception ex)
            {
                LogHelper.logError("Error while deleting file", ex);
            }
        }

        public void deleteFilesFromBlobPath(string url, bool allFiles = true, bool isPrivate = true)
        {
            string baseUrl = getBaseUrl(isPrivate);
            string directoryPath = getBasePath(isPrivate);
            url = url.Replace(baseUrl, "").Replace(@"/", @"\");
            string absolutePath = Path.Combine(directoryPath, url);
            if (File.Exists(absolutePath))
            {
                File.Delete(absolutePath);
            }
        }

        public void deleteQueue(string queueId)
        {
            var filePath = getQueuePath(queueId);
            // deleting file after 50 sec to make the pending getstatus call success. 
            Thread thread = new Thread(() =>
            {
                Thread.Sleep(50000);
                waitTillFileCanAccess(filePath);
                File.Delete(filePath);
            });
            thread.Start();


        }

        public Stream getFileAsStream(string url, string dbPointer, bool isPrivate = true)
        {
            url = url;
            string sourceUrl = url.Replace(getBaseUrl(isPrivate), "");
            sourceUrl = sourceUrl.StartsWith("/") ? sourceUrl : $"/{sourceUrl}";
            string sourcePath = $"{getBasePath()}{sourceUrl}";
            MemoryStream memStream = new MemoryStream();
            using (FileStream fileStream = File.OpenRead(sourcePath))
            {
                memStream.SetLength(fileStream.Length);
                fileStream.Read(memStream.GetBuffer(), 0, (int)fileStream.Length);
            }
            return memStream;
        }

        public string getSharedAccessUrl(string url)
        {
            if (IsNullOrEmpty(url))
            {
                return url;
            }
            return $"{getAbsoluteUrl(url, true)}?q={Guid.NewGuid().ToString()}";
        }

        public string getAbsoluteUrl(string fileUrl, bool isPrivate)
        {
            if (IsNullOrEmpty(fileUrl))
            {
                return fileUrl;
            }
            string baseUrl = getBaseUrl(isPrivate);
            var url = fileUrl.Replace(baseUrl, "");
            return $"{baseUrl}{url}";

        }

        public string getRelativeUrl(string fileUrl, bool isPrivate)
        {
            if (IsNullOrEmpty(fileUrl))
            {
                return fileUrl;
            }
            fileUrl = fileUrl;
            string baseUrl = getBaseUrl(isPrivate);
            //var baseUrl = !isPrivate ? $"{CustomConfigurationProvider.AppSettings("blobURL")}/{CustomConfigurationProvider.AppSettings("publicContainer")}/" : $"{CustomConfigurationProvider.AppSettings("blobURL")}/{CustomConfigurationProvider.AppSettings("privateContainer")}/";
            return fileUrl.Replace(baseUrl, "");
        }


        public bool removeSharedAccess(string identifier)
        {
            return true;
            // not required here.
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
            url = url;
            string baseUrl = getBaseUrl();
            string urltoCheck = getUrlWithoutQueryString(url);
            urltoCheck = urltoCheck.Replace(baseUrl, "");
            var filePath = $"{getBasePath()}{urltoCheck}";
            if (File.Exists(filePath))
            {
                FileInfo file = new FileInfo(filePath);
                return file.Length; //Returns size in Bytes
            }
            return 0;
        }

        public bool getBlobExist(string url, bool isPrivate = true)
        {
            url = url.StartsWith("/") ? url : "/" + url;
            var filePath = $"{getBasePath()}{url}";
            return File.Exists(filePath);
        }
        private string getBasePath(bool isPrivate = true)
        {
            var containerName = isPrivate ? CustomConfigurationProvider.AppSettings("privateContainer") : CustomConfigurationProvider.AppSettings("publicContainer");
            return (Path.Combine(CustomConfigurationProvider.AppSettings("OnPremiseContentFolderPath"), containerName
                    ) + @"\");
        }

        private string getBaseUrl(bool isPrivate = true)
        {
            var containerName = isPrivate ? CustomConfigurationProvider.AppSettings("privateContainer") : CustomConfigurationProvider.AppSettings("publicContainer");
            return $"{CustomConfigurationProvider.AppSettings("OnPremiseContentFolderVirtualPath")}{containerName}/";
        }

        private string getMessageDetails(string queueId)
        {
            try
            {
                var filePath = getQueuePath(queueId);
                waitTillFileCanAccess(filePath);
                var message = File.ReadAllText(filePath);
                return message;
            }
            catch (Exception ex)
            {

            }
            return null;
        }

        private string getQueuePath(string queueId)
        {
            string directoryPath = Path.Combine(CustomConfigurationProvider.AppSettings("OnPremiseContentFolderPath"),
           CustomConfigurationProvider.AppSettings("privateContainer"));
            var folderPath = $"{directoryPath}/Content/Queue/";
            var fileName = $"{queueId}.txt";
            var filePath = $"{folderPath}/{fileName}";
            return filePath;
        }

        private void waitTillFileCanAccess(string filePath)
        {
            int i = 0;
            while (IsFileLocked(filePath))
            {
                i++;
                Thread.Sleep(2000);
                if (i > 10)
                    break;
            }
        }

        private bool IsFileLocked(string filePath)
        {
            FileStream stream = null;

            try
            {
                if (!File.Exists(filePath))
                {
                    return false;
                }
                stream = File.Open(filePath, FileMode.Open, FileAccess.ReadWrite);
            }
            catch (IOException)
            {
                //the file is unavailable because it is:
                //still being written to
                //or being processed by another thread
                //or does not exist (has already been processed)
                return true;
            }
            finally
            {
                if (stream != null)
                    stream.Close();
            }

            //file is not locked
            return false;
        }
        private string getUrlWithoutQueryString(string url)
        {
            if (url.IndexOf("https://", StringComparison.Ordinal) == -1 && url.IndexOf("http://", StringComparison.Ordinal) == -1)
            {
                return url;
            }
            Uri parsedUri = new Uri(url);
            return HttpContext.Current.Server.UrlDecode(parsedUri.GetLeftPart(UriPartial.Path));
        }

        public string prepareInteractiveFiles(string originalFileUrl, string pageUrl)
        {
            var authRepo = new AuthRepository();
            var currentSessionIdentifier = authRepo.getCurrentSessionIdentifier(HttpContext.Current);
            var url =
                $"{HttpContext.Current.Request.Url.AbsoluteUri.Split(new string[] { "/api/" }, StringSplitOptions.None)[0]}/interactiveTemp/{currentSessionIdentifier}/";

            // var pageUrl = orderedDocumentPages.FirstOrDefault().Page_Url;

            string basePath = Path.Combine(CustomConfigurationProvider.AppSettings("OnPremiseContentFolderPath"),
                "interactiveTemp", currentSessionIdentifier);
            var directoryPath = Path.GetDirectoryName(originalFileUrl);
            var folderPath = basePath + "\\" + directoryPath;

            if (File.Exists(url + $"{pageUrl}"))
            {
                return url;
            }
            //documentMeta.FileResponse.basePath;
            if (Directory.Exists(folderPath))
            {
                Directory.Delete(folderPath, true);

            }
            Directory.CreateDirectory(folderPath);
            var fileStream = new ZipArchive(this.getFileAsStream(originalFileUrl, ""));
            fileStream.ExtractToDirectory(folderPath);
            //scrom file 
            var downloadFileName = originalFileUrl.Split('/').Last();
            var scromZipFile = originalFileUrl.Replace(downloadFileName, "learnTron_scrom.zip");
            if (this.getBlobExist(scromZipFile))
            {
                var scromFileStream = new ZipArchive(this.getFileAsStream(scromZipFile, ""));
                scromFileStream.ExtractToDirectory(folderPath);
                // ScromPlayer
                var scromPlayerFile = Directory.GetFiles(folderPath, "*.js", SearchOption.TopDirectoryOnly).FirstOrDefault(file => file.IndexOf("ScromPlayer.js", StringComparison.Ordinal) != -1);
                if (!string.IsNullOrEmpty(scromPlayerFile))
                {
                    string fileContent = File.ReadAllText(scromPlayerFile);
                    fileContent = fileContent.Replace("<enterFileName>", url);
                    fileContent = fileContent.Replace("/TempStorage/", "/Content/");
                    File.WriteAllText(scromPlayerFile, fileContent);
                }

            }

            Timer deleteTimer = new Timer(_ => DeleteInteractiveFiles(folderPath), null,
                              TimeSpan.FromMinutes(20),   // Delay by 20mins
                              TimeSpan.FromMilliseconds(-1)); // Never repeat

            return url;
        }

        public void uploadtoMediaServices(DocumentParserClient client, MediaInfo mediaInfo)
        {
            //Do nothing as this is not required for on premise clients
        }

        public List<string> getMediaServiceUrl(string url, MediaServicesConfiguration mediaServiceConfig, string dbPointer, bool secure = false)
        {
            return new List<string> { getSharedAccessUrl(url) };

        }

        public void deleteAssetFromMediaServices(string assetId)
        {
            // do nothing as media services is only for cloud
        }

        public void deleteAssetFromVideoService(string assetId, string dbPointer)
        {
            // do nothing as media services is only for cloud
        }

        private void DeleteInteractiveFiles(string path)
        {
            if (Directory.Exists(path))
            {
                Directory.Delete(path, true);
            }
        }

        public string cloneFileToPath(string sourceUrl, string destinationUrl, bool isAllFile = false, bool isPrivate = true)
        {
            string basePath =
              this.getBasePath();
            sourceUrl = sourceUrl.Replace("/", @"\");
            destinationUrl = destinationUrl.Replace("/", @"\");
            if (isAllFile)
            {
                string sourcePathUrl = $"{basePath}{sourceUrl.Substring(0, sourceUrl.LastIndexOf(@"\", StringComparison.Ordinal))}";
                string destinationPathUrl = $"{basePath}{destinationUrl.Substring(0, sourceUrl.LastIndexOf(@"\", StringComparison.Ordinal))}";
                var blobtoMove = Directory.GetFiles(sourcePathUrl, "*.*", SearchOption.AllDirectories);

                foreach (var item in blobtoMove)
                {
                    var sourceBlobUrl = item;
                    var targetURL = destinationPathUrl + sourceBlobUrl.Replace(sourcePathUrl, "");
                    var targetFolder = targetURL.Substring(0, targetURL.LastIndexOf(@"\", StringComparison.Ordinal));
                    if (!Directory.Exists(targetFolder))
                    {
                        Directory.CreateDirectory(targetFolder);
                    }
                    File.Copy(item, targetURL);
                }
                return destinationUrl;
            }
            else
            {
                var sourceBlobUrl = $"{basePath}{sourceUrl}";
                var targetURL = $"{basePath}{destinationUrl}";
                var targetFolder = targetURL.Substring(0, targetURL.LastIndexOf(@"\", StringComparison.Ordinal));
                if (!Directory.Exists(targetFolder))
                {
                    Directory.CreateDirectory(targetFolder);
                }
                File.Copy(sourceBlobUrl, targetURL);
                return targetURL;
            }
        }

        public string getScromPlayerUrl(string pathUrl)
        {
            string baseUrl = CustomConfigurationProvider.AppSettings("OnPremiseContentFolderVirtualPath");
            return $"{baseUrl}/{CustomConfigurationProvider.AppSettings("publicContainer")}/ScromPlayer/player.html?cp=" + pathUrl.Replace("imsmanifest.xml", "");
        }

        public LRSConfigurations getxAPIURl(string pathUrl, MinimalisticUser user, int activityId)
        {
            throw new NotImplementedException();
        }

        public VideoFileInfo getVideoFromVideoService(string videoIdentifier, string dbPointer, int expiryDuration = 900, bool original = false, bool secure = false)
        {
            throw new NotImplementedException();
        }

        public VideoFileInfo cloneVideo(string videoIdentifier, string dbPointer)
        {
            throw new NotImplementedException();
        }

        public VideoFileInfo uploadBlobVideoToVideoService(string videoBlobUrl, string dbPointer, bool isPrivate = true)
        {
            throw new NotImplementedException();
        }

        public byte[] GetCompressedArray(byte[] bytes)
        {
            throw new NotImplementedException();
        }

        public byte[] GetDecompressedArray(byte[] bytes)
        {
            throw new NotImplementedException();
        }

        public Stream GenerateStream(string stringValue)
        {
            throw new NotImplementedException();
        }
    }
}