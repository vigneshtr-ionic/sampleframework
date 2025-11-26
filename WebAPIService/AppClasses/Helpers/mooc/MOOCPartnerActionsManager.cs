using Newtonsoft.Json;
using RestSharp;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Net.Http;
using System.Net;
using System.Web;
using System.Web.Http;
using System.Web.Http.Results;
using WebApiService.AppClasses.Constants;
using WebApiService.DbModels;
using WebApiService.DTOs.Common;
using WebApiService.DTOs.Corporate;
using WebApiService.Models;
using WebApiService.AppClasses.Enums;
using WebApiService.DTOs.SSO;
using DisprzCommonLibrary.Models.Enums;

namespace WebApiService.AppClasses.Helpers.mooc
{
    /// <summary>
    /// Writing this class as a helper for MOOC-specific operations like provider-specific enrollments
    /// </summary>
    public class MOOCPartnerActionsManager
    {
        public string moduleId { get; set; }
        public string dbPointer { get; set; }
        public int userId { get; set; }
        public string accessTokenString { get; set; }

        public MOOCPartnerActionsManager(string moduleId, string dbPointer, int userId, string accessTokenString)
        {
            this.accessTokenString = accessTokenString;
            this.moduleId = moduleId;
            this.dbPointer = dbPointer;
            this.userId = userId;
            if (string.IsNullOrEmpty(moduleId))
            {
                LogHelper.logError("Error while getting hosted module details - badrequest", null, new { dbPointer, userId, moduleId }, dbPointer);
                throw new HttpResponseException(new HttpResponseMessage(HttpStatusCode.BadRequest)
                {
                    Content = new StringContent(JsonConvert.SerializeObject(new { message = "Module id is required" }))
                });
            }

        }


        public HostedModuleDetails getHostedModuleDetails()
        {
            Dictionary<string, string> headers = new Dictionary<string, string> { { "Access-Token", accessTokenString } };
            string hostedModuleUrl = $"{AppHelpers.getExternalConfigUrl(ExternalConfigs.HOSTEDMODULEHELPERSERVICEURL, dbPointer)}{moduleId}{HostedModuleConstants.IS_HOSTED_MODULE_API_URL}";
            try
            {
                var result = ApiHelper.makeAPIGetCall<HostedModuleDetails>(hostedModuleUrl, headers);
                return result;
            }
            catch (Exception ex)
            {
                LogHelper.logError("Error while getting hosted module details", ex, new { dbPointer, userId, moduleId }, dbPointer);
                throw ex;
            }
        }

        public T checkAndDelegateRequest<T>(string url, string queryString)
        {
            Dictionary<string, string> headers = new Dictionary<string, string> { { "Access-Token", accessTokenString } };

            var hostedModuleInfo = this.getHostedModuleDetails();
            if (hostedModuleInfo != null && hostedModuleInfo.IsHostedModule)
            {
                string activityApiUrl =
                    $"{AppHelpers.getExternalConfigUrl(ExternalConfigs.HOSTEDMODULEHELPERSERVICEURL, dbPointer)}{moduleId}{url}{HttpUtility.UrlEncode(queryString.ToLower())}";
                try
                {
                    return ApiHelper.makeAPIGetCall<T>(activityApiUrl, headers);
                }
                catch (Exception ex)
                {
                    LogHelper.logError("Error while deligating hosted module details", ex, new { dbPointer, userId, moduleId, queryString }, dbPointer);
                    throw ex;
                }
            }

            return default;
        }
        public T checkAndDelegateRequest<T>(string url, string queryString, Method method, dynamic param, Action<HostedModuleDetails> updateHostedModulesParams = null, Dictionary<string, string> customHeaders = null)
        {
            Dictionary<string, string> headers = new Dictionary<string, string> { { "Access-Token", accessTokenString } };
            if (customHeaders != null)
            {
                headers.Add("custom-headers", JsonConvert.SerializeObject(customHeaders));
            }
            var hostedModuleInfo = this.getHostedModuleDetails();

            if (updateHostedModulesParams != null)
            {
                //This Action can be used as pre-api-call handler to perform a step prior to calling the hosted service API
                updateHostedModulesParams(hostedModuleInfo);
            }
            if (hostedModuleInfo != null && hostedModuleInfo.IsHostedModule)
            {
                string activityApiUrl =
                    $"{AppHelpers.getExternalConfigUrl(ExternalConfigs.HOSTEDMODULEHELPERSERVICEURL, dbPointer)}{moduleId}{url}{queryString.ToLower()}";
                try
                {
                    return ApiHelper.makeAPIPostCall<T, dynamic>(activityApiUrl, headers, param);
                }
                catch (Exception ex)
                {
                    LogHelper.logError("Error while getting hosted module details", ex, new { dbPointer, userId, moduleId, param, queryString }, dbPointer);
                    throw ex;
                }
            }

            return default(T);
        }

        public EnrollModuleResponse enrollUserToPartnerCourse()
        {
            using (var Db = new Skilltron_ClientConnection(dbPointer))
            {
                var user = DBEntityHelper.getLoggedInUser(userId, Db);
                int moocModuleId = Convert.ToInt32(moduleId);
                var moocCourse = (from dbModule in Db.Modules
                                  join dbMooc in Db.MOOC_Course_Catalog on dbModule.Module_LessonId equals dbMooc.MOOC_Course_ID
                                  where dbModule.Module_ID == moocModuleId
                                  select new
                                  {
                                      dbMooc.Course_Url,
                                      dbMooc.Course_Meta_Data,
                                      dbMooc.MOOC_Partners.Partner_Id,
                                      dbMooc.MOOC_Partners.Meta_Data,
                                      dbMooc.Partner_Course_ID
                                  }).FirstOrDefault();

                if (moocCourse == null)
                {
                    throw AppHelpers.generateHttpException(HttpStatusCode.NotFound, "Module mot found.");
                }
                if (moocCourse.Partner_Id == (int)MoocPartners.ANALYTICS_VIDHYA)
                {
                    using (var webclient = new WebClient())
                    {
                        webclient.Headers.Add("Content-Type", "application/json");
                        webclient.Headers.Add("Authorization", "Token 01df2bce6e9df4745aedabf238c2467c3e8f4db1");
                        var response = webclient.UploadString("https://id.analyticsvidhya.com/client/enroll",
                            JsonConvert.SerializeObject(new
                            {
                                first_name = user.FirstName,
                                last_name = user.LastName,
                                email = user.Email,
                                client_id = "31ce5b04-9eb7-4869-90d6-3d859ffc4f9a",
                                course_id = moocCourse.Partner_Course_ID
                            }));


                        var responseObj = JsonConvert.DeserializeObject<AnalyticsVidhyaResponse>(response);
                        return new EnrollModuleResponse()
                        {
                            IsEnrolled = responseObj.success
                        };
                    }
                }
                else
                {
                    return this.checkAndDelegateRequest<EnrollModuleResponse>(HostedModuleConstants.ENROLL_MODULE_API_URL, string.Empty, Method.Post, string.Empty);
                }
            }
        }
        public bool unenrollUserFromPartnerCourse(string queryString, dynamic param, Action<HostedModuleDetails> updateHostedModulesParams)
        {
            return this.checkAndDelegateRequest<bool>(HostedModuleConstants.UNENROLL_MODULE_API_URL, queryString, Method.Post, param, updateHostedModulesParams);
        }
    }
}