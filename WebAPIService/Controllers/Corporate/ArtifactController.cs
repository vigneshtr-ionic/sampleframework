using Newtonsoft.Json;
using System;
using System.Collections.Generic;
using System.Configuration;
using System.Linq;
using System.Net;
using System.Net.Http;
using System.Threading.Tasks;
using System.Web.Http;
using WebApiService.AppClasses.Authorization;
using WebApiService.AppClasses.Helpers;
using WebApiService.AppClasses.Observables;
using WebApiService.Controllers.Common;
using WebApiService.DTOs.Common;
using WebApiService.DTOs.Corporate;

namespace WebApiService.Controllers.Corporate
{
    public class ArtifactController : AppApiController
    {
        [HttpPost, Route("api/artifacts/search")]
        public async Task<ArtifactSearchResult> artifactSearchAsync(ArtifactSearchRequest searchRequest)
        {
            searchRequest = ArtifactEntityHelper.getSearchRequestForRestrictedSearch(searchRequest, dbPointer, Db, userId);
            var filterEnrolledResult = new ArtifactSearchResult();
            if (searchRequest != null)
            {
                var result = ArtifactEntityHelper.searchArtifacts(Db, searchRequest, dbPointer, userId);
                filterEnrolledResult = ArtifactEntityHelper.curateArtifacts(result, userId, Db);

                if (result.results.Count > 0)
                {
                    var eventData = new SearchResultEventPayload()
                    {
                        searchTerm = searchRequest.stringParameter,
                        learningItemType = nameof(LearningItemType.ARTIFACT),
                        learningItemIds = result.results.Select(x => x.id).ToList(),
                    };

                    await SearchHelper.PublishSearchResult(eventData, dbPointer, userId);
                }
            }
            return filterEnrolledResult;
        }

        [HttpGet, Route("api/artifacts/{artifactId}")]
        public async Task<Artifact> getArtifactById(string artifactId)
        {
            var artifact = ArtifactEntityHelper.getArtifactById(Db, artifactId);
            artifact.shareLink = ArtifactEntityHelper.getArtifactShareLink(Db, artifactId, artifact.type, artifact.title, AppHelpers.GetDynamicLinkHelper());
            var artifactView = Request.GetQueryString("view");
            var artifactViewSource = Request.GetQueryString("viewSource");
            string categoryName = Request.GetQueryString("categoryName");
            string clientSkillId = Request.GetQueryString("clientSkillId");
            var disprzSkillId = !string.IsNullOrEmpty(Request.GetQueryString("disprzSkillId"))
                                    ? Convert.ToInt32(Request.GetQueryString("disprzSkillId"))
                                    : 0;

            if (!string.IsNullOrEmpty(clientSkillId) && Convert.ToInt32(clientSkillId) > 0)
            {
                artifact.clientSkillId = Convert.ToInt32(clientSkillId);
            }
            else if (disprzSkillId > 0)
            {
                var skillId = (from skills in Db.Skills where skills.Disprz_Skill_Id == disprzSkillId select skills.Skill_ID).FirstOrDefault();
                artifact.clientSkillId = skillId > 0 ? skillId : artifact.clientSkillId;
            }

            //create record in artifact_audience table if not exists for current user
            var audience = Db.Artifact_Audiences.FirstOrDefault(aud => aud.Artifact_Id == artifactId && aud.User_Id == userId);
            var rootSource = new
            {
                viewSource = artifactViewSource,
                category = categoryName
            };

            if (audience == null && artifactView == "true")
            {
                audience = Db.Artifact_Audiences.Create();
                audience.User_Id = userId;
                audience.Artifact_Id = artifactId;
                audience.Associated_Disprz_Skills = artifact.disprzSkillIds != null ? JsonConvert.SerializeObject(artifact.disprzSkillIds) : null;
                audience.Client_Skill_Id = artifact.clientSkillId;
                audience.Enrolled_On = DateTime.UtcNow;
                audience.Updated_On = DateTime.UtcNow;
                audience.Is_Complete = false;
                audience.Percentage_Completion = 0;
                audience.Meta_Data = JsonConvert.SerializeObject(rootSource);
                Db.Artifact_Audiences.Add(audience);
                Db.SaveChanges();

                ArtifactEntityHelper.updateArtifactStats(artifactId, Db);
            }
            if (audience != null && audience.Started_On == null)
            {
                audience.Started_On = DateTime.UtcNow;
                var user = new MinimalisticUser
                {
                    UserId = userId,
                    dbPointer = dbPointer
                };
                var res = Db.Artifacts.FirstOrDefault(a => a.Artifact_Id == artifactId);
                Db.SaveChanges();
                if (res != null)
                {
                    var clientArtifactId = res.Id;
                    await DBModuleEntityHelper.checkAndTriggerJourneyCompletionForUser(user, clientArtifactId, (int)LearningItemType.ARTIFACT);
                }
            }

            if (artifactView == "true" && artifactViewSource == UserEventLoggerViewSource.EMAIL)
            {
                var logData = new ModuleActionLoggerRequest
                {
                    action = UserEventLoggerActionTypes.CLICK,
                    viewSource = UserEventLoggerViewSource.EMAIL,
                    itemType = UserEventLoggerItemType.ARTIFACT,
                    category = string.IsNullOrEmpty(categoryName) ? "" : categoryName,
                    itemId = artifactId
                };
                AppHelpers.LogRecommendationDetails(dbPointer, userId, logData);

                if (audience == null)
                {
                    //Logging enroll action here as user is also getting enrolled.
                    logData.action = UserEventLoggerActionTypes.ENROLL;
                    AppHelpers.LogRecommendationDetails(dbPointer, userId, logData);
                }
            }

            //this will trigger for both first time and repeat view
            if (artifactView == "true")
            {
                artifact.timeSpent = audience.Cumulative_Time_Spent > 0 ? audience.Cumulative_Time_Spent : 0;
                dynamic metaData = JsonConvert.DeserializeObject(audience.Meta_Data ?? "{}");
                artifact.lastPlayedDuration = metaData?.lastPlayedDuration ?? 0;
                //log event
                IOCContainer
                        .getAll<IUserEvents>()
                        .ToList()
                        .ForEach(s => s.onArtifactView(userId, dbPointer, new
                        {
                            artifactId,
                            accessTokenString,
                            meta = new
                            {
                                artifact.type,
                                artifact.source
                            }
                        }));
            }

            return artifact;
        }

