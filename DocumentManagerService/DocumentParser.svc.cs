using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.IO;
using System.Threading;
using Aspose.Pdf.Facades;
using Aspose.Slides;
using Aspose.Words;
using DocumentManagerService.Classes.DocumentParser;
using DocumentManagerService.Classes.Model;
using DocumentManagerService.Classes.Helpers;

namespace DocumentManagerService
{
    public class DocumentParser : IDocumentParser
    {
        private static DocumentParsingManager _documentParsingManager = new DocumentParsingManager();
        public static int pagesProcessed { get; set; }
        public static List<ConvertedPageInfo> convertedPagesSizeInfo { get; set; }
        public static Exception contentProcessException { get; set; }
        public bool startConverion(string queueid)
        {
            initiateConversion(queueid);
            return true;
        }

        public bool stopConversion(string queueId)
        {
            return _documentParsingManager.StopConversion(queueId);
        }

        public bool isPasswordProtected(UploadedFileInfo fileInfo)
        {
            Stream fileStream = new MemoryStream(fileInfo.fileStream);
            switch ((FileTypes)fileInfo.uploadedFileType)
            {
                case FileTypes.DOC:
                    AppHelper.ApplyAsposeLicense("DOC");
                    FileFormatInfo fileFormatInfo = FileFormatUtil.DetectFileFormat(fileStream);
                    return fileFormatInfo.IsEncrypted;
                case FileTypes.PDF:
                    AppHelper.ApplyAsposeLicense("PDF");
                    PdfFileInfo pdfFileInfo = new PdfFileInfo(fileStream);
                    return pdfFileInfo.HasOpenPassword;
                case FileTypes.PPT:
                    AppHelper.ApplyAsposeLicense("PPT");
                    try
                    {
                        Presentation ppt = new Presentation(fileStream);
                    }
                    catch (Exception ex) //There is no staright forward way to find whether the document is password proteced
                    {
                        Debug.WriteLine(ex.Message);
                        return true;
                    }
                    return false;
                case FileTypes.HTML:
                    return false;
            }
            return false;
        }

        public bool uploadToMediaServices(MediaInfo request)
        {
            LogHelper.loginfo("Starting Thread", request);
            new Thread(() => MediaServiceParser.uploadandGetUrl(request, AppHelper.getIOHelper())).Start();
            LogHelper.loginfo("Thread Started", request);
            return true;
        }

        private void initiateConversion(string queueid)
        {
            IIoHelper helper = AppHelper.getIOHelper();
            DocumentParserMeta documentMeta = helper.getFileDetails(queueid);
            var fileType = documentMeta.FileResponse.fileType;
            var buffer = helper.downloadFile(documentMeta.FileResponse.basePath, documentMeta.FileResponse.fileName, documentMeta.FileResponse.isPrivate);

            switch (fileType)
            {
                case FileTypes.PDF:
                    _documentParsingManager.ParseDocument(new PdfParser(helper), buffer, documentMeta, helper);
                    break;
                case FileTypes.DOC:
                    _documentParsingManager.ParseDocument(new WordDocParser(helper), buffer, documentMeta, helper);
                    break;
                case FileTypes.PPT:
                    _documentParsingManager.ParseDocument(new PptParser<Presentation>(helper), buffer, documentMeta, helper);
                    break;
                case FileTypes.HTML:
                    _documentParsingManager.ParseDocument(new CompressedFileParser(helper), buffer,
                        documentMeta, helper);
                    break;
            }
        }

    }
}
