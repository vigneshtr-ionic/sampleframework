using DisprzCommonLibrary.Dapper.Interface;
using Newtonsoft.Json;
using Newtonsoft.Json.Linq;
using System;
using System.Collections.Generic;
using System.Data.SqlClient;
using System.Linq;
using System.Net;
using System.Net.Http;
using System.Net.Http.Formatting;
using System.Text;
using System.Web;
using System.Web.Http;
using WebApiService.App_Start;
using WebApiService.AppClasses;
using WebApiService.AppClasses.Authorization;
using WebApiService.AppClasses.Helpers;
using WebApiService.Controllers.Common;
using WebApiService.DTOs.Common;
using WebApiService.DTOs.TGAAnalytics;
using WebApiService.SQLFiles;

namespace WebApiService.Controllers
{
    public class TGAAnalyticsController : AppApiController
    {
        private string baseApiUrl = "https://api.thetrainingarcade.com";

        [HttpGet, Route("api/tgaanalytics/getOverAllMetrics/{activityId}")]
        public TGAOverallMetrics getOverAllMetrics(int activityId)
        {
            TGAOverallMetrics overallMetrics = new TGAOverallMetrics();
            var game = getGameForActivity(activityId);
            if (game != null)
            {
                overallMetrics.gameName = game.name;
                overallMetrics.totalLevels = !string.IsNullOrEmpty(Convert.ToString(game.total_levels)) ? game.total_levels : 0;
                int pregameQuestions = !string.IsNullOrEmpty(Convert.ToString(game.pre_game_questions)) ? game.pre_game_questions : 0;
                int ingameQuestions = !string.IsNullOrEmpty(Convert.ToString(game.in_game_questions)) ? game.in_game_questions : 0;
                overallMetrics.questionsPerLevel = (pregameQuestions + ingameQuestions);
                overallMetrics.totalQuestions = game.questions != null ? game.questions.Count : 0;
                int percentageRequired = game.percent_required;
                int questionCount = game.questions.Count;

                var sqlFileHelper = UnityConfig.GetService<ISqlFileHelper>();
                var overallStats = sqlFileHelper.ExecuteQuery(sqlFileHelper.GetSqlFile()(SQLFileConstants.GetScoreForLearnerActivityByActivityId), queries =>
                {
                    return UnityConfig.GetService<IDapperHelper>().Query<TGAOverallMetrics>(queries, new { activityId, questionCount= questionCount }, Db.DbPointer);
                });
                if (overallStats != null)
                {
                    overallMetrics.totalPlay = overallStats.totalPlay;
                    overallMetrics.averagePlayDuration = overallStats.averagePlayDuration;
                    overallMetrics.highScore = overallStats.highScore;
                }

                var userCount = (from moduleAudience in Db.Module_Audiences
                                 let moduleId = (from moduleActivityMapping in Db.Module_Activities_Mapping
                                                 where moduleActivityMapping.Activity_ID == activityId
                                                 select moduleActivityMapping.Module_ID).FirstOrDefault()
                                 where moduleAudience.Module_ID == moduleId
                                 select moduleAudience.User_Id).Distinct().Count();
                overallMetrics.noOfUsersTotal = userCount;

                var userAttempted = (from learnerActivityAnalytics in Db.Learner_Activity_Analytics
                                     where learnerActivityAnalytics.Activity_Id == activityId
                                     select learnerActivityAnalytics.User_Id).Distinct().Count();

                overallMetrics.noOfUsersAttempted = userAttempted;
                var userPassed = sqlFileHelper.ExecuteQuery(sqlFileHelper.GetSqlFile()(SQLFileConstants.GetLearnerActivityCompletionByPrecentage), queries =>
                {
                    return UnityConfig.GetService<IDapperHelper>().Query<int>(queries, new { activityId, questionCount = questionCount, percentageRequired= percentageRequired }, Db.DbPointer);
                });
                overallMetrics.noOfUsersPassed = userPassed;
                overallMetrics.noOfUsersFailed = userAttempted - userPassed;
                overallMetrics.passPercentage = game.percent_required;


            }
            return overallMetrics;
        }

