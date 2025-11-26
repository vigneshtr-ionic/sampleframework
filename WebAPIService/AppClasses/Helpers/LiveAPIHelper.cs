using System;
using System.Configuration;
using System.Net;
using System.Text;
using System.Collections.Generic;
using System.Diagnostics;
using Newtonsoft.Json;
using Newtonsoft.Json.Linq;
using PubnubApi;
using WebApiService.AppClasses.ApiAccess;
using WebApiService.DTOs.LiveAPI;
using Quobject.SocketIoClientDotNet.Client;
using WebApiService.DbModels;
using WebApiService.DTOs.Corporate;
using WebApiService.DTOs.K12;
using WebApiService.Models;
using WebApiService.DTOs;
using WebApiService.DTOs.GradeBook;
using WebApiService.DTOs.K12.Analytics;
using DisprzLibrary.NetFramework.CustomConfigurationProvider;

namespace WebApiService.AppClasses.Helpers
{
    public static class LiveAPIHelper
    {
        private static readonly string DELIMITER = "!~";

        private static bool isDisprzLiveEnabled(string dbPointer)
        {
            bool isDisprzLiveEnabled = true;
            using (var db = new Skilltron_ClientConnection(dbPointer))
            {
                isDisprzLiveEnabled = AppHelpers.isDisprzLiveEnabled(db);
            }

            return isDisprzLiveEnabled;
        }
        //public static bool updateAttendance(int sessionId, object particpants, string dbPointer)
        //{
        //    if (!isDisprzLiveEnabled(dbPointer))
        //    {
        //        return true;
        //    }
        //    using (var webClient = getWebClient(dbPointer))
        //    {
        //        try
        //        {
        //            string response = webClient.UploadString(
        //                $"{CustomConfigurationProvider.AppSettings("LiveAPIUrl")}uploadAttendance", "POST",
        //                JsonConvert.SerializeObject(new { liveSessionId = sessionId, participants = particpants }));
        //        }
        //        catch (WebException ex)
        //        {
        //            Console.WriteLine(ex.Message);
        //        }
        //    }

        //    return true;
        //}


        //public static bool deleteLiveSession(int sessionId, string dbPointer)
        //{
        //    if (!isDisprzLiveEnabled(dbPointer))
        //    {
        //        return true;
        //    }
        //    try
        //    {

        //        using (var webClient = getWebClient(dbPointer))
        //        {
        //            string response =
        //                webClient.DownloadString(
        //                    $"{CustomConfigurationProvider.AppSettings("LiveAPIUrl")}deleteLiveSession/{sessionId}");
        //        }
        //    }
        //    catch (Exception)
        //    {
        //        return false;
        //    }
        //    return true;
        //}
        //public static LiveSession createLiveSession(LiveClassCreationRequest creationRequest)
        //{
        //    if (!isDisprzLiveEnabled(creationRequest.dbPointer))
        //    {
        //        return new LiveSession();
        //    }
        //    SessionCreation sessionCreationRequest = new SessionCreation
        //    {
        //        title = creationRequest.className,
        //        presenterUniqueName = creationRequest.userName,
        //        presenterDisplayName = creationRequest.displayName,
        //        avRequired = creationRequest.isAVRequired,
        //        scheduledDate = creationRequest.scheduledDate,
        //        surveyTemplateId = creationRequest.surveyTemplateId,
        //        durationinMinutes = creationRequest.durationinMinutes,
        //        logoIdentifier = creationRequest.logoIdentifier,
        //        canExtend = creationRequest.canExtend,
        //        canRecord = creationRequest.canRecord
        //    };
        //    LiveSession session = new LiveSession
        //    {
        //        sessionId = -1
        //    };
        //    var webClient = getWebClient(creationRequest.dbPointer);
        //    try
        //    {
        //        string response = webClient.UploadString(
        //            $"{CustomConfigurationProvider.AppSettings("LiveAPIUrl")}createLiveSession", "POST",
        //            JsonConvert.SerializeObject(sessionCreationRequest));
        //        session = JsonConvert.DeserializeObject<LiveSession>(response);
        //    }
        //    catch (WebException ex)
        //    {
        //        Console.WriteLine(ex.Message);
        //    }
        //    return session;
        //}

