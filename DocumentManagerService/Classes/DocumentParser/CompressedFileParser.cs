using System;
using System.Collections.Generic;
using System.IO;
using System.IO.Compression;
using System.Linq;
using System.Net;
using System.Web;
using System.Xml;
using Aspose.Pdf;
using DocumentManagerService.Classes.Helpers;
using DocumentManagerService.Classes.Model;

namespace DocumentManagerService.Classes.DocumentParser
{
    public class CompressedFileParser : ParserBase<ZipDocument>
    {
        private static readonly object lockObject = new object();

        public CompressedFileParser(IIoHelper ioHelper) : base(ioHelper)
        {
        }

        public override void UpdateDocumentMeta(Stream ms, ref DocumentParserMeta documentMeta, out ZipDocument fileStream)
        {

            fileStream = new ZipDocument(ms);

            lock (lockObject)
            {


                if (documentMeta.FileResponse == null)
                {
                    documentMeta.FileResponse = new FileResponse();
                }
                documentMeta.FileResponse.basePath = documentMeta.OutputContentPath;
                documentMeta.FileResponse.fileType = FileTypes.HTML;
                documentMeta.FileResponse.conversationStatus = ConvertionStatus.NOTSTARTED;
                documentMeta.FileResponse.pagesConverted = 0;
                documentMeta.FileResponse.noOfPages = 0;
                NotifyProgressChange(documentMeta);
            }
        }

        public override void ParseDocument(ZipDocument fileStream, DocumentParserMeta documentMeta)
        {
            string basePath = AppDomain.CurrentDomain.BaseDirectory + "temp\\";
            var folderPath = basePath +
                             documentMeta.FileResponse.basePath;
            if (!Directory.Exists(folderPath))
            {
                Directory.CreateDirectory(folderPath);
            }
            fileStream.ExtractToDirectory(folderPath);
            string[] files = Directory.GetFiles(folderPath, "*", SearchOption.AllDirectories);
            List<string> filePathtoReturn = new List<string>();
            List<string> xmlFiles = new List<string>();
            List<string> tincanFiles = new List<string>();
            List<string> filePaths = new List<string>();
            string blobUri;
            documentMeta.FileResponse.conversationStatus = ConvertionStatus.INPROGRESS;
            documentMeta.FileResponse.noOfPages = files.Length;
            byte[] fileContent;
            foreach (string file in files)
            {
                fileContent = File.ReadAllBytes(file);
                blobUri = IoHelper.saveFile(file.Replace(basePath, ""), fileContent, MimeMapping.GetMimeMapping(file), documentMeta.FileResponse.isPrivate);
                blobUri = HttpUtility.UrlDecode(blobUri);
                blobUri = blobUri.Replace(@"\", "/");
                if (Path.GetExtension(file) == ".html" || Path.GetExtension(file) == ".htm")
                {
                    filePathtoReturn.Add(blobUri);
                }
                else if (file.ToLower().IndexOf("imsmanifest.xml", StringComparison.Ordinal) != -1)
                {
                    xmlFiles.Add(blobUri);
                }
                else if (file.ToLowerInvariant().IndexOf("tincan.xml", StringComparison.InvariantCultureIgnoreCase) !=
                         -1)
                {
                    tincanFiles.Add(blobUri);
                }
                if (file.ToLower().IndexOf($"{Path.GetFileNameWithoutExtension(documentMeta.InputFileName).ToLower()}.html", StringComparison.Ordinal) != -1)
                {
                    filePaths.Add(blobUri);
                }
                documentMeta.FileResponse.pagesConverted++;
                NotifyProgressChange(documentMeta);
            }
            if (xmlFiles.Count > 0)
            {
                string xmlString;
                /*   using (var webClient = new WebClient())
                   {
                       xmlString = webClient.DownloadString(IoHelper.getSharedAccessUrl(xmlFiles[0]));
                   }*/
                var stream = IoHelper.getFileAsStream(xmlFiles[0], documentMeta.FileResponse.isPrivate);
                using (StreamReader reader = new StreamReader(stream))
                {
                    xmlString = reader.ReadToEnd();
                }

                string htmlFileToReturn = "abcdefgh";
                using (var xmlreader = XmlReader.Create(new StringReader(xmlString)))
                {
                    while (xmlreader.Read())
                    {
                        if (xmlreader.NodeType != XmlNodeType.Element)
                            continue;
                        if (xmlreader.Name.ToLower() == "resource")
                        {
                            htmlFileToReturn = xmlreader.GetAttribute("href");
                            //htmlFileToReturn = htmlFileToReturn.Replace(@"\", "/");
                            break;
                        }
                    }
                }

                if (htmlFileToReturn != "abcdefgh")
                {
                    filePathtoReturn.Clear();
                    filePathtoReturn.Add(HttpUtility.UrlDecode(xmlFiles[0]));
                }

                //foreach (string htmlpath in filePathtoReturn)
                //{
                //    if (htmlpath.IndexOf(htmlFileToReturn, StringComparison.Ordinal) != -1)
                //    {
                //        string scormPlayerUrl = xmlFiles[0];// IoHelper.getScromPlayerUrl(xmlFiles[0], documentMeta.FileResponse.isPrivate); 
                //                                            //IoHelper.uploadScormTemplate(htmlpath, documentMeta.FileResponse.basePath, documentMeta.FileResponse.isPrivate);
                //        filePathtoReturn.Clear();
                //        filePathtoReturn.Add(HttpUtility.UrlDecode(scormPlayerUrl));
                //        break;
                //    }
                //}


            }
            else if (tincanFiles.Count > 0)
            {
                string htmlFileToReturn = "abcdefgh";
                string xmlString;
                var stream = IoHelper.getFileAsStream(tincanFiles[0], documentMeta.FileResponse.isPrivate);
                using (StreamReader reader = new StreamReader(stream))
                {
                    xmlString = reader.ReadToEnd();
                }

                using (var xmlreader = XmlReader.Create(new StringReader(xmlString)))
                {
                    while (xmlreader.Read())
                    {
                        if (xmlreader.NodeType != XmlNodeType.Element)
                            continue;
                        if (xmlreader.Name.ToLower() == "activity")
                        {
                            htmlFileToReturn = xmlreader.GetAttribute("id");
                            //htmlFileToReturn = htmlFileToReturn.Replace(@"\", "/");
                            break;
                        }
                    }
                }

                if (htmlFileToReturn != "abcdefgh")
                {
                    filePathtoReturn.Clear();
                    filePathtoReturn.Add(HttpUtility.UrlDecode(tincanFiles[0]));
                }
            }
            else if (filePaths.Count != 0)
            {
                filePathtoReturn = filePaths;
            }
            /* if (filePathtoReturn.Count > 1)
             {
                 string urlToReturn = "";
                 int len = -1;
                 foreach (string url in filePathtoReturn)
                 {
                     if (url.Length >= len && len != -1) continue;
                     urlToReturn = url;
                     len = url.Length;
                 }
                 filePathtoReturn.Clear();
                 filePathtoReturn.Add(urlToReturn);
             }*/
            Directory.Delete(folderPath, true);
            documentMeta.FileResponse.convertedPagesInfo = new List<ConvertedPageInfo>();
            foreach (string url in filePathtoReturn)
            {
                var pageInfo = new ConvertedPageInfo
                {
                    pageUrl = url,
                    previewUrl = url,
                    pageSize = new Model.PageSize
                    {
                        width = 0,
                        height = 0
                    }
                };
                documentMeta.FileResponse.convertedPagesInfo.Add(pageInfo);
            }
            NotifyCompletion(documentMeta);
        }
    }
}