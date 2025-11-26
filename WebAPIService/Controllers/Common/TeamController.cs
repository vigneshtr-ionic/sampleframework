using Dapper;
using DisprzCommonLibrary.Dapper.Interface;
using DisprzCommonLibrary.Extensions;
using DisprzCommonLibrary.Models.Enums;
using DisprzLibrary.NetFramework.CustomConfigurationProvider;
using Microsoft.Ajax.Utilities;
using Newtonsoft.Json;
using Newtonsoft.Json.Serialization;
using System;
using System.Collections.Generic;
using System.Data;
using System.Data.SqlClient;
using System.Drawing;
using System.Linq;
using System.Net;
using System.Net.Http;
using System.Threading.Tasks;
using System.Web.Http;
using System.Web.Http.Description;
using WebApiService.App_Start;
using WebApiService.AppClasses;
using WebApiService.AppClasses.Authorization;
using WebApiService.AppClasses.Authorization.Teams;
using WebApiService.AppClasses.Enums;
using WebApiService.AppClasses.Extensions;
using WebApiService.AppClasses.Helpers;
using WebApiService.DbModels;
using WebApiService.DTOs.Chats;
using WebApiService.DTOs.Common;
using WebApiService.DTOs.Corporate;
using WebApiService.DTOs.Notification;
using WebApiService.DTOs.Teams;
using WebApiService.Models;
using WebApiService.SQLFiles;
using WebApiService.Utils;

namespace WebApiService.Controllers.Common
{
    [ApiExplorerSettings(IgnoreApi = true)]
    public class TeamController : AppApiController
    {
        readonly IDapperHelper _dapperHelper;
        readonly ISqlFileHelper _sqlFileHelper;
        public TeamController(IDapperHelper dapperHelper, ISqlFileHelper sqlFileHelper)
        {
            _dapperHelper = dapperHelper;
            _sqlFileHelper = sqlFileHelper;
        }
        [HttpGet, Route("api/team/getChatClientConfig")]
        public ChatClientConfig getChatClientConfig()
        {
            return new ChatClientConfig
            {
                serverUrl = CustomConfigurationProvider.AppSettings("ChatSocketServerUrl"),
                teamIds = (from dbTeams in Db.Team_Members
                           where dbTeams.Member_Id == userId && dbTeams.Member_Status == (int)TeamMemberStatusEnum.ENROLLED
                           select dbTeams.Team_Id).ToList()
            };
        }

        [HttpGet, Route("api/team/getFireBaseToken")]
        public IHttpActionResult getFireBaseToken()
        {
            //IHttpActionResult result;
            //try
            //{
            //    var userInfo = DBEntityHelper.getLoggedInUser(userId, Db);

            //    var postdata = new { dbPointer = dbPointer, userName = userInfo.UserName };

            //    using (var client = new HttpClient())
            //    {
            //        client.BaseAddress = new Uri(CustomConfigurationProvider.AppSettings("firebaseAPIUrl").ToString());

            //        var response = client.PostAsJsonAsync("firebase/generateToken", postdata).Result;

            //        result = ResponseMessage(response);
            //    }
            //}
            //catch (Exception e)
            //{
            //    HttpResponseMessage message = new HttpResponseMessage(HttpStatusCode.NotImplemented)
            //    {
            //        Content = new StringContent(JsonConvert.SerializeObject(new { error = $"an error occurred while processing your request" }))
            //    };
            //    result = ResponseMessage(message);
            //}

            return Ok(new { token = "token" });
        }

        [IsTeamsEnabledForClient]
        [HttpPost, Route("api/team/addTeam")]
        public int addTeam(TeamEntity toSave)
        {
            DateTime now = DateTime.UtcNow;
            var newTeam = Db.Teams.Create();
            newTeam.Team_Name = toSave.teamName;
            newTeam.Team_Type = toSave.teamType;
            newTeam.Team_Description = toSave.teamDescription;
            newTeam.Team_Metadata = toSave.teamMetaData;
            newTeam.Updated_On = now;
            newTeam.Created_On = now;
            newTeam.Created_By = userId;
            newTeam.Is_Disabled = false;

            string imageFileName = Guid.NewGuid().ToString();
            toSave.teamImageUrl = AppHelpers.saveDataUriToFile(toSave.teamImageUrl, "TeamPoster", new Size(0, 0),
                $"{imageFileName}.png");
            newTeam.Team_Image_URL = toSave.teamImageUrl;

            Db.Teams.Add(newTeam);
            Db.SaveChanges();

            TeamMetaData teamMetaData = JsonConvert.DeserializeObject<TeamMetaData>(toSave.teamMetaData);
            if(!teamMetaData.applicableForContentAssignment)
            {
                var newMember = Db.Team_Members.Create();
                newMember.Team_Id = newTeam.Team_Id;
                newMember.Member_Id = userId;
                newMember.Member_Role = 0;
                newMember.Member_Status = 2; // Default for "Accepted"
                newMember.Updated_On = now;
                Db.Team_Members.Add(newMember);
                Db.SaveChanges();
            }

            return newTeam.Team_Id;
        }

