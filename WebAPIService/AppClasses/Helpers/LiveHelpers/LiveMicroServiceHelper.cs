using DisprzCommonLibrary.Models.Enums;
using DisprzLibrary.NetFramework.CustomConfigurationProvider;
using Newtonsoft.Json;
using Newtonsoft.Json.Linq;
using PubnubApi;
using Quobject.SocketIoClientDotNet.Client;
using System;
using System.Collections.Generic;
using System.Configuration;
using System.Diagnostics;
using System.IdentityModel;
using System.IdentityModel.Metadata;
using System.IO;
using System.Linq;
using System.Net;
using System.Net.Http;
using System.Reflection;
using System.Text;
using System.Web;
using System.Web.Http;
using WebApiService.AppClasses.ApiAccess;
using WebApiService.AppClasses.Enums;
using WebApiService.DbModels;
using WebApiService.DTOs;
using WebApiService.DTOs.Admin.EmailSettings;
using WebApiService.DTOs.Common;
using WebApiService.DTOs.Corporate;
using WebApiService.DTOs.GradeBook;
using WebApiService.DTOs.K12;
using WebApiService.DTOs.K12.Analytics;
using WebApiService.DTOs.LiveAPI;
using WebApiService.Models;

namespace WebApiService.AppClasses.Helpers.LiveHelpers
{
    public static class LiveMicroServiceHelper
    {
        private static readonly string DELIMITER = "!~";

        private static bool isDisprzLiveEnabled(string dbPointer)
        {
            bool isDisprzLiveEnabled = true;
            bool isHybridClassroomEnabled = true;
            using (var db = new Skilltron_ClientConnection(dbPointer))
            {
                isDisprzLiveEnabled = AppHelpers.isDisprzLiveEnabled(db);
                isHybridClassroomEnabled = AppHelpers.isHybridClassroomEnabled(db);

            }

            return isDisprzLiveEnabled || isHybridClassroomEnabled;
        }

        private static bool isHybridClassroomEnabled(string dbPointer)
        {
            bool isHybridClassroomEnabled = true;
            using (var db = new Skilltron_ClientConnection(dbPointer))
            {
                isHybridClassroomEnabled = AppHelpers.isHybridClassroomEnabled(db);
            }

            return isHybridClassroomEnabled;
        }
        public static bool updateAttendance(int moduleId, object particpants, string dbPointer, string accessTokenString, string graphAccessToken = "")
        {
            if (!isDisprzLiveEnabled(dbPointer))
            {
                return true;
            }
            var liveServiceUrl = GetLiveMicroServiceUrl(dbPointer);
            using (var webClient = getWebClient(accessTokenString,graphAccessToken))
            {
                try
                {
                    string response = webClient.UploadString(
                        $"{liveServiceUrl}updateAttendance?moduleId={moduleId}", "POST",
                        JsonConvert.SerializeObject(particpants));
                }
                catch (WebException ex)
                {
                    Console.WriteLine(ex.Message);
                }
            }

            return true;
        }

        public static bool deleteLiveSessionByProvider(string providerMeetingId,int providerType, string dbPointer, string accessTokenString, string graphAccessToken = "")
        {
            if (!isDisprzLiveEnabled(dbPointer))
            {
                return true;
            }
            var liveServiceUrl = GetLiveMicroServiceUrl(dbPointer);
            try
            {

                using (var webClient = getWebClient(accessTokenString, graphAccessToken))
                {
                    string response =
                        webClient.UploadString(
                            $"{liveServiceUrl}deletelivesessionbyprovider?providerType={providerType}&providerMeetingId={providerMeetingId}", "DELETE", "");
                }
            }
            catch (Exception ex)
            {
                return false;
            }
            return true;
        }
        public static bool deleteLiveSession(int moduleId, string dbPointer, string accessTokenString, string graphAccessToken = "")
        {
            if (!isDisprzLiveEnabled(dbPointer))
            {
                return true;
            }
            var liveServiceUrl = GetLiveMicroServiceUrl(dbPointer);
            try
            {

                using (var webClient = getWebClient(accessTokenString, graphAccessToken))
                {
                    string response =
                        webClient.UploadString(
                            $"{liveServiceUrl}deleteLiveSession?moduleId={moduleId}", "DELETE", "");
                }
            }
            catch (Exception ex)
            {
                return false;
            }
            return true;
        }
        public static LiveSession createLiveSession(LiveClassCreationRequest creationRequest, string accessTokenString, string graphAccessToken = "")
        {
            if (!isDisprzLiveEnabled(creationRequest.dbPointer))
            {
                return new LiveSession();
            }
            var liveServiceUrl = GetLiveMicroServiceUrl(creationRequest.dbPointer);
            LiveSession session = null;
            var webClient = getWebClient(accessTokenString, graphAccessToken);
            try
            {
                string response = webClient.UploadString(
                    $"{liveServiceUrl}createLiveSession", "POST",
                    JsonConvert.SerializeObject(creationRequest));
                session = JsonConvert.DeserializeObject<LiveSession>(response);
            }
            catch (WebException ex)
            {
                LogHelper.logError("Error during createLiveSession", ex, creationRequest, creationRequest.dbPointer);
                var resp = new StreamReader(ex.Response.GetResponseStream()).ReadToEnd();
                dynamic obj = JsonConvert.DeserializeObject(resp);
                throw new Exception(Convert.ToString(obj.message));
            }
            return session;
        }

        public static bool updateLiveSessions(List<LiveClassCreationRequest> creationRequests, string accessTokenString, string graphAccessToken = "")
        {
            if (!creationRequests.Any() || !isHybridClassroomEnabled(creationRequests[0].dbPointer))
            {
                return true;
            }
            var liveServiceUrl = GetLiveMicroServiceUrl(creationRequests[0].dbPointer);
            bool isUpdated = false;
            var webClient = getWebClient(accessTokenString, graphAccessToken);
            try
            {
                string response = webClient.UploadString(
                    $"{liveServiceUrl}sessions/update", "POST",
                    JsonConvert.SerializeObject(creationRequests));
                JObject responseObject = JsonConvert.DeserializeObject<JObject>(response);
                isUpdated = responseObject["result"].Value<bool>();
            }
            catch (WebException ex)
            {
                LogHelper.logError("Error during updateLiveSessions", ex, creationRequests, creationRequests[0].dbPointer);
                var resp = new StreamReader(ex.Response.GetResponseStream()).ReadToEnd();
                dynamic obj = JsonConvert.DeserializeObject(resp);
                throw new Exception(Convert.ToString(obj.message));
            }
            return isUpdated;
        }

