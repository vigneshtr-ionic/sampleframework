using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;

namespace WebApiService.DTOs.Cosmos
{
    public class CosmosGetResponse<T>
    {
        public List<T> Documents { get; set; }
        public int _count { get; set; }
        public string continuationToken { get; set; }
    }
}