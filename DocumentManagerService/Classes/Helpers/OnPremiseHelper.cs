using System;
using System.Configuration;
using System.IO;
using System.Threading;
using DocumentManagerService.Classes.DocumentParser;
using DocumentManagerService.Classes.Model;
using Newtonsoft.Json;
using System.Text;
using System.IO.Compression;
using System.Web;
using Microsoft.WindowsAzure.Storage.Blob;

namespace DocumentManagerService.Classes.Helpers
{
    public class OnPremiseHelper : IIoHelper
    {
        public DocumentParserMeta getFileDetails(string queueId)
        {
            var message = getMessageDetails(queueId);
            DocumentParserMeta meta = JsonConvert.DeserializeObject<DocumentParserMeta>(message);
            return meta;
        }


        public Stream downloadFile(string path, string fileName, bool isPrivate = true)
        {
            var basePath =
                $"{ConfigurationManager.AppSettings["hostPath"]}\\{ConfigurationManager.AppSettings["privateContainer"]}";
            MemoryStream ms = new MemoryStream();
            var file = $"{basePath}/{path}/{fileName}";
            using (FileStream fs = File.OpenRead(file))
            {
                fs.CopyTo(ms);
                ms.Seek(0, SeekOrigin.Begin);
            }
            byte[] fileBytes = getByteArray(ms);
            Stream stream = new MemoryStream(fileBytes);
            return stream;
        }

        public string saveFile(string fileName, Stream fileContent, string contentType)
        {
            var basePath =
               $"{ConfigurationManager.AppSettings["hostPath"]}\\{ConfigurationManager.AppSettings["privateContainer"]}";

            var absolutePath = Path.Combine(basePath, fileName.Replace(@"/", @"\"));

            using (FileStream fileStream = File.Create(absolutePath, (int)fileContent.Length))
            {
                fileContent.Seek(0, SeekOrigin.Begin);
                byte[] bytesInStream = new byte[fileContent.Length];
                fileContent.Read(bytesInStream, 0, bytesInStream.Length);
                // Use write method to write to the file specified above
                fileStream.Write(bytesInStream, 0, bytesInStream.Length);
            }
            return $"{ConfigurationManager.AppSettings["hostUrl"]}/{ConfigurationManager.AppSettings["privateContainer"]}/{fileName}";
        }

        public string saveFile(string fileName, byte[] fileContent, string contentType, bool isPrivate = true)
        {
            var basePath =
               $"{ConfigurationManager.AppSettings["hostPath"]}\\{ConfigurationManager.AppSettings["privateContainer"]}";
            var absolutePath = Path.Combine(basePath, fileName.Replace(@"/", @"\"));
            var absoluteFolder = absolutePath.Replace(@"\", "/").Substring(0, absolutePath.LastIndexOf(@"\", StringComparison.Ordinal));
            if (!Directory.Exists(absoluteFolder))
            {
                Directory.CreateDirectory(absoluteFolder);
            }

            File.WriteAllBytes(absolutePath, fileContent);
            return $"{ConfigurationManager.AppSettings["hostUrl"]}/{ConfigurationManager.AppSettings["privateContainer"]}/{fileName}";
        }

        public void updateConversionStatus(string queueId, DocumentParserMeta information)
        {
            var basePath = $"{getHostPath()}\\Content\\Queue";
            var filePath = $"{basePath}\\{queueId}.txt";
            if (File.Exists(filePath))
            {
                var convertedPages = information.FileResponse.convertedPagesInfo != null ? information.FileResponse.convertedPagesInfo : null;
                information.FileResponse.convertedPagesInfo = null;
                var messageContent = JsonConvert.SerializeObject(information);
                information.FileResponse.convertedPagesInfo = convertedPages;
                waitTillFileCanAccess(filePath);
                File.WriteAllText(filePath, messageContent);
            }
        }

        public string uploadScormTemplate(string htmlPath, string cloudBasePath, bool isPrivate = true)
        {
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
                    fileContent = fileContent.Replace("<enterFileName>", "<enterFileName>" + htmlPath.Replace(
                $"{ConfigurationManager.AppSettings["hostUrl"]}/{ConfigurationManager.AppSettings["privateContainer"]}/", ""));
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

                File.WriteAllBytes(pathToScormTempFiles + fileName, contentTouploadtoCloud);

                string fileHostPath = $"{getHostPath()}/{cloudPath}";
                string fileFolder = fileHostPath.Replace(@"\", "/").Substring(0, fileHostPath.LastIndexOf("/", StringComparison.Ordinal));
                if (!Directory.Exists(fileFolder))
                {
                    Directory.CreateDirectory(fileFolder);
                }
                File.WriteAllBytes(fileHostPath,contentTouploadtoCloud);


                if (Path.GetExtension(file) == ".html")
                {

                    pathtoReturn = $"{getHostUrl()}/{cloudPath}";
                }

            }
            string scromZipFileName = "learnTron_scrom.zip";
            ZipFile.CreateFromDirectory(pathToScormTempFiles, tempScromFileBasePath + scromZipFileName);
            var zipFileStream = File.ReadAllBytes(tempScromFileBasePath + scromZipFileName);
            var scromZipUrl = saveFile($"{cloudBasePath}/{scromZipFileName}", zipFileStream, MimeMapping.GetMimeMapping(tempScromFileBasePath + scromZipFileName));

            return pathtoReturn;
        }

        public string getSharedAccessUrl(string url)
        {
            return url;
        }

        public Stream getFileAsStream(string url, bool isPrivate = true)
        {
            url = url;
            string sourceUrl = url.Replace(getHostUrl(), "");
            sourceUrl = sourceUrl.StartsWith("/") ? sourceUrl : $"/{sourceUrl}";
            string sourcePath = $"{getHostPath()}{sourceUrl}";
            MemoryStream memStream = new MemoryStream(); 
            using (FileStream fileStream = File.OpenRead(sourcePath))
            {
                memStream.SetLength(fileStream.Length);
                fileStream.Read(memStream.GetBuffer(), 0, (int)fileStream.Length);
            }
            return memStream;
        }

        public CloudBlockBlob getCloudBlob(string path, string fileName)
        {
            //This method is consumed by Media Services. So no implementation is required for on premise
            return null;
        }

        public byte[] downloadFileasBytes(string path, string fileName)
        {
            var stream = downloadFile(path, fileName);
            stream.Seek(0, SeekOrigin.Begin);
            return getByteArray(stream);
        }

        private string getHostPath()
        {
            return Path.Combine(ConfigurationManager.AppSettings["hostPath"],
                ConfigurationManager.AppSettings["privateContainer"]);
        }

        private string getHostUrl()
        {
            return $"{ConfigurationManager.AppSettings["hostUrl"]}/{ConfigurationManager.AppSettings["privateContainer"]}";
        }
        private string getMessageDetails(string queueId)
        {
            var basePath = $"{ConfigurationManager.AppSettings["hostPath"]}\\{ConfigurationManager.AppSettings["privateContainer"]}\\Content\\Queue";
            var filePath = $"{basePath}\\{queueId}.txt";
            waitTillFileCanAccess(filePath);
            var message = File.ReadAllText(filePath);
            return message;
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
    }
}