        //public static bool updateLiveSession(LiveClassCreationRequest creationRequest)
        //{
        //    if (!isDisprzLiveEnabled(creationRequest.dbPointer))
        //    {
        //        return true;
        //    }
        //    SessionCreation sessionCreationRequest = new SessionCreation
        //    {
        //        title = creationRequest.className,
        //        presenterUniqueName = creationRequest.userName,
        //        presenterDisplayName = creationRequest.displayName,
        //        avRequired = creationRequest.isAVRequired,
        //        scheduledDate = creationRequest.scheduledDate,
        //        surveyTemplateId = creationRequest.surveyTemplateId,
        //        durationinMinutes = creationRequest.durationinMinutes,
        //        logoIdentifier = creationRequest.logoIdentifier, 
        //        sessionId = creationRequest.sessionId,
        //        canExtend = creationRequest.canExtend,
        //        canRecord = creationRequest.canRecord
        //    };
        //    bool session = false;
        //    var webClient = getWebClient(creationRequest.dbPointer);
        //    try
        //    {
        //        string response = webClient.UploadString(
        //            $"{CustomConfigurationProvider.AppSettings("LiveAPIUrl")}updateLiveSession", "POST",
        //            JsonConvert.SerializeObject(sessionCreationRequest));
        //        session = JsonConvert.DeserializeObject<bool>(response);
        //    }
        //    catch (WebException ex)
        //    {
        //        Console.WriteLine(ex.Message);
        //    }
        //    return session;
        //}

        //public static void intimateSocketServer(int batchId, int liveSessionId, string dbPointer, bool isPubnub)
        //{
        //    if (!isDisprzLiveEnabled(dbPointer))
        //    {
        //        return;
        //    }
        //    var jObj = new JObject
        //    {
        //        {"batchId", batchId},
        //        {"liveSessionId", liveSessionId},
        //        {"dbPointer", dbPointer}
        //    };
        //    if (!isPubnub)
        //    {
        //        Socket socketClient = IO.Socket(CustomConfigurationProvider.AppSettings("APISocketServerUrl"));

        //        socketClient.Emit("updateLiveClassInfo", jObj);
        //    }
        //    else
        //    {
        //        PNConfiguration config = new PNConfiguration
        //        {
        //            SubscribeKey = "sub-c-3d55deb2-159b-11e8-91c1-eac6831c625c",
        //            PublishKey = "pub-c-98143442-a96e-48c3-93ff-9ac18e8d2f53",
        //            Secure = true
        //        };
        //        Pubnub client = new Pubnub(config);
        //        client.Publish().Channel(dbPointer.ToLowerInvariant()).Message(jObj).Async(new PNPublishResultExt(
        //            (result, status) =>
        //            {
        //                Console.WriteLine(result.Timetoken);
        //                Console.WriteLine(status.Error);
        //            }
        //        )); ;
        //    }

        //}

        //public static bool addParticipanttoSessions(LiveSessionParticipant partcipant, List<int> sessionIds,
        //    string dbPointer)
        //{
        //    ParticipantSessions request = new ParticipantSessions
        //    {
        //        participant = partcipant,
        //        sessionIds = sessionIds
        //    };
        //    var webClient = getWebClient(dbPointer);
        //    string response = webClient.UploadString(
        //        $"{CustomConfigurationProvider.AppSettings("LiveAPIUrl")}addParticipanttoSessions", "POST", JsonConvert.SerializeObject(request));
        //    return true;
        //}


        //public static bool addParticipantstoSession(List<LiveSessionParticipant> participants, int sessionId,
        //    string dbPointer)
        //{
        //    if (!isDisprzLiveEnabled(dbPointer))
        //    {
        //        return true;
        //    }
        //    var request = new
        //    {
        //        sessionId,
        //        participants,
        //    };
        //    var webClient = getWebClient(dbPointer);
        //    string response = webClient.UploadString(
        //        $"{CustomConfigurationProvider.AppSettings("LiveAPIUrl")}addParticipants", "POST", JsonConvert.SerializeObject(request));
        //    return true;
        //}