        public static bool updateLiveSession(LiveClassCreationRequest creationRequest, string accessTokenString, string graphAccessToken = "")
        {
            if (!isDisprzLiveEnabled(creationRequest.dbPointer))
            {
                return true;
            }
            var liveServiceUrl = GetLiveMicroServiceUrl(creationRequest.dbPointer);

            bool isUpdated = false;
            var webClient = getWebClient(accessTokenString, graphAccessToken);
            try
            {
                string response = webClient.UploadString(
                    $"{liveServiceUrl}updateLiveSession", "POST",
                    JsonConvert.SerializeObject(creationRequest));
                isUpdated = JsonConvert.DeserializeObject<bool>(response);
            }
            catch (WebException ex)
            {
                LogHelper.logError("Error during updateLiveSession", ex, creationRequest, creationRequest.dbPointer);
                var resp = new StreamReader(ex.Response.GetResponseStream()).ReadToEnd();
                dynamic obj = JsonConvert.DeserializeObject(resp);
                throw new Exception(Convert.ToString(obj.message));
            }
            return isUpdated;
        }

        public static void intimateSocketServer(int batchId, int liveSessionId, string dbPointer, bool isPubnub)
        {
            if (!isDisprzLiveEnabled(dbPointer))
            {
                return;
            }
            var jObj = new JObject
            {
                {"batchId", batchId},
                {"liveSessionId", liveSessionId},
                {"dbPointer", dbPointer}
            };
            if (!isPubnub)
            {
                Socket socketClient = IO.Socket(CustomConfigurationProvider.AppSettings("APISocketServerUrl"));

                socketClient.Emit("updateLiveClassInfo", jObj);
            }
            else
            {
                PNConfiguration config = new PNConfiguration
                {
                    SubscribeKey = "sub-c-3d55deb2-159b-11e8-91c1-eac6831c625c",
                    PublishKey = "pub-c-98143442-a96e-48c3-93ff-9ac18e8d2f53",
                    Secure = true
                };
                Pubnub client = new Pubnub(config);
                client.Publish().Channel(dbPointer.ToLowerInvariant()).Message(jObj).Async(new PNPublishResultExt(
                    (result, status) =>
                    {
                        Console.WriteLine(result.Timetoken);
                        Console.WriteLine(status.Error);
                    }
                )); ;
            }

        }

        public static bool addParticipanttoSessions(LiveSessionParticipant partcipant, List<int> moduleIds,
            string dbPointer, string accessTokenString, string graphAccessToken = "")
        {
            var liveServiceUrl = GetLiveMicroServiceUrl(dbPointer);
            var request = new
            {
                participant = partcipant,
                moduleIds = moduleIds
            };
            var webClient = getWebClient(accessTokenString, graphAccessToken);
            string response = webClient.UploadString(
                $"{liveServiceUrl}addParticipanttoSessions", "POST", JsonConvert.SerializeObject(request));
            return true;
        }


        public static bool addParticipantstoSession(List<LiveSessionParticipant> participants, int moduleId,
            string dbPointer, string accessTokenString, string graphAccessToken = "")
        {
            if (!isDisprzLiveEnabled(dbPointer))
            {
                return true;
            }
            var liveServiceUrl = GetLiveMicroServiceUrl(dbPointer);
            var webClient = getWebClient(accessTokenString, graphAccessToken);
            string response = webClient.UploadString(
                $"{liveServiceUrl}addParticipantstoSession?moduleId={moduleId}", "POST", JsonConvert.SerializeObject(participants));
            return true;
        }
        public static bool addParticipantstoSessionByProvider(List<LiveSessionParticipant> participants, int providerType, string providerMeetingId,int entityId,
         string dbPointer, string accessTokenString, string graphAccessToken = "")
        {
            if (!isDisprzLiveEnabled(dbPointer))
            {
                return true;
            }
            var liveServiceUrl = GetLiveMicroServiceUrl(dbPointer);
            var webClient = getWebClient(accessTokenString, graphAccessToken);
            string response = webClient.UploadString(
                $"{liveServiceUrl}addParticipantstoSessionByProvider?providerType={providerType}&providerMeetingId={providerMeetingId}&entityId={entityId}", "POST", JsonConvert.SerializeObject(participants));
            return true;
        }

        public static bool updateUsersWithSessionJoinUrl(List<LiveSessionToEntityMappingsResponse> liveSessionToEntityMappings,bool hasMultipleParentSessions,
         string dbPointer, string accessTokenString, string graphAccessToken = "")
        {
            if (!isHybridClassroomEnabled(dbPointer))
            {
                return true;
            }
            var request = new
            {
                liveSessionToEntityMappings = liveSessionToEntityMappings,
                hasMultipleParentSessions = hasMultipleParentSessions
            };
            var liveServiceUrl = GetLiveMicroServiceUrl(dbPointer);
            var webClient = getWebClient(accessTokenString, graphAccessToken);
            string response = webClient.UploadString(
                $"{liveServiceUrl}sessions/users/update-join-urls", "POST", JsonConvert.SerializeObject(request));
            return true;
        }


        public static bool removeParticipantsFromSession(List<LiveSessionParticipant> participants, int engagementType, int moduleId, string dbPointer, string accessTokenString, string graphAccessToken = "")
        {
            var liveServiceUrl = GetLiveMicroServiceUrl(dbPointer);
            var webClient = getWebClient(accessTokenString, graphAccessToken);
            string response = webClient.UploadString(
                $"{liveServiceUrl}removeParticipantsFromSession?engagementType={engagementType}&moduleId={moduleId}",
                "POST", JsonConvert.SerializeObject(participants));
            return JsonConvert.DeserializeObject<bool>(response);
        }

