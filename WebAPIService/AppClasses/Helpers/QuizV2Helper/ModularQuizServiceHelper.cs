using DisprzCommonLibrary.Models.Enums;
using Newtonsoft.Json;
using System;
using System.Collections.Generic;
using System.Net;
using System.Text;

namespace WebApiService.AppClasses.Helpers.QuizV2Helper
{
    public class ModularQuizServiceHelper
    {
        /// <summary>
        /// Reset quiz participants
        /// </summary>
        /// <param name="quizId"></param>
        /// <param name="learnerIds"></param>
        /// <param name="dbPointer"></param>
        /// <param name="accessTokenString"></param>
        /// <returns></returns>
        public static bool resetQuizParticipants(string quizId, List<int> learnerIds, string dbPointer, string accessTokenString)
        {
            var quizServiceUrl = AppHelpers.getExternalConfigUrl(ExternalConfigs.MODULARQUIZSERVICEAPIURL, dbPointer);
            try
            {
                WebClient webClient = new WebClient
                {
                    Headers = {
                        ["Content-type"] = "application/json",
                        ["Access-Token"] = accessTokenString
                    },
                    Encoding = Encoding.UTF8
                };

                string response = webClient.UploadString($"{quizServiceUrl}quiz-learners/{quizId}/reset-quiz-participants", "POST", JsonConvert.SerializeObject(learnerIds));
            }
            catch (Exception ex)
            {
                return false;
            }
            return true;
        }

        /// <summary>
        /// Clone the quiz Id over API call to Modular Quiz Service
        /// </summary>
        /// <param name="quizId"></param>
        /// <param name="accessToken"></param>
        /// <param name="dbPointer"></param>
        /// <returns>returns the new cloned Quiz ID</returns>
        public static string CloneQuizFromQuizId(string quizId, string dbPointer, string accessToken)
        {
            try
            {
                string modularQuizAPiServiceUrl = AppHelpers.getExternalConfigUrl(ExternalConfigs.MODULARQUIZSERVICEAPIURL, dbPointer);
                string apiUrl = $"{modularQuizAPiServiceUrl}quizzes/{quizId}/clone";

                Dictionary<string, string> headers = new Dictionary<string, string>
                {
                    { "Access-Token", accessToken }
                };

                return ApiHelper.makeAPIPostCall<string, string>(apiUrl, headers, string.Empty);
            }
            catch (Exception ex)
            {
                LogHelper.logError($"Failed to clone the new quiz with quizId - {quizId}", ex, null, dbPointer);
                throw;
            }
        }
    }
}