        //public static bool removeParticipantsFromSession(List<LiveSessionParticipant> participants,int engagementType, int sessionId, string dbPointer)
        //{
        //    var remomveParticipantRequest = new
        //    {
        //        sessionId,
        //        participants,
        //        engagementType
        //    }; 
        //    var webClient = getWebClient(dbPointer);
        //    string response = webClient.UploadString(
        //        $"{CustomConfigurationProvider.AppSettings("LiveAPIUrl")}removeParticipantsByEngagementType", "POST", JsonConvert.SerializeObject(remomveParticipantRequest));
        //    return JsonConvert.DeserializeObject<bool>(response);
        //}

        //public static string addModeratortoSessions(LiveSessionParticipant participant, int sessionId, string dbPointer)
        //{
        //    if (!isDisprzLiveEnabled(dbPointer))
        //    {
        //        return "";
        //    }
        //    participant.role = "moderator";
        //    var addModeratorRequest = new
        //    {
        //        sessionId,
        //        participants = new List<LiveSessionParticipant>(),
        //    };
        //    addModeratorRequest.participants.Add(participant);
        //    var webClient = getWebClient(dbPointer);
        //    string response = webClient.UploadString(
        //        $"{CustomConfigurationProvider.AppSettings("LiveAPIUrl")}addUserstoSession", "POST", JsonConvert.SerializeObject(addModeratorRequest));
        //    var urlObject = JsonConvert.DeserializeObject<AddUsertoSessionResponse>(response);
        //    return urlObject.urls[0].Url;
        //}

        //public static bool addModeratorstoSession(List<LiveSessionParticipant> participants, int sessionId, string dbPointer)
        //{
        //    if (!isDisprzLiveEnabled(dbPointer))
        //    {
        //        return true;
        //    }
        //    var addModeratorRequest = new
        //    {
        //        sessionId,
        //        participants = participants
        //    }; 
        //    var webClient = getWebClient(dbPointer);
        //    string response = webClient.UploadString(
        //        $"{CustomConfigurationProvider.AppSettings("LiveAPIUrl")}addModerators", "POST", JsonConvert.SerializeObject(addModeratorRequest)); 
        //    return JsonConvert.DeserializeObject<bool>(response);
        //}
        //public static SessionAndReplayAnalyticsForUser getSessionAndReplayAnalyticsForUser(int sessionId, string userName, string dbPointer)
        //{
        //    if (!isDisprzLiveEnabled(dbPointer))
        //    {
        //        return new SessionAndReplayAnalyticsForUser();
        //    }
        //    var request = new
        //    {
        //        sessionId,
        //        userName
        //    };
        //    var webClient = getWebClient(dbPointer);
        //    string response = webClient.UploadString(
        //        $"{CustomConfigurationProvider.AppSettings("LiveAPIUrl")}getLiveAndReplaySessionAnalyticsForUser", "POST", JsonConvert.SerializeObject(request));
        //    return JsonConvert.DeserializeObject<SessionAndReplayAnalyticsForUser>(response);
        //}


        //public static LiveSessionWithParticipants executeSession(int originSessionId, List<LiveSessionParticipant> participants, string dbPointer,
        //    DateTime? scheduledOn, int duration, string presenterName, string presenterDisplayName, int surveyTempateId = 0)
        //{
        //    if (!isDisprzLiveEnabled(dbPointer))
        //    {
        //        return new LiveSessionWithParticipants();
        //    }
        //    SessionDuplicationRequest sessionDuplicationRequest = new SessionDuplicationRequest
        //    {
        //        sessionId = originSessionId,
        //        participants = participants,
        //        duration = duration > 0 ? duration : 60,
        //        scheduledOn = scheduledOn ?? DateTime.UtcNow.AddDays(10),
        //        surveyTemplateId = surveyTempateId,
        //        presenterDisplayName = presenterDisplayName,
        //        presenterUniqueName = presenterName
        //    };
        //    var webClient = getWebClient(dbPointer);
        //    string response = webClient.UploadString(
        //        $"{CustomConfigurationProvider.AppSettings("LiveAPIUrl")}executeSession", "POST", JsonConvert.SerializeObject(sessionDuplicationRequest));
        //    LiveSessionWithParticipants session = JsonConvert.DeserializeObject<LiveSessionWithParticipants>(response);
        //    return session;
        //}