        public static bool removeParticipantsFromSessionByProvider(List<LiveSessionParticipant> participants, int engagementType, string providerMeetingId,int entityId, string dbPointer, string accessTokenString, string graphAccessToken = "")
        {
            var liveServiceUrl = GetLiveMicroServiceUrl(dbPointer);
            var webClient = getWebClient(accessTokenString, graphAccessToken);
            string response = webClient.UploadString(
                $"{liveServiceUrl}removeParticipantsFromSessionByProvider?engagementType={engagementType}&providerMeetingId={providerMeetingId}&entityId={entityId}",
                "DELETE", JsonConvert.SerializeObject(participants));
            return JsonConvert.DeserializeObject<bool>(response);
        }

        public static string addModeratortoSessions(LiveSessionParticipant participant, int moduleId, string dbPointer, string accessTokenString, string graphAccessToken = "")
        {
            if (!isDisprzLiveEnabled(dbPointer))
            {
                return "";
            }
            var liveServiceUrl = GetLiveMicroServiceUrl(dbPointer);
            var webClient = getWebClient(accessTokenString, graphAccessToken);
            string response = webClient.UploadString(
                $"{liveServiceUrl}addModeratortoSessions?moduleId={moduleId}", "POST", JsonConvert.SerializeObject(participant));

            return JsonConvert.DeserializeObject<string>(response);
        }

        public static bool addModeratorstoSession(List<LiveSessionParticipant> participants, int moduleId, string dbPointer, string accessTokenString, string graphAccessToken = "")
        {
            if (!isDisprzLiveEnabled(dbPointer))
            {
                return true;
            }
            var liveServiceUrl = GetLiveMicroServiceUrl(dbPointer);
            var webClient = getWebClient(accessTokenString, graphAccessToken);
            string response = webClient.UploadString(
                $"{liveServiceUrl}addModeratorstoSession?moduleId={moduleId}", "POST", JsonConvert.SerializeObject(participants));
            return JsonConvert.DeserializeObject<bool>(response);
        }
        public static SessionAndReplayAnalyticsForUser getSessionAndReplayAnalyticsForUser(int moduleId, string userName, string dbPointer, string accessTokenString, string graphAccessToken = "")
        {
            if (!isDisprzLiveEnabled(dbPointer))
            {
                return new SessionAndReplayAnalyticsForUser();
            }
            var liveServiceUrl = GetLiveMicroServiceUrl(dbPointer);
            var webClient = getWebClient(accessTokenString, graphAccessToken);
            string encryptedUserName = System.Web.HttpUtility.UrlEncode(userName);
            string response = webClient.DownloadString(
                $"{liveServiceUrl}getSessionAndReplayAnalyticsForUser?moduleId={moduleId}&userName={encryptedUserName}");
            return JsonConvert.DeserializeObject<SessionAndReplayAnalyticsForUser>(response);
        }

        public static string CloneLiveMeeting(string providerMeetingId, int providerType, string accessTokenString, string dbPointer, string graphAccessToken = "")
        {
            var liveServiceUrl = GetLiveMicroServiceUrl(dbPointer);

            var webClient = getWebClient(accessTokenString, graphAccessToken);
            string response = "";
            response = webClient.DownloadString(
                  $"{liveServiceUrl}clonelivemeeting?providerMeetingId={providerMeetingId}&providerType={providerType}");
            return JsonConvert.DeserializeObject<string>(response);
        }

        public static LiveSessionWithParticipants executeSession(int moduleId,int clonedModuleId, List<LiveSessionParticipant> participants, string dbPointer,
            DateTime? scheduledOn, int duration, string presenterName, string presenterDisplayName, string accessTokenString, int surveyTempateId = 0, string graphAccessToken = "")
        {
            if (!isDisprzLiveEnabled(dbPointer))
            {
                return new LiveSessionWithParticipants();
            }
            var liveServiceUrl = GetLiveMicroServiceUrl(dbPointer);

            var request = new
            {
                moduleId = moduleId,
                participants = participants,
                clonedModuleId= clonedModuleId,
                scheduledOn = scheduledOn,
                duration = duration,
                presenterName = presenterName,
                presenterDisplayName = presenterDisplayName,
                surveyTempateId = surveyTempateId
            };

            var webClient = getWebClient(accessTokenString, graphAccessToken);
            string response = webClient.UploadString(
                $"{liveServiceUrl}executeSession",
                "POST", JsonConvert.SerializeObject(request));
            LiveSessionWithParticipants session = JsonConvert.DeserializeObject<LiveSessionWithParticipants>(response);
            return session;
        }

        //public static EndOfClassEmailModel getEndOfClassEmailData(EndOfSessionEmailRequestModel requestModel, string dbPointer, string accessTokenString)
        //{
        //    if (!isDisprzLiveEnabled(dbPointer))
        //    {
        //        return new EndOfClassEmailModel();
        //    }
        //    var webClient = getWebClient(accessTokenString);
        //    string response = webClient.UploadString(
        //    $"{liveServiceUrl}getEndOfClassEmailData", "POST", JsonConvert.SerializeObject(requestModel));
        //    EndOfClassEmailModel result = JsonConvert.DeserializeObject<EndOfClassEmailModel>(response);
        //    return result;
        //}

        //public static LiveSessionDetailsResponseModel getLiveSessionDetails(LiveSessionDetailsRequestModel requestModel, string dbPointer, string accessTokenString)
        //{
        //    if (!isDisprzLiveEnabled(dbPointer))
        //    {
        //        return new LiveSessionDetailsResponseModel();
        //    }
        //    var webClient = getWebClient(accessTokenString);
        //    string response = webClient.UploadString(
        //    $"{liveServiceUrl}getLiveSessionDetails", "POST", JsonConvert.SerializeObject(requestModel));
        //    LiveSessionDetailsResponseModel result = JsonConvert.DeserializeObject<LiveSessionDetailsResponseModel>(response);
        //    return result;
        //}

