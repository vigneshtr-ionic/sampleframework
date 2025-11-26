using System.IO;
using System.Runtime.Serialization;

namespace DocumentManagerService.Classes.Model
{
    [DataContract]
    public class UploadedFileInfo
    {
        [DataMember]
        public byte[] fileStream { get; set; }
        [DataMember]
        public int uploadedFileType { get; set; }
    }
}