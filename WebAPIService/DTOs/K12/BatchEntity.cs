using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;

namespace WebApiService.DTOs.K12
{
    [Serializable]
    public class BatchEntity
    {
        public int Id { get; set; }
        public string name { get; set; }
    }
}