        public static string getJoinUrl(int moduleId, string participantName, int userId, string dbPointer, string accessTokenString, string graphAccessToken = "")
        {
            if (!isDisprzLiveEnabled(dbPointer))
            {
                return "";
            }
            var liveServiceUrl = GetLiveMicroServiceUrl(dbPointer);

            var webClient = getWebClient(accessTokenString, graphAccessToken);
            string response = "";
            try
            {
                response = webClient.DownloadString(
                   $"{liveServiceUrl}getJoinUrl?moduleId={moduleId}&participantName={System.Web.HttpUtility.UrlEncode(participantName)}&userId={userId}");
            }
            catch (Exception e)
            {
                Debug.WriteLine(e.Message);
            }
            if (response == "")
            {
                return "";
            }
            string returnUrl = JsonConvert.DeserializeObject<string>(response);
            return returnUrl;
        }
        public static string getJoinUrlByProvider(int providerType, string providerMeetingId,int userId, string mode, string dbPointer, string accessTokenString, string graphAccessToken = "")
        {
            if (!isDisprzLiveEnabled(dbPointer))
            {
                return "";
            }
            var liveServiceUrl = GetLiveMicroServiceUrl(dbPointer);

            var webClient = getWebClient(accessTokenString, graphAccessToken);
            string response = "";
            try
            {
                response = webClient.DownloadString(
                   $"{liveServiceUrl}getJoinUrlByProvider?providerType={providerType}&providerMeetingId={providerMeetingId}&userId={userId}&mode={mode}");
            }
            catch (Exception e)
            {
                Debug.WriteLine(e.Message);
            }
            if (response == "")
            {
                return "";
            }
            string returnUrl = JsonConvert.DeserializeObject<string>(response);
            return returnUrl;
        }

        public static List<SessionUrlResponse> getSessionJoinUrl(SessionUrlRequest request, string dbPointer, string accessTokenString, string graphAccessToken = "")
        {
            if (!isDisprzLiveEnabled(dbPointer))
            {
                return new List<SessionUrlResponse>();
            }
            var liveServiceUrl = GetLiveMicroServiceUrl(dbPointer);
            var webClient = getWebClient(accessTokenString, graphAccessToken);
            string response = webClient.UploadString(
                $"{liveServiceUrl}getSessionJoinUrl", "POST", JsonConvert.SerializeObject(request));
            List<SessionUrlResponse> urlResponse = JsonConvert.DeserializeObject<List<SessionUrlResponse>>(response);
            return urlResponse;
        }
        public static List<UpComingSessions> getUpComingSessions(string dbPointer, string accessTokenString, string userName, int userId, string graphAccessToken = "")
        {
            if (!isDisprzLiveEnabled(dbPointer))
            {
                return new List<UpComingSessions>();
            }
            var liveServiceUrl = GetLiveMicroServiceUrl(dbPointer);
            string encryptedUserName = System.Web.HttpUtility.UrlEncode(userName);
            var webClient = getWebClient(accessTokenString, graphAccessToken);
            string response = webClient.DownloadString(
                $"{liveServiceUrl}getUpcomingSessions?userName={encryptedUserName}&userId={userId}");
            return JsonConvert.DeserializeObject<List<UpComingSessions>>(response);
        }

        public static string getGuestUrl(int moduleId, string dbPointer, string accessTokenString, string graphAccessToken = "")
        {
            if (!isDisprzLiveEnabled(dbPointer))
            {
                return "";
            }
            var liveServiceUrl = GetLiveMicroServiceUrl(dbPointer);
            var webClient = getWebClient(accessTokenString, graphAccessToken);
            string response =
               webClient.DownloadString(
                   $"{liveServiceUrl}getGuestUrl?moduleId={moduleId}");
            return response;
        }

        public static List<PresenterSessionInformation> getSessionAnalytics(int moduleId, string dbPointer, string accessTokenString, string graphAccessToken = "")
        {
            if (!isDisprzLiveEnabled(dbPointer))
            {
                return new List<PresenterSessionInformation>();
            }
            var liveServiceUrl = GetLiveMicroServiceUrl(dbPointer);
            var webClient = getWebClient(accessTokenString, graphAccessToken);
            string response =
                webClient.DownloadString(
                    $"{liveServiceUrl}getSessionAnalytics?moduleId={moduleId}");
            return JsonConvert.DeserializeObject<List<PresenterSessionInformation>>(response);
        }

        public static RecordingAnalyticsData getSessionRecordingViews(int moduleId, string dbPointer, string accessTokenString, string graphAccessToken = "")
        {
            var liveServiceUrl = GetLiveMicroServiceUrl(dbPointer);
            var webClient = getWebClient(accessTokenString, graphAccessToken);
            string response =
                webClient.DownloadString(
                    $"{liveServiceUrl}getSessionRecordingViews?moduleId={moduleId}");
            return JsonConvert.DeserializeObject<RecordingAnalyticsData>(response);
        }

        //public static List<LiveClassesRecordingAnalyticsData> getLiveSessionsRecordingViews(List<int> moduleIds, string dbPointer, string accessTokenString)
        //{
        //    if (!isDisprzLiveEnabled(dbPointer))
        //    {
        //        return new List<LiveClassesRecordingAnalyticsData>();
        //    }
        //    var webClient = getWebClient(accessTokenString);
        //    string response =
        //        webClient.UploadString(
        //            $"{liveServiceUrl}getLiveSessionsRecordingViews", "POST", JsonConvert.SerializeObject(moduleIds));
        //    return JsonConvert.DeserializeObject<List<LiveClassesRecordingAnalyticsData>>(response);
        //}

        public static List<LiveSessionRecordingStatus> getLiveSessionRecordingStatus(List<int> moduleIds, string dbPointer, string accessTokenString, string graphAccessToken = "")
        {
            if (!isDisprzLiveEnabled(dbPointer))
            {
                return new List<LiveSessionRecordingStatus>();
            }
            var liveServiceUrl = GetLiveMicroServiceUrl(dbPointer);
            var webClient = getWebClient(accessTokenString, graphAccessToken);
            string response = webClient.UploadString(
                $"{liveServiceUrl}getLiveSessionRecordingStatus", "POST", JsonConvert.SerializeObject(moduleIds));
            return JsonConvert.DeserializeObject<List<LiveSessionRecordingStatus>>(response);
        }

