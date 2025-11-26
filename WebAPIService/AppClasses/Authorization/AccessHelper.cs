using System;
using System.Collections.Generic;
using System.Configuration;
using System.Data;
using System.Linq;
using System.Net;
using System.Net.Http;
using System.Text;
using System.Web;
using Aspose.Words.Lists;
using Dapper;
using DisprzCommonLibrary.Models.Enums;
using Microsoft.Data.OData.Query.SemanticAst;
using Newtonsoft.Json;
using StackExchange.Redis;
using WebApiService.AppClasses.Authentication;
using WebApiService.AppClasses.Authorization.Module;
using WebApiService.AppClasses.Enums;
using WebApiService.AppClasses.Helpers;
using WebApiService.Controllers.Common;
using WebApiService.DbModels;
using WebApiService.DTOs.Common; 
using DisprzCommonLibrary.Models; 
using WebApiService.DTOs.Teams;
using WebApiService.Models.UserSession;

namespace WebApiService.AppClasses.Authorization
{
    public static class AccessHelper
    {
        public static bool isUserHasAccesstoProgram(int programId)
        {
            if ((programId == 0))
            {
                return true;
            }
            var sessionIdentity = getSessionIdentity();
            if (sessionIdentity == null)
                return false;
            bool returnValue;

            using (var clientDb = new Skilltron_ClientConnection(sessionIdentity.User.dbPointer))
            {
                var program = clientDb.Programs.Find(programId);
                if (program == null)
                {
                    returnValue = false;
                }
                else
                {
                    if (program.Program_Created_By == sessionIdentity.User.UserId)
                    {
                        returnValue = true;
                    }
                    else
                    {
                        var skillIdQuery = (from skills in clientDb.Skills
                                            where skills.Program_Id == programId
                                            select skills.Skill_ID);
                        returnValue = (from skillmapping in clientDb.Skill_Users_Mapping
                                       where skillIdQuery.Contains(skillmapping.Skill_ID)
                                             && skillmapping.User_Id == sessionIdentity.User.UserId
                                       select skillmapping).Any();
                    }
                }

            }
            return returnValue;
        }

        public static bool isUserSkillMasterforModule(int activityId, int userId, string dbPointer)
        {
            var clientDb = new Skilltron_ClientConnection(dbPointer);
            var module = (from dbActivityMapping in clientDb.Module_Activities_Mapping
                          where dbActivityMapping.Activity_ID == activityId
                          select dbActivityMapping.Modules).FirstOrDefault();
            if (module == null)
            {
                clientDb.Dispose();
                return false;
            }
            int skillId = module.Skill_ID;
            var mapping = (from dbMapping in clientDb.Skill_Users_Mapping
                           where dbMapping.Skill_ID == skillId
                                 && dbMapping.User_Id == userId
                                 && dbMapping.User_Context_Id == 1
                           select dbMapping).FirstOrDefault();
            if (mapping == null)
            {
                clientDb.Dispose();
                return false;
            }
            clientDb.Dispose();
            return true;
        }