        [HttpGet, Route("api/tgaanalytics/getMetricsByUDF/{activityId}/{fieldId}")]
        public List<TGAMetricsByUDF> getMetricsByUDF(int activityId, int fieldId)
        {
            var game = getGameForActivity(activityId);
            if (game != null)
            {
                int percentageRequired = game.percent_required;
                int questionCount = game.questions.Count;

                var sqlFileHelper = UnityConfig.GetService<ISqlFileHelper>();
                var metricsByUdf  = sqlFileHelper.ExecuteQuery(sqlFileHelper.GetSqlFile()(SQLFileConstants.GetMetricsByUDF), queries =>
                {
                    return UnityConfig.GetService<IDapperHelper>().QueryList<TGAMetricsByUDF>(queries, new { activityId, fieldId, questionCount, percentageRequired }, Db.DbPointer);
                });

                return metricsByUdf;
            }

            return null;
        }

        [HttpGet, Route("api/tgaanalytics/getMetricsByUser/{activityId}")]
        public TGAMetricsByUserResponse getMetricsByUser(int activityId)
        {
            var game = getGameForActivity(activityId);
            if (game != null)
            {
                int percentageRequired = game.percent_required;
                int questionCount = game.questions.Count;
                bool isColumnEncryptionEnabled = DBEntityHelper.isColumnEncryptionEnabled(Db);
             

                var sqlFileHelper = UnityConfig.GetService<ISqlFileHelper>();
                 var metricsByUser = sqlFileHelper.ExecuteQuery(sqlFileHelper.GetSqlFile()(SQLFileConstants.GetMetricsByUser), queries =>
                {
                    return UnityConfig.GetService<IDapperHelper>().QueryList<TGAMetricsByUser>(queries, new { activityId, questionCount, percentageRequired, isColumnEncryptionEnabled }, Db.DbPointer);
                });
                var userDefinedFields = (from field in Db.Organisation_Meta_Data_Definitions
                                         select new OrganizationMetaField
                                         {
                                             fieldId = field.Field_ID,
                                             fieldName = field.Field_Name
                                         }
                                  ).ToList();

                var response = new TGAMetricsByUserResponse
                {
                    metricsByUser = metricsByUser,
                    OrganizationMetaFields = userDefinedFields
                };

                return response;
            }


            return null;
        }

        [HttpGet, Route("api/tgaanalytics/getMetricsByQuestions/{activityId}")]
        public HttpResponseMessage getMetricsByQuestions(int activityId)
        {
            var game = getGameForActivity(activityId);
            if (game != null)
            {
                JArray questionMetrics = getApiResponse($"/api/v5/question/stats/?game_id={game.game_id}");

                HttpResponseMessage responseMessage = this.Request.CreateResponse(HttpStatusCode.OK, questionMetrics, new JsonMediaTypeFormatter(), "application/json");
                return responseMessage;
            }

            return null;
        }

        private dynamic getGameForActivity(int activityId)
        {
            ActivityDetail activityDetail = (from activity in Db.Activities
                                             where activity.Activity_ID == activityId
                                             select new ActivityDetail
                                             {
                                                 activityId = activity.Activity_ID,
                                                 metaInformation = activity.Activity_Meta_Information
                                             }).FirstOrDefault();

            if (activityDetail != null)
            {
                var activityInformation = JsonConvert.DeserializeObject<ActivityMetaInformation>(activityDetail.metaInformation);
                var urlSplit = activityInformation.url.Split('/');
                var queryStringSplit = urlSplit[urlSplit.Length - 1].Split('?');
                var slug = queryStringSplit[0];

                string host = new Uri(activityInformation.url).Host.Replace(".thetrainingarcade.com", "");

                var game = getApiResponse($"/api/v5/game/?domain={host}&slug={slug}");

                return game;
            }

            return null;
        }

        private dynamic getApiResponse(string url)
        {
            using (HttpClient client = new HttpClient())
            {
                client.DefaultRequestHeaders.Clear();
                client.DefaultRequestHeaders.Add("X-TGA-KEY", "g4kcwsocskowoscoksk00wgc4488w8wo0gkcsww4");


                using (HttpResponseMessage apiResponse = client.GetAsync(baseApiUrl + url).Result)
                {
                    apiResponse.EnsureSuccessStatusCode();
                    using (HttpContent content = apiResponse.Content)
                    {
                        var result = content.ReadAsAsync<dynamic>().Result;
                        return result;
                    }
                }
            }
        }
    }
}