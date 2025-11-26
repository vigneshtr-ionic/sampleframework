using System;
using System.Collections.Concurrent;
using System.IO;
using System.Threading;
using DocumentManagerService.Classes.Helpers;
using DocumentManagerService.Classes.Model;

namespace DocumentManagerService.Classes.DocumentParser
{
    public class DocumentParsingManager
    {
        /// <summary>
        /// This is used to track progress of the document being processed
        /// </summary>
        private static readonly ConcurrentDictionary<string, DocumentParserMeta> ConversionTrackerDictionary =
            new ConcurrentDictionary<string, DocumentParserMeta>();

        public FileResponse ParseDocument<T>(IDocumentParser<T> documentParser, Stream ms,
            DocumentParserMeta documentMeta, IIoHelper helper) where T : new()
        {
            T fileStream;

            //assign a fileid
            documentMeta.TokenId = new Guid(documentMeta.FileResponse.conversionToken);
            documentMeta.IsProcessed = false;

            //bind all notification events
            documentParser.FileConversionProgressChanged += OnFileConversionProgressChanged<T>;
            documentParser.FileConversionCompleted += OnFileConversionCompleted<T>;
            documentParser.FileConversionCancelled += OnFileConversionCancelled<T>;

            documentParser.UpdateDocumentMeta(ms, ref documentMeta, out fileStream);
            // helper.createQueue(documentMeta.TokenId.ToString(), documentMeta.FileResponse);
            ConversionTrackerDictionary.TryAdd(documentMeta.FileResponse.conversionToken, documentMeta);

            //start the document conversion process
            new Thread(() => documentParser.ParseDocument(fileStream, documentMeta)).Start();
            return documentMeta.FileResponse;
        }

        private void OnFileConversionCancelled<T>(object sender, FileConversionCancelledEventArgs args)
            where T : new()
        {
            DocumentParserMeta documentMeta;
            ConversionTrackerDictionary.TryRemove(args.FileTokenId, out documentMeta);
            var documentParser = sender as IDocumentParser<T>;
            if (documentParser != null) documentParser.ClearAllFiles(documentMeta);
        }

        private void OnFileConversionCompleted<T>(object sender, FileConversionCompletedEventArgs args)
            where T : new()
        {
            DocumentParserMeta documentMeta;
            ConversionTrackerDictionary.TryGetValue(args.FileTokenId, out documentMeta);
            if (documentMeta != null)
            {
                args.DocumentParserMeta.IsProcessed = true;
                ConversionTrackerDictionary.TryUpdate(args.FileTokenId, args.DocumentParserMeta, documentMeta);
            }
        }

        private void OnFileConversionProgressChanged<T>(object sender, FileConversionProgressEventArgs args)
            where T : new()
        {
            DocumentParserMeta documentMeta;
            ConversionTrackerDictionary.TryGetValue(args.FileTokenId, out documentMeta);
            if (documentMeta != null)
            {
                ConversionTrackerDictionary.TryUpdate(args.FileTokenId, args.DocumentParserMeta, documentMeta);
            }
        }

        public bool StopConversion(string tokenId)
        {
            try
            {
                DocumentParserMeta documentMeta;
                ConversionTrackerDictionary.TryGetValue(tokenId, out documentMeta);
                if (documentMeta == null) return false;
                return documentMeta.StopFileConversion();
            }
            catch
            {
                return false;
            }
        }

        public FileResponse GetProgress(FileResponse response)
        {
            DocumentParserMeta documentMeta;
            var fileTokenId = Guid.Parse(response.conversionToken);
            if (AppHelper.isCloud)
            {
                IIoHelper ioHelper = AppHelper.getIOHelper();
                /* var responsetoSend = ioHelper.getConversionStatus(response);
                 if (responsetoSend.noOfPages <= responsetoSend.pagesConverted)
                 {
                     ioHelper.deleteQueue(response.tokenId);
                 }
                 return responsetoSend;
                 */
                return response;
            }
            ConversionTrackerDictionary.TryGetValue(response.conversionToken, out documentMeta);
            if (documentMeta == null) return new FileResponse();
            if (documentMeta.IsProcessed)
            {
                ConversionTrackerDictionary.TryRemove(response.conversionToken, out documentMeta);
            }
            return documentMeta.FileResponse;
        }


    }
}