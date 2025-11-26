using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;

namespace WebApiService.DTOs.Common
{
    public class QrScanDetails
    {      
        public int sessionId { get; set; }
    }

    public class QRScanLocation
    {
        public string locationName { get; set; }
        public decimal lat { get; set; }
        public decimal lng { get; set; }
    }

    public class QR_ErrorMessage
    {
        public string languageCode { get; set; }
        public string errorCode { get; set; }
        public string message { get; set; }
        public QRScanLocation location { get; set; }
        
    }   

}