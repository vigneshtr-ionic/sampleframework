using System;
using System.Collections.Generic;
using System.Drawing;
using System.Drawing.Imaging;
using System.IO;
using Aspose.Words;
using Aspose.Words.Saving;
using DocumentManagerService.Classes.Helpers;
using DocumentManagerService.Classes.Model;

namespace DocumentManagerService.Classes.DocumentParser
{
    public class WordDocParser : ParserBase<Document>
    {
        private static readonly object lockObject = new object();

        public WordDocParser(IIoHelper ioHelper) : base(ioHelper)
        {
        }

        public override void UpdateDocumentMeta(Stream ms, ref DocumentParserMeta documentMeta, out Document fileStream)
        {
            AppHelper.ApplyAsposeLicense("DOC");
            fileStream = new Document(ms);
            lock (lockObject)
            {
                if (documentMeta.FileResponse == null)
                {
                    documentMeta.FileResponse = new FileResponse();
                }
                documentMeta.FileResponse.basePath = documentMeta.OutputContentPath;
                documentMeta.FileResponse.fileType = FileTypes.DOC;
                documentMeta.FileResponse.pagesConverted = 0;
                documentMeta.FileResponse.conversationStatus = ConvertionStatus.INPROGRESS;
                documentMeta.FileResponse.noOfPages = fileStream.PageCount;
                //documentMeta.FileResponse.conversionToken = documentMeta.TokenId.ToString();
            }
        }

        public override void ParseDocument(Document fileStream, DocumentParserMeta documentMeta)
        {
            var Iso = new ImageSaveOptions(SaveFormat.Jpeg) { JpegQuality = 100 };
            NodeCollection comments = fileStream.GetChildNodes(NodeType.Comment, true);
            comments.Clear();
            var pageCount = fileStream.PageCount;
            Bitmap img;
            var convertedPagesInfo = new List<ConvertedPageInfo>();
            ConvertedPageInfo pageInfo = new ConvertedPageInfo();
            string actualImageUrl = "";
            for (int i = 0; i < pageCount; i++)
            {
                if (!documentMeta.IsFileConversionStopped())
                {
                    Iso.PageIndex = i;

                    MemoryStream ms = new MemoryStream();
                    fileStream.Save(ms, Iso);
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
                    pageInfo.previewUrl = 
                        IoHelper.saveFile(String.Format("{0}/{1}_th.jpg", documentMeta.OutputFolderPath, i),
                            resizedImageStream, ImageContentType);
                    img = new Bitmap(resizedImageStream);
                    pageInfo.previewSize = new Model.PageSize
                    {
                        width = img.Width,
                        height = img.Height
                    };

                    documentMeta.FileResponse.pagesConverted = i + 1;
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