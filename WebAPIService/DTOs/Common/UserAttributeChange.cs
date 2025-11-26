using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;

namespace WebApiService.DTOs.Common
{
    public class UserAttributeChange
    {
        public int fieldId { get; set; }
        public string initialFieldValue { get; set; }
        public string newFieldValue { get; set; }
        public string fieldText { get; set; }
        public string fieldType { get; set; }
    }
}