        public static List<LiveSessionEndTime> getEndTimeForLiveSessions(List<int> moduleIds, string dbPointer, string accessTokenString, string graphAccessToken = "")
        {
            if (!isDisprzLiveEnabled(dbPointer))
            {
                return new List<LiveSessionEndTime>();
            }
            var liveServiceUrl = GetLiveMicroServiceUrl(dbPointer);
            var webClient = getWebClient(accessTokenString, graphAccessToken);
            string response = webClient.UploadString(
                $"{liveServiceUrl}getEndTimeForLiveSessions", "POST", JsonConvert.SerializeObject(moduleIds));
            return JsonConvert.DeserializeObject<List<LiveSessionEndTime>>(response);
        }


        public static List<OverallSessionAnalytics> getAllSessionAnalytics(List<int> moduleIds, string dbPointer, string accessTokenString, string graphAccessToken = "")
        {
            if (!isDisprzLiveEnabled(dbPointer))
            {
                return new List<OverallSessionAnalytics>();
            }
            var liveServiceUrl = GetLiveMicroServiceUrl(dbPointer);
            var webClient = getWebClient(accessTokenString, graphAccessToken);
            string response = webClient.UploadString(
                $"{liveServiceUrl}getAllSessionAnalytics", "POST", JsonConvert.SerializeObject(moduleIds));
            return JsonConvert.DeserializeObject<List<OverallSessionAnalytics>>(response);
        }

        public static List<LaunchedQuizzes> getLiveSessionLaunchedQuizzes(List<int> moduleIds, string dbPointer, string accessTokenString, string graphAccessToken = "")
        {
            if (!isDisprzLiveEnabled(dbPointer))
            {
                return new List<LaunchedQuizzes>();
            }
            var liveServiceUrl = GetLiveMicroServiceUrl(dbPointer);
            var webClient = getWebClient(accessTokenString, graphAccessToken);
            string response = webClient.UploadString(
                $"{liveServiceUrl}getLiveSessionLaunchedQuizzes", "POST", JsonConvert.SerializeObject(moduleIds));
            return JsonConvert.DeserializeObject<List<LaunchedQuizzes>>(response);
        }
        public static int getNumberOfLivePages(int moduleId, string dbPointer, string accessTokenString, string graphAccessToken = "")
        {
            if (!isDisprzLiveEnabled(dbPointer))
            {
                return 0;
            }
            var liveServiceUrl = GetLiveMicroServiceUrl(dbPointer);
            var webClient = getWebClient(accessTokenString, graphAccessToken);
            string response = webClient.DownloadString(
                        $"{liveServiceUrl}getNumberOfLivePages?moduleId={moduleId}"); ;
            return (Convert.ToInt32(response));
        }

        public static List<GradeBookLiveClassQuizDataObject> getQuizScores(List<int> quizIds, string dbPointer, string accessTokenString, string graphAccessToken = "")
        {
            if (!isDisprzLiveEnabled(dbPointer))
            {
                return new List<GradeBookLiveClassQuizDataObject>();
            }
            var liveServiceUrl = GetLiveMicroServiceUrl(dbPointer);
            var webClient = getWebClient(accessTokenString, graphAccessToken);
            string response = webClient.UploadString(
                $"{liveServiceUrl}getQuizScores", "POST", JsonConvert.SerializeObject(quizIds));
            return JsonConvert.DeserializeObject<List<GradeBookLiveClassQuizDataObject>>(response);
        }

        public static List<LiveSessionsStreamAnalytics> getLiveSessionsStreamAnalytics(List<int> moduleIds, string dbPointer, string accessTokenString, string graphAccessToken = "")
        {
            if (!isDisprzLiveEnabled(dbPointer))
            {
                return new List<LiveSessionsStreamAnalytics>();
            }
            var liveServiceUrl = GetLiveMicroServiceUrl(dbPointer);
            var webClient = getWebClient(accessTokenString, graphAccessToken);
            string response = webClient.UploadString(
                $"{liveServiceUrl}getLiveSessionsStreamAnalytics", "POST", JsonConvert.SerializeObject(moduleIds));
            return JsonConvert.DeserializeObject<List<LiveSessionsStreamAnalytics>>(response);
        }