        public static EndOfClassEmailModel getEndOfClassEmailData(EndOfSessionEmailRequestModel requestModel, string dbPointer)
        {
            if (!isDisprzLiveEnabled(dbPointer))
            {
                return new EndOfClassEmailModel();
            }
            var webClient = getWebClient(dbPointer);
            string response = webClient.UploadString(
            $"{CustomConfigurationProvider.AppSettings("LiveAPIUrl")}getEndOfClassEmailData", "POST", JsonConvert.SerializeObject(requestModel));
            EndOfClassEmailModel result = JsonConvert.DeserializeObject<EndOfClassEmailModel>(response);
            return result;
        }

        public static LiveSessionDetailsResponseModel getLiveSessionDetails(LiveSessionDetailsRequestModel requestModel, string dbPointer)
        {
            if (!isDisprzLiveEnabled(dbPointer))
            {
                return new LiveSessionDetailsResponseModel();
            }
            var webClient = getWebClient(dbPointer);
            string response = webClient.UploadString(
            $"{CustomConfigurationProvider.AppSettings("LiveAPIUrl")}getLiveSessionDetails", "POST", JsonConvert.SerializeObject(requestModel));
            LiveSessionDetailsResponseModel result = JsonConvert.DeserializeObject<LiveSessionDetailsResponseModel>(response);
            return result;
        }

        //public static string getJoinUrl(int sessionId, string participantName, string dbPointer)
        //{
        //    if (!isDisprzLiveEnabled(dbPointer))
        //    {
        //        return "";
        //    }
        //    var sessionUrlRequest = new SessionUrlRequest
        //    {
        //        sessionId = sessionId
        //    };
        //    sessionUrlRequest.participants.Add(participantName);
        //    var webClient = getWebClient(dbPointer);
        //    string response = "";
        //    try
        //    {
        //        response = webClient.UploadString(
        //           $"{CustomConfigurationProvider.AppSettings("LiveAPIUrl")}getSessionUrls", "POST", JsonConvert.SerializeObject(sessionUrlRequest));
        //    }
        //    catch (Exception e)
        //    {
        //        Debug.WriteLine(e.Message);
        //    }
        //    if (response == "")
        //    {
        //        return "";
        //    }
        //    List<SessionUrlResponse> urlResponse = JsonConvert.DeserializeObject<List<SessionUrlResponse>>(response);
        //    return urlResponse.Count == 0 ? "" : urlResponse[0].Url;
        //}

        //public static List<SessionUrlResponse> getSessionJoinUrl(SessionUrlRequest request, string dbPointer)
        //{
        //    if (!isDisprzLiveEnabled(dbPointer))
        //    {
        //        return new List<SessionUrlResponse>();
        //    }
        //    var webClient = getWebClient(dbPointer);
        //    string response = webClient.UploadString(
        //        $"{CustomConfigurationProvider.AppSettings("LiveAPIUrl")}getSessionUrls", "POST", JsonConvert.SerializeObject(request));
        //    List<SessionUrlResponse> urlResponse = JsonConvert.DeserializeObject<List<SessionUrlResponse>>(response);
        //    return urlResponse;
        //}

        //public static string getGuestUrl(int sessionId, string dbPointer)
        //{
        //    if (!isDisprzLiveEnabled(dbPointer))
        //    {
        //        return "";
        //    }
        //    var webClient = getWebClient(dbPointer);
        //    string response =
        //       webClient.DownloadString(
        //           $"{CustomConfigurationProvider.AppSettings("LiveAPIUrl")}getGuestUrl/{sessionId}");
        //    return response;
        //}

        //public static List<PresenterSessionInformation> getSessionAnalytics(int sessionId, string dbPointer)
        //{
        //    if (!isDisprzLiveEnabled(dbPointer))
        //    {
        //        return new List<PresenterSessionInformation>();
        //    }
        //    var webClient = getWebClient(dbPointer);
        //    string response =
        //        webClient.DownloadString(
        //            $"{CustomConfigurationProvider.AppSettings("LiveAPIUrl")}getLiveSessionAnalytics/{sessionId}");
        //    return JsonConvert.DeserializeObject<List<PresenterSessionInformation>>(response);
        //}

