using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;

namespace WebApiService.DTOs.Common
{
    public class ExportToExcelRequest
    {
        public ExportToExcelRequest()
        {
            excelFields = new List<ExcelField>();
            data = new List<Dictionary<string, string>>();
        }
        public List<ExcelField> excelFields { get; set; }

        public Dictionary<string,string> summary { get; set; } = new Dictionary<string, string>();
        public List<Dictionary<string, string>> data { get; set; }

        public string workSheetName { get; set; }
        public string fileName { get; set; } = "ExportData.xlsx";
    }
}