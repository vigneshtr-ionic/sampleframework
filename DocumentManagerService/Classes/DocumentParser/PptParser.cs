using System;
using System.Collections.Generic;
using System.Drawing;
using System.Drawing.Imaging;
using System.IO;
using APIService.Models.Requests;
using Aspose.Slides;
using DocumentManagerService.Classes.Helpers;
using DocumentManagerService.Classes.Model;

namespace DocumentManagerService.Classes.DocumentParser
{
    public class PptParser<T> : ParserBase<T>
        where T : class, new()
    {
        private static readonly object lockObject = new object();
        public PptParser(IIoHelper ioHelper)
            : base(ioHelper)
        { }

        public override void UpdateDocumentMeta(Stream ms, ref DocumentParserMeta documentMeta, out T document)
        {
            AppHelper.ApplyAsposeLicense("PPT");
            ms.Position = 0;
            var fileStream = new Presentation(ms);
            lock (lockObject)
            {
                if (documentMeta.FileResponse == null)
                {
                    documentMeta.FileResponse = new FileResponse();
                }
                documentMeta.FileResponse.basePath = documentMeta.OutputContentPath;
                documentMeta.FileResponse.pagesConverted = 0;
                documentMeta.FileResponse.noOfPages = fileStream.Slides.Count;
                documentMeta.FileResponse.conversationStatus = ConvertionStatus.INPROGRESS;
                if (typeof(T) == typeof(Presentation))
                {
                    documentMeta.FileResponse.fileType = FileTypes.PPT;
                    document = fileStream as T;
                }
                else
                {
                    ms.Position = 0;
                    document = ms as T;
                    documentMeta.FileResponse.fileType = FileTypes.PPT;
                }
            }
        }


        public override void ParseDocument(T fileStream, DocumentParserMeta documentMeta)
        {
            ParseDocument(fileStream as Presentation, documentMeta, IoHelper);
        }

        public void ParseDocument(Presentation fileStream, DocumentParserMeta documentMeta,
            IIoHelper ioHelper)
        {
            var i = 0;
            var sz = fileStream.SlideSize.Size.ToSize();
            var convertedPagesInfo = new List<ConvertedPageInfo>();
            string actualImageUrl = "";
            ConvertedPageInfo pageInfo = new ConvertedPageInfo();
            foreach (Slide slide in fileStream.Slides)
            {
                if (!documentMeta.IsFileConversionStopped())
                {
                    Image img = slide.GetThumbnail(sz);

                    MemoryStream ms = new MemoryStream();
                    img.Save(ms, ImageFormat.Jpeg);
                    ms.Seek(0, SeekOrigin.Begin);
                    actualImageUrl = IoHelper.saveFile(String.Format("{0}/{1}.jpg", documentMeta.OutputFolderPath, i),
                        ms,
                        ImageContentType);
                    pageInfo = new ConvertedPageInfo
                    {
                        pageUrl = actualImageUrl,
                        pageSize = new PageSize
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
                    pageInfo.previewSize = new PageSize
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


        public override void ClearAllFiles(DocumentParserMeta documentMeta)
        {
            if (AppHelper.isCloud)
            {
                //delete the ppt file
                //Need to implement
                /*  IoHelper.deleteFileorFolder(
                      String.Format("{0}{1}{2}", documentMeta.InputFileStoragePath, documentMeta.FileId,
                          documentMeta.FileExtension), false);*/
            }
            base.ClearAllFiles(documentMeta);
        }

        public override void DeleteFiles(ParsedFilesDeleteRequest deleteRequest, bool isCloud)
        {
            if (isCloud)
            {
                base.DeleteFiles(deleteRequest, true);
                return;
            }
            else
            {
                foreach (var pageIndex in deleteRequest.pagesToDelete)
                {
                    //Need to implement
                    /* IoHelper.deleteFileorFolder(String.Format("{0}/Thumbnail/th{1}.png", deleteRequest.basePath, pageIndex + 1), false);
                     IoHelper.deleteFileorFolder(String.Format("{0}/Fullscale/fs{1}.png", deleteRequest.basePath, pageIndex + 1), false);*/
                }
            }

        }
    }
}