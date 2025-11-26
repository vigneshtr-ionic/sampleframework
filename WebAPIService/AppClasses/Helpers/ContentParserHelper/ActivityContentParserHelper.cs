using DisprzCommonLibrary.Helpers.Interfaces;
using DisprzCommonLibrary.Models.Enums;
using Newtonsoft.Json;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Management.Instrumentation;
using System.Net;
using System.Text;
using System.Web;
using WebApiService.App_Start;
using WebApiService.AppClasses.Enums;

namespace WebApiService.AppClasses.Helpers.ContentParserHelper
{
    public class ActivityContentParserHelper
    {
        public static void ParseActivityContent(int moduleId, int moduleType, List<int> activityIds,string dbPointer, string accessTokenString)
        {
            try
            {
                var parserSubmissionApiUrl = AppHelpers.getExternalConfigUrl(ExternalConfigs.PARSERSUBMISSIONAPIURL, dbPointer);
                var serverApiUrl = AppHelpers.getExternalConfigUrl(ExternalConfigs.MONOLITHAPIURL, dbPointer);
                var payload = new
                {
                    modularAPI = serverApiUrl,
                    dbPointer,
                    moduleType,
                    moduleId,
                    activityIds,
                    raiseEvent = true
                };

                WebClient webClient = new WebClient
                {
                    Headers = {
                        ["Content-type"] = "application/json",
                        ["Access-Token"] = accessTokenString
                    },
                    Encoding = Encoding.UTF8
                };

                webClient.UploadString($"{parserSubmissionApiUrl}clientContentParser", "POST", JsonConvert.SerializeObject(payload));
                DBEntityHelper.UpdateActivityParsedMeta(activityIds, ActivityParsingStatus.IN_PARSING_QUEUE.ToString(), dbPointer);

            }
            catch (Exception ex)
            {
                LogHelper.logError("Error in parsing activity content", ex, new { moduleId , activityIds }, dbPointer);
            }
        }
    }
}