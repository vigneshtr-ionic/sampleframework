using Microsoft.WindowsAzure.Storage;
using Microsoft.WindowsAzure.Storage.Blob;
using System;
using System.Configuration;
using System.IO;
using System.IO.Compression;
using System.Linq;
using System.Text;
using System.Threading;
using System.Threading.Tasks;
using System.Web;
using DocumentManagerService.Classes.DocumentParser;
using Microsoft.WindowsAzure.Storage.Queue;
using Newtonsoft.Json;

namespace DocumentManagerService.Classes.Helpers
{
    public class CloudHelper : IIoHelper
    {
        private CloudBlobClient _cloudBlobClient;
        private CloudBlobContainer _blobContainer;
        public DocumentParserMeta getFileDetails(string queueId)
        {
            CloudQueueClient queueClient = getCloudQueueClient();
            CloudQueue queue = queueClient.GetQueueReference(queueId);
            CloudQueueMessage message = queue.PeekMessage();
            DocumentParserMeta meta = JsonConvert.DeserializeObject<DocumentParserMeta>(message.AsString);
            return meta;
        }

        public Stream downloadFile(string path, string fileName, bool isPrivate = true)
        {
            MemoryStream ms = new MemoryStream();
            doBasics(isPrivate);
            /* string absolutePathToContentFolder = AppDomain.CurrentDomain.BaseDirectory + "temp\\" + Guid.NewGuid();
             if (!Directory.Exists(absolutePathToContentFolder))
             {

                 Directory.CreateDirectory(absolutePathToContentFolder);
             }
             string localPath = Path.Combine(absolutePathToContentFolder, fileName);*/
            var file = _blobContainer.GetBlockBlobReference($"{path}/{fileName}");
            file.DownloadToStream(ms);
            ms.Seek(0, SeekOrigin.Begin);
            if (isCompressable(fileName))
            {
                byte[] fileBytes = getByteArray(ms);
                fileBytes = getDecompressedArray(fileBytes);
                return new MemoryStream(fileBytes);
            }
            return ms;
        }

        public string saveFile(string fileName, Stream fileContent, string contentType)
        {
            doBasics();
            fileContent.Seek(0, SeekOrigin.Begin);
            CloudBlockBlob blob = _blobContainer.GetBlockBlobReference(fileName);
            byte[] bytes = getByteArray(fileContent);
            bool isCompressable = this.isCompressable(fileName);
            if (isCompressable)
            {
                bytes = getCompressedArray(bytes);
            }
            blob.UploadFromByteArray(bytes, 0, bytes.Length);
            blob.Properties.ContentType = contentType;
            if (isCompressable)
            {
                blob.Properties.ContentEncoding = "gzip";
            }
            blob.SetProperties();
            return blob.StorageUri.PrimaryUri.ToString();
        }

        public string saveFile(string fileName, byte[] fileContent, string contentType, bool isPrivate = true)
        {
            doBasics(isPrivate);
            CloudBlockBlob blob = _blobContainer.GetBlockBlobReference(fileName);
            bool isCompressable = this.isCompressable(fileName);
            if (isCompressable)
            {
                fileContent = getCompressedArray(fileContent);
            }
            blob.UploadFromByteArray(fileContent, 0, fileContent.Length);
            blob.Properties.ContentType = contentType;
            if (isCompressable)
            {
                blob.Properties.ContentEncoding = "gzip";
            }
            blob.SetProperties();
            return blob.StorageUri.PrimaryUri.ToString();
        }

        public void updateConversionStatus(string queueId, DocumentParserMeta information)
        {
            CloudQueueClient queueClient = getCloudQueueClient();
            CloudQueue queue = queueClient.GetQueueReference(queueId);
            if (queue.Exists())
            {
                CloudQueueMessage message = queue.GetMessage();
                var convertedPages = information.FileResponse.convertedPagesInfo;
                information.FileResponse.convertedPagesInfo = null;
                var messageContent = JsonConvert.SerializeObject(information);
                information.FileResponse.convertedPagesInfo = convertedPages;
                message.SetMessageContent(messageContent);
                queue.UpdateMessage(message, TimeSpan.FromSeconds(0.0),
                    MessageUpdateFields.Content | MessageUpdateFields.Visibility);
            }
        }
        public Stream getFileAsStream(string url, bool isPrivate = true)
        {
            doBasics(isPrivate);
            string containerName = isPrivate
                ? ConfigurationManager.AppSettings["privateContainer"]
                : ConfigurationManager.AppSettings["publicContainer"];
            string relativePath = url.Replace(
                $"{ConfigurationManager.AppSettings["blobURL"]}/{containerName}/", "");
            var blobtoDownload = _blobContainer.GetBlobReference(relativePath);
            Stream ms = new MemoryStream();
            blobtoDownload.DownloadToStream(ms);
            ms.Seek(0, SeekOrigin.Begin);
            byte[] fileBytes = getByteArray(ms);
            if (url.IndexOf(".mp4", StringComparison.InvariantCultureIgnoreCase) == -1)
            {
                fileBytes = getDecompressedArray(fileBytes);
            }
            Stream stream = new MemoryStream(fileBytes);
            return stream;
        }