        //public static RecordingAnalyticsData getSessionRecordingViews(int sessionId, string dbPointer)
        //{
        //    var webClient = getWebClient(dbPointer);
        //    string response =
        //        webClient.DownloadString(
        //            $"{CustomConfigurationProvider.AppSettings("LiveAPIUrl")}getSessionRecordingViews/{sessionId}");
        //    return JsonConvert.DeserializeObject<RecordingAnalyticsData>(response);
        //}

        //public static List<LiveClassesRecordingAnalyticsData> getLiveSessionsRecordingViews(List<int> liveSessionIds, string dbPointer)
        //{
        //    if (!isDisprzLiveEnabled(dbPointer))
        //    {
        //        return new List<LiveClassesRecordingAnalyticsData>();
        //    }
        //    var webClient = getWebClient(dbPointer);
        //    string response =
        //        webClient.UploadString(
        //            $"{CustomConfigurationProvider.AppSettings("LiveAPIUrl")}getLiveSessionsRecordingViews", "POST", JsonConvert.SerializeObject(liveSessionIds));
        //    return JsonConvert.DeserializeObject<List<LiveClassesRecordingAnalyticsData>>(response);
        //}

        //public static List<LiveSessionRecordingStatus> getLiveSessionRecordingStatus(List<int> sessionIds, string dbPointer)
        //{
        //    if (!isDisprzLiveEnabled(dbPointer))
        //    {
        //        return new List<LiveSessionRecordingStatus>();
        //    }
        //    var webClient = getWebClient(dbPointer);
        //    string response = webClient.UploadString(
        //        $"{CustomConfigurationProvider.AppSettings("LiveAPIUrl")}getLiveSessionRecordingStatus", "POST", JsonConvert.SerializeObject(sessionIds));
        //    return JsonConvert.DeserializeObject<List<LiveSessionRecordingStatus>>(response);
        //}

        //public static List<LiveSessionEndTime> getEndTimeForLiveSessions(List<int> sessionIds, string dbPointer)
        //{
        //    if (!isDisprzLiveEnabled(dbPointer))
        //    {
        //        return new List<LiveSessionEndTime>();
        //    }
        //    var webClient = getWebClient(dbPointer);
        //    string response = webClient.UploadString(
        //        $"{CustomConfigurationProvider.AppSettings("LiveAPIUrl")}getEndTimeForLiveSessions", "POST", JsonConvert.SerializeObject(sessionIds));
        //    return JsonConvert.DeserializeObject<List<LiveSessionEndTime>>(response);
        //}


        //public static List<OverallSessionAnalytics> getAllSessionAnalytics(List<int> sessionIds, string dbPointer)
        //{
        //    if (!isDisprzLiveEnabled(dbPointer))
        //    {
        //        return new List<OverallSessionAnalytics>();
        //    }
        //    var webClient = getWebClient(dbPointer);
        //    string response = webClient.UploadString(
        //        $"{CustomConfigurationProvider.AppSettings("LiveAPIUrl")}getAllLiveSessionAnalytics", "POST", JsonConvert.SerializeObject(sessionIds));
        //    return JsonConvert.DeserializeObject<List<OverallSessionAnalytics>>(response);
        //}

        //public static List<LaunchedQuizzes> getLiveSessionLaunchedQuizzes(List<int> sessionIds, string dbPointer)
        //{
        //    if (!isDisprzLiveEnabled(dbPointer))
        //    {
        //        return new List<LaunchedQuizzes>();
        //    }
        //    var webClient = getWebClient(dbPointer);
        //    string response = webClient.UploadString(
        //        $"{CustomConfigurationProvider.AppSettings("LiveAPIUrl")}getLaunchedQuizzesForLiveSessions", "POST", JsonConvert.SerializeObject(sessionIds));
        //    return JsonConvert.DeserializeObject<List<LaunchedQuizzes>>(response);
        //}
        //public static int getNumberOfLivePages(int sessionId, string dbPointer)
        //{
        //    if (!isDisprzLiveEnabled(dbPointer))
        //    {
        //        return 0;
        //    }
        //    var webClient = getWebClient(dbPointer);
        //    string response = webClient.DownloadString(
        //                $"{CustomConfigurationProvider.AppSettings("LiveAPIUrl")}getNumberofPages/{sessionId}"); ;
        //    return (Convert.ToInt32(response));
        //}