        public static SessionFeedback getSessionFeedbacks(int moduleId, string dbPointer, string accessTokenString, string graphAccessToken = "")
        {
            if (!isDisprzLiveEnabled(dbPointer))
            {
                return new SessionFeedback();
            }
            var liveServiceUrl = GetLiveMicroServiceUrl(dbPointer);
            SessionFeedback feedback = new SessionFeedback();
            var webClient = getWebClient(accessTokenString, graphAccessToken);
            try
            {
                string response =
                    webClient.DownloadString(
                        $"{liveServiceUrl}getSessionFeedbacks?moduleId={moduleId}");
                feedback = JsonConvert.DeserializeObject<SessionFeedback>(response);
            }
            catch (WebException ex)
            {
                Console.WriteLine(ex);
            }
            return feedback;

        }
        public static List<SessionFeedback> getAllSessionFeedbacks(List<int> moduleIds, string dbPointer, string accessTokenString, string graphAccessToken = "")
        {
            if (!isDisprzLiveEnabled(dbPointer))
            {
                return new List<SessionFeedback>();
            }
            var liveServiceUrl = GetLiveMicroServiceUrl(dbPointer);
            List<SessionFeedback> feedbacks = new List<SessionFeedback>();
            var webClient = getWebClient(accessTokenString, graphAccessToken);
            try
            {
                string response =
                    webClient.UploadString(
                        $"{liveServiceUrl}getAllSessionFeedbacks", JsonConvert.SerializeObject(moduleIds));
                feedbacks = JsonConvert.DeserializeObject<List<SessionFeedback>>(response);
            }
            catch (WebException ex)
            {
                Console.WriteLine(ex);
            }
            return feedbacks;

        }
        public static LiveSessionWithParticipants updatePresenterandGetUrls(int moduleId, int presenterId, string presenterName,
            string presenterDisplayName, string dbPointer, string accessTokenString, string graphAccessToken = "")
        {
            if (!isDisprzLiveEnabled(dbPointer))
            {
                return new LiveSessionWithParticipants();
            }

            var liveServiceUrl = GetLiveMicroServiceUrl(dbPointer);
            var webClient = getWebClient(accessTokenString, graphAccessToken);
            string encryptedPresenterName = System.Web.HttpUtility.UrlEncode(presenterName);
            string encryptedpresenterDisplayName = System.Web.HttpUtility.UrlEncode(presenterDisplayName);
            string response = webClient.DownloadString(
                $"{liveServiceUrl}v2/updatePresenterandGetUrls?moduleId={moduleId}&presenterId={presenterId}&presenterName={encryptedPresenterName}&presenterDisplayName={encryptedpresenterDisplayName}");
            LiveSessionWithParticipants session = JsonConvert.DeserializeObject<LiveSessionWithParticipants>(response);
            return session;
        }
        public static LiveSessionWithParticipants updatePresenterandGetUrlsByProvider(int providerType,string providerMeetingId, int presenterId,  
           string presenterDisplayName, string dbPointer, string accessTokenString, string graphAccessToken = "")
        {
            if (!isDisprzLiveEnabled(dbPointer))
            {
                return new LiveSessionWithParticipants();
            }

            var liveServiceUrl = GetLiveMicroServiceUrl(dbPointer);
            var webClient = getWebClient(accessTokenString, graphAccessToken); 
            string encryptedpresenterDisplayName = System.Web.HttpUtility.UrlEncode(presenterDisplayName);
            string response = webClient.DownloadString(
                $"{liveServiceUrl}/updatePresenterandGetUrlsByProvider?providerType={providerType}&providerMeetingId={providerMeetingId}&presenterId={presenterId}&presenterDisplayName={encryptedpresenterDisplayName}");
            LiveSessionWithParticipants session = JsonConvert.DeserializeObject<LiveSessionWithParticipants>(response);
            return session;
        }
        public static LiveSessionWithParticipants getPresenterUrlForMode(int moduleId,int presenterId, string presenterName,
          string presenterDisplayName, string mode, string dbPointer, string accessTokenString, string graphAccessToken = "")
        {
            if (!isDisprzLiveEnabled(dbPointer))
            {
                return new LiveSessionWithParticipants();
            }
            var liveServiceUrl = GetLiveMicroServiceUrl(dbPointer);
            string encryptedPresenterName = System.Web.HttpUtility.UrlEncode(presenterName);
            string encryptedpresenterDisplayName = System.Web.HttpUtility.UrlEncode(presenterDisplayName);
            var webClient = getWebClient(accessTokenString, graphAccessToken);
            string response = webClient.DownloadString(
                $"{liveServiceUrl}v2/getPresenterUrls?moduleId={moduleId}&presenterId={presenterId}&presenterName={encryptedPresenterName}&presenterDisplayName={encryptedpresenterDisplayName}&mode={mode}");
            LiveSessionWithParticipants session = JsonConvert.DeserializeObject<LiveSessionWithParticipants>(response);
            return session;
        }
        public static LiveSessionWithParticipants getPresenterUrls(int moduleId, int presenterId, string presenterName,
            string presenterDisplayName, string dbPointer, string accessTokenString, string graphAccessToken = "")
        {
            if (!isDisprzLiveEnabled(dbPointer))
            {
                return new LiveSessionWithParticipants();
            }

            var liveServiceUrl = GetLiveMicroServiceUrl(dbPointer);
            var webClient = getWebClient(accessTokenString, graphAccessToken);
            string encryptedPresenterName = System.Web.HttpUtility.UrlEncode(presenterName);
            string encryptedpresenterDisplayName = System.Web.HttpUtility.UrlEncode(presenterDisplayName);
            string response = webClient.DownloadString(
                $"{liveServiceUrl}v2/getPresenterUrls?moduleId={moduleId}&presenterId={presenterId}&presenterName={encryptedPresenterName}&presenterDisplayName={encryptedpresenterDisplayName}");
            LiveSessionWithParticipants session = JsonConvert.DeserializeObject<LiveSessionWithParticipants>(response);
            return session;
        }
        public static List<ParticipantDetail> getParticipantsUrl(int moduleId, string dbPointer, string accessTokenString, string graphAccessToken = "")
        {
            if (!isDisprzLiveEnabled(dbPointer))
            {
                return new List<ParticipantDetail>();
            }
            List<ParticipantDetail> participants = new List<ParticipantDetail>();
            var liveServiceUrl = GetLiveMicroServiceUrl(dbPointer);
            var webClient = getWebClient(accessTokenString, graphAccessToken);
            try
            {
                string response =
                    webClient.DownloadString(
                        $"{liveServiceUrl}getParticipantsUrl?moduleId={moduleId}");
                participants = JsonConvert.DeserializeObject<List<ParticipantDetail>>(response);
            }
            catch (WebException ex)
            {
                Console.WriteLine(ex);
            }
            return participants;
        }

        public static SessionParticipationDetail getLearnerAttedanceStatus(SessionParticipationDetail request, string dbPointer, string accessTokenString, string graphAccessToken = "")
        {
            if (!isDisprzLiveEnabled(dbPointer))
            {
                return new SessionParticipationDetail();
            }
            var liveServiceUrl = GetLiveMicroServiceUrl(dbPointer);
            var webClient = getWebClient(accessTokenString, graphAccessToken);
            using (webClient)
            {
                try
                {
                    string response = webClient.UploadString(
                        $"{liveServiceUrl}getLearnerAttedanceStatus",
                        JsonConvert.SerializeObject(request));
                    request = JsonConvert.DeserializeObject<SessionParticipationDetail>(response);
                }
                catch (WebException e)
                {
                    Console.WriteLine(e);
                }

            }
            return request;
        }