        public static bool isUserTeamOwner(int teamId)
        {
            var sessionIdentity = getSessionIdentity();
            if (sessionIdentity == null)
                return false;
            var userId = sessionIdentity.User.UserId;
            int ownerId = 0;

            using (var db = new Skilltron_ClientConnection(sessionIdentity.User.dbPointer))
            {
                ownerId = (from dbTeams in db.Teams
                           where dbTeams.Team_Id == teamId
                           select dbTeams.Created_By).FirstOrDefault();
            }

            if (ownerId != userId)
            {
                return false;
            }

            return true;
        }
        public static bool isTeamApplicableForContentAssignment(int teamId)
        {
            var sessionIdentity = getSessionIdentity();
            if (sessionIdentity == null)
                return false;
            bool isApplicable = false;
            using (var db = new Skilltron_ClientConnection(sessionIdentity.User.dbPointer))
            {
                var teamMeta = (from dbTeams in db.Teams
                           where dbTeams.Team_Id == teamId
                           select dbTeams.Team_Metadata).FirstOrDefault();
                if (teamMeta != null)
                {
                    TeamMetaData teamMetaData = JsonConvert.DeserializeObject<TeamMetaData>(teamMeta);
                    isApplicable = teamMetaData.applicableForContentAssignment;
                }
            }
            return isApplicable;

        }
        public static bool isUserAllowedtoAccessSkill(int skillId, int engagementType)
        {

            var sessionIdentity = getSessionIdentity();
            if (sessionIdentity == null)
                return false;
            bool returnValue;
            if (engagementType > 0)
            {

                using (var clientDb = new Skilltron_ClientConnection(sessionIdentity.User.dbPointer))
                {
                    returnValue = (from skillUsers in clientDb.Skill_Users_Mapping
                                   where skillUsers.User_Id.Equals(sessionIdentity.User.UserId) &&
                                         skillUsers.User_Context_Id.Equals(engagementType) &&
                                         skillUsers.Skill_ID == skillId
                                   select skillUsers.Skill_ID).Any();
                }
            }
            else
            {
                using (var clientDb = new Skilltron_ClientConnection(sessionIdentity.User.dbPointer))
                {
                    returnValue = (from skillUsers in clientDb.Skill_Users_Mapping
                                   where skillUsers.User_Id.Equals(sessionIdentity.User.UserId) &&
                                         skillUsers.Skill_ID == skillId
                                   select skillUsers.Skill_ID).Any();
                }
            }
            return returnValue;
        }

        public static bool canUserAccessModule(int moduleId)
        {
            var sessionIdentity = getSessionIdentity();
            if (sessionIdentity == null)
                return false;
            var clientDb = new Skilltron_ClientConnection(sessionIdentity.User.dbPointer);
            var module = clientDb.Modules.Find(moduleId);
            if (module == null)
            {
                return false;
            }
            var user = clientDb.Users.Find(sessionIdentity.User.UserId);
            if (user == null)
            {
                return false;
            }
            bool canAccessSkill = user.User_Status == (int)UserStatus.GUEST; //Replace with Enum once Vignesh Checks in the code
            if (!canAccessSkill)
            {
                canAccessSkill = isUserAllowedtoAccessSkill(module.Skill_ID, 0);
            }
            if (canAccessSkill)
            {
                return (from moduleAudience in clientDb.Module_Audiences
                        where moduleAudience.User_Id.Equals(sessionIdentity.User.UserId) &&
                              moduleAudience.Module_ID == moduleId
                        select moduleAudience.Module_ID).Any();
            }
            return false;
        }

        public static bool isUserSuperAdmin()
        {
            var sessionIdentity = getSessionIdentity();
            if (sessionIdentity == null)
                return false;
            var user = sessionIdentity.User;
            //if the user is not a admin then he can't be a sub admin
            if (!user.doesUserhasAdminRights())
            {
                return false;
            }
            bool isSubAdmin = false;
            using (var db = new Skilltron_ClientConnection(user.dbPointer))
            {
                isSubAdmin = DBModuleEntityHelper.hasRestrictedAdmin(user.UserId, db);
            }

            return !isSubAdmin;

        }
         
         public static bool canUserSelfEnrollToSPModule(int moduleId)
        {
            var sessionIdentity = getSessionIdentity();
            var userId = sessionIdentity.User.UserId;
            var evaluators = DBEntityHelper.getAssignmentEvaluatorsInModule(sessionIdentity.User.dbPointer, moduleId);
            var isCurrentUserAnEvaluator = evaluators.Contains(userId);
            return !isCurrentUserAnEvaluator;
        }
        public static bool doesUserHasAdminRights()
        {
            var sessionIdentity = getSessionIdentity();
            if (sessionIdentity == null)
                return false;
            var user = sessionIdentity.User;
            return user.doesUserhasAdminRights();

        }

