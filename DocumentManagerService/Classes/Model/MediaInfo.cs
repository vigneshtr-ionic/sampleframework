using System;
using System.Collections.Generic;
using System.Runtime.Serialization;

namespace DocumentManagerService.Classes.Model
{
    [DataContract]
    public class MediaInfo
    {
        [DataMember]
        public string clientIdentifier { get; set; }
        [DataMember]
        public string mediaSrc { get; set; }
        [DataMember]
        public string mediaIdentifier { get; set; }
        [DataMember]
        public int contextId { get; set; }
        [DataMember]
        public int contextType { get; set; }
        [DataMember]
        public string conversionToken { get; set; } = Guid.NewGuid().ToString();
        [DataMember]
        public MediaServicesDetail mediaServicesDetail { get; set; }

    }
    [DataContract]
    public class MediaServicesDetail
    {
        [DataMember]
        public string mediaservicesAppId { get; set; }
        [DataMember]
        public string mediaservicesAppKey { get; set; }
        [DataMember]
        public string mediaservicesRestUrl { get; set; }
    }

    public class FFProbeInfo
    {
        public object[] programs { get; set; }
        public List<MediaStream> streams { get; set; }
    }

    public class MediaStream
    {
        public int width { get; set; }
        public int height { get; set; }
    }

}