        //public static List<GradeBookLiveClassQuizDataObject> getQuizScores(List<int> quizIds, string dbPointer)
        //{
        //    if (!isDisprzLiveEnabled(dbPointer))
        //    {
        //        return new List<GradeBookLiveClassQuizDataObject>();
        //    }
        //    var webClient = getWebClient(dbPointer);
        //    string response = webClient.UploadString(
        //        $"{CustomConfigurationProvider.AppSettings("LiveAPIUrl")}getQuizScores", "POST", JsonConvert.SerializeObject(quizIds));
        //    return JsonConvert.DeserializeObject<List<GradeBookLiveClassQuizDataObject>>(response);
        //}

        //public static List<LiveSessionsStreamAnalytics> getLiveSessionsStreamAnalytics(List<int> sessionIds, string dbPointer)
        //{

        //    if (!isDisprzLiveEnabled(dbPointer))
        //    {
        //        return new List<LiveSessionsStreamAnalytics>();
        //    }
        //    var webClient = getWebClient(dbPointer);
        //    string response = webClient.UploadString(
        //        $"{CustomConfigurationProvider.AppSettings("LiveAPIUrl")}getLiveSessionsStreamAnalytics", "POST", JsonConvert.SerializeObject(sessionIds));
        //    return JsonConvert.DeserializeObject<List<LiveSessionsStreamAnalytics>>(response);
        //}

        //public static SessionFeedback getSessionFeedbacks(int sessionId, string dbPointer)
        //{
        //    if (!isDisprzLiveEnabled(dbPointer))
        //    {
        //        return new SessionFeedback();
        //    }
        //    SessionFeedback feedback = new SessionFeedback();
        //    var webClient = getWebClient(dbPointer);
        //    try
        //    {
        //        string response =
        //            webClient.DownloadString(
        //                $"{CustomConfigurationProvider.AppSettings("LiveAPIUrl")}getLiveSesionSurveyAnalytics/{sessionId}");
        //        feedback = JsonConvert.DeserializeObject<SessionFeedback>(response);
        //    }
        //    catch (WebException ex)
        //    {
        //        Console.WriteLine(ex);
        //    }
        //    return feedback;

        //}
        //public static List<SessionFeedback> getAllSessionFeedbacks(List<int> sessionIds, string dbPointer)
        //{
        //    if (!isDisprzLiveEnabled(dbPointer))
        //    {
        //        return new List<SessionFeedback>();
        //    }
        //    List<SessionFeedback> feedbacks = new List<SessionFeedback>();
        //    var webClient = getWebClient(dbPointer);
        //    try
        //    {
        //        string response =
        //            webClient.UploadString(
        //                $"{CustomConfigurationProvider.AppSettings("LiveAPIUrl")}getAllLiveSesionSurveyAnalytics", JsonConvert.SerializeObject(sessionIds));
        //        feedbacks = JsonConvert.DeserializeObject<List<SessionFeedback>>(response);
        //    }
        //    catch (WebException ex)
        //    {
        //        Console.WriteLine(ex);
        //    }
        //    return feedbacks;

        //}
        //public static LiveSessionWithParticipants updatePresenterandGetUrls(int sessionId, string presenterName,
        //    string presenterDisplayName, string dbPointer)
        //{
        //    if (!isDisprzLiveEnabled(dbPointer))
        //    {
        //        return new LiveSessionWithParticipants();
        //    }
        //    SessionDuplicationRequest sessionDuplicationRequest = new SessionDuplicationRequest
        //    {
        //        sessionId = sessionId,
        //        presenterDisplayName = presenterDisplayName,
        //        presenterUniqueName = presenterName
        //    };
        //    var webClient = getWebClient(dbPointer);
        //    string response = webClient.UploadString(
        //        $"{CustomConfigurationProvider.AppSettings("LiveAPIUrl")}updatePresenterUrls", "POST", JsonConvert.SerializeObject(sessionDuplicationRequest));
        //    LiveSessionWithParticipants session = JsonConvert.DeserializeObject<LiveSessionWithParticipants>(response);
        //    return session;
        //}

