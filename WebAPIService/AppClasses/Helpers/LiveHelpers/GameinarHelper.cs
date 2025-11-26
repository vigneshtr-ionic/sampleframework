using DisprzCommonLibrary.Models.Enums;
using Newtonsoft.Json;
using System;
using System.Collections.Generic;
using System.Configuration;
using System.Linq;
using System.Net;
using System.Web;
using WebApiService.AppClasses.Enums;
using WebApiService.DbModels;
using WebApiService.DTOs.Common;
using WebApiService.DTOs.Corporate;
using WebApiService.DTOs.LiveAPI;
using WebApiService.Models;

namespace WebApiService.AppClasses.Helpers.LiveHelpers
{
    public static class GameinarHelper
    {
        public static string GenerateSession(LiveClassCreationRequest creationRequest, Skilltron_ClientConnection Db)
        {
            string providerSessionId = "";
            var gameinarApiURL =
                AppHelpers.getExternalConfigUrl(ExternalConfigs.GAMEINARAPIURL, creationRequest.dbPointer);
            using (var webclient = getWebClient(Db))
            {
                webclient.Headers.Add("Content-Type", "application/json");
                string response = webclient.UploadString($"{gameinarApiURL}/sessions", JsonConvert.SerializeObject(new
                {
                    sessionName = creationRequest.className,
                    instructorId = creationRequest.userName,
                    recordingEnabled = creationRequest.canRecord,
                    plannedStartDate = creationRequest.scheduledDate,
                    avEnabled = creationRequest.isAVRequired,
                    plannedEndDate = creationRequest.scheduledDate.AddMinutes(creationRequest.durationinMinutes)
                }));

                if (!string.IsNullOrEmpty(response))
                {
                    var sessionResponse = JsonConvert.DeserializeObject<GameinarCreationResponse>(response);
                    providerSessionId = sessionResponse.sessionId;
                    webclient.Headers.Add("Content-Type", "application/json");
                    webclient.UploadString($"{ gameinarApiURL}/sessions/{providerSessionId}/users", JsonConvert.SerializeObject(new
                    {
                        userType = "instructor",
                        userId = creationRequest.userName,
                        firstName = creationRequest.displayName,
                        lastName = "",
                        profileImage = ""
                    }));
                }
            }
            return providerSessionId;
        }

        public static bool addParticipantstoSession(List<LiveSessionParticipant> participants, string sessionId, Skilltron_ClientConnection Db, string dbPointer)
        {
            var gameinarApiURL =
                AppHelpers.getExternalConfigUrl(ExternalConfigs.GAMEINARAPIURL, dbPointer);
            using (var webClient = getWebClient(Db))
            {
                foreach (var participant in participants)
                {
                    webClient.Headers.Add("Content-Type", "application/json");

                    webClient.UploadString($"{ gameinarApiURL}/sessions/{sessionId}/users", JsonConvert.SerializeObject(new
                    {
                        userType = participant.role,
                        userId = participant.participantUniqueName,
                        firstName = participant.participantDisplayName,
                        lastName = "",
                        profileImage = ""
                    }));
                }
            }

            return true;
        }
        public static LiveSessionWithParticipants getGameinarJoinUrlFromMetaData(string gameinarSessionId, string presenterName, string presenterDisplayName, string mode, Skilltron_ClientConnection Db, string dbPointer)
        {
            var gameinarApiURL =
                AppHelpers.getExternalConfigUrl(ExternalConfigs.GAMEINARAPIURL, dbPointer);
            var response = new LiveSessionWithParticipants();
            using (var webClient = getWebClient(Db))
            {
                if (!string.IsNullOrEmpty(mode))
                {
                    response.prepareUrl = webClient.DownloadString(
                        $"{gameinarApiURL}/sessions/{gameinarSessionId}/users/{presenterName}/token?mode={mode}");
                    response.presentUrl = response.prepareUrl;
                }
                else
                {
                    response.presentUrl = webClient.DownloadString(
                        $"{gameinarApiURL}/sessions/{gameinarSessionId}/users/{presenterName}/token?mode=live");
                }
            }
            return response;
        }
        public static bool updatePresenterandGetUrls(string presenterName, string presenterDisplayName, string sessionId, Skilltron_ClientConnection Db, string dbPointer)
        {
            var gameinarApiURL =
                AppHelpers.getExternalConfigUrl(ExternalConfigs.GAMEINARAPIURL, dbPointer);
            using (var webClient = getWebClient(Db))
            {

                webClient.Headers.Add("Content-Type", "application/json");

                webClient.UploadString($"{gameinarApiURL}/sessions/{sessionId}/instructor", JsonConvert.SerializeObject(new
                {
                    userType = "instructor",
                    userId = presenterName,
                    firstName = presenterDisplayName,
                    lastName = "",
                    profileImage = ""
                }));
            }

            return true;
        }
        public static string addGuestAndGetTokenToGameinarSession(LiveSessionParticipant participant, string gameinarSessionId, Skilltron_ClientConnection db, string dbPointer)
        {
            var gameinarApiURL =
                AppHelpers.getExternalConfigUrl(ExternalConfigs.GAMEINARAPIURL, dbPointer);
            using (var webClient = getWebClient(db))
            {
                webClient.Headers.Add("Content-Type", "application/json");

                webClient.UploadString($"{gameinarApiURL}/sessions/{gameinarSessionId}/users", JsonConvert.SerializeObject(new
                {
                    userType = "participant",
                    userId = participant.participantUniqueName,
                    firstName = participant.participantDisplayName,
                    lastName = "",
                    profileImage = ""
                }));

                return webClient.DownloadString(
                        $"{gameinarApiURL}/sessions/{gameinarSessionId}/users/{participant.participantUniqueName}/token?mode=live");
            }
        }
        private static WebClient getWebClient(Skilltron_ClientConnection Db)
        {
            var webclient = new WebClient();

            var partnerMetaData = (from moocPartners in Db.MOOC_Partners
                                   where moocPartners.Partner_Id == (int)MoocPartners.DISPRZ_LIVE_V2
                                   select moocPartners.Meta_Data).FirstOrDefault();
            if (partnerMetaData != null)
            {
                var providerConfig = JsonConvert.DeserializeObject<LiveProviderConfig>(partnerMetaData);
                webclient.Headers.Add("x-api-key", providerConfig.apiKey);
            }
            return webclient;
        }
    }
}