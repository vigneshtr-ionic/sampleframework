using System;
using System.Collections.Generic;
using System.Configuration;
using System.Diagnostics;
using System.Drawing;
using System.IO;
using System.Linq;
using System.Net;
using System.Net.Http;
using System.ServiceModel;
using System.Threading.Tasks;
using System.Web;
using System.Web.Http;
using DisprzCommonLibrary.Models;
using DisprzCommonLibrary.Models.Enums;
using DisprzLibrary.NetFramework.CustomConfigurationProvider;
using DocumentManagerService.Classes.Model;
using Newtonsoft.Json;
using WebApiService.AppClasses.Enums;
using WebApiService.AppClasses.Helpers;
using WebApiService.DbModels;
using WebApiService.DTOs.Common;
using WebApiService.Errors;

namespace WebApiService.Controllers.Common
{
    public class DocumentParserController : AppApiController
    {

        [HttpPost, Route("api/documentParser/Upload")]
        public async Task<HttpResponseMessage> PostFormData()
        {

            if (!Request.Content.IsMimeMultipartContent())
                throw AppHelpers.getHttpException(HttpStatusCode.UnsupportedMediaType, "", "");

            var contextIdString = HttpContext.Current.Request.Headers["contextId"];
            var contextTypeString = HttpContext.Current.Request.Headers["contextType"];
            var attachmentIdString = HttpContext.Current.Request.Headers["attachmentId"];
            int contextId;
            if (!string.IsNullOrEmpty(contextIdString))
            {
                contextId = Convert.ToInt32(contextIdString);
            }
            else
            {
                throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, "", "Context id is not supplied");
            }
            if (string.IsNullOrEmpty(contextTypeString))
            {
                throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, "", "Context type is not supplied");
            }
            ContextTypes contextType = (ContextTypes)Convert.ToInt32(contextTypeString);


            var response = new FileResponse
            {
                clientIdentifier = dbPointer,
                contextId = contextId,
                uploadedBy = userId,
                contextType = contextType
            };


            var provider = new MultipartMemoryStreamProvider();
            await Request.Content.ReadAsMultipartAsync(provider);

