using DisprzCommonLibrary.Dapper.Interface;
using DisprzCommonLibrary.Models.Enums;
using DisprzLibrary.NetFramework.CustomConfigurationProvider;
using System;
using System.Collections.Generic;
using System.Configuration;
using System.Linq;
using System.Web;
using System.Web.Http;
using WebApiService.App_Start;
using WebApiService.AppClasses.Authentication;
using WebApiService.AppClasses.Constants;
using WebApiService.AppClasses.Helpers;
using WebApiService.Controllers.Common;
using WebApiService.DTOs.Buzz;
using WebApiService.DTOs.Common;
using WebApiService.DTOs.Notification;

namespace WebApiService.Controllers
{
    [SkilltronAuthFilter]
    public class SystemController : AppApiController
    {
        [HttpGet, Route("api/system/getNotificationsCount")]
        public int getNotificationsCount()
        {
            Dictionary<string, string> headers = new Dictionary<string, string> { { "Access-Token", accessTokenString } };
            string apiUrl = $"{AppHelpers.getExternalConfigUrl(ExternalConfigs.NOTIFICATIONSERVICEURL, dbPointer)}{NotificationConstants.NOTIFICATIONS_COUNT_FOR_USER_API_URL}";
            int notificationCount = ApiHelper.makeAPIGetCall<int>(apiUrl, headers, NotificationHttpClient.NotificationClient);
            return notificationCount;
        }

        [SkilltronAuthFilter]
        [HttpPost, Route("api/system/updateUserSession")]
        public bool updateUserSession(SessionUpdateRequest request)
        {
            //Commenting: Updating the user session in the db every two minutes is unnecessary since this API is being called every two minutes from the frontend.
            //try
            //{
            //    DBEntityHelper.updateUserSession(request, UnityConfig.GetService<IDapperHelper>()) ;
            //}
            //catch (Exception e)
            //{
            //    LogHelper.logInfo("SystemController.updateUserSession failed", new { msg = e.Message }, dbPointer);
            //}
            //while logout this api getting called
            if (request.isLoggedOut && HttpContext.Current.Response.Cookies["accessToken"] != null)
            {
                DBEntityHelper.updateUserSession(request, UnityConfig.GetService<IDapperHelper>());
                HttpContext.Current.Response.Cookies["accessToken"].Expires = DateTime.UtcNow.AddDays(-1);
            }
            return true;
        }

        [HttpPost, Route("api/system/getBuzzPosts")]
        public object getBuzzPosts(BuzzPostsFetchRequest buzzPostsFetchRequest) // Added temporarily to get buzz/idea separately. Method will be removed
        {
            if (!buzzPostsFetchRequest.contextIds.Any() && buzzPostsFetchRequest.contextId != 0)
            {
                buzzPostsFetchRequest.contextIds = new List<int> { buzzPostsFetchRequest.contextId };
            }
            return DBEntityHelper.getBuzzPosts(Db, userId, buzzPostsFetchRequest.programId, buzzPostsFetchRequest.userContext, buzzPostsFetchRequest.skipCount, buzzPostsFetchRequest.takeCount, buzzPostsFetchRequest.contextIds, buzzPostsFetchRequest.relevanceFilters, dbPointer, buzzPostsFetchRequest.shareType,
                buzzPostsFetchRequest.latestBuzzId, buzzPostsFetchRequest.buzzType, buzzPostsFetchRequest.isDraftIncluded, buzzPostsFetchRequest.sortType, buzzPostsFetchRequest.dateFilterType, fromTimePeriod: buzzPostsFetchRequest.FromTimePeriod,toTimePeriod: buzzPostsFetchRequest.ToTimePeriod);
        }
        [HttpGet, Route("api/system/config/{configName}")]
        public dynamic getConfig(string configName)
        {
            switch(configName.ToLowerInvariant())
            {
                case "froala-key":
                    return new
                    {
                        froalaConfig = CustomConfigurationProvider.AppSettings("FroalaEditorKey")
                    };
                case "gcp-key":
                    return new
                    {
                        gcpKey = CustomConfigurationProvider.AppSettings("GoogleMapsAPIKey")
                    };
            }
            return NotFound();
        }
    }
}
