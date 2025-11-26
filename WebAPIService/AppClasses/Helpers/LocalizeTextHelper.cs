using Newtonsoft.Json.Linq;
using Newtonsoft.Json;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;
using System.Web;
using WebApiService.Models;
using WebApiService.DbModels;
using System.Configuration;
using System.Net.Http;
using Dapper;
using System.Reflection;
using WebApiService.Models.UserSession;
using DisprzLibrary.NetFramework.CustomConfigurationProvider;

namespace WebApiService.AppClasses.Helpers
{
    public static class LocalizeTextHelper
    {
        /// <summary>
        /// Download Localized json data from blob based on user preferred language
        /// </summary>
        /// <param name="userLanguage"></param>
        /// <param name="Db"></param>
        /// <param name="dbPointer"></param>
        /// <returns></returns>
        public static async Task<LocalizeText> GetLocalizedJsonDataAsync(string userLanguage, string dbPointer)
        {
            userLanguage = string.IsNullOrEmpty(userLanguage) ? "en" : userLanguage;
            var resFileUrl = CustomConfigurationProvider.AppSettings("ResFileBlobUrl");
            var customResFileUrl = CustomConfigurationProvider.AppSettings("CustomResFileBlobUrl");
          

            using (var Db = new Skilltron_ClientConnection(dbPointer))
            {
                var responseData = "";
                var isCustomTranslationAvailable = AppHelpers.isCustomTranslationAvailable(Db);
                if(isCustomTranslationAvailable)
                {
                    customResFileUrl = string.Format(customResFileUrl, dbPointer.ToLower(), userLanguage);
                    responseData = GetTranslationFromBlob(customResFileUrl);
                    if (string.IsNullOrEmpty(responseData))
                    {
                        var defaultTranslationUrl = string.Format(resFileUrl, "en");
                        responseData = GetTranslationFromBlob(defaultTranslationUrl);
                    }
                }
                else
                {
                    resFileUrl = string.Format(resFileUrl, userLanguage);
                    responseData = GetTranslationFromBlob(resFileUrl);
                }

                var localizeTextMaster = new LocalizeText()
                {
                    UserLanguage = userLanguage,
                    TerminologyMaster = DBEntityHelper.initTerminology(Db),
                    LocalizedJson = JsonConvert.DeserializeObject<JObject>(responseData)
                };
                return localizeTextMaster;
            }
        }

        /// <summary>
        /// Download translation from blob
        /// </summary>
        /// <param name="url"></param>
        /// <returns></returns>
        private static string GetTranslationFromBlob(string url)
        {
            using (HttpClient client = new HttpClient())
            {
                HttpResponseMessage response = client.GetAsync(url).Result;
                if (response.IsSuccessStatusCode)
                {
                    return response.Content.ReadAsStringAsync().Result;
                }
                return "";
            }
        }
    }
}