        [IsTeamsEnabledForClient]
        [HttpDelete, Route("api/team/removeTeamMembers")]
        public async Task<bool> removeTeamMembers(UnMapTeamMembers teamMembers)
        {

            var toRemoveTeamMembers = (from member in Db.Team_Members
                                      where member.Team_Id == teamMembers.teamId && teamMembers.teamMemberIds.Contains(member.Member_Id) && member.Member_Role != (int)TeamMemberRoleEnum.OWNER
                                      select member).ToList();

            var notificationTypes = new List<int>
            {
                (int)NotificationEventTypes.INVITED_TO_TEAM,
                (int)NotificationEventTypes.REQUESTED_TO_JOIN_TEAM,
                (int)NotificationEventTypes.MEMBER_ACCEPTED_TO_TEAM,
                (int)NotificationEventTypes.MEMBER_REJECTED_TO_TEAM
            };

            TaskWithContext.Run(() =>
            {
                foreach (var teamMember in toRemoveTeamMembers)
                {
                    NotificationService.RemoveNotification(dbPointer, teamMember.Team_Id, teamMembers.teamId, notificationTypes, accessTokenString);
                }
            });

            List<int> teamMemberIds = toRemoveTeamMembers.Select(member=>member.Member_Id).ToList();

            if (teamMemberIds.Any())
            {
                await _sqlFileHelper.ExecuteQuery(_sqlFileHelper.GetSqlFile()(SQLFileConstants.RemoveTeamMembers), queries =>
                {
                    return _dapperHelper.ExecuteAsync(queries, new { memberIds = JsonConvert.SerializeObject(teamMemberIds) , teamId = teamMembers.teamId }, dbPointer);
                });
            }
            return true;
        }

        [IsTeamsEnabledForClient]
        [HttpGet, Route("api/team/removeTeamMember/{teamId}/{toRemoveTeamId}")]
        public async Task<bool> removeTeamMember(int teamId, int toRemoveTeamId)
        {
            if (userId != toRemoveTeamId && !AccessHelper.isUserTeamOwner(teamId) && !AccessHelper.isTeamApplicableForContentAssignment(teamId))
            {
                throw AppHelpers.getHttpException(HttpStatusCode.Unauthorized, "", "User is not the owner for this team.");
            }
            var toRemoveTeamMember = (from member in Db.Team_Members
                                      where member.Team_Id == teamId && member.Member_Id == toRemoveTeamId && member.Member_Role != (int)TeamMemberRoleEnum.OWNER
                                      select member).FirstOrDefault();

            var notificationTypes = new List<int>
            {
                (int)NotificationEventTypes.INVITED_TO_TEAM,
                (int)NotificationEventTypes.REQUESTED_TO_JOIN_TEAM,
                (int)NotificationEventTypes.MEMBER_ACCEPTED_TO_TEAM,
                (int)NotificationEventTypes.MEMBER_REJECTED_TO_TEAM
            };

            await NotificationService.RemoveNotification(dbPointer, toRemoveTeamId, teamId, notificationTypes, accessTokenString);

            if (toRemoveTeamMember != null)
            {
                Db.Team_Members.Remove(toRemoveTeamMember);
            }
            Db.SaveChanges();

            return true;
        }

        [IsTeamsEnabledForClient]
        [HttpPost, Route("api/team/importUserForTeam")]
        public async Task<HttpResponseMessage> importUserForTeam(int teamId)
        {
            if (!Request.Content.IsMimeMultipartContent())
                throw AppHelpers.getHttpException(HttpStatusCode.UnsupportedMediaType, "", "");
            var provider = new MultipartMemoryStreamProvider();
            await Request.Content.ReadAsMultipartAsync(provider);
            var file = provider.Contents[0]; // Taking the first file
            string fileName = file.Headers.ContentDisposition.FileName.Trim('\"');
            var buffer = await file.ReadAsStreamAsync();
            var invitableUsers = new List<UserWithMetaData>();
            var uploadedUsersCount = 0;
            if (buffer == null)
            {
                return Request.CreateErrorResponse(HttpStatusCode.OK, JsonConvert.SerializeObject(invitableUsers));
                // The file might be corrupt or empty so return empty users list
            }
            AppHelpers.validateMultiExtension(fileName);
            string[] fileDetails = fileName.Split('.');
            var fileType = fileDetails.Last().ToLower();
            if (!AppHelpers.validWithSignature(fileType, buffer, Db, FileUploadTypes.Import))
            {
                throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, "", "Malicious file found");
            }
            var dataset = AppHelpers.readExcel(buffer);
            if (dataset.Tables.Count == 0 || dataset.Tables[0].Rows.Count == 0)
            {
                return Request.CreateErrorResponse(HttpStatusCode.OK, JsonConvert.SerializeObject(invitableUsers));
                // The file might be corrupt or empty so return empty users list
            }
            try
            {
                var userObjectsInExcel = new List<UserInfo>();
                foreach (DataRow dr in dataset.Tables[0].Rows)
                {
                    string userName = dr["User ID"].ToString().TrimStart().TrimEnd().ToLower();
                    string email = dr["User Email"].ToString().TrimStart().TrimEnd().ToLower();
                    var userInfo = new UserInfo
                    {
                        //If UserName is available, then emailId will be ignored and the users matching the UserName will be retrived.
                        //If UserName is not available, then the users matching the emailId will be retrived.
                        UserName = userName,
                        Email = (string.IsNullOrEmpty(userName)) ? email : ""
                    };
                    userObjectsInExcel.Add(userInfo);
                }
                uploadedUsersCount = userObjectsInExcel.Count;

                List<UserInformation> userdetails = DBEntityHelper.getUserInfoFromDetails(dbPointer, userObjectsInExcel.Select(u => u.UserName).ToList(), userObjectsInExcel.Select(u => u.Email).ToList());

                var users = new List<Users>();
                using (var sqlConnection = new SqlConnection(Db.Database.Connection.ConnectionString))
                {
                    DynamicParameters queryParameters = new DynamicParameters();
                    queryParameters.Add("@userIds", string.Join(",", userdetails.Select(u => u.userId)));
                    queryParameters.Add("@adminUserId", userId);
                    queryParameters.Add("@moduleId", 0);
                    queryParameters.Add("@batchId", 0);
                    queryParameters.Add("@filterModuleUsers", false);
                    queryParameters.Add("@forAllUsers", false);
                    queryParameters.Add("@excludeAdminUsers", true);
                    users = sqlConnection.Query<Users>("GetUserDetailsForImport @userIds,@adminUserId,@moduleId,@filterModuleUsers,@forAllUsers,@batchId,@excludeAdminUsers", queryParameters, commandTimeout: 600).DistinctBy(a => a.User_Id).ToList();
                }
                if (users != null && users.Count > 0 && DBEntityHelper.isUserNameEncoded(dbPointer))
                {
                    users.Decode(obj => obj.User_Name);
                }

                var existingUserIds = users.Select(a => a.User_Id).ToList();

                var existingMembers = (from member in Db.Team_Members
                                       where member.Team_Id == teamId
                                       select member).ToList();

                var existingMemberIds = existingMembers.Select(a => a.Member_Id).ToList();

                foreach (var userId in existingUserIds)
                {
                    var existingRecord = invitableUsers.Any(a => a.UserId == userId);
                    if (existingRecord)
                    {
                        continue;
                    }

                    var userRecord = users.Find(x => (x.User_Id) == userId);
                    var userInfo = new UserWithMetaData
                    {
                        UserName = userRecord.User_Name,
                        UserId = userRecord.User_Id,
                        FirstName = userRecord.First_Name,
                        LastName = userRecord.Last_Name,
                        Email = userRecord.Email,
                        userFullName = userRecord.Display_Name,
                        userProfileLinks = userRecord.User_Profile_Links
                    };
                    if (!existingMemberIds.Contains(userId))
                    {
                        userInfo.userStatus = 6;
                    }
                    else
                    {
                        var currentUserMemberStatus = existingMembers.Where(a => a.Member_Id == userId).Select(a => a.Member_Status).FirstOrDefault();
                        userInfo.userStatus = currentUserMemberStatus;

                    }
                    invitableUsers.Add(userInfo);
                }

            }
            catch (Exception ex)
            {
                return Request.CreateErrorResponse(HttpStatusCode.InternalServerError, JsonConvert.SerializeObject(ex));
            }
            var ioHelper = AppHelpers.getIoHelper();
            invitableUsers.ForEach(u => u.ProfilePic = ioHelper.getAbsoluteUrl(u.ProfilePic, false));
            foreach (var learner in invitableUsers)
            {
                var profileDocumentLink = "";
                if (!string.IsNullOrEmpty(learner.userProfileLinks))
                {
                    var userProfileLink = new UserProfileUrlInfo(learner.userProfileLinks);
                    profileDocumentLink = userProfileLink.profileDocumentLink.consumableUrl;
                }
                learner.consumableProfileLink = profileDocumentLink;
            }
            var response = new
            {
                invitableUsers,
                uploadedUsersCount
            };
            return Request.CreateResponse(HttpStatusCode.OK,
                JsonConvert.SerializeObject(response, new JsonSerializerSettings
                {
                    ContractResolver = new CamelCasePropertyNamesContractResolver()
                }));
        }

