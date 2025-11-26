using System;
using DocumentManagerService.Classes.Model;

namespace DocumentManagerService.Classes.DocumentParser
{
    [Serializable]
    public class DocumentParserMeta
    {
        private bool _stopProcessing;
        private static readonly object _lockObj = new object();
        private int contextType { get; set; }
        private int contextId { get; set; }
        public String OutputFolderPath { get; set; }
        public String OutputContentPath { get; set; }
        public String InputFileStoragePath { get; set; }
        public String InputFileName { get; set; }
        public String FileExtension { get; set; }
        public String FileId { get; set; }
        public Guid TokenId { get; set; }
        public bool IsProcessed { get; set; }
        public FileResponse FileResponse { get; set; }
        public String SlideGoConverterWatchPath { get; set; }
        // public TOCUser User { get; set; }

        public bool StopFileConversion()
        {
            try
            {
                lock (_lockObj)
                {
                    _stopProcessing = true;
                }
                return true;
            }
            catch
            {
                return false;
            }
        }

        public bool IsFileConversionStopped()
        {
            lock (_lockObj)
            {
                return _stopProcessing;
            }
        }


        

    }
}