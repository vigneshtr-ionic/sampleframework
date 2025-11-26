using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;

namespace WebApiService.DTOs.Cosmos
{
    public class CosmosQueryParameters
    {
        public List<WhereClauseParameters> parameters { get; set; }
        public Dictionary<string, object> data { get; set; }
        public string selectFields { get; set; }
        public int maxItemCount { get; set; } = -1;
        public string orderByColumn { get; set; }
        public string orderByType { get; set; }
    }
}