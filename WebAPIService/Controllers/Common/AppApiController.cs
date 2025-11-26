using DisprzLibrary.NetFramework.CustomConfigurationProvider;
using DisprzLibrary.NetFramework.Filters;
using System;
using System.Collections.Generic;
using System.Configuration;
using System.Diagnostics;
using System.Linq;
using System.Web;
using System.Web.Http;
using System.Web.Http.Description;
using WebApiService.AppClasses;
using WebApiService.AppClasses.Authentication;
using WebApiService.AppClasses.Authorization;
using WebApiService.AppClasses.Constants;
using WebApiService.AppClasses.Helpers;
using WebApiService.DbModels;
using WebApiService.Models;

namespace WebApiService.Controllers.Common
{
    [SkilltronAuthFilter]
    [GenericExceptionHandler]
    [HtmlSanitizerFilter]
    //[ApiExplorerSettings(IgnoreApi = true)]
    public class AppApiController : ApiController
    {
        protected Skilltron_ClientConnection Db;
        protected Skilltron_ClientConnection DbForReadReplica;
        protected string accessTokenString;
        protected readonly string dbPointer;
        protected readonly int userId;
        protected readonly string currLanguage;

        // protected readonly UserSessionIdentity sessionIdentity;
        public AppApiController()
        {
            //sessionIdentity = getCurrentUserSession();
            //AppHelpers.SessionIdentity = sessionIdentity;
            var accessToken = getAccessToken();
            if (accessToken == null)
            {
                //Sometimes the accesstoken might be null and we shouldn't proceed further. SkilltronAuthfilter will take care of throwing 401.
                return;
            }
            dbPointer = accessToken.dbPointer;
            userId = accessToken.userId;
            currLanguage = accessToken.currLanguage;
            Db = new Skilltron_ClientConnection(dbPointer);
            DbForReadReplica = new Skilltron_ClientConnection(dbPointer, true);
#if DEBUG
            Db.Database.Log = s => Debug.WriteLine(s);
#endif
            HttpContext.Current.Response.Headers.Set(CustomHeaders.CLIENT_IDENTIFIER, dbPointer);
        }

        public Skilltron_ClientConnection GetDbConnection()
        {
            return Db;
        }
        //Last check was 35 reference

        [ApiExplorerSettings(IgnoreApi = true)]
        public bool isForOfflineUse()
        {
            var contextIdString = HttpContext.Current.Request.Headers["For-Offline-Use"];
            return !String.IsNullOrEmpty(contextIdString) && contextIdString.ToLower().Equals("true");
        }

        protected override void Dispose(bool disposing)
        {
            if (disposing)
            {
                Db?.Dispose();
                DbForReadReplica?.Dispose();
            }
            base.Dispose(disposing);
        }

        protected AccessToken getAccessToken()
        {
            accessTokenString = AccessHelper.getAccessTokenString(HttpContext.Current.Request);
            if (!string.IsNullOrEmpty(accessTokenString))
            {
                AccessToken accessToken  = CryptoHelper.Decrpt<AccessToken>(accessTokenString);
                accessToken.currLanguage = accessToken.currLanguage ?? "en";
                return accessToken;
            }
            return null;

        }

        protected CommonResultSetParameters getCommonResultSetParameters()
        {
            int limit = int.TryParse(Request.GetQueryString("limit"), out limit) ? limit : 20;
            int offset = int.TryParse(Request.GetQueryString("offset"), out offset) ? offset : 0;
            var sortBy = Request.GetQueryString("sortBy", "").Split('_').ToList();
            var order = Request.GetQueryString("order", "asc").ToLower();
            var createdBy = Request.GetQueryString("createdBy", "me").ToLower();
            var searchText = Request.GetQueryString("searchText", "").ToLower();
            bool includeFiltersInResponse = bool.TryParse(Request.GetQueryString("includeFiltersInResponse"), out includeFiltersInResponse) ? includeFiltersInResponse : false;
            bool toFetchSkillFamilies = bool.TryParse(Request.GetQueryString("toFetchSkillFamilies"), out toFetchSkillFamilies) ? toFetchSkillFamilies : false;
            
            if(limit == 0)
            {
                limit = 20;
            }
            
            return new CommonResultSetParameters
            {
                limit = limit,
                offset = offset,
                order = order,
                createdBy = createdBy,
                sortBy = sortBy,
                searchText = searchText,
                includeFiltersInResponse = includeFiltersInResponse,
                toFetchSkillFamilies = toFetchSkillFamilies
            };
        }
        protected Skilltron_ClientConnection getDBConnectionToUseForHomePageData()
        {
            if (CustomConfigurationProvider.AppSettings("HomePageAnalyticsUseReadReplica") == "true")
            {
                return DbForReadReplica;
            }

            return Db;
        }
    }
}
