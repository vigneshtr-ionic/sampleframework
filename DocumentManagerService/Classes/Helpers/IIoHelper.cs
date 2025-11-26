using System.IO;
using DocumentManagerService.Classes.DocumentParser;
using DocumentManagerService.Classes.Model;
using Microsoft.WindowsAzure.Storage.Blob;

namespace DocumentManagerService.Classes.Helpers
{
    public interface IIoHelper
    {
        DocumentParserMeta getFileDetails(string queueId);
        Stream downloadFile(string path, string fileName, bool isPrivate = true);
        string saveFile(string fileName, Stream fileContent, string contentType);
        string saveFile(string fileName, byte[] fileContent, string contentType, bool isPrivate = true);
        void updateConversionStatus(string queueId, DocumentParserMeta information);
        string uploadScormTemplate(string htmlPath, string cloudBasePath, bool isPrivate = true);

        string getSharedAccessUrl(string url);
        Stream getFileAsStream(string url, bool isPrivate = true);
        byte[] downloadFileasBytes(string path, string fileName);
        CloudBlockBlob getCloudBlob(string path, string fileName);

    }
}