        public static bool canSkillmasterAccessModule(int moduleId)
        {
            var sessionIdentity = getSessionIdentity();
            if (sessionIdentity == null)
                return false;
            Modules module = null;
            using (var clientDb = new Skilltron_ClientConnection(sessionIdentity.User.dbPointer))
            {
                module = clientDb.Modules.Find(moduleId);
            }
            if (module == null)
            {
                return false;
            }
            return isUserAllowedtoAccessSkill(module.Skill_ID, (int)SkillEngagementTypes.SKILLMASTER);
        }

        public static UserSessionIdentity getSessionIdentity()
        {
            //don't catch and return and null when encourtring a redis exception. 
            var authRepo = new AuthRepository();
            var currentSessionIdentifier = authRepo.getCurrentSessionIdentifier(HttpContext.Current);
            return authRepo.getUserIdentity(currentSessionIdentifier);
        }

        public static string getSidfromHeader(HttpRequest request)
        {
            if (HttpContext.Current.Request.Headers.AllKeys.Contains("sid", StringComparer.InvariantCultureIgnoreCase))
            {
                var headerValues = HttpContext.Current.Request.Headers.GetValues("sid");
                var headerValueList = (IList<string>)headerValues ?? headerValues.ToList();
                var sid = headerValueList.First();
                return sid.Equals("undefined") ? "" : sid;
            }
            return "";
        }
        public static string getAccessTokenString(HttpRequest request)
        {
            if (request.Cookies.AllKeys.Contains("accessToken"))
            {
                var cookie = HttpContext.Current.Request.Cookies["accessToken"];
                return cookie.Value;
            }
            else if (HttpContext.Current.Request.Headers.AllKeys.Contains("Access-Token", StringComparer.InvariantCultureIgnoreCase))
            {
                var headerValues = HttpContext.Current.Request.Headers.GetValues("Access-Token");
                var headerValueList = (IList<string>)headerValues ?? headerValues.ToList();
                return headerValueList.First();
            }
            return "";
        }


        public static bool canUserCreatePrograms()
        {
            var sessionIdentity = getSessionIdentity();
            List<UserPermission> prodPermissions = new List<UserPermission>();
            using (var clientDb = new Skilltron_ClientConnection(sessionIdentity.User.dbPointer))
            {
                prodPermissions = sessionIdentity.User.getProductPermissions(clientDb);
            }
            if (!prodPermissions.Any())
                return false;

            if (prodPermissions.FirstOrDefault(p => p.permissionId == (int)ProductPermissionTypes.ADDCORPORATEPROGRAM) !=
                null)
            {
                return true;
            }
            return false;
        }

        public static bool canCreateSkill()
        {
            var sessionIdentity = getSessionIdentity();
            List<UserPermission> prodPermissions = new List<UserPermission>();
            using (var clientDb = new Skilltron_ClientConnection(sessionIdentity.User.dbPointer))
            {
                prodPermissions = sessionIdentity.User.getProductPermissions(clientDb);
            }
            var userCanCreateSkill = prodPermissions.Any(p => p.permissionId == (int)ProductPermissionTypes.ADDSKILL);
            return userCanCreateSkill;
        }

        public static bool canUserManageUsersUnderSkill(int skillId)
        {
            var sessionIdentity = getSessionIdentity();
            var userId = sessionIdentity.User.UserId;
            bool hasPermission;
            using (var clientdb = new Skilltron_ClientConnection(sessionIdentity.User.dbPointer))
            {
                var skilluserMappings = (from dbSkillMapping in clientdb.Skill_Users_Mapping
                                         where dbSkillMapping.Skill_ID == skillId
                                               && dbSkillMapping.User_Id == userId
                                         select dbSkillMapping.Skill_User_Role_Name);

                hasPermission = (from dbRoles in clientdb.User_Roles
                                 where skilluserMappings.Contains(dbRoles.User_Role_Name)
                                       && dbRoles.User_Role_Permission_Id.Equals((int)SkillLevelPermissionTypes.MANAGE_USERS_UNDER_A_SKILL) // 20 = Manage users under a Skill
                                 select dbRoles).Any();
            }
            return hasPermission;
        }