        public static SessionParticipationDetail getLiveSessionDuration(SessionParticipationDetail request, string dbPointer, string accessTokenString, string graphAccessToken = "")
        {
            if (!isDisprzLiveEnabled(dbPointer))
            {
                return new SessionParticipationDetail();
            }
            var liveServiceUrl = GetLiveMicroServiceUrl(dbPointer);
            var webClient = getWebClient(accessTokenString, graphAccessToken);
            using (webClient)
            {
                try
                {
                    string response = webClient.UploadString(
                        $"{liveServiceUrl}getLiveSessionDuration",
                        JsonConvert.SerializeObject(request));
                    request = JsonConvert.DeserializeObject<SessionParticipationDetail>(response);
                }
                catch (WebException e)
                {
                    Console.WriteLine(e);
                }

            }
            return request;
        }

        public static void updateLiveInfoToMetaData(string dbPointer, SkillModuleRequest moduleEntity, LiveSession liveSession, ModuleMetaData metaInfoObject, string accessTokenString, string graphAccessToken = "")
        {
            var request = new
            {
                moduleEntity = moduleEntity,
                liveSession = liveSession,
                metaInfoObject = metaInfoObject
            };
            var liveServiceUrl = GetLiveMicroServiceUrl(dbPointer);
            var webClient = getWebClient(accessTokenString, graphAccessToken);
            try
            {
                string response = webClient.UploadString(
                    $"{liveServiceUrl}updateLiveInfoToMetaData", "POST",
                    JsonConvert.SerializeObject(request));
                var updatedEntity = JsonConvert.DeserializeObject<SkillModuleRequest>(response);
                moduleEntity.metaInformation = updatedEntity.metaInformation;
                moduleEntity.providerMeetingId = updatedEntity.providerMeetingId;
                moduleEntity.lessonId = updatedEntity.lessonId;
            }
            catch (WebException ex)
            {
                LogHelper.logError("Error during updateLiveInfoToMetaData", ex, request, dbPointer);
                var resp = new StreamReader(ex.Response.GetResponseStream()).ReadToEnd();
                dynamic obj = JsonConvert.DeserializeObject(resp);
                throw new Exception(Convert.ToString(obj.message));
            }
        }
        public static void onPostCreate(string dbPointer, SkillModuleRequest moduleEntity, string accessTokenString, string graphAccessToken = "")
        {
            var liveServiceUrl = GetLiveMicroServiceUrl(dbPointer);
            var webClient = getWebClient(accessTokenString, graphAccessToken);
            try
            {
                string response = webClient.UploadString(
                    $"{liveServiceUrl}onPostCreate", "POST",
                    JsonConvert.SerializeObject(moduleEntity));
                var updatedEntity = JsonConvert.DeserializeObject<SkillModuleRequest>(response);
                moduleEntity.metaInformation = updatedEntity.metaInformation;
            }
            catch (WebException ex)
            {
                LogHelper.logError("Error during onPostCreate", ex, moduleEntity, dbPointer);
                var resp = new StreamReader(ex.Response.GetResponseStream()).ReadToEnd();
                dynamic obj = JsonConvert.DeserializeObject(resp);
                throw new Exception(Convert.ToString(obj.message));
            }
        }
        public static void onPostUpdate(string dbPointer, SkillModuleRequest moduleEntity, string accessTokenString, string graphAccessToken = "")
        {
            var liveServiceUrl = GetLiveMicroServiceUrl(dbPointer);
            var webClient = getWebClient(accessTokenString, graphAccessToken);
            try
            {
                string response = webClient.UploadString(
                    $"{liveServiceUrl}onPostUpdate", "POST",
                    JsonConvert.SerializeObject(moduleEntity));
                var updatedEntity = JsonConvert.DeserializeObject<SkillModuleRequest>(response);
                moduleEntity.metaInformation = updatedEntity.metaInformation;
            }
            catch (WebException ex)
            {
                LogHelper.logError("Error during onPostUpdate", ex, moduleEntity, dbPointer);
            }
        }
        public static void onPostCreateSession(string dbPointer, ILTBatchSession iltBatchSession, string accessTokenString, string graphAccessToken = "")
        {
            var liveServiceUrl = GetLiveMicroServiceUrl(dbPointer);
            var webClient = getWebClient(accessTokenString, graphAccessToken);
            try
            {
                string response = webClient.UploadString(
                    $"{liveServiceUrl}onPostCreateSession", "POST",
                    JsonConvert.SerializeObject(iltBatchSession));
                var updatedEntity = JsonConvert.DeserializeObject<ILTBatchSession>(response);
                iltBatchSession.liveProviderDetail = updatedEntity.liveProviderDetail;
                updateSessionMeta(updatedEntity, iltBatchSession);
            }
            catch (WebException ex)
            {
                LogHelper.logError("Error during onPostCreateSession", ex, iltBatchSession, dbPointer);
                var resp = new StreamReader(ex.Response.GetResponseStream()).ReadToEnd();
                dynamic obj = JsonConvert.DeserializeObject(resp);
                throw new Exception(Convert.ToString(obj.message));
            }
        }
        public static void onPostUpdateSession(string dbPointer, ILTBatchSession iltBatchSession, string accessTokenString, string graphAccessToken = "")
        {
            var liveServiceUrl = GetLiveMicroServiceUrl(dbPointer);
            var webClient = getWebClient(accessTokenString, graphAccessToken);
            try
            {
                string response = webClient.UploadString(
                    $"{liveServiceUrl}onPostUpdateSession", "POST",
                    JsonConvert.SerializeObject(iltBatchSession));
                var updatedEntity = JsonConvert.DeserializeObject<ILTBatchSession>(response);
                iltBatchSession.liveProviderDetail = updatedEntity.liveProviderDetail;
                updateSessionMeta(updatedEntity, iltBatchSession);               
            }
            catch (WebException ex)
            {
                LogHelper.logError("Error during onPostUpdateSession", ex, iltBatchSession, dbPointer);
            }
        }