        [HttpGet, Route("api/artifacts/{artifactId}/track")]
        public TrackArtifacts trackArtifacts(string artifactId)
        {
            int analyticsId = int.TryParse(Request.GetQueryString("analyticsId"), out analyticsId) ? analyticsId : 0;
            int timeSpent = int.TryParse(Request.GetQueryString("timeSpent"), out timeSpent) ? timeSpent : 0;
            int lastPlayedDuration = Convert.ToInt32(Math.Round(double.TryParse(Request.GetQueryString("lastPlayedDuration"), out var temp) ? temp : 0));
            var trackArtifactAudience = ArtifactEntityHelper.recordArtifactView(artifactId, analyticsId, timeSpent, userId, Db, lastPlayedDuration);
            ArtifactEntityHelper.updateArtifactStats(artifactId, Db);
            return trackArtifactAudience;
        }

        [HttpGet, Route("api/artifacts/{artifactId}/similar")]
        public ArtifactSearchResult getSimilarArtifacts(string artifactId)
        {
            return ArtifactEntityHelper.getSimilarArtifacts(artifactId, userId, Request.GetQueryNameValuePairs(), Db);
        }

        [HttpPost, Route("api/artifacts/addreviews")]
        public async Task<dynamic> addRatingCommentsArtifacts(ArtifactRatingComments artifactRatingComments)
        {
            if (!ModelState.IsValid)
            {
                return BadRequest(ModelState);
            }
            DateTime currentTime = DateTime.UtcNow;
            var artifactAudience = (from learnerArtifactAudience in Db.Artifact_Audiences
                                    where learnerArtifactAudience.Artifact_Id == artifactRatingComments.artifactId
                                    && learnerArtifactAudience.User_Id == userId
                                    select learnerArtifactAudience).FirstOrDefault();

            artifactAudience.Rating = artifactRatingComments.rating;
            artifactAudience.Comments = artifactRatingComments.comments;
            artifactAudience.Reviewed_On = currentTime;
            var isAlreadyComplete = artifactAudience.Is_Complete;
            if (isAlreadyComplete == false)
            {
                artifactAudience.Is_Complete = true;
                artifactAudience.Percentage_Completion = 100;
                artifactAudience.Completed_On = currentTime;
            }
            var userInfo = DBEntityHelper.getUserInfo(userId, Db, dbPointer);
            Db.SaveChanges();

            //Add leaderboard points only when first time rating/comments is applied
            Artifact artifact = null;
            if (isAlreadyComplete == false)
            {
                var sessionUser = Db.Users.First(u => u.User_Id == userId);

                var user = new MinimalisticUser
                {
                    UserId = userId,
                    dbPointer = dbPointer,
                    UserName = sessionUser.User_Name,
                    FirstName = sessionUser.First_Name,
                    LastName = sessionUser.Last_Name,
                    Email = sessionUser.Email
                };

                artifact = ArtifactEntityHelper.getArtifactById(Db, artifactRatingComments.artifactId);
                var clientArtifactId = Db.Artifacts.First(a => a.Artifact_Id == artifactRatingComments.artifactId).Id;
                await DBModuleEntityHelper.checkAndTriggerJourneyCompletionForUser(user, clientArtifactId, (int)LearningItemType.ARTIFACT);
                if (artifact.type == "video")
                {
                    foreach (var s in IOCContainer.getAll<IApplicationEvents>())
                    {
                        await s.onArtifactVideoCompleted(user, clientArtifactId, artifactRatingComments.artifactId);
                    }
                }
                else if (artifact.type == "podcast")
                {
                    foreach (var s in IOCContainer.getAll<IApplicationEvents>())
                    {
                        await s.onArtifactPodcastCompleted(user, clientArtifactId, artifactRatingComments.artifactId);
                    }
                }
                else
                {
                    foreach (var s in IOCContainer.getAll<IApplicationEvents>())
                    {
                        await s.onArtifactArticleCompleted(user, clientArtifactId, artifactRatingComments.artifactId);
                    }
                }

                foreach (var s in IOCContainer.getAll<IUserEvents>())
                {
                    await s.onArtifactComplete(userId, dbPointer, artifact.id, new
                    {

                        accessTokenString,
                        meta = new
                        {
                            artifact.type,
                            artifact.source,
                            Region = ConfigurationManager.AppSettings["DeploymentRegion"]
                        }
                    });
                }
            }

            ArtifactEntityHelper.updateArtifactStats(artifactRatingComments.artifactId, Db, artifact);

            return new ArtifactRatingComments
            {
                userId = userId,
                rating = artifactAudience.Rating,
                comments = artifactAudience.Comments,
                userName = userInfo.UserName,
                userDisplayName = $"{userInfo.FirstName} {userInfo.LastName}",
                profilePic = userInfo.UserImage,
                reviewedOn = artifactAudience.Reviewed_On
            };
        }