        [IsTeamsEnabledForThisUser]
        [HttpPost, Route("api/team/addTeamMembersAsynch")]
        public List<int> addTeamMembersAsynch(List<TeamMember> toSaveTeamMembers)
        {
            var toSaveMemberIds = toSaveTeamMembers.Select(member => member.memberId).ToList();
            var isTeamOwner = AccessHelper.isUserTeamOwner(toSaveTeamMembers[0].teamId);
            TaskWithContext.Run(() =>
            {
                using (var clientDb = new Skilltron_ClientConnection(dbPointer))
                {
                    addMembersToTeam(toSaveTeamMembers, clientDb, isTeamOwner);
                }
            });

            return toSaveMemberIds;
        }

        [IsTeamsEnabledForClient]
        [HttpPost, Route("api/team/addTeamMembers")]              // this api can be removed, when mobile app stop using this api
        public List<int> addTeamMembers(List<TeamMember> toSaveTeamMembers)
        {
            var isTeamOwner = AccessHelper.isUserTeamOwner(toSaveTeamMembers[0].teamId);
            return addMembersToTeam(toSaveTeamMembers, Db, isTeamOwner);
        }

        public List<int> addMembersToTeam(List<TeamMember> toSaveTeamMembers, Skilltron_ClientConnection Db, Boolean isTeamOwner)
        {
            if (toSaveTeamMembers.Count == 0)
            {
                return new List<int>();
            }

            foreach (var inviteRequest in toSaveTeamMembers)
            {
                //If the request is for inviting someone, this can be done by team owner only
                if (inviteRequest.memberStatus == (int)TeamMemberStatusEnum.INVITED && !isTeamOwner)
                {
                    throw AppHelpers.getHttpException(HttpStatusCode.Unauthorized, "", "User is not the owner for this team.");
                }
                //if  the request is to join a team, user can request for himself and not for others. In this case there will be only one request
                if (inviteRequest.memberStatus == (int)TeamMemberStatusEnum.REQUESTED && userId != inviteRequest.memberId)
                {
                    throw AppHelpers.getHttpException(HttpStatusCode.Unauthorized, "", "User is not the owner for this team.");
                }
            }

            DateTime now = DateTime.UtcNow;
            List<Team_Members> memberCollection = new List<Team_Members>();
            var teamId = toSaveTeamMembers[0].teamId;

            var existingMembers = (from member in Db.Team_Members
                                   where member.Team_Id == teamId
                                   select member).ToList();

            var teamRecord = (from team in Db.Teams
                              join user in Db.Users on team.Created_By equals user.User_Id
                              where team.Team_Id == teamId
                              select new
                              {
                                  team,
                                  user.User_Status,
                                  teamOwnerName = user.Display_Name
                              }).FirstOrDefault();

            var existingMemberIds = existingMembers.Select(a => a.Member_Id).ToList();
            var currUser = DBEntityHelper.getLoggedInUser(userId, Db);
            foreach (var saveTeamMember in toSaveTeamMembers)
            {
                if (!existingMemberIds.Contains(saveTeamMember.memberId))
                {
                    var newMember = Db.Team_Members.Create();
                    newMember.Team_Id = saveTeamMember.teamId;
                    newMember.Member_Id = saveTeamMember.memberId;
                    newMember.Member_Role = saveTeamMember.memberRole;
                    newMember.Member_Status = saveTeamMember.memberStatus;
                    newMember.Updated_On = now;
                    memberCollection.Add(newMember);
                }
                else
                {
                    var toUpdate = existingMembers.Where(m => m.Member_Id == saveTeamMember.memberId).FirstOrDefault();
                    toUpdate.Member_Status = saveTeamMember.memberStatus;
                    toUpdate.Updated_On = now;
                }
            }

            if (toSaveTeamMembers.Count == 1 && toSaveTeamMembers[0].memberId == userId && teamRecord.User_Status == (int)UserStatus.ACTIVE) // For in-active team owner notification should not be triggered
            {
                // requesting user to join 

                var teamEventData = new TeamRequestToJoinEventData
                {
                    teamId = teamRecord.team.Team_Id,
                    teamName = teamRecord.team.Team_Name,
                    memberName = currUser.FirstName + " " + currUser.LastName
                };
                teamEventData.PrepareAndInsertNotifications<TeamRequestToJoinEventData>(new List<int> { teamRecord.team.Created_By }, teamRecord.team.Team_Id, dbPointer, accessTokenString);

            }
            else if (toSaveTeamMembers[0].memberStatus != (int)TeamMemberStatusEnum.ENROLLED)
            {
                var teamEventData = new TeamInviteEventData
                {
                    teamId = teamRecord.team.Team_Id,
                    teamName = teamRecord.team.Team_Name,
                    teamOwner = teamRecord.teamOwnerName
                };

                teamEventData.PrepareAndInsertNotifications<TeamInviteEventData>(memberCollection.Select(a => a.Member_Id).ToList(), teamRecord.team.Team_Id, dbPointer, accessTokenString);

            }


            Db.Team_Members.AddRange(memberCollection);
            Db.SaveChanges();

            var members = (from member in Db.Team_Members
                           where member.Team_Id == teamId
                           select member.Member_Id).ToList();
            return members;
        }

