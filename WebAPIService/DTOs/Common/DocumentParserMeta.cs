using DisprzCommonLibrary.Models.Enums;
using System;
using System.Collections.Generic;

namespace WebApiService.DTOs.Common
{
    [Serializable]
    public class DocumentParserMeta
    {
        private bool _stopProcessing;
        private static readonly object _lockObj = new object();

        public int contextType { get; set; }
        public int contextId { get; set; }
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

    public class LargeProcessRequest
    {
        public String methodName { get; set; }
        public String request { get; set; }
        public bool isDeltaUpdate { get; set; }
        public bool isPermissionsUpdate { get; set; } = true;
    }

    public class QueueProcessMeta
    {
        public string exportToken { get; set; }
        public string errorMessage { get; set; }
        public string statusMessage { get; set; }
        public ConvertionStatus exportStatus { get; set; }
    }

    public class ExportParserMeta : QueueProcessMeta
    {
        public String outputFolderPath { get; set; }
        public String outputContentPath { get; set; }
        public String fileUrl { get; set; }
  
 
    }

    public class ProgressProcessMeta: LargeProcessRequest
    {
        public string operationKey { get; set; }
    }

    public class RedisProcessMeta
    {
        public string processToken { get; set; }
        public string errorMessage { get; set; }
        public string statusMessage { get; set; }
        public ConvertionStatus processStatus { get; set; }
        public string progressedData { get; set; } = "";
    }

    public class UserImportRequest
    {
        public List<UserInfo> users { get; set; }
        public bool toAddInAllSkills { get; set; } = false;
        public bool canUpdateSkillMapping { get; set; } = false;
    }

    public class ImportStatusMessage
    {
        public int completedRecords { get; set; }
    }
}