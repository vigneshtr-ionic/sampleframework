using System.Collections.Generic;
using System.IO;
using DocumentManagerService.Classes.Model;
using WebApiService.DTOs.Common;
using WebApiService.DTOs.Corporate;
using WebApiService.Models.UserSession;
using MediaServicesConfiguration = DisprzCommonLibrary.Models.MediaServicesConfiguration;

namespace WebApiService.AppClasses.Helpers
{
    public interface IIoHelper
    {
        string saveFile(string fileName, Stream fileContent, string contentType, bool isPrivate);
        string[] getContentFolderPath(string subFolder, bool withGuid, string clientShortName, bool isTempFolder);

        List<string> uploadZipFile(string path, Stream file, string fileName);

        bool setConversionToken(string conversionTokem, string path);

        void createQueue(string queueid, DocumentParserMeta documentMeta);
        void createQueue(QueueProcessMeta exportParserMeta);

        FileResponse getConversionStatus(FileResponse request);

        T getQueueProcessStatus<T>(T request) where T : QueueProcessMeta;

        void updateQueueProcessStatus(QueueProcessMeta information);

        DocumentActivityDetails movetoPermanentPath(DocumentActivityDetails pages, bool isPrivate = true);

        string moveFiletoPermanentPath(string url, bool isPrivate = true);
        void moveFilestoDeletedStorage(string url, bool allFiles);
        void deleteFilesFromBlobPath(string url, bool allFiles = true, bool isPrivate = true);
        void deleteQueue(string queueId);
        Stream getFileAsStream(string url, string dbPointer, bool isPrivate = true);
        string getSharedAccessUrl(string url);
        string getAbsoluteUrl(string fileUrl, bool isPrivate);
        string getRelativeUrl(string fileUrl, bool isPrivate);
        long getCumulativeSizeOfFiles(List<string> urlsList);
        long getBlobSize(string url, bool isPrivate = true);

        bool getBlobExist(string url, bool isPrivate = true);

        string prepareInteractiveFiles(string originalFileUrl, string pageUrl);

        void uploadtoMediaServices(DocumentParserClient client, MediaInfo mediaInfo);
        List<string> getMediaServiceUrl(string url, MediaServicesConfiguration mediaServiceConfig, string dbPointer, bool secure = false);
        void deleteAssetFromMediaServices(string assetId);
        string cloneFileToPath(string sourceUrl, string destinationUrl, bool isAllFile = false, bool isPrivate = true);

        string getScromPlayerUrl(string pathUrl);
        LRSConfigurations getxAPIURl(string pathUrl, MinimalisticUser user, int activityId);

        VideoFileInfo getVideoFromVideoService(string videoIdentifier, string dbPointer, int expiryDuration = 15 * 60, bool original = false, bool secure = false);

        void deleteAssetFromVideoService(string assetId, string dbPointer);

        VideoFileInfo cloneVideo(string videoIdentifier, string dbPointer);

        VideoFileInfo uploadBlobVideoToVideoService(string videoBlobUrl, string dbPointer, bool isPrivate = true);

        /// <summary>
        /// Used to zip or commpress the input
        /// </summary>
        /// <param name="bytes"></param>
        /// <returns></returns>
        byte[] GetCompressedArray(byte[] bytes);

        /// <summary>
        /// Used to unzip the input
        /// </summary>
        /// <param name="bytes"></param>
        /// <returns></returns>
        byte[] GetDecompressedArray(byte[] bytes);

        /// <summary>
        /// Used to get steam of the content
        /// </summary>
        /// <param name="stringValue"></param>
        /// <returns></returns>
        Stream GenerateStream(string stringValue);

    }
}