        [IsTeamsEnabledForClient]
        [HttpGet, Route("api/team/getMyTeams")]
        public async Task<LearningTeamData> getMyTeams()
        {
            LearningTeamData toReturn = new LearningTeamData();
            
            List<TeamWithUserDetails> teamCollection = await DBEntityHelper.getTeamsWithUserDetails(Db);

            var count = teamCollection.DistinctBy(item => item.teamId).Count();

            List<UserTeamEntity> myTeams = (from teamInfo in teamCollection
                                            where teamInfo.teamCreatedBy == userId || (teamInfo.memberId == userId && (teamInfo.memberStatus != (int)TeamMemberStatusEnum.REJECTED && !teamInfo.isDisabled))
                                            group teamInfo by new { teamInfo.teamId, teamInfo.teamType, teamInfo.teamName, teamInfo.teamDescription, teamInfo.teamImageUrl, teamInfo.teamCreatedBy, teamInfo.isDisabled } into grp
                                            select new UserTeamEntity
                                            {
                                                teamId = grp.Key.teamId,
                                                teamType = grp.Key.teamType,
                                                teamName = grp.Key.teamName,
                                                teamDescription = grp.Key.teamDescription,
                                                teamImageUrl = grp.Key.teamImageUrl,
                                                teamCreatedBy = grp.Key.teamCreatedBy,
                                                isDisabled = grp.Key.isDisabled,
                                                memberStatus = teamCollection.Where(obj => obj.teamId == grp.Key.teamId && (obj.memberId == userId)).Select(s => s.memberStatus).FirstOrDefault(),
                                                memberCollection = teamCollection.Where(obj => obj.teamId == grp.Key.teamId && obj.memberStatus == (int)TeamMemberStatusEnum.ENROLLED)
                                                .Select(s => new TeamMember
                                                {
                                                    memberId = s.memberId,
                                                    memberRole = s.memberRole,
                                                    ProfilePic = s.profilePic,
                                                    memberStatus = s.memberStatus,
                                                    userFullName = s.displayName
                                                }).ToList(),
                                                requestedMemberCollection = teamCollection.Where(obj => obj.teamId == grp.Key.teamId && grp.Key.teamCreatedBy == userId && obj.memberStatus == (int)TeamMemberStatusEnum.REQUESTED)
                                                .Select(s => new TeamMember
                                                {
                                                    memberId = s.memberId,
                                                    memberRole = s.memberRole,
                                                    ProfilePic = s.profilePic,
                                                    memberStatus = s.memberStatus,
                                                    userFullName = s.displayName
                                                }).ToList()
                                            }).ToList();

            var ioHelper = AppHelpers.getIoHelper();
            myTeams.ForEach(team =>
            {
                team.teamImageUrl = ioHelper.getAbsoluteUrl(team.teamImageUrl, false);
                team.memberCollection.ForEach(member =>
                {
                    member.ProfilePic = AppHelpers.getIoHelper().getAbsoluteUrl(member.ProfilePic, false);
                });
            });



            List<int> myTeamIds = myTeams.Select(s => s.teamId).ToList();

            List<TeamEntity> recommendTeams = (from teamInfo in teamCollection
                                               where !myTeamIds.Contains(teamInfo.teamId) && !teamInfo.isDisabled && teamInfo.teamType == 1
                                               group teamInfo by new { teamInfo.teamId, teamInfo.teamType, teamInfo.teamName, teamInfo.teamDescription, teamInfo.teamImageUrl, teamInfo.teamCreatedBy, teamInfo.isDisabled } into grp
                                               select new TeamEntity
                                               {
                                                   teamId = grp.Key.teamId,
                                                   teamType = grp.Key.teamType,
                                                   teamName = grp.Key.teamName,
                                                   teamDescription = grp.Key.teamDescription,
                                                   teamImageUrl = grp.Key.teamImageUrl,
                                                   teamCreatedBy = grp.Key.teamCreatedBy,
                                                   isDisabled = grp.Key.isDisabled,
                                                   memberCollection = grp.Select(s => new TeamMember
                                                   {
                                                       memberId = s.memberId,
                                                       memberRole = s.memberRole,
                                                       memberStatus = s.memberStatus,
                                                       ProfilePic = s.profilePic,
                                                       userFullName = s.displayName
                                                   }).ToList()
                                               }).ToList();

            recommendTeams.ForEach(team =>
            {
                team.teamImageUrl = ioHelper.getAbsoluteUrl(team.teamImageUrl, false);
                team.memberCollection.ForEach(member =>
                {
                    member.ProfilePic = AppHelpers.getIoHelper().getAbsoluteUrl(member.ProfilePic, false);
                });
            });

            toReturn.myTeams = myTeams;
            toReturn.recommendedTeams = recommendTeams;

            return toReturn;
        }

