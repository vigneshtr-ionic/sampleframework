using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;

namespace WebApiService.DTOs.Common
 {
    public class PexelStockImages
    {
        public string page { get; set; }
        public string total_results { get; set; }
        public List<StockImage> photos { get; set; }
    }

    public class StockImage
    {
        public StockImageSrc src { get; set; }
    }

    public class StockImageSrc
    {
        public string large { get; set; }
        public string small { get; set; }

    }
}