        [HttpDelete, Route("api/artifacts/{artifactId}/user-rating/{learnerUserId}")]
        public bool deleteRatingCommentsArtifacts(string artifactId, int learnerUserId)
        {
            if (userId != learnerUserId)
            {
                throw AppHelpers.getHttpException(HttpStatusCode.Unauthorized, "", "Unauthorized action.");
            }
            var artifactAudienceRecord = (from learnerArtifactAudience in Db.Artifact_Audiences
                                          where learnerArtifactAudience.Artifact_Id == artifactId
                                          && learnerArtifactAudience.User_Id == learnerUserId
                                          select learnerArtifactAudience).FirstOrDefault();
            if (artifactAudienceRecord != null)
            {
                artifactAudienceRecord.Comments = null;
                artifactAudienceRecord.Rating = null;
                Db.SaveChanges();
            }
            return true;
        }


        [HttpGet, Route("api/artifacts/getSharableLinkForArtifact")]
        public string getSharableLinkForArtifact()
        {
            string artifactId = Request.GetQueryString("artifactId");
            string artifactType = Request.GetQueryString("artifactType");
            string artifactName = Request.GetQueryString("artifactName");
            string viewSource = Request.GetQueryString("viewSource", "link");

            if (String.IsNullOrEmpty(artifactId))
            {
                throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, "", "artifactId is invalid");
            }
            return ArtifactEntityHelper.getArtifactShareLink(Db, artifactId, artifactType, artifactName, AppHelpers.GetDynamicLinkHelper(), viewSource);
        }