        [IsTeamsEnabledForClient]
        [HttpGet, Route("api/team/getMyTeamNames")]
        public List<TeamEntity> getMyTeamNames()
        {
            var ioHelper = AppHelpers.getIoHelper();
            var myTeams = (from teamInfo in Db.Team_Members
                           where ((teamInfo.Teams.Created_By == userId || (teamInfo.Member_Id == userId && teamInfo.Member_Status == (int)TeamMemberStatusEnum.ENROLLED)) && !teamInfo.Teams.Is_Disabled)
                           select new TeamEntity
                           {
                               teamId = teamInfo.Teams.Team_Id,
                               teamType = teamInfo.Teams.Team_Type,
                               teamName = teamInfo.Teams.Team_Name,
                               teamDescription = teamInfo.Teams.Team_Description,
                               teamImageUrl = teamInfo.Teams.Team_Image_URL,
                               teamCreatedBy = teamInfo.Teams.Created_By
                           }).AsEnumerable().DistinctBy(s => s.teamId).ToList();
            myTeams.ForEach(team =>
            {
                team.teamImageUrl = ioHelper.getAbsoluteUrl(team.teamImageUrl, false);
            });
            return myTeams;
        }

        [IsTeamsEnabledForClient]
        [HttpGet, Route("api/teams")]
        public dynamic getTeamsDetail([FromUri] List<int> teamMembershipStatus)
        {
            CommonResultSetParameters parameters = getCommonResultSetParameters();
            int offset = parameters.offset;
            int limit = parameters.limit;
            string searchText = parameters.searchText;
            bool fetchContentAssignmentTeams = bool.TryParse(Request.GetQueryString("fetchContentAssignmentTeams"), out fetchContentAssignmentTeams) ? fetchContentAssignmentTeams : false;
            string storedProcedureName = @"GetTeamsForUser";

            List<TeamDetails> teamDetails = new List<TeamDetails>();
            int teamCount = 0;
            int myTeamCount = 0;
            int otherTeamCount = 0;
            int pendingForMyApprovalCount = 0;

            using (var sqlConnection = new SqlConnection(Db.Database.Connection.ConnectionString))
            {
                DynamicParameters queryParameters = new DynamicParameters();
                queryParameters.Add("@userId", userId);
                queryParameters.Add("@offset", offset);
                queryParameters.Add("@fetchCount", limit);
                queryParameters.Add("@searchText", searchText);
                queryParameters.Add("@teamStatus", JsonConvert.SerializeObject(teamMembershipStatus));
                queryParameters.Add("@fetchContentAssignmentTeams", fetchContentAssignmentTeams);

                var result = sqlConnection.QueryMultiple(storedProcedureName,queryParameters, commandType: CommandType.StoredProcedure);
                teamCount = result.ReadSingle<int>();
                myTeamCount = result.ReadSingle<int>();
                otherTeamCount = result.ReadSingle<int>();
                pendingForMyApprovalCount = result.ReadSingle<int>();
                teamDetails = result.Read<TeamDetails>().ToList();
            }

            teamDetails.ForEach(team =>
            {
                team.teamImageUrl = AppHelpers.getIoHelper().getAbsoluteUrl(team.teamImageUrl, false);

                TeamMemberDetails teamMemberDetails = GetCurrentUserDetail(team.teamId, userId);
                if (teamMemberDetails != null)
                {
                    team.memberDetails.Add(teamMemberDetails);
                }
            });

            return new
            {
                TotalTeamCount = teamCount,
                MyTeamCount = myTeamCount,
                OtherTeamCount = otherTeamCount,
                PendingForMyApprovalCount = pendingForMyApprovalCount,
                Teams = teamDetails
            };
        }

        [IsTeamsEnabledForClient]
        [HttpGet, Route("api/teams/{teamid}")]
        public async Task<dynamic> getTeamsDetailByTeamId(int teamId)
        {
            TeamDetails teamDetail = await DBEntityHelper.getTeamDetailById(Db,teamId,userId);

            if (teamDetail == null)
            {
                throw AppHelpers.getHttpException(HttpStatusCode.NotFound, "TEAM_ID_INVALID", "Team Id is invalid.");
            }

            TeamMemberDetails teamMemberDetails = GetCurrentUserDetail(teamDetail.teamId, userId);
            if (teamMemberDetails != null)
            {
                teamDetail.memberDetails.Add(teamMemberDetails);
            }

            teamDetail.teamImageUrl = AppHelpers.getIoHelper().getAbsoluteUrl(teamDetail.teamImageUrl, false);

            return teamDetail;
        }

        private TeamMemberDetails GetCurrentUserDetail(int teamId, int userId)
        {
            TeamMemberDetails teamMemberDetails;

            teamMemberDetails = _sqlFileHelper.ExecuteQuery(_sqlFileHelper.GetSqlFile()(SQLFileConstants.GetTeamMemberDetails), queries =>
            {
                return _dapperHelper.Query<TeamMemberDetails>(queries, new { teamId, memberId = userId }, dbPointer);
            });

            if (teamMemberDetails != null)
            {
                teamMemberDetails.ProfilePic = AppHelpers.getIoHelper().getAbsoluteUrl(teamMemberDetails.ProfilePic, false);
            }

            return teamMemberDetails;
        }

