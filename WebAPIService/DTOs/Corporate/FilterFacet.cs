using Microsoft.Azure.Search.Models;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;

namespace WebApiService.DTOs.Corporate
{
    [SerializePropertyNamesAsCamelCase]
    public class FilterFacet
    {
        public string fieldName { get; set; }
        public string titleKey { get; set; }
        public string label { get; set; }
        public List<FacetOption> options { get; set; }

    }

    public class FacetOption
    {
        public string label { get; set; }
        public string value { get; set; }
        public int count { get; set; }

    }
}