        [HttpGet, Route("api/artifacts/{artifactId}/reviews")]
        public dynamic getRatingCommentsArtifacts(string artifactId)
        {
            int limit = int.TryParse(Request.GetQueryString("limit"), out limit) ? limit : 10;
            int skip = int.TryParse(Request.GetQueryString("skip"), out skip) ? skip : 0;
            int sortBy = int.TryParse(Request.GetQueryString("sortBy"), out sortBy) ? sortBy : 1;
            var totalCount = 0;
            var userIds = new List<int>();
            var artifactAudienceQuery = (from learnerArtifactAudience in Db.Artifact_Audiences
                                         join artifact in Db.Artifacts
                                            on learnerArtifactAudience.Artifact_Id equals artifact.Artifact_Id
                                         join user in Db.Users
                                         on learnerArtifactAudience.User_Id equals user.User_Id
                                         where learnerArtifactAudience.Artifact_Id == artifactId
                                         && learnerArtifactAudience.Rating != null
                                         select new ArtifactRatingComments
                                         {
                                             artifactId = learnerArtifactAudience.Artifact_Id,
                                             userId = learnerArtifactAudience.User_Id,
                                             rating = learnerArtifactAudience.Rating,
                                             comments = learnerArtifactAudience.Comments,
                                             reviewedOn = learnerArtifactAudience.Reviewed_On
                                         });
            totalCount = artifactAudienceQuery.Count(a => a.rating != null && a.rating > 0);
            switch (sortBy)
            {
                case 1:
                    artifactAudienceQuery = artifactAudienceQuery.OrderByDescending(o => o.reviewedOn);
                    break;
                case 2:
                    artifactAudienceQuery = artifactAudienceQuery.OrderByDescending(o => o.rating);
                    break;
                case 3:
                    artifactAudienceQuery = artifactAudienceQuery.OrderBy(o => o.rating);
                    break;
                default:
                    artifactAudienceQuery = artifactAudienceQuery.OrderByDescending(o => o.reviewedOn);
                    break;
            }
            var filteredArtifactAudience = artifactAudienceQuery.Skip(skip).Take(limit);
            var results = filteredArtifactAudience.ToList();
            foreach (var artifactUser in results)
            {
                userIds.Add((int)artifactUser.userId);
            }
            var userList = (from users in Db.Users
                            where userIds.Contains(users.User_Id)
                            select users).ToList();
            foreach (var userInfo in results)
            {
                var user = userList.Where(p => userInfo.userId == p.User_Id).FirstOrDefault();
                userInfo.userName = user.User_Name;
                userInfo.userDisplayName = $"{user.First_Name} {user.Last_Name}";
                userInfo.profilePic = AppHelpers.getIoHelper().getAbsoluteUrl(userList.Where(p => userInfo.userId == p.User_Id).FirstOrDefault().Profile_Pic, false);
            }

            var artifactStats = Db.Artifacts.FirstOrDefault(a => a.Artifact_Id == artifactId);

            return new
            {
                results,
                totalCount,
                averageOfRating = artifactStats != null ? (artifactStats.Rating ?? 0) : 0
            };
        }

        [HttpGet, Route("api/artifacts/inprogress")]
        public ArtifactSearchResult getInprogressArtifacts()
        {
            int limit = int.TryParse(Request.GetQueryString("limit"), out limit) ? limit : 10;
            int skip = int.TryParse(Request.GetQueryString("skip"), out skip) ? skip : 0;

            var sortedArtifacts = (from artifact in Db.Artifacts
                                   join aud in Db.Artifact_Audiences
                                   on artifact.Artifact_Id equals aud.Artifact_Id
                                   where aud.User_Id == userId
                                    && aud.Is_Complete == false
                                   select new
                                   {
                                       artifact.Artifact_Id,
                                       artifact.Rating,
                                       lastAccessedOn = aud.Updated_On
                                   })
                                   .OrderByDescending(a => a.lastAccessedOn)
                                   .Take(100) //restricting to maximum of 100 inprogress artifacts
                                   .ToList();
            var sortedArtifactIds = sortedArtifacts.Select(a => a.Artifact_Id).ToList();
            var artifactRatingMap = sortedArtifacts.ToDictionary(a => a.Artifact_Id);
            var artifacts = new List<Artifact>();
            var additionalFilters = ArtifactEntityHelper.getAdditionalFilters(Db, userId, out bool returnEmptyResults);
            if (!returnEmptyResults)
                artifacts = ArtifactEntityHelper.getRestrictedArtifactsByIds(Db, sortedArtifactIds, additionalFilters);
            artifacts.ForEach(artifact =>
            {
                if (artifactRatingMap.ContainsKey(artifact.id))
                {
                    artifact.rating = Math.Round(artifactRatingMap[artifact.id].Rating ?? -1, 1);
                }
            });

            return new ArtifactSearchResult
            {
                count = artifacts.Count,
                results = artifacts.OrderBy(a => sortedArtifactIds.IndexOf(a.id)).Skip(skip).Take(limit).ToList()
            };
        }

        [HttpGet, Route("api/artifacts/trending")]
        public dynamic getTrendingArtifacts()
        {
            return ArtifactEntityHelper.getTrendingArtifacts(getDBConnectionToUseForHomePageData(), userId, false);
        }

        [HttpGet, Route("api/artifacts/recommended")]
        public ArtifactSearchResult getRecommendations()
        {
            return ArtifactEntityHelper.getRecommendations(getDBConnectionToUseForHomePageData(), userId, dbPointer);
        }