        [IsTeamsEnabledForClient]
        [HttpGet, Route("api/team/teamMembers/{teamId}")]
        public async Task <List<int>> getTeamMemberIds(int teamId)
        {

            DynamicParameters queryParameters = new DynamicParameters();
            queryParameters.Add("@teamId", teamId);
            using (var sqlConnection = new SqlConnection(Db.Database.Connection.ConnectionString))
            {
                var query = @"SELECT 
                                M.Member_Id userId
                              FROM Team_Members M 
                              WHERE M.Team_Id = @teamId ";
                var teamMemberIds = await sqlConnection.QueryAsync<int>(query, queryParameters);

                return teamMemberIds.ToList();
            }
        }

        [IsTeamsEnabledForClient]
        [HttpGet, Route("api/teams/{teamid}/members")]
        public async Task<dynamic> getTeamMembersDetailByTeamId(int teamId)
        {
            CommonResultSetParameters parameters = getCommonResultSetParameters();
            int offset = parameters.offset;
            int limit = parameters.limit;
            string searchText = parameters.searchText;
            string orderBy = Request.GetQueryString("orderBy");
            string orderByType = Request.GetQueryString("orderByType");
            int memberStatus = int.TryParse(Request.GetQueryString("memberStatus"), out memberStatus) ? memberStatus : 0;
            string storedProcedureName = "GetTeamDetails";
            int teamMemberCount;
            List<Dictionary<string,object>> teamMembersDetail = new List<Dictionary<string, object>>();

            var isUserNameEncoded = DBEntityHelper.isUserNameEncoded(dbPointer);

            using (var sqlConnection = new SqlConnection(Db.Database.Connection.ConnectionString))
            {
                DynamicParameters queryParameters = new DynamicParameters();
                queryParameters.Add("@userId", userId);
                queryParameters.Add("@teamId", teamId);
                queryParameters.Add("@offset", offset);
                queryParameters.Add("@searchText", !string.IsNullOrEmpty(searchText) ? searchText : null, dbType: DbType.String, size: 150);
                queryParameters.Add("@orderBy", !string.IsNullOrEmpty(orderBy) ? (object)orderBy : null);
                queryParameters.Add("@orderByType", !string.IsNullOrEmpty(orderByType) ? (object)orderByType : null);
                queryParameters.Add("@limit", limit);
                queryParameters.Add("@memberStatus", memberStatus);

                if (true == DBEntityHelper.isColumnEncryptionEnabled(Db))
                {
                    if (isUserNameEncoded && !string.IsNullOrEmpty(searchText))
                    {
                        searchText = EncodingHelper.Encode(searchText.ToLower());
                    }
                    queryParameters.Add("@searchTextEncrypted", !string.IsNullOrEmpty(searchText) ? searchText : null, dbType: DbType.String,direction: ParameterDirection.Input , size: 150);
                }

                var teamCount = _sqlFileHelper.ExecuteQuery(_sqlFileHelper.GetSqlFile()(SQLFileConstants.IsTeamExists), queries =>
                {
                    return _dapperHelper.Query<int>(queries, new { teamId }, dbPointer);
                });

                if (teamCount == 0)
                {
                    throw AppHelpers.getHttpException(HttpStatusCode.NotFound, "TEAM_ID_INVALID", "Team Id is invalid.");
                }

                var result = await  sqlConnection.QueryMultipleAsync(storedProcedureName, queryParameters, commandType: CommandType.StoredProcedure);
                teamMemberCount = result.ReadSingle<int>();
                teamMembersDetail = result.Read().Select(x => (Dictionary<string, object>)AppHelpers.ToDictionaryObj(x)).ToList();
            }
            if (isUserNameEncoded)
            {
                AppHelpers.DecodeEncryptedColumns<object>(teamMembersDetail, new List<string> { "userName" });
            }
            teamMembersDetail.ForEach(member =>
            {
                member["ProfilePic"] =  AppHelpers.getIoHelper().getAbsoluteUrl(member["ProfilePic"]?.ToString(), false);
            });

            return new
            {
                TeamId = teamId,
                TeamMemberCount = teamMemberCount,
                TeamMembers = teamMembersDetail
            };
        }

        //This method will be removed after app update to user getChatListforUser
        [HttpGet, Route("api/team/getChatList/{optionalUserId}")]
        public object getChatList(int optionalUserId)
        {
            return getChatListDetails();
        }

        [HttpGet, Route("api/team/getChatListForUser")]
        public object getChatListForUser()
        {
            return getChatListDetails();
        }

        [IsTeamsEnabledForClient]
        [HttpGet, Route("api/team/getTeamById/{teamId}")]
        public TeamEntity getTeamById(int teamId)
        {
            TeamEntity toReturn = (from team in Db.Teams
                                   where team.Team_Id == teamId
                                   select
                                       new TeamEntity
                                       {
                                           teamId = team.Team_Id,
                                           teamType = team.Team_Type,
                                           teamName = team.Team_Name,
                                           teamDescription = team.Team_Description,
                                           isDisabled = team.Is_Disabled,
                                           teamImageUrl = team.Team_Image_URL,
                                           teamCreatedBy = team.Created_By,
                                           memberCollection = team.Team_Members.Where(teamMember => ((team.Created_By == userId || teamMember.Member_Id == userId || (teamMember.Member_Status == (int)TeamMemberStatusEnum.ENROLLED)) && (teamMember.Users.Is_Archived == null || !teamMember.Users.Is_Archived.Value))).Select(s => new TeamMember
                                           {
                                               memberId = s.Member_Id,
                                               memberRole = s.Member_Role,
                                               memberStatus = s.Member_Status,
                                               UserId = s.Users.User_Id,
                                               userMetaDataItems = s.Users.User_Meta_Data.ToList(),
                                               UserName = s.Users.User_Name,
                                               FirstName = s.Users.First_Name,
                                               LastName = s.Users.Last_Name,
                                               Email = s.Users.Email,
                                               ProfilePic = s.Users.Profile_Pic

                                           }).ToList()
                                       }).FirstOrDefault();
            if (toReturn != null)
            {
                var ioHelper = AppHelpers.getIoHelper();
                toReturn.memberCollection.ForEach(u => u.ProfilePic = ioHelper.getAbsoluteUrl(u.ProfilePic, false));
                List<Dictionary<string, string>> usersList = DBEntityHelper.packageAsUserList(dbPointer, toReturn.memberCollection, Db);
                toReturn.packageAsUserList = usersList;
                toReturn.memberCollection = toReturn.memberCollection.Select(s => new TeamMember
                {
                    memberId = s.memberId,
                    memberRole = s.memberRole,
                    memberStatus = s.memberStatus
                }).ToList();
                toReturn.teamImageUrl = ioHelper.getAbsoluteUrl(toReturn.teamImageUrl, false);
            }
            return toReturn;
        }

