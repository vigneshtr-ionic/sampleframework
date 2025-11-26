
namespace APIService.Models.Requests
{
    public class FileRequest
    {
        public string filePath { get; set; }
        public string fileType { get; set; }
        public string url { get; set; }
        public bool isShared { get; set; }
        public int delType { get; set; }
    }

    public class ParsedFilesDeleteRequest
    {
        public string basePath { get; set; }
        public int fileType { get; set; }
        public int[] pagesToDelete { get; set; }
    }
}