        //public static LiveSessionWithParticipants getPresenterUrls(int sessionId, string presenterName,
        //    string presenterDisplayName, string dbPointer)
        //{
        //    if (!isDisprzLiveEnabled(dbPointer))
        //    {
        //        return new LiveSessionWithParticipants();
        //    }
        //    SessionDuplicationRequest sessionDuplicationRequest = new SessionDuplicationRequest
        //    {
        //        sessionId = sessionId,
        //        presenterDisplayName = presenterDisplayName,
        //        presenterUniqueName = presenterName
        //    };
        //    var webClient = getWebClient(dbPointer);
        //    string response = webClient.UploadString(
        //        $"{CustomConfigurationProvider.AppSettings("LiveAPIUrl")}getPresenterUrls", "POST", JsonConvert.SerializeObject(sessionDuplicationRequest));
        //    LiveSessionWithParticipants session = JsonConvert.DeserializeObject<LiveSessionWithParticipants>(response);
        //    return session;
        //}
        //public static List<ParticipantDetail> getParticipantsUrl(int sessionId, string dbPointer)
        //{
        //    if (!isDisprzLiveEnabled(dbPointer))
        //    {
        //        return new List<ParticipantDetail>();
        //    }
        //    List<ParticipantDetail> participants = new List<ParticipantDetail>();
        //    var webClient = getWebClient(dbPointer);
        //    try
        //    {
        //        string response =
        //            webClient.DownloadString(
        //                $"{CustomConfigurationProvider.AppSettings("LiveAPIUrl")}getAllParticipantUrls/{sessionId}");
        //        participants = JsonConvert.DeserializeObject<List<ParticipantDetail>>(response);
        //    }
        //    catch (WebException ex)
        //    {
        //        Console.WriteLine(ex);
        //    }
        //    return participants;
        //}

        //public static SessionParticipationDetail getLearnerAttedanceStatus(SessionParticipationDetail request, string dbPointer)
        //{
        //    if (!isDisprzLiveEnabled(dbPointer))
        //    {
        //        return new SessionParticipationDetail();
        //    }
        //    var webClient = getWebClient(dbPointer);
        //    using (webClient)
        //    {
        //        try
        //        {
        //            string response = webClient.UploadString(
        //                $"{CustomConfigurationProvider.AppSettings("LiveAPIUrl")}getLearnerAttendanceStatus",
        //                JsonConvert.SerializeObject(request));
        //            request = JsonConvert.DeserializeObject<SessionParticipationDetail>(response);
        //        }
        //        catch (WebException e)
        //        {
        //            Console.WriteLine(e);
        //        }

        //    }
        //    return request;
        //}

        //public static SessionParticipationDetail getLiveSessionDuration(SessionParticipationDetail request, string dbPointer)
        //{
        //    if (!isDisprzLiveEnabled(dbPointer))
        //    {
        //        return new SessionParticipationDetail();
        //    }
        //    var webClient = getWebClient(dbPointer);
        //    using (webClient)
        //    {
        //        try
        //        {
        //            string response = webClient.UploadString(
        //                $"{CustomConfigurationProvider.AppSettings("LiveAPIUrl")}getLiveClassDuration",
        //                JsonConvert.SerializeObject(request));
        //            request = JsonConvert.DeserializeObject<SessionParticipationDetail>(response);
        //        }
        //        catch (WebException e)
        //        {
        //            Console.WriteLine(e);
        //        }

        //    }
        //    return request;
        //}

        //public static LiveClassTimings getLiveClassAverageTimings(List<int> sessionIds, string dbPointer)
        //{
        //    if (!isDisprzLiveEnabled(dbPointer))
        //    {
        //        return new LiveClassTimings();
        //    }
        //    var webClient = getWebClient(dbPointer);
        //    string response = webClient.UploadString(
        //        $"{CustomConfigurationProvider.AppSettings("LiveAPIUrl")}getLiveClassAverageTimings", "POST", JsonConvert.SerializeObject(sessionIds));
        //    return JsonConvert.DeserializeObject<LiveClassTimings>(response);
        //}


        #region utils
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
        private static WebClient getWebClient(string dbPointer)
        {
            WebClient webClient = new WebClient
            {
                Headers =
                {
                    ["Content-type"] = "application/json",
                    ["Learntron-Api-Token"] = generateAccessToken(generateAPISecret(dbPointer))
                },
                Encoding = Encoding.UTF8
            };
            return webClient;
        }
        #endregion
    }
}