        [IsTeamsEnabledForClient]
        [HttpPost, Route("api/team/updateTeam")]
        public string updateTeam(TeamEntity toSave)
        {
            if (!AccessHelper.isUserTeamOwner(toSave.teamId) && !AccessHelper.isTeamApplicableForContentAssignment(toSave.teamId))
            {
                throw AppHelpers.getHttpException(HttpStatusCode.Unauthorized, "", "User is not the owner for this team.");
            }
            var toUpdate = Db.Teams.Find(toSave.teamId);
            var toReturn = "";
            if (toUpdate != null)
            {
                if (!String.IsNullOrEmpty(toUpdate.Team_Image_URL) && !String.IsNullOrEmpty(toSave.teamImageUrl))
                {
                    // delete previous image
                    AppHelpers.getIoHelper().deleteFilesFromBlobPath(toUpdate.Team_Image_URL, false, false);
                }
                toUpdate.Team_Name = toSave.teamName;
                toUpdate.Team_Description = toSave.teamDescription;
                if (!String.IsNullOrEmpty(toSave.teamImageUrl))
                {
                    string imageFileName = Guid.NewGuid().ToString();
                    toSave.teamImageUrl = AppHelpers.saveDataUriToFile(toSave.teamImageUrl, "TeamPoster", new Size(0, 0),
                        $"{imageFileName}.png");
                    toUpdate.Team_Image_URL = toSave.teamImageUrl;
                }
                toReturn = toUpdate.Team_Image_URL;

                var ioHelper = AppHelpers.getIoHelper();
                toReturn = ioHelper.getAbsoluteUrl(toReturn, false);

                toUpdate.Updated_On = DateTime.UtcNow;
                Db.SaveChanges();
            }
            return toReturn;
        }

        [IsTeamsEnabledForClient]
        [IsUserTeamOwner]
        [HttpGet, Route("api/team/deleteTeam/{teamId}")]
        public async Task<bool> deleteTeam(int teamId)
        {
            var team = (from teams in Db.Teams
                        where teams.Team_Id == teamId
                        select new
                        {
                            teams,
                            teams.Team_Members
                        }).FirstOrDefault();

            await DBEntityHelper.deleteBuzzPostForTeam(Db, teamId, dbPointer, accessTokenString);

            await _sqlFileHelper.ExecuteQuery(_sqlFileHelper.GetSqlFile()(SQLFileConstants.DeleteTeamDetails), queries =>
            {
                return _dapperHelper.ExecuteAsync(queries, new { teamId }, dbPointer);
            });

            return true;
        }

        [IsTeamsEnabledForClient]
        [HttpPost, Route("api/team/updateTeamMemberStatus")]
        public int updateTeamMemberStatus(TeamMember toUpdate)
        {
            var toUpdateTeamMember = (from teamMember in Db.Team_Members
                                      where teamMember.Team_Id == toUpdate.teamId && teamMember.Member_Id == toUpdate.memberId
                                      select teamMember).FirstOrDefault();
            if (toUpdateTeamMember == null)
            {
                throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, "", "Member not found.");
            }
            //Only Team Owner can approve the request to join
            if (toUpdateTeamMember.Member_Status == (int)TeamMemberStatusEnum.REQUESTED && !AccessHelper.isUserTeamOwner(toUpdate.teamId))
            {
                throw AppHelpers.getHttpException(HttpStatusCode.Unauthorized, "", "User is not the owner for this team.");
            }
            //If it is accepting or rejecting an invite only a member can do for himself
            if (toUpdateTeamMember.Member_Status == (int)TeamMemberStatusEnum.INVITED && userId != toUpdate.memberId)
            {
                throw AppHelpers.getHttpException(HttpStatusCode.Unauthorized, "", "Onbehalf accept or reject is not supported.");
            }
            if (toUpdateTeamMember.Member_Status == (int)TeamMemberStatusEnum.REQUESTED)
            {


                if (toUpdate.memberStatus == (int)TeamMemberStatusEnum.ENROLLED)
                {
                    var teamEventData = new MemberAcceptedToTeamEventData
                    {
                        teamId = toUpdate.teamId,
                        teamName = toUpdateTeamMember.Teams.Team_Name
                    };
                    teamEventData.PrepareAndInsertNotifications<TeamInviteEventData>(new List<int> { toUpdate.memberId }, toUpdate.teamId, dbPointer, accessTokenString);
                }
                else if (toUpdate.memberStatus == (int)TeamMemberStatusEnum.REJECTED)
                {
                    var teamEventData = new MemberRejectedToTeamEventData
                    {
                        teamId = toUpdate.teamId,
                        teamName = toUpdateTeamMember.Teams.Team_Name
                    };
                    teamEventData.PrepareAndInsertNotifications<TeamInviteEventData>(new List<int> { toUpdate.memberId }, toUpdate.teamId, dbPointer, accessTokenString);
                }
            }