        public static void onPostUpdateSessions(string dbPointer, List<ILTBatchSession> iltBatchSessions, string accessTokenString, string graphAccessToken = "")
        {
            var liveServiceUrl = GetLiveMicroServiceUrl(dbPointer);
            var webClient = getWebClient(accessTokenString, graphAccessToken);
            try
            {
                string response = webClient.UploadString(
                    $"{liveServiceUrl}sessions/post-update", "POST",
                    JsonConvert.SerializeObject(iltBatchSessions));
                var updatedEntities = JsonConvert.DeserializeObject<List<ILTBatchSession>>(response);
                
                updatedEntities.ForEach(entity =>
                {
                    var iltBatchSession = iltBatchSessions.FirstOrDefault(batchSession => batchSession.moduleSessionRecordId == entity.moduleSessionRecordId);
                    iltBatchSession.liveProviderDetail = entity.liveProviderDetail;
                    updateSessionMeta(entity, iltBatchSession);
                });
            }
            catch (WebException ex)
            {
                LogHelper.logError("Error during onPostUpdateSession", ex, iltBatchSessions, dbPointer);
            }
        }

        private static void updateSessionMeta(ILTBatchSession liveUpdatedSession,ILTBatchSession existingSession)
        {
            var sessionMeta = JsonConvert.DeserializeObject<dynamic>(liveUpdatedSession.iltBatchSessionMeta);
            var existingMeta = JsonConvert.DeserializeObject<ILTBatchSessionMeta>(existingSession.iltBatchSessionMeta);
            existingMeta.jobId = sessionMeta.jobId;
            existingSession.iltBatchSessionMeta = JsonConvert.SerializeObject(existingMeta);
        }

        public static bool canPresenterCreateMeeting(int moduleId, int userId, string dbPointer,int providerType, string accessTokenString, string graphAccessToken = "")
        {
            string response = String.Empty;
            try 
            {
                if (!isDisprzLiveEnabled(dbPointer))
                {
                    return false;
                }
                var liveServiceUrl = GetLiveMicroServiceUrl(dbPointer);
                var webClient = getWebClient(accessTokenString, graphAccessToken);
                response = webClient.DownloadString(
                            $"{liveServiceUrl}canPresenterCreateMeeting?moduleId={moduleId}&userId={userId}&providerType={providerType}");
            }
            catch (WebException ex)
            {
                var resp = new StreamReader(ex.Response.GetResponseStream()).ReadToEnd();
                dynamic obj = JsonConvert.DeserializeObject(resp);
                var errorMessage = Convert.ToString(obj.exceptionMessage);
                errorMessage = String.IsNullOrEmpty(errorMessage) ? Convert.ToString(obj.message) : errorMessage;
                throw new Exception(errorMessage);
            }
            return (Convert.ToBoolean(response));
        }


        public static bool syncSessionAttendance(int sessionId,int providerType, string dbPointer, string accessTokenString, string graphAccessToken = "",bool isForBulkSync = false)
        {
            var liveServiceUrl = GetLiveMicroServiceUrl(dbPointer);
            var webClient = getWebClient(accessTokenString, graphAccessToken);
            try
            {
                string response = webClient.DownloadString(
                            $"{liveServiceUrl}session/{sessionId}/attendance/{providerType}/sync");
                return (Convert.ToBoolean(response));
            }catch(WebException ex)
            {
                if (isForBulkSync)
                {
                    return false;

                }
                else
                {
                    LogHelper.logError("Error during sync attendance", ex, dbPointer);
                    throw new HttpResponseException(new HttpResponseMessage(HttpStatusCode.NotAcceptable)
                    {
                        Content = new StringContent(JsonConvert.SerializeObject(new { message = $"Un-authorized", ErrorCode = "LIVE_ATTENDANCE_001" }), Encoding.UTF8, "application/json")
                    });
                }
            }
        }

        public static CanlearnerAddedToLiveModuleResponse canlearnerAddedToLiveModule(int moduleId, int userId, string dbPointer, string accessTokenString, string graphAccessToken = "")
        {
            if (!isDisprzLiveEnabled(dbPointer))
            {
                return new CanlearnerAddedToLiveModuleResponse { canAdded = false };
            }
            var liveServiceUrl = GetLiveMicroServiceUrl(dbPointer);
            var webClient = getWebClient(accessTokenString, graphAccessToken);
            string response = webClient.DownloadString(
                        $"{liveServiceUrl}canlearnerAddedToLiveModule?moduleId={moduleId}&userId={userId}");
            var canlearnerAddedToLiveModuleResponse = JsonConvert.DeserializeObject<CanlearnerAddedToLiveModuleResponse>(response);
            return canlearnerAddedToLiveModuleResponse;
        }

        #region utils
        private static string GetLiveMicroServiceUrl(string dbPointer)
        {
            return $"{AppHelpers.getExternalConfigUrl(ExternalConfigs.LIVEMICROSERVICEURL, dbPointer)}/api/live/";
        }
        private static string generateAPISecret(string dbPointer)
        {
            var createdOn = DateTime.UtcNow.ToString("O"); // standard format specifier for "yyyy'-'MM'-'dd'T'HH':'mm':'ss'.'fffffffK" format
            var apiKeyFormat = string.Join(DELIMITER, new[] { dbPointer, createdOn });
            return CryptoHelper.Encrypt(apiKeyFormat, "");
        }

        private static string generateAccessToken(string apiSecret)
        {
            var decryptedApiKey = CryptoHelper.Decrpt(apiSecret);

            // API Key format is DBPOINTER!~CREATEDON
            var parts = decryptedApiKey.Split(new[] { DELIMITER }, StringSplitOptions.None);
            var accessToken = new AccessTokenObject(parts[0]);
            return accessToken.accessToken;
        }
        private static WebClient getWebClient(string accessTokenString,string graphAccessToken)
        {
            WebClient webClient = new WebClient
            {
                Headers =
                {
                    ["Content-type"] = "application/json",
                    ["Access-Token"] = accessTokenString
                },
                Encoding = Encoding.UTF8
            };
            if(!string.IsNullOrEmpty(graphAccessToken))
            {
                webClient.Headers.Add("Graph-Access-Token", graphAccessToken);
            }
            return webClient;
        }
        #endregion
    }
}