        public CloudBlockBlob getCloudBlob(string path, string fileName)
        {

            doBasics();
            var sourceblob = _blobContainer.GetBlockBlobReference($"{path}/{fileName}");
            try
            {
                sourceblob.FetchAttributes();
            }
            catch (Exception ex)
            {
                LogHelper.loginfo("Exception in Fetch Attrib", ex);
            }
            LogHelper.loginfo("No Expcetion in Fetching Attrib");
            var readPolicy = new SharedAccessBlobPolicy()
            {
                Permissions = SharedAccessBlobPermissions.Read,
                SharedAccessExpiryTime = DateTime.UtcNow + TimeSpan.FromMinutes(180)

            };
            var sourceuri = $"{sourceblob.Uri}{sourceblob.GetSharedAccessSignature(readPolicy)}";
            LogHelper.loginfo(sourceuri);
            var _mediaServicesContainer = getMediaServicesTempContainer();
            var extn = fileName.Split('.').Last();
            string targetBlobName = $"{Guid.NewGuid()}.{extn}";
            var targetBlob = _mediaServicesContainer.GetBlockBlobReference(targetBlobName);
            targetBlob.StartCopyAsync(new Uri(sourceuri));
            Task.Delay(TimeSpan.FromSeconds(180)).Wait();
            var blob = (CloudBlockBlob)_mediaServicesContainer.GetBlobReferenceFromServer(targetBlobName);
            LogHelper.loginfo("Copy Blob Initiated");
            while (blob.CopyState.Status == CopyStatus.Pending)
            {
                LogHelper.loginfo("Copy Blob in Pending status");

                Task.Delay(TimeSpan.FromSeconds(20d)).Wait();
                blob = (CloudBlockBlob)_mediaServicesContainer
                                .GetBlobReferenceFromServer(targetBlobName);
            }
            LogHelper.loginfo("Copy Blob Completed");
            targetBlob.FetchAttributes();

            return targetBlob;

        }

        public byte[] downloadFileasBytes(string path, string fileName)
        {
            var stream = downloadFile(path, fileName);
            stream.Seek(0, SeekOrigin.Begin);
            return getByteArray(stream);
        }