        public static bool canUserViewBuzz(int buzzId)
        {
            var sessionIdentity = getSessionIdentity();
            var userId = sessionIdentity.User.UserId;
            bool hasPermission = false;
            using (var clientdb = new Skilltron_ClientConnection(sessionIdentity.User.dbPointer))
            {
                string sqlQuery = "CanUserAccessBuzzPost";
                DynamicParameters queryParameters = new DynamicParameters();
                queryParameters.Add("@userId", userId);
                queryParameters.Add("@buzzId", buzzId);
                hasPermission = clientdb.Database.Connection.Query<int>(sqlQuery, queryParameters, commandTimeout: 600, commandType: CommandType.StoredProcedure).FirstOrDefault() > 0;
            }
            return hasPermission;
        }

        public static bool canUserDeleteBuzzPost(int buzzPostId)
        {
            var sessionIdentity = getSessionIdentity();
            var userId = sessionIdentity.User.UserId;

            using (var Db = new Skilltron_ClientConnection(sessionIdentity.User.dbPointer))
            {
                var isBuzzPostAuthorByUser = (from buzzPost in Db.BuzzPosts
                                              where buzzPost.BuzzPost_Id == buzzPostId &&
                                                  buzzPost.Created_By == userId
                                              select buzzPost).Any();
                if (isBuzzPostAuthorByUser)
                {
                    return true;
                }
                else
                {
                    var loggedInUser = DBEntityHelper.getLoggedInUser(userId, Db);
                    var isSuperAdmin = loggedInUser.doesUserhasAdminRights() && !DBModuleEntityHelper.hasRestrictedAdmin(userId, Db);

                    if (isSuperAdmin)
                    {
                        return true;
                    }
                }
            }
            return false;
        }

