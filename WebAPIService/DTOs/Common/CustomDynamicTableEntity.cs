using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;

namespace WebApiService.DTOs.Common
{
    public class CustomDynamicTableEntity
    {
        public string PartitionKey { get; set; }
        public string RowKey { get; set; }
        public Dictionary<string, object> Properties { get; set; }
    }
}