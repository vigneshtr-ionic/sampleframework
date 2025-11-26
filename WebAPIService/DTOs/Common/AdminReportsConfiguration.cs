using Newtonsoft.Json;
using Newtonsoft.Json.Linq;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;

namespace WebApiService.DTOs.Common
{
    public class AdminReportItem
    {
        public string name { get; set; }
        public string url { get; set; } 
        public string sectionName { get; set; }
        public bool enabled { get; set; } = false;
        public string reportId { get; set; } //This is the unique identifier for a particular report
        // This can be used for different reports existing in admin panel, which can be used for move into configuration for existing reports.
        public string reportViewType { get; set; } 
        public string iconCls { get; set; } 
        [JsonIgnore]
        public string localeSettings { get; set; }
        // Report related data can be store here, EX: serviceurl, query
        public string metaData { get; set; }  
        public void initLocale(string lang)
        {
            if (!string.IsNullOrEmpty(this.localeSettings))
            {
                try
                {
                    JObject localeSettingsObject = JObject.Parse(this.localeSettings);
                    var name = (String)localeSettingsObject["name"][lang];
                    if (!String.IsNullOrEmpty(name))
                    {
                        this.name = name;
                    } 
                }
                catch (Exception e)
                {
                    // Do nothing
                }
            }
        }
    }
    public class AdminReportSection
    {
        public string name { get; set; }
        [JsonIgnore]
        public string localeSettings { get; set; }
        public void initLocale(string lang)
        {
            if (!string.IsNullOrEmpty(this.localeSettings))
            {
                try
                {
                    JObject localeSettingsObject = JObject.Parse(this.localeSettings);
                    var name = (String)localeSettingsObject["name"][lang];
                    if (!String.IsNullOrEmpty(name))
                    {
                        this.name = name;
                    }
                }
                catch (Exception e)
                {
                    // Do nothing
                }
            }
        }
     
    }
}