        public static bool canUserDeleteBuzzComments(int commentId)
        {
            var sessionIdentity = getSessionIdentity();
            var userId = sessionIdentity.User.UserId;

            using (var Db = new Skilltron_ClientConnection(sessionIdentity.User.dbPointer))
            {

                var loggedInUser = DBEntityHelper.getLoggedInUser(userId, Db);
                var isSuperAdmin = loggedInUser.doesUserhasAdminRights() && !DBModuleEntityHelper.hasRestrictedAdmin(userId, Db);

                if (isSuperAdmin)
                {
                    return true;
                }

                var isUserCommentAuthor = (from buzzpostComment in Db.BuzzPost_Comments
                                       join postview in Db.BuzzPost_Views
                                       on buzzpostComment.View_Id equals postview.View_Id
                                       where buzzpostComment.Comment_Id == commentId && postview.User_Id == userId
                                       select postview).Any();

                if (isUserCommentAuthor)
                {
                    return true;
                }
            }
            return false;
        }
        /// <summary>
        /// Checks whether the user has access to view other user details
        /// </summary>
        /// <returns></returns>
        public static bool canUserAccessOtherUserDetails()
        {
            var sessionIdentity = getSessionIdentity();
            var userId = sessionIdentity.User.UserId;

            using (var Db = new Skilltron_ClientConnection(sessionIdentity.User.dbPointer))
            {
                var loggedInUser = DBEntityHelper.getLoggedInUser(userId, Db);
                if (loggedInUser.isSkillMaster() || loggedInUser.doesUserhasAdminRights() || AppHelpers.isShowUserDetailsEnabled(sessionIdentity.User.dbPointer))
                {
                    return true;
                }
            }
            return false;
        }
        public static int getAttachmentContext(int attachmentId)
        {
            var sessionIdentity = getSessionIdentity();
            var userId = sessionIdentity.User.UserId;
            using (var Db = new Skilltron_ClientConnection(sessionIdentity.User.dbPointer))
            {
                var attachmentContext = (from attachment in Db.File_Attachments
                                         where attachment.Attachment_Id.Equals(attachmentId)
                                         select attachment.Attachment_Context_Type).FirstOrDefault();
                return attachmentContext;
            }
        }
        public static int getBuzzAttachmentContextId(int attachmentId)
        {
            var sessionIdentity = getSessionIdentity();
            var userId = sessionIdentity.User.UserId;
            using (var Db = new Skilltron_ClientConnection(sessionIdentity.User.dbPointer))
            {
                return (from attachment in Db.BuzzPost_Attachments
                        where attachment.Attachment_Id.Equals(attachmentId)
                        select attachment.BuzzPost_Id).FirstOrDefault();
            }
        }
        public static int getAttachmentContextId(int attachmentId)
        {
            var sessionIdentity = getSessionIdentity();
            var userId = sessionIdentity.User.UserId;
            int attachmentContextId = 0;
            using (var Db = new Skilltron_ClientConnection(sessionIdentity.User.dbPointer))
            {
                var attachment = (from attachmentRecord in Db.File_Attachments
                                  where attachmentRecord.Attachment_Id.Equals(attachmentId)
                                  select attachmentRecord).FirstOrDefault();
                // For Buzz comment attachment we have to take buzzpost Id as context Id, since we need to check the permission for the current user
                if (attachment.Attachment_Context_Type == (int)ContextTypes.BUZZ_COMMENT_ATTACHMENT)
                {
                    attachmentContextId = (from buzzComment in Db.BuzzPost_Comments
                                           where buzzComment.Comment_Id == attachment.Attachment_Context_Id
                                           select buzzComment.BuzzPost_Id).FirstOrDefault();
                }
                // For ILT Batch attachment, need to take the moduleId to check the accessibility
                else if (attachment.Attachment_Context_Type == (int)ContextTypes.BATCH_ATTACHMENT)
                {
                    attachmentContextId = (from moduleBatch in Db.Module_Batches
                                           where moduleBatch.Batch_Id == attachment.Attachment_Context_Id
                                           select moduleBatch.Module_Id).FirstOrDefault();
                }
                else if (attachment.Attachment_Context_Type == (int)ContextTypes.ASSIGNMENT_QUESTION
                    || attachment.Attachment_Context_Type == (int)ContextTypes.ASSIGNMENT_QUESTION_RESPONSE
                    || attachment.Attachment_Context_Type == (int)ContextTypes.ASSIGNMENT_RESPONSE_FEEDBACK)
                {
                    attachmentContextId = (from question in Db.Question_Collection
                                           where question.Question_Id == attachment.Attachment_Context_Id
                                           && (question.Question_Context_Type == (int)QuestionCollectionContextTypes.ASSIGNMENT)
                                           select question.Question_Context_Id).FirstOrDefault();
                }
                else
                {
                    attachmentContextId = attachment.Attachment_Context_Id;
                }
                return attachmentContextId;
            }
        }