            toUpdateTeamMember.Member_Status = toUpdate.memberStatus;
            Db.SaveChanges();
            return 0;
        }

        [IsTeamsEnabledForClient]
        [HttpGet, Route("api/team/updateTeamStatus/{teamId}/{teamStatus}")]
        public async Task<bool> updateTeamStatus(int teamId, bool teamStatus)
        {
            var notificationTypes = new List<int>
            {
                (int)NotificationEventTypes.INVITED_TO_TEAM,
                (int)NotificationEventTypes.REQUESTED_TO_JOIN_TEAM,
                (int)NotificationEventTypes.MEMBER_ACCEPTED_TO_TEAM,
                (int)NotificationEventTypes.MEMBER_REJECTED_TO_TEAM
            };

            var teamRecord = Db.Teams.Find(teamId);
            if (teamRecord != null)
            {
                teamRecord.Is_Disabled = teamStatus;
                teamRecord.Updated_On = DateTime.UtcNow;
                if (teamStatus)
                {
                    await NotificationService.RemoveNotification(dbPointer, teamId, notificationTypes, accessTokenString);
                }
                Db.SaveChanges();
                return true;
            }
            return false;
        }

        [IsTeamsEnabledForClient]
        [HttpGet, Route("api/team/getMyTeamSocialLearningEvents")]
        public dynamic getMyTeamSocialLearningEvents()
        {
            string sqlQuery = @"GetDetailsOnTeamMemberEventsForLearner";
            using (var sqlConnection = new SqlConnection(Db.Database.Connection.ConnectionString))
            {
                DynamicParameters queryParameters = new DynamicParameters();
                queryParameters.Add("@userId", userId);
                var myTeamMembers = sqlConnection.Query(sqlQuery, queryParameters, commandTimeout: 600, commandType: CommandType.StoredProcedure).Select(x => (Dictionary<string, object>)AppHelpers.ToDictionaryObj(x)).ToList();
                foreach (var member in myTeamMembers)
                {
                    if (member["profilePic"] != null)
                    {
                        member["profilePic"] = AppHelpers.getIoHelper().getAbsoluteUrl(member["profilePic"].ToString(), false);
                    }
                }

                return myTeamMembers;
            }

        }

        [IsTeamsEnabledForClient]
        [HttpGet, Route("api/team/getContentAssignmentTeams")]
        public List<TeamInfo> getContentAssignmentTeams()
        {
            var isSubadmin = DBModuleEntityHelper.hasRestrictedAdmin(userId, Db);
            var sqlFileHelper = UnityConfig.GetService<ISqlFileHelper>();
            var _dapperHelper = UnityConfig.GetService<IDapperHelper>();
            var contentAssignmentTeams = sqlFileHelper.ExecuteQuery(sqlFileHelper.GetSqlFile()(SQLFileConstants.GetTeamsInfoFilename), queries =>
            {
                return _dapperHelper.QueryList<TeamInfo>(queries, new { isSubadmin = isSubadmin, userId = userId }, dbPointer);
            });
            return contentAssignmentTeams;
        }

        private object getChatListDetails()
        {
            var teamIds = (from team in Db.Teams
                           join
                               teamMember in Db.Team_Members on team.Team_Id equals teamMember.Team_Id
                           where team.Created_By == userId || teamMember.Member_Id == userId && teamMember.Member_Status == (int)TeamMemberStatusEnum.ENROLLED
                           select team.Team_Id).Distinct().ToList();

            var teamMembers = (from team in Db.Teams
                               join
                                   teamMember in Db.Team_Members on team.Team_Id equals teamMember.Team_Id
                               where teamIds.Contains(team.Team_Id)
                               select new
                               {
                                   memberId = teamMember.Member_Id,
                                   userName = teamMember.Users.User_Name,
                                   firstName = teamMember.Users.First_Name,
                                   lastName = teamMember.Users.Last_Name,
                                   userId = teamMember.Users.User_Id,
                                   profilePic = teamMember.Users.Profile_Pic,
                                   memberRole = teamMember.Member_Role,
                                   teamId = team.Team_Id,
                                   teamName = team.Team_Name,
                                   teamType = team.Team_Type,
                                   status = teamMember.Member_Status,
                                   teamImageUrl = team.Team_Image_URL,
                                   isDisabled = team.Is_Disabled
                               }).ToList();
            var response = new List<ChatItems>();
            var ioHelper = AppHelpers.getIoHelper();
            var teams = teamMembers.GroupBy(s => s.teamId).Select(s =>
            {
                var teamDetail = s.First();
                return new ChatItems()
                {
                    name = teamDetail.teamName,
                    isTeam = true,
                    itemId = teamDetail.teamId,
                    isDisabled = teamDetail.isDisabled,
                    profilePic = ioHelper.getAbsoluteUrl(teamDetail.teamImageUrl, false),
                    members = s.ToList().Select(member => new ChatContactItem()
                    {
                        itemId = member.userId,
                        name = $"{member.firstName} {member.lastName}",
                        userName = member.userName,
                        profilePic =
                            string.IsNullOrEmpty(member.profilePic)
                                ? ""
                                : ioHelper.getAbsoluteUrl(member.profilePic, false),
                        memberStatus = member.status
                    }).ToList()
                };
            }).ToList();

            /* var members = teamMembers.Where(s => s.userId != userId).DistinctBy(s => s.userId).Select(member => new ChatItems()
             {
                 name = $"{member.firstName} {member.lastName}",
                 userName = member.userName,
                 profilePic = string.IsNullOrEmpty(member.profilePic) ? "" : ioHelper.getAbsoluteUrl(member.profilePic, false),
                 itemId = member.userId,
                 isTeam = false
             }).ToList();*/
            var totalCount = 0;
            var usersList = DBEntityHelper.getAllUsers(Db, dbPointer, new List<int>() { userId }, out totalCount);
            response.AddRange(teams);

            return new
            {
                teams,
                usersList
            };
        }
    }
}