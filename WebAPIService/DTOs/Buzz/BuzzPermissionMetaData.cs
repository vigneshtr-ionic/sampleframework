using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;

namespace WebApiService.DTOs
{
    public class BuzzPermissionMetaData
    {
        public int postAt { get; set; }

        public string[] postTo { get; set; }
    }
}