        public static bool isUserAllowedToAccessActivity(int activityId, bool checkIfAttachmentOwner = false, int attachmentId = 0, bool isHostedModule =false)
        {
            var sessionIdentity = getSessionIdentity();
            if (sessionIdentity == null)
                return false;
            if (isHostedModule)
            {
                return true; // The access for this module will be get checked at hosted instance
            }

            var clientDb = new Skilltron_ClientConnection(sessionIdentity.User.dbPointer);

            Activities activity = clientDb.Activities.Find(activityId); 
            if (activity == null)
            {
                clientDb.Dispose();
                return false;
            }

            Users user = clientDb.Users.Find(sessionIdentity.User.UserId);
            if (user == null)
            {
                clientDb.Dispose();
                return false;
            }

            var isSkillMaster = isUserSkillMasterforModule(activityId, sessionIdentity.User.UserId, sessionIdentity.User.dbPointer);

            if (isSkillMaster)
            {
                clientDb.Dispose();
                return true;
            }
            else
            {
                var moduleId = (from moduleactivityMapping in clientDb.Module_Activities_Mapping
                                where moduleactivityMapping.Activity_ID == activityId
                                select moduleactivityMapping.Modules.Module_ID).FirstOrDefault();

                var hasAnyModule = (from moduleAudience in clientDb.Module_Audiences
                                    where moduleAudience.User_Id.Equals(sessionIdentity.User.UserId) &&
                                          moduleAudience.Module_ID == moduleId
                                    select moduleAudience.Module_ID).Any();
                if (checkIfAttachmentOwner && attachmentId > 0)
                {
                    var isAllowedToAccessActivity = hasAnyModule && isAttachmentCreatedByOrForMe(attachmentId, sessionIdentity.User.UserId, clientDb);

                    clientDb.Dispose();
                    return isAllowedToAccessActivity;

                }
                else
                {
                    clientDb.Dispose();
                    return hasAnyModule;
                }
            }

            clientDb.Dispose();
            return false;
        }

        public static bool isAttachmentDownloadable(int attachmentId, bool isSkyDive)
        {
            var sessionIdentity = getSessionIdentity();
            if (sessionIdentity == null)
                return false;

            string dbPointer = sessionIdentity.User.dbPointer;

            return DBEntityHelper.GetAttachmentDetails(attachmentId, isSkyDive, dbPointer) != null;
        }

        public static bool isAttachmentCreatedByOrForMe(int attachmentId, int userId, Skilltron_ClientConnection clientDb)
        {

            return (from attachmentRecord in clientDb.File_Attachments
                    where attachmentRecord.Attachment_Id.Equals(attachmentId) &&
                    (attachmentRecord.Uploaded_By == userId || attachmentRecord.Uploaded_For == userId)
                    select attachmentRecord).Any();
        }

