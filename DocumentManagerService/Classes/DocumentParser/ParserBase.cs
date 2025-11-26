using System;
using System.Configuration;
using System.Drawing;
using System.IO;
using System.Net;
using System.Runtime.Serialization.Json;
using System.Text;
using System.Web;
using APIService.Models.Requests;
using Aspose.Pdf;
using DocumentManagerService.Classes.Helpers;
using DocumentManagerService.Classes.Model;
using Newtonsoft.Json;


namespace DocumentManagerService.Classes.DocumentParser
{
    public abstract class ParserBase<T> : IDocumentParser<T>
        where T : new()
    {
        protected const string ImageContentType = "image/jpg";
        protected const string HtmlContentType = "text/html";
        protected string SlideGoConvertorURL;
        protected SizeF ThumbnailImageSize = new SizeF(244, 316);
        protected IIoHelper IoHelper { get; set; }
        protected ParserBase(IIoHelper ioHelper)
        {
            IoHelper = ioHelper;
            SlideGoConvertorURL = ConfigurationManager.AppSettings["SlideGoConvertorService"];
        }

        protected static Bitmap ResizeImage(Bitmap originalImage, SizeF size)
        {
            var resizeRatio = Math.Min(size.Width / originalImage.Width, size.Height / originalImage.Height);
            var width = (int)Math.Floor(resizeRatio * originalImage.Width);
            var height = (int)Math.Floor(resizeRatio * originalImage.Height);
            return new Bitmap(originalImage, width, height);
        }

       

        protected static Stream GenerateStreamFromString(string s)
        {
            var stream = new MemoryStream();
            var writer = new StreamWriter(stream);
            writer.Write(s);
            writer.Flush();
            stream.Position = 0;
            return stream;
        }

        public abstract void UpdateDocumentMeta(Stream ms, ref DocumentParserMeta documentMeta, out T document);

        public abstract void ParseDocument(T fileStream, DocumentParserMeta documentMeta);

        public void NotifyProgressChange(DocumentParserMeta documentMeta)
        {
            IoHelper.updateConversionStatus(documentMeta.FileResponse.conversionToken, documentMeta);
            if (FileConversionProgressChanged != null)
            {
                FileConversionProgressChanged(this, new FileConversionProgressEventArgs()
                {
                    FileTokenId = documentMeta.FileResponse.conversionToken,
                    DocumentParserMeta = documentMeta
                });
            }
        }

        public void NotifyCancellation(DocumentParserMeta documentMeta)
        {
            if (FileConversionCancelled != null)
            {
                FileConversionCancelled(this, new FileConversionCancelledEventArgs()
                {
                    FileTokenId = documentMeta.FileResponse.conversionToken
                });
            }
        }

        public void NotifyCompletion(DocumentParserMeta documentMeta)
        {
            documentMeta.FileResponse.conversationStatus = ConvertionStatus.COMPLETED;
            
            if (FileConversionCompleted != null)
            {
                FileConversionCompleted(this, new FileConversionCompletedEventArgs()
                {
                    FileTokenId = documentMeta.FileResponse.conversionToken,
                    DocumentParserMeta = documentMeta
                });
            }
          
            var responseData = JsonConvert.SerializeObject(documentMeta.FileResponse);
            WebClient webClient = new WebClient
            {
                Headers = {["Content-type"] = "application/json"},
                Encoding = Encoding.UTF8
            };
            string response = webClient.UploadString(ConfigurationManager.AppSettings["callBackURL"], "POST", responseData);
            IoHelper.updateConversionStatus(documentMeta.FileResponse.conversionToken, documentMeta); // pushing message at last so that conversion message is pushed. 
        }

        public virtual void ClearAllFiles(DocumentParserMeta documentMeta)
        {
            //Need to implement
            //            IoHelper.deleteFileorFolder(documentMeta.OutputFolderPath, true);
            //TODO: consume new method in iohelper to clear all files
        }

        public event FileConversionProgressEventHandler FileConversionProgressChanged;

        public event FileConversionCompletedEventHandler FileConversionCompleted;

        public event FileConversionCancelledEventHandler FileConversionCancelled;

        public virtual void DeleteFiles(ParsedFilesDeleteRequest deleteRequest, bool isCloud)
        {
            foreach (var pageIndex in deleteRequest.pagesToDelete)
            {
                //Need to implement
                /* IoHelper.deleteFileorFolder(String.Format("{0}/{1}.jpg", deleteRequest.basePath, pageIndex), false);
                 IoHelper.deleteFileorFolder(String.Format("{0}/{1}_th.jpg", deleteRequest.basePath, pageIndex), false);*/
            }
        }

    }
}