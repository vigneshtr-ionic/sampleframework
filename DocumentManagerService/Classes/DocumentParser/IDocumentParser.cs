using System.IO;
using DocumentManagerService.Classes.Model;

namespace DocumentManagerService.Classes.DocumentParser
{
    public delegate void FileConversionProgressEventHandler(object sender, FileConversionProgressEventArgs args);
    public delegate void FileConversionCompletedEventHandler(object sender, FileConversionCompletedEventArgs args);
    public delegate void FileConversionCancelledEventHandler(object sender, FileConversionCancelledEventArgs args);
    public interface IDocumentParser<T> 
    {
        void UpdateDocumentMeta(Stream ms, ref DocumentParserMeta documentMeta, out T document);
        void ParseDocument(T fileStream, DocumentParserMeta documentMeta);
        void ClearAllFiles(DocumentParserMeta documentMeta);
        
        event FileConversionProgressEventHandler FileConversionProgressChanged;
        event FileConversionCompletedEventHandler FileConversionCompleted;
        event FileConversionCancelledEventHandler FileConversionCancelled;
    }
}