        /*
         * Method validates if User 1 is allowed access data of User 2, by making the following checks:
         * 1. User 1 must be Super-admin
         * 2. If not, User 1 must be a sub-admin for User 2
         * 3. Else, User 1 must be a direct /indirect manager for User 2
         */
        public static bool canUser1AccessUser2Data(int user1, int user2, string dbPointer)
        {
            var canAccess = false;
            using (var Db = new Skilltron_ClientConnection(dbPointer))
            {
                var query = @"
                    DROP TABLE IF EXISTS #tblFilteredUserIds
                    CREATE TABLE #tblFilteredUserIds
                    (
	                    User_Id INT
                    )
                    --CREATE CLUSTERED INDEX clIndx_tblFilteredUserIds ON #tblFilteredUserIds (User_Id);
                    DECLARE @UserIdToCheck INT = @user1;
                    DECLARE @ForUserId INT = @user2;
                    DECLARE @Result INT = 0;
                    -- Is @UserIdToCheck is an Admin
                    DECLARE @IsAdmin BIT =
	                    (SELECT CASE WHEN COUNT(1) = 0 THEN 0 ELSE 1 END 
	                    FROM Users 
	                    WHERE User_Id = @UserIdToCheck AND User_Contexts LIKE '%3%');
                    IF @IsAdmin = 1
                    BEGIN
	                    DECLARE @IsSuperAdmin BIT = 
		                    (SELECT CASE WHEN COUNT(1) = 0 THEN 1 ELSE 0 END
		                    FROM Admin_User_Data_Access_Restrictions 
		                    WHERE Admin_User_Id = @UserIdToCheck);
                        -- Is @UserId a super-admin
	                    IF @IsSuperAdmin = 1
	                    BEGIN
		                    SET @Result = 1;
	                    END
	                    -- Is @UserIdToCheck a sub-admin of @ForUserId
	                    ELSE
	                    BEGIN
		                    INSERT INTO #tblFilteredUserIds
		                    EXEC FilterUserIds NULL,NULL,NULL,NULL,@ForUserId,@UserIdToCheck,NULL,NULL,NULL,NULL,NULL,NULL,NULL,1,NULL
		                    IF EXISTS (SELECT 1 FROM #tblFilteredUserIds WHERE User_Id = @ForUserId)
		                    BEGIN
			                    SET @Result = 1;
		                    END
	                    END
                    END
                    -- Is @UserIdToCheck a manager of @ForUserId
                    ELSE
                    BEGIN
	                    -- check for manager
	                    INSERT INTO #tblFilteredUserIds
	                    EXEC FilterUserIds NULL,@UserIdToCheck,NULL,1,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,1,NULL
	                    IF EXISTS (SELECT 1 FROM #tblFilteredUserIds WHERE User_Id = @ForUserId)
	                    BEGIN
		                    SET @Result = 1;
	                    END
                    END
                    SELECT @Result;
                ";
                var result = Db.Database.Connection.Query<int>(query, new {
                    user1 = user1,
                    user2 = user2
                }).FirstOrDefault();
                canAccess = result == 1; 
            }
            return canAccess;
        }
        /// <summary>
        /// Checks if the user has create user access
        /// </summary>
        public static bool isCreateUserAccessEnabled()
        {
            var sessionIdentity = getSessionIdentity();
            if (sessionIdentity == null)
                return false;
            var user = sessionIdentity.User;
            using (var db = new Skilltron_ClientConnection(user.dbPointer))
            {
                var productPermissions = user.getProductPermissions(db);
                return productPermissions.Where(x => x.permissionId == (int)RolePermissionType.ADD_NEW_USERS).Any();
            }
        }
        /// <summary>
        /// Checks if the user has edit user access
        /// </summary>
        public static bool isEditUserAccessEnabled()
        {
            var sessionIdentity = getSessionIdentity();
            if (sessionIdentity == null)
                return false;
            var user = sessionIdentity.User;
            using (var db = new Skilltron_ClientConnection(user.dbPointer))
            {
                var productPermissions = user.getProductPermissions(db);
                return productPermissions.Where(x => x.permissionId == (int)RolePermissionType.EDIT_USERS).Any();
            }
        }

        /// <summary>
        /// Checks if the user has delete user access
        /// </summary>
        public static bool isDeleteUserAccessEnabled()
        {
            var sessionIdentity = getSessionIdentity();
            if (sessionIdentity == null)
                return false;
            var user = sessionIdentity.User;
            using (var db = new Skilltron_ClientConnection(user.dbPointer))
            {
                var productPermissions = user.getProductPermissions(db);
                return productPermissions.Where(x => x.permissionId == (int)RolePermissionType.DELETE_USERS).Any();
            }
        }

        /// <summary>
        /// Checks if the user has manage user defined fields access
        /// </summary>
        public static bool isManageUserDefinedFieldsAccessEnabled()
        {
            var sessionIdentity = getSessionIdentity();
            if (sessionIdentity == null)
                return false;
            var user = sessionIdentity.User;
            using (var db = new Skilltron_ClientConnection(user.dbPointer))
            {
                var productPermissions = user.getProductPermissions(db);
                return productPermissions.Where(x => x.permissionId == (int)RolePermissionType.MANAGE_USER_DEFINED_FIELDS).Any();
            }
        }

        /// <summary>
        /// Checks if the user has manage user devices access
        /// </summary>
        public static bool isManageUserDevicesAccessEnabled()
        {
            var sessionIdentity = getSessionIdentity();
            if (sessionIdentity == null)
                return false;
            var user = sessionIdentity.User;
            using (var db = new Skilltron_ClientConnection(user.dbPointer))
            {
                var productPermissions = user.getProductPermissions(db);
                return productPermissions.Where(x => x.permissionId == (int)RolePermissionType.MANAGE_USER_DEVICES).Any();
            }
        }

        /// <summary>
        /// Checks if the user has manage teams access
        /// </summary>
        public static bool isManageTeamsAccessEnabled()
        {
            var sessionIdentity = getSessionIdentity();
            if (sessionIdentity == null)
                return false;
            var user = sessionIdentity.User;
            string entitlementSetting = string.Empty;
            var productPermissions = new List<UserPermission>();
            using (var db = new Skilltron_ClientConnection(user.dbPointer))
            {
                entitlementSetting = DBEntityHelper
                    .getApplicationSetting((int)ApplicationSettingTypes.CLIENT_ENTITLEMENTS, db).Setting_Value;
                productPermissions = user.getProductPermissions(db);
            }
            var doesUserHaveTeamsPermission = productPermissions.Where(x => x.permissionId == (int)RolePermissionType.MANAGE_TEAMS).Any();
            var clientEntitlement = JsonConvert.DeserializeObject<ClientEntitlements>(entitlementSetting);
            if ((clientEntitlement.AppEntitlements.TeamsEnabled || clientEntitlement.WebEntitlements.IsLearningTeamsEnabled) && (doesUserHaveTeamsPermission || user.isLearner() || user.isSkillMaster()))
            {
                return true;
            }
            return false;
        }
        /// <summary>
        /// Checks whether the user has access to provide access for admin context to other user
        /// </summary>
        /// <returns></returns>
        public static bool isProvidingAdminAccessEnable()
        {
            var sessionIdentity = getSessionIdentity();
            if (sessionIdentity == null)
                return false;
            var user = sessionIdentity.User;
            var productPermissions = new List<UserPermission>();
            using (var db = new Skilltron_ClientConnection(user.dbPointer))
            {
                productPermissions = user.getProductPermissions(db);
            }

            return productPermissions.Where(x => x.permissionId == (int)ProductPermissionTypes.PROVIDE_ADMIN_ACCESS).Any();
        }
        /// <summary>
        /// Checks whether the user has access to provide access for admin context to other user
        /// </summary>
        /// <returns></returns>
        public static bool isProvidingTrainerAccessEnable()
        {
            var sessionIdentity = getSessionIdentity();
            if (sessionIdentity == null)
                return false;
            var user = sessionIdentity.User;
            var productPermissions = new List<UserPermission>();
            using (var db = new Skilltron_ClientConnection(user.dbPointer))
            {
                productPermissions = user.getProductPermissions(db);
            }

            return productPermissions.Where(x => x.permissionId == (int)ProductPermissionTypes.PROVIDE_TRAINER_ACCESS).Any();
        }
        /// <summary>
        /// Checks whether the user has access to provide access for admin context to other user
        /// </summary>
        /// <returns></returns>
        public static bool isProvidingLearnerAccessEnable()
        {
            var sessionIdentity = getSessionIdentity();
            if (sessionIdentity == null)
                return false;
            var user = sessionIdentity.User;
            var productPermissions = new List<UserPermission>();
            using (var db = new Skilltron_ClientConnection(user.dbPointer))
            {
                productPermissions = user.getProductPermissions(db);
            }

            return productPermissions.Where(x => x.permissionId == (int)ProductPermissionTypes.PROVIDE_LEARNER_ACCESS).Any();
        }

        /// <summary>
        /// Check whether user has access to sensitive fields (UDF)
        /// </summary>
        /// <returns></returns>
        public static bool DoesUserHasSensitiveFieldAccess()
        {
            var sessionIdentity = getSessionIdentity();
            if(sessionIdentity == null)
                return false;
            var user = sessionIdentity.User;
            var productPermissions = new List<UserPermission>();
            using (var db = new Skilltron_ClientConnection(user.dbPointer))
            {
                productPermissions = user.getProductPermissions(db);
            }

            return productPermissions.Where(x => x.permissionId == (int)ProductPermissionTypes.MANAGE_SENSITIVE_FIELDS).Any();
        }
    }
}