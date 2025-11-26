using System;

namespace DocumentManagerService.Classes.DocumentParser
{
    public abstract class FileConversionEventArgs
    {
        public string FileTokenId { get; set; }
    }

    public class FileConversionProgressEventArgs : FileConversionEventArgs
    {
        public DocumentParserMeta DocumentParserMeta { get; set; }
    }

    public class FileConversionCompletedEventArgs : FileConversionEventArgs
    {
        public DocumentParserMeta DocumentParserMeta { get; set; }
    }

    public class FileConversionCancelledEventArgs : FileConversionEventArgs
    {
    }
}