            foreach (var file in provider.Contents)
            {
                string fileName = Path.GetFileName(file.Headers.ContentDisposition.FileName.Trim('\"'));
                string contentType = MimeMapping.GetMimeMapping(fileName);
                var buffer = await file.ReadAsStreamAsync();
                string convertedFilePath = "";
                fileName = fileName.Replace(" ", "");
                if (contentType == "video/quicktime")
                {
                    fileName = fileName.Replace(Path.GetExtension(fileName), ".mp4");
                }
                else if (contentType == "video/webm")
                {
                    convertedFilePath = AppHelpers.convertFilesToSupportedFormats(AppHelpers.saveTempFile(fileName, buffer, contentType), "mp4");
                    fileName = fileName.Replace(Path.GetExtension(fileName), ".mp4");
                    buffer = File.Open(convertedFilePath, FileMode.Open);
                }
                else if (contentType == "audio/mpeg" || contentType == "audio/aac")
                {
                    convertedFilePath = AppHelpers.convertFilesToSupportedFormats(AppHelpers.saveTempFile(fileName, buffer, contentType), "mp3");
                    fileName = fileName.Replace(Path.GetExtension(fileName), ".mp3");
                    buffer = File.Open(convertedFilePath, FileMode.Open);
                }


                if (buffer == null)
                {
                    return Request.CreateErrorResponse(HttpStatusCode.OK, JsonConvert.SerializeObject(response));
                }

                response = ProcessFile(buffer, fileName);
                if (!string.IsNullOrEmpty(convertedFilePath))
                {
                    buffer.Close();
                    AppHelpers.deleteTemporaryFileInThread(convertedFilePath);
                }
                break; // break to process one file. 
            }
            return Request.CreateErrorResponse(HttpStatusCode.OK, JsonConvert.SerializeObject(response));
        }
        private string getUrlWithoutQueryString(string url)
        {
            if (url.IndexOf("https://", StringComparison.Ordinal) == -1)
            {
                return url;
            }
            Uri parsedUri = new Uri(url);
            return HttpContext.Current.Server.UrlDecode(parsedUri.GetLeftPart(UriPartial.Path));
        }

        public FileResponse ProcessFile(Stream buffer, string fileName)
        {
            int attachmentId = 0; //This is used only for Buzz Post
            int learnerId = 0;
            var contextIdString = HttpContext.Current.Request.Headers["contextId"];
            var contextTypeString = HttpContext.Current.Request.Headers["contextType"];
            var attachmentIdString = HttpContext.Current.Request.Headers["attachmentId"];
            var learnerIdString = HttpContext.Current.Request.Headers["learnerId"];
            int contextId;
            if (!string.IsNullOrEmpty(contextIdString))
            {
                contextId = Convert.ToInt32(contextIdString);
            }
            else
            {
                throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, "", "Context id is not supplied");
            }
            if (string.IsNullOrEmpty(contextTypeString))
            {
                throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, "", "Context type is not supplied");
            }
            if (!string.IsNullOrEmpty(attachmentIdString))
            {
                attachmentId = Convert.ToInt32(attachmentIdString);
            }
            if (!string.IsNullOrWhiteSpace(learnerIdString))
            {
                learnerId = Convert.ToInt32(learnerIdString);
            }
            ContextTypes contextType = (ContextTypes)Convert.ToInt32(contextTypeString);
            bool isPasswordProtected = false;
            string[] fileDetails = fileName.Split('.');
            AppHelpers.validateMultiExtension(fileName);
            var fileType = fileDetails.Last().ToLower();
            if (!AppHelpers.validWithSignature(fileType, buffer, Db, AppHelpers.getFileUploadType(contextType)))
            {
                throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, "", "Malicious file found");
            }
            FileOperationsContext context = FileOperationsContext.getContext(contextId, contextType, Db, userId, learnerId);

            if (context == null)
            {
                throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, "", $"Context not found for Id {contextId}");
            }

            // Remove all details under the activity, before uploading and processing this upload
            context.clearEarlierActivities(Db, attachmentId);

            var response = new FileResponse
            {
                clientIdentifier = dbPointer,
                contextId = contextId,
                uploadedBy = userId,
                contextType = contextType,
                uploadedFor = learnerId
            };

            response.fileType = getFileType(fileDetails.Last().ToLower());
            var ioHelper = AppHelpers.getIoHelper();
            bool needtoParseDocument = shouldParseDocument(response.fileType);
            DocumentParserClient parserClient = getDocumentParserClient();
            if (needtoParseDocument && response.fileType != FileTypes.HTML)
            {
                try
                {
                    byte[] fileBytes = ReadFully(buffer);
                    buffer.Seek(0, SeekOrigin.Begin);
                    isPasswordProtected = parserClient.isPasswordProtected(new UploadedFileInfo
                    {
                        fileStream = fileBytes,
                        uploadedFileType = (int)response.fileType
                    });
                    if (isPasswordProtected)
                    {
                        needtoParseDocument = false;
                    }
                }
                catch (Exception ex)
                {
                    Debug.WriteLine(ex.Message);
                    throw;
                }

            }
            bool isTempStorage = needtoParseDocument && contextType == ContextTypes.ACTIVITY;
            //this is just an hack to handle zip file to upload without parsing for buzz attachments.
            if (needtoParseDocument && (contextType == ContextTypes.BUZZ || contextType == ContextTypes.ASSIGNMENT_QUESTION || contextType == ContextTypes.ASSIGNMENT_QUESTION_RESPONSE || contextType == ContextTypes.ASSIGNMENT_RESPONSE_FEEDBACK || contextType == ContextTypes.ASSIGNMENT_ATTACHMENT) && response.fileType == FileTypes.HTML)
            {
                needtoParseDocument = false;
            }
            if (needtoParseDocument && response.fileType == FileTypes.HTML)
            {
                var appSetting = DBEntityHelper.getApplicationSetting((int)ApplicationSettingTypes.UPLOAD_INTERACTIVE_IN_PUBLIC, Db);
                if (appSetting != null && Convert.ToBoolean(appSetting.Setting_Value))
                {
                    response.isPrivate = false;
                }
            }
            if (!response.isPrivate)
            {
                isTempStorage = false;
            }
            string[] contentPaths = ioHelper.getContentFolderPath("", true, dbPointer,
                isTempStorage);
            var folderPath = contentPaths[0];
            string contentPath = contentPaths[1];
            //TODO On Premise Helper work has to start from here
            string fileURL = ioHelper.saveFile($"{folderPath}/{fileName}", buffer, MimeMapping.GetMimeMapping(fileName), response.isPrivate);
            response.basePath = contentPath;
            response.fileName = fileName;
            response.conversionToken = Guid.NewGuid().ToString();
            response.tempPath = folderPath;
            //Insert the original File to db
            string extn = fileDetails.Last();
            attachmentId = context.insertOriginalFileDetails(Db, contextId, userId, extn, fileURL, attachmentId);
            //set the attachment id to response. So that the it can be used in callback
            response.attachmentId = attachmentId;
            response.conversationStatus = ConvertionStatus.NOTSTARTED;
            if (needtoParseDocument)
            {
                response.isConversionRequired = true;

                var documentMeta = new DocumentParserMeta
                {
                    InputFileName = fileName,
                    OutputFolderPath = response.basePath,
                    OutputContentPath = response.basePath,
                    FileExtension = $".{fileDetails.Last()}",
                    FileId = response.basePath,
                    FileResponse = response,
                    contextId = contextId,
                    contextType = (int)contextType,

                };

                //Create a Queue to update the status
                ioHelper.createQueue(response.conversionToken, documentMeta);

                //Initiate the Conversion
                getDocumentParserClient().startConverion(response.conversionToken);

                //update the activity with meta informations
                context.updateMetaInformation(Db, response);
            }
            else
            {
                response.conversationStatus = ConvertionStatus.COMPLETED;
                PageSize size = getFileDimension(buffer, extn.ToLowerInvariant());
                response.isConversionRequired = false;
                response.convertedPagesInfo = new List<ConvertedPageInfo>();
                string sharedAccessURL = ioHelper.getSharedAccessUrl(fileURL);
                ConvertedPageInfo pageInfo = new ConvertedPageInfo
                {
                    pageUrl = sharedAccessURL,
                    previewUrl = sharedAccessURL,
                    pageSize = size,
                    previewSize = size
                };
                response.convertedPagesInfo.Add(pageInfo);
                if (response.fileType == FileTypes.VIDEO_HTML5)
                {
                    var adaptiveStreamingEnabled = true;
                    var appEntitlements = DBEntityHelper.getApplicationSetting((int)ApplicationSettingTypes.CLIENT_ENTITLEMENTS, Db);
                    if (appEntitlements != null)
                    {
                        var entitlements =
                            JsonConvert.DeserializeObject<ClientEntitlements>(appEntitlements.Setting_Value);
                        adaptiveStreamingEnabled = entitlements.WebEntitlements.IsAdaptiveVideoEnabled;
                    }
                    if (adaptiveStreamingEnabled && (contextType == ContextTypes.ACTIVITY || contextType == ContextTypes.BUZZ || contextType == ContextTypes.BUZZ_COMMENT_ATTACHMENT))
                    {
                        var mediaConfig = DBEntityHelper.getMediaServicesConfiguration(Db);
                        var mediaInfo = new MediaInfo
                        {
                            clientIdentifier = dbPointer,
                            contextId = contextType != ContextTypes.ACTIVITY ? attachmentId : contextId, // Buzz and buzz comments should have attachment id instead of contextId
                            contextType = (int)contextType,
                            mediaSrc = fileURL,
                            mediaServicesDetail = new MediaServicesDetail
                            {
                                mediaservicesAppId = mediaConfig.MediaservicesAppId,
                                mediaservicesAppKey = mediaConfig.MediaservicesAppKey,
                                mediaservicesRestUrl = mediaConfig.MediaservicesRestUrl
                            }

                        };
                        LogHelper.logInfo("Conversion Initiated", mediaInfo);
                        ioHelper.uploadtoMediaServices(getDocumentParserClient(), mediaInfo);
                    }
                }
                context.createDocumentPage(Db, contextId, fileURL, JsonConvert.SerializeObject(size), attachmentId);
            }

            Db.SaveChanges();
            if (isPasswordProtected)
            {
                response.errorCode = 1;
            }


            return response;
        }


        [HttpPost, Route("api/documentParser/UploadFromContentVault")]
        public async Task<HttpResponseMessage> UploadFromContentVault()
        {
            var contextFileString = getUrlWithoutQueryString(HttpContext.Current.Request.Headers["contextFile"]);

            var contentVaultAPIUrl =
             $@"{CustomConfigurationProvider.AppSettings("ContentValutApiUrl")}container/getFileAsStream";

            var fileName = Path.GetFileName(contextFileString);
            using (WebClient client = new WebClient())
            {
                client.Headers.Add("Path-To-Download", contextFileString);
                var bytedata = client.DownloadData(contentVaultAPIUrl);
                MemoryStream buffer = new MemoryStream();
                buffer.Write(bytedata, 0, bytedata.Length);
                buffer.Position = 0;
                var response = ProcessFile(buffer, fileName);
                return Request.CreateErrorResponse(HttpStatusCode.OK, JsonConvert.SerializeObject(response));
            }
        }

        [HttpPost, Route("api/documentParser/getStatus")]
        public FileResponse getConversionStatus(FileResponse request)
        {
            request.clientIdentifier = dbPointer;
            var response = AppHelpers.getIoHelper().getConversionStatus(request);
            if (response.noOfPages == response.pagesConverted && response.conversationStatus == ConvertionStatus.COMPLETED)
            {
                /*if (response.convertedPagesInfo.Count > 0)
                {
                    string url = response.convertedPagesInfo[0].pageUrl;
                    if (url.EndsWith("tincan.xml", StringComparison.InvariantCultureIgnoreCase))
                    {
                        var lrsConfig = AppHelpers.getIoHelper()
                            .getxAPIURl(url, sessionIdentity.User, request.contextId);
                        response.convertedPagesInfo[0].pageUrl = lrsConfig.activityUrl;
                        response.convertedPagesInfo[0].previewUrl = lrsConfig.activityUrl;
                    }
                }*/
                AppHelpers.getIoHelper().deleteQueue(request.conversionToken);
            }
            return response;
        }

        [HttpPost, Route("api/documentParser/abortFileProcessingOperation")]
        public bool abortFileProcessingOperation(FileResponse request)
        {
            if (request.isConversionRequired)
            {
                getDocumentParserClient().stopConversion(request.conversionToken);
                AppHelpers.getIoHelper().deleteQueue(request.conversionToken);
            }
            FileOperationsContext context = FileOperationsContext.getContext(request.contextId, request.contextType, Db, userId, request.uploadedFor);
            context.clearEarlierActivities(Db, request.attachmentId);
            Db.SaveChanges();
            return true;
        }

        [HttpPost, Route("api/documentParser/uploadFroalaFile")]
        public dynamic uploadFroalaFile()
        {
            if (!Request.Content.IsMimeMultipartContent())
            {
                throw AppHelpers.getHttpException(HttpStatusCode.UnsupportedMediaType, "", "");
            }

            try
            {

                if (HttpContext.Current.Request.Files.AllKeys.Any())
                {
                    var ioHelper = AppHelpers.getIoHelper();

                    HttpPostedFile postedFile = HttpContext.Current.Request.Files["postedFile"];

                    string[] splittedFileName = postedFile.FileName.Split('.');
                    string uploadedFilename = splittedFileName.First() ?? "";
                    string uploadedFileExtention = splittedFileName.Last() ?? "";
                    if (getFileType(uploadedFileExtention) != FileTypes.IMAGE)
                    {
                        return Request.CreateResponse(HttpStatusCode.BadRequest, APIResponseErrors.DIS_Common_002.Message);
                    }
                    string fileName = uploadedFilename + "_" + DateTime.UtcNow.Ticks.ToString() + "." + uploadedFileExtention;

                    string uploadedFileUrl = ioHelper.saveFile("FroalaFiles/" + fileName, postedFile.InputStream, MimeMapping.GetMimeMapping(fileName), false);
                    string baseUrl = $"{CustomConfigurationProvider.AppSettings("blobURL")}/{CustomConfigurationProvider.AppSettings("publicContainer")}/";
                    string responseUrl = baseUrl + uploadedFileUrl;
                    var response = new { link = responseUrl };
                    return response;
                }
                else
                {
                    return Request.CreateResponse(HttpStatusCode.BadRequest, "No files selected");
                }
            }
            catch (Exception ex)
            {
                string message = ex.Message;

                return Request.CreateErrorResponse(HttpStatusCode.InternalServerError, ex);
            }
        }

        #region utils 

        private DocumentParserClient getDocumentParserClient()
        {
            BasicHttpBinding binding = new BasicHttpBinding(BasicHttpSecurityMode.TransportCredentialOnly);
            var documentServiceUrl = CustomConfigurationProvider.AppSettings("documentConvertorService");
            if (documentServiceUrl.StartsWith("https:"))
            {
                binding.Security.Transport.ClientCredentialType = HttpClientCredentialType.None;
                binding.Security.Mode = BasicHttpSecurityMode.Transport;
            }
            else
            {
                binding.Security.Transport.ClientCredentialType = HttpClientCredentialType.Windows;
            }

            EndpointAddress remoteAddress =
                new EndpointAddress(documentServiceUrl);
            return new DocumentParserClient(binding, remoteAddress);
        }
        private PageSize getFileDimension(Stream stream, string fileType)
        {
            switch (fileType)
            {
                case "bmp":
                case "jpg":
                case "png":
                case "gif":
                case "heic":
                case "jpeg":
                    Image img = Image.FromStream(stream);
                    return new PageSize
                    {
                        width = img.Width,
                        height = img.Height
                    };

            }
            return new PageSize();
        }
        private bool shouldParseDocument(FileTypes fileType)
        {
            switch (fileType)
            {
                case FileTypes.PPT:
                case FileTypes.DOC:
                case FileTypes.PDF:
                case FileTypes.HTML:
                    return true;
                default:
                    return false;
            }
        }
        private FileTypes getFileType(string fileExtention)
        {
            switch (fileExtention.ToLower())
            {
                case "pdf":
                    return FileTypes.PDF;
                case "ppt":
                case "pptx":
                    return FileTypes.PPT;
                case "doc":
                case "docx":
                    return FileTypes.DOC;
                case "mp3":
                    return FileTypes.AUDIO_HTML5;
                case "mp4":
                case "webm":
                case "mov":
                    return FileTypes.VIDEO_HTML5;
                case "bmp":
                case "png":
                case "jpg":
                case "jpeg":
                case "heic":
                    return FileTypes.IMAGE;
                case "zip":
                    return FileTypes.HTML;
                default:
                    return FileTypes.FILENOTSUPPORTED;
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
    }

    public static class FileSignatures
    {
        public const string PDF = "25-50-44-46";
        public const string DOCUMENT = "D0-CF-11-E0-A1-B1-1A-E1";
        public const string COMPRESSEDDOCUMENT = "50-4B-03-04";
        public const string AUDIO_HTML5 = "49-44-33";
        public const string AUDIO_WAV_HTML5 = "52-49-46";
        public const string AUDIO_MPEG = "^FF-F[0-9].*";
        public const string VIDEO_HTML5 = "00-00-00-18-66-74-79-70-6D-70-34-32";
        public const string VIDEO = "6D-6F-6F-76";

        //Audio recorded from MediaService API in javascript
        //has signature similar to video webm with "-" instead of " "
        //to cater for both cases, VIDEO_WEBM has been converted to regex string
        //and all the places it is being used, the match has been changed to regex match
        public const string VIDEO_WEBM = "^1A[ -]45[ -]DF[ -]A3";

        public const string IMAGE_JPG = "FF-D8-FF-E1";
        public const string IMAGE_JPEG = "FF-D8-FF-E0";
        public const string IMAGE_PNG = "89-50-4E-47";
        public const string IMAGE_BMP = "42-4D";
    }
    // ContextType is already defined in corelib this only covers the conflicting context type
    public enum ContextTypes_Batch_Proof_Attachment
    {
        BATCH_PROOF_ATTACHMENT = 9,
    }
    #endregion
}