        [HttpGet, Route("api/artifacts/enrolled")]
        public ArtifactEnrolledResult artifactEnrolled(int skillId = 0, int forUserId = 0)
        {
            var userIdToFetchData = userId;
            if (forUserId > 0 && forUserId != userId)
            {
                // Check if user with ID = forUserId, exists
                var userToFetchData = DBEntityHelper.getLoggedInUser(forUserId, Db);
                if (userToFetchData == null)
                {
                    throw AppHelpers.getHttpException(HttpStatusCode.NotFound, "INVALID_USER_ID_INPUT", "Supplied user ID is not valid.");
                }

                // Check for current user's authorization to get data for forUserId
                var accessAllowed = AccessHelper.canUser1AccessUser2Data(userId, forUserId, dbPointer);
                if (!accessAllowed)
                {
                    throw AppHelpers.getHttpException(HttpStatusCode.Unauthorized, "UNAUTHORIZED_ACCESS", "Only a manager or admin can access this user's data.");
                }

                userIdToFetchData = forUserId;
            }

            var enrolledResult = new ArtifactEnrolledResult();

            var disprzSkillId = Db.Skills
                               .Where(skill => skill.Skill_ID == skillId)
                               .Select(skill => skill.Disprz_Skill_Id)
                               .FirstOrDefault();

            var enrolledArtifacts = Db.Artifact_Audiences
                                   .Where(aud => aud.User_Id == userIdToFetchData)
                                   .ToList()
                                   .Where(aud => skillId == 0 ||
                                                (aud.Associated_Disprz_Skills != null && disprzSkillId != null &&
                                                 JsonConvert.DeserializeObject<List<int>>(aud.Associated_Disprz_Skills)
                                                 .Contains((int)disprzSkillId)))
                                   .Select(aud => new EnrolledArtifact
                                   {
                                       id = aud.Artifact_Id,
                                       enrolledOn = aud.Enrolled_On,
                                       isCompleted = aud.Is_Complete,  
                                       completedOn = aud.Completed_On
                                   })
                                   .ToList();

            var GetArtifactAudienceForReclassifiedSkill = ArtifactEntityHelper.GetArtifactAudienceForReclassifiedSkill(Db,userId,skillId);

            enrolledArtifacts = enrolledArtifacts
                    .Concat(GetArtifactAudienceForReclassifiedSkill)
                    .Distinct()
                    .ToList();
            
            var enrolledArtifactIds = enrolledArtifacts.Select(s => s.id).ToList();
            if (enrolledArtifactIds.Count > 0)
            {
                var artifacts = ArtifactEntityHelper.getArtifactsByIds(Db, enrolledArtifactIds);

                enrolledArtifacts = artifacts.Join(
                                                    enrolledArtifacts,
                                                    a => a.id,
                                                    ea => ea.id,
                                                    (a, ea) => new EnrolledArtifact
                                                    {
                                                        id = a.id,
                                                        title = a.title,
                                                        description = a.description,
                                                        imageUrl = a.imageUrl,
                                                        url = a.url,
                                                        sourceUrl = a.sourceUrl,
                                                        videoId = a.videoId,
                                                        content = a.content,
                                                        contentRaw = a.contentRaw,
                                                        skills = a.skills,
                                                        tags = a.tags,
                                                        source = a.source,
                                                        sourceDisplayName = a.sourceDisplayName,
                                                        summary = a.summary,
                                                        type = a.type,
                                                        publishedDate = AppHelpers.getDateInUTCFormatForClient(a.publishedDate),
                                                        isEnrolled = true,
                                                        timeSpent = a.timeSpent,
                                                        highlight = a.highlight,
                                                        rating = a.rating,
                                                        sourceImageUrl = a.sourceImageUrl,
                                                        disprzSkillIds = a.disprzSkillIds,
                                                        clientSkillId = a.clientSkillId,
                                                        shareLink = a.shareLink,
                                                        duration = a.duration,
                                                        estimatedDurationInSecs = a.estimatedDurationInSecs,
                                                        contentLength = a.contentLength,
                                                        playerUrl = a.playerUrl,
                                                        skillName = a.skillName,
                                                        enrolledOn = AppHelpers.getDateInUTCFormatForClient(ea.enrolledOn),
                                                        isCompleted = ea.isCompleted,
                                                        completedOn = AppHelpers.getDateInUTCFormatForClient(ea.completedOn)
                                                    }).ToList();

                enrolledResult = new ArtifactEnrolledResult
                {
                    count = enrolledArtifacts.Count,
                    results = enrolledArtifacts.OrderBy(a => a.id).ToList()
                };

            }
            return enrolledResult;
        }
    }
}