        public string uploadScormTemplate(string htmlPath, string cloudBasePath, bool isPrivate = true)
        {
            doBasics(isPrivate);
            string pathtoReturn = "";
            string pathToScormTemplate = AppDomain.CurrentDomain.BaseDirectory + "Scorm\\";
            string[] files = Directory.GetFiles(pathToScormTemplate);

            var folderName = "scorm" + Guid.NewGuid();
            var tempScromFileBasePath = AppDomain.CurrentDomain.BaseDirectory + "temp\\" + cloudBasePath;
            string pathToScormTempFiles = tempScromFileBasePath + folderName + "\\";
            Directory.CreateDirectory(pathToScormTempFiles);

            foreach (string file in files)
            {
                byte[] contentTouploadtoCloud;
                if (file.IndexOf("ScromPlayer.js", StringComparison.Ordinal) != -1)
                {
                    string fileContent = File.ReadAllText(file);

                    if (isPrivate)
                    {
                        fileContent = fileContent.Replace("<enterFileName>", "<enterFileName>" + htmlPath.Replace($"{ConfigurationManager.AppSettings["blobURL"]}/{ConfigurationManager.AppSettings["privateContainer"]}/", ""));
                    }
                    else
                    {
                        fileContent = fileContent.Replace("<enterFileName>", htmlPath);
                    }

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
                bool isCompressable = this.isCompressable(fileName);

                File.WriteAllBytes(pathToScormTempFiles + fileName, contentTouploadtoCloud);

                if (isCompressable)
                {
                    contentTouploadtoCloud = getCompressedArray(contentTouploadtoCloud);
                }
                blob.UploadFromByteArray(contentTouploadtoCloud, 0, contentTouploadtoCloud.Length);
                blob.Properties.ContentType = MimeMapping.GetMimeMapping(fileName);
                if (isCompressable)
                {
                    blob.Properties.ContentEncoding = "gzip";
                }
                blob.SetProperties();
                if (Path.GetExtension(file) == ".html")
                {
                    pathtoReturn = blob.StorageUri.PrimaryUri.ToString();
                }

            }
            string scromZipFileName = "learnTron_scrom.zip";
            ZipFile.CreateFromDirectory(pathToScormTempFiles, tempScromFileBasePath + scromZipFileName);
            var zipFileStream = File.ReadAllBytes(tempScromFileBasePath + scromZipFileName);
            saveFile($"{cloudBasePath}/{scromZipFileName}", zipFileStream, MimeMapping.GetMimeMapping(tempScromFileBasePath + scromZipFileName), isPrivate);

            return pathtoReturn;
        }

        public string getSharedAccessUrl(string url)
        {
            if (string.IsNullOrEmpty(url))
            {
                return url;
            }
            doBasics();
            int timeSpan = 20;
            if (url.IndexOf("mp4", StringComparison.InvariantCultureIgnoreCase) != -1 || url.IndexOf("webm", StringComparison.InvariantCultureIgnoreCase) != -1)
            {
                timeSpan = 180;
            }
            var readPolicy = new SharedAccessBlobPolicy()
            {
                Permissions = SharedAccessBlobPermissions.Read,
                SharedAccessExpiryTime = DateTime.UtcNow + TimeSpan.FromMinutes(timeSpan)

            };
            string relativePath = url.Replace(
              $"{ConfigurationManager.AppSettings["blobURL"]}/{ConfigurationManager.AppSettings["privateContainer"]}/", "");
            var requestedBlob = _blobContainer.GetBlobReference(relativePath);
            return $"{requestedBlob.Uri}{requestedBlob.GetSharedAccessSignature(readPolicy)}";
            /*
            var containerPermissions = _blobContainer.GetPermissions();
            containerPermissions.SharedAccessPolicies.Add("something", readPolicy);
            _blobContainer.SetPermissions(containerPermissions);
            string accessToken = _blobContainer.GetSharedAccessSignature()
            return  _blobContainer.GetSharedAccessSignature(null, "something");*/

        }

        #region utils
        private CloudQueueClient getCloudQueueClient()
        {
            CloudStorageAccount storageAccount = CloudStorageAccount.Parse(ConfigurationManager.AppSettings["StorageConnectionString"]);
            return storageAccount.CreateCloudQueueClient();
        }
        private void doBasics(bool isPrivate = true)
        {
            if (_cloudBlobClient == null)
            {
                _cloudBlobClient = getCloudBlobClient();

            }
            string container = ConfigurationManager.AppSettings["privateContainer"];
            if (!isPrivate)
            {
                container = ConfigurationManager.AppSettings["publicContainer"];
            }
            _blobContainer = _cloudBlobClient.GetContainerReference(container);
        }

        private CloudBlobContainer getMediaServicesTempContainer()
        {
            CloudStorageAccount storageAccount = CloudStorageAccount.Parse(ConfigurationManager.AppSettings["MediaStorageConnectionString"]);
            var mediaserviceClient = storageAccount.CreateCloudBlobClient();
            var container = mediaserviceClient.GetContainerReference(ConfigurationManager.AppSettings["mediaservicesTempStorage"]);
            container.CreateIfNotExists();
            return container;
        }

        private CloudBlobClient getCloudBlobClient()
        {
            CloudStorageAccount storageAccount = CloudStorageAccount.Parse(ConfigurationManager.AppSettings["StorageConnectionString"]);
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

        private bool isCompressable(string fileName)
        {
            string[] unsupportedMimeTypes = { "video/mp4", "video/webm", "video/quicktime", "application/octet-stream", "audio/mpeg" };
            string mimeType = MimeMapping.GetMimeMapping(fileName);
            return Array.IndexOf(unsupportedMimeTypes, mimeType) == -1;
        }
        private byte[] getCompressedArray(byte[] bytes)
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
        private byte[] getDecompressedArray(byte[] data)
        {
            using (var compressedStream = new MemoryStream(data))
            using (var zipStream = new GZipStream(compressedStream, CompressionMode.Decompress))
            using (var resultStream = new MemoryStream())
            {
                zipStream.CopyTo(resultStream);
                return resultStream.ToArray();
            }
        }




        #endregion
    }
}