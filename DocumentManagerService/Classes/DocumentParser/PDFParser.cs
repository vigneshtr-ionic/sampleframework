using System;
using System.Collections.Generic;
using System.Drawing;
using System.Drawing.Imaging;
using System.IO;
using Aspose.Pdf;
using Aspose.Pdf.Devices;
using DocumentManagerService.Classes.Helpers;
using DocumentManagerService.Classes.Model;

namespace DocumentManagerService.Classes.DocumentParser
{
    public class PdfParser : ParserBase<Document>
    {
        private static readonly object lockObject = new object();

        public PdfParser(IIoHelper ioHelper) : base(ioHelper)
        {
        }

        public override void UpdateDocumentMeta(Stream ms, ref DocumentParserMeta documentMeta, out Document fileStream)
        {
            AppHelper.ApplyAsposeLicense("PDF");
            fileStream = new Document(ms);
            lock (lockObject)
            {
                if (documentMeta.FileResponse == null)
                {
                    documentMeta.FileResponse = new FileResponse();
                }
                documentMeta.FileResponse.basePath = documentMeta.OutputContentPath;
                documentMeta.FileResponse.fileType = FileTypes.PDF;
                documentMeta.FileResponse.conversationStatus = ConvertionStatus.INPROGRESS;
                documentMeta.FileResponse.pagesConverted = 0;
                documentMeta.FileResponse.noOfPages = fileStream.Pages.Count;
                NotifyProgressChange(documentMeta);
                //documentMeta.FileResponse.conversionToken = documentMeta.TokenId.ToString();
            }
        }

        public override void ParseDocument(Document fileStream, DocumentParserMeta documentMeta)
        {
            Bitmap img;
            var convertedPagesInfo = new List<ConvertedPageInfo>();
            ConvertedPageInfo pageInfo = new ConvertedPageInfo();
            string actualImageUrl = "";


            for (int pageCount = 1, i = 0; pageCount <= fileStream.Pages.Count; pageCount++)
            {
                if (!documentMeta.IsFileConversionStopped())
                {
                    var resolution = new Resolution(150);
                    var jpgDevice = new JpegDevice(resolution);
                    Stream ms = new MemoryStream();
                    jpgDevice.Process(fileStream.Pages[pageCount], ms);
                    ms.Seek(0, SeekOrigin.Begin);
                    actualImageUrl = IoHelper.saveFile(String.Format("{0}/{1}.jpg", documentMeta.OutputFolderPath, i),
                        ms,
                        ImageContentType);
                    img = new Bitmap(ms);

                    pageInfo = new ConvertedPageInfo
                    {
                        pageUrl = actualImageUrl,
                        pageSize = new Model.PageSize
                        {
                            width = img.Width,
                            height = img.Height
                        }
                    };
                    convertedPagesInfo.Add(pageInfo);
                    Bitmap resizedImage = ResizeImage(new Bitmap(ms), ThumbnailImageSize);
                    MemoryStream resizedImageStream = new MemoryStream();
                    resizedImage.Save(resizedImageStream, ImageFormat.Jpeg);
                    resizedImageStream.Seek(0, SeekOrigin.Begin);

                    pageInfo.previewUrl = IoHelper.saveFile(String.Format("{0}/{1}_th.jpg", documentMeta.OutputFolderPath, i),
                         resizedImageStream, ImageContentType);
                    img = new Bitmap(resizedImageStream);
                    pageInfo.previewSize = new Model.PageSize
                    {
                        width = img.Width,
                        height = img.Height
                    };
                    i++;

                    documentMeta.FileResponse.pagesConverted = i;
                    NotifyProgressChange(documentMeta);
                }
                else
                {
                    NotifyCancellation(documentMeta);
                    return;
                }
            }
            documentMeta.FileResponse.convertedPagesInfo = convertedPagesInfo;
            NotifyCompletion(documentMeta);

        }
    }
}