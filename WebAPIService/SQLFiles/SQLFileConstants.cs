namespace WebApiService.SQLFiles
{
    /// <summary>
    /// Sql file name constants
    /// </summary>
    public class SQLFileConstants
    {
        #region Account
        /// <summary>
        /// The delete user session file name
        /// </summary>
        public const string DeleteUserSessionFileName = "Account.DeleteUserSession";
        /// <summary>
        /// The check user onboading file name
        /// </summary>
        public const string CheckUserOnboadingFileName = "Account.CheckUserOnboading";
        /// <summary>
        /// The check leader board points awarded file name
        /// </summary>
        public const string CheckLeaderBoardPointsAwardedFileName = "Account.IsLeaderBoardPointIsAwarded";
        /// <summary>
        /// The update leader board point file name
        /// </summary>
        public const string UpdateLeaderBoardPointFileName = "Account.UpdateLeaderboardScore";
        /// <summary>
        /// The getlast password update file name
        /// </summary>
        public const string GetlastPasswordUpdateFileName = "Account.GetlastPasswordUpdate";
        #endregion

        #region Skills
        /// <summary>
        /// TO get skill name file name
        /// </summary>
        public const string GetSkillNameFileName = "Skill.GetSkillName";
        /// <summary>
        /// TO map users to skill file name
        /// </summary>
        public const string MapSkillsToUsersFileName = "Skill.MapSkillsToUsers";
        /// <summary>
        /// Get all skill ids
        /// </summary>
        public const string GetAllSkillIds = "Skill.GetAllSkillIds";
        /// <summary>
        /// Updates Competency levels for skill mapping
        /// </summary>
        public const string UpdateCompetencyLevelForSkillMapping = "Skill.UpdateCompetencyLevelForSkillMapping";
        /// <summary>
        /// Get role details in skill
        /// </summary>
        public const string GetRoleDetailsUnderSkill = "Skill.GetRoleDetailsUnderSkill";
        /// <summary>
        /// Get module completion details in a skill
        /// </summary>
        public const string GetModuleCompletionDetailsForSkill = "Skill.GetModuleCompletionDetailsForSkill";
        /// <summary>
        /// Get explorable skills for learner
        /// </summary>
        public const string GetExplorableSkillsForLearner = "Skill.GetExplorableSkillsForLearner";
        /// <summary>
        /// Move the skill to a different program
        /// </summary>
        public const string MoveSkill = "Skill.MoveSkill";
        /// <summary>
        /// Remove skill progress and assessment for user skill
        /// </summary>
        public const string RemoveSkillProgressAndAssessmentForUserSkill = "Skill.RemoveSkillProgressAndAssessmentForUserSkill";
        /// <summary>
        /// The get disprz skill identifier from skill user
        /// </summary>
        public const string GetDisprzSkillIdFromSkillUser = "Skill.GetDisprzSkillIdFromSkillUser";
        /// <summary>
        /// The get disprz skill identifier by skill identifier
        /// </summary>
        public const string GetDisprzSkillIdBySkillId = "Skill.GetDisprzSkillIdBySkillId";
        /// <summary>
        /// The get disprz skill identifier from skill mapping
        /// </summary>
        public const string GetDisprzSkillIdFromSkillMapping = "Skill.GetDisprzSkillIdFromSkillMapping";
        /// <summary>
        /// Get user skill ids
        /// </summary>
        public const string GetUserSkillIds = "Skill.GetUserSkillIds";
        /// <summary>
        /// Get skills for skill master
        /// </summary>
        public const string GetSkillsForSkillMaster = "Skill.GetSkillsForSkillMaster";
        /// <summary>
        /// Get course ids for teacher
        /// </summary>
        public const string GetCourseIdsForTeacher = "Skill.GetCourseIdsForTeacher";
        /// <summary>
        /// Get course ids for students
        /// </summary>
        public const string GetCourseIdsForStudents = "Skill.GetCourseIdsForStudents";
        /// <summary>
        /// delete skill
        /// </summary>
        public const string DeleteSkill = "Skill.DeleteSkill";
        /// <summary>
        /// Get Skill Users
        /// </summary>
        public const string GetUserForSkills = "Skill.GetUserForSkills";
        /// <summary>
        /// Get the proficiency scale code for the instaance 
        /// </summary>
        public const string GetProficiencyScaleCodeForLXPEssentialsInstance = "Skill.GetProficiencyScaleCodeForEssentials";

        /// <summary>
        /// Get is LXPEssentials instance
        /// </summary>
        public const string GetIsLXPEssentialsInstance = "Skill.GetIsLXPEssentialsInstance";
        #endregion

        #region Teams
        /// <summary>
        /// Remove user from teams
        /// </summary>
        public const string RemoveUserFromTeams = "Teams.RemoveUserFromTeams";
        /// <summary>
        /// Filename for get teams info
        /// </summary>
        public const string GetTeamsInfoFilename = "Teams.GetTeamsInfo";
        /// <summary>
        /// Get team members user ids
        /// </summary>
        public const string GetTeamMembers = "Teams.GetTeamMembers";
        /// <summary>
        /// Get teams with user details
        /// </summary>
        public const string GetTeamsWithUserDetails = "Teams.GetTeamsWithUserDetails";
        /// <summary>
        /// Get teams details by Id
        /// </summary>
        public const string GetTeamDetailsById = "Teams.GetTeamDetailsById";
        /// <summary>
        /// Remove team members
        /// </summary>
        public const string RemoveTeamMembers = "Teams.RemoveTeamMembers";
        /// <summary>
        /// Get team member details
        /// </summary>
        public const string GetTeamMemberDetails = "Teams.GetTeamMemberDetails";
        /// <summary>
        /// Get team member ids
        /// </summary>
        public const string GetTeamMemberIds = "Teams.GetTeamMemberIds";
        /// <summary>
        /// Checks whether a team exists in a particular id
        /// </summary>
        public const string IsTeamExists = "Teams.IsTeamExists";
        /// <summary>
        /// Deletes team details
        /// </summary>
        public const string DeleteTeamDetails = "Teams.DeleteTeamDetails";
        #endregion

        #region Journey
        /// <summary>
        /// Get journey details for certificates
        /// </summary>
        public const string GetJourneyDetailsForCertificates = "Journey.GetJourneyDetailsForCertificates";
        /// <summary>
        /// Access to other journeys
        /// </summary>
        public const string OtherJourneyAccess = "Journey.OtherJourneyAccess";
        /// <summary>
        /// To get learner pending journey survey file name
        /// </summary>
        public const string GetJourneyPendingSurveysFileName = "Journey.GetJourneyPendingSurveys";
        /// <summary>
        /// To get completed journey id for users
        /// </summary>
        public const string GetCompletedJourneyIdsForUserFileName = "Journey.GetCompletedJourneyIdsForUser";
        /// <summary>
        /// Get completed user ids for a journey
        /// </summary>
        public const string GetCompletedUserIdsForJourney = "Journey.GetCompletedUserIdsForJourney";
        /// <summary>
        /// Get completed journeys those having certificates
        /// </summary>
        public const string GetCompletedJourneyDetailsWithCertificates = "Journey.GetCompletedJourneyDetailsWithCertificates";
        /// <summary>
        /// Get journeyId from moduleId
        /// </summary>
        public const string GetJourneyIdFromModuleId = "Journey.GetJourneyIdFromModuleId";
        /// <summary>
        /// Get boolean result if learner and module mapped to journey
        /// </summary>
        public const string CheckIfLearnerAndModuleMappedToJourney = "Journey.CheckIfLearnerAndModuleMappedToJourney";
        /// <summary>
        /// Get Journey User Status
        /// </summary>
        public const string GetJourneyUserStatus = "Journey.GetJourneyUserStatus";
        /// <summary>
        /// Revoke Journey User Points
        /// </summary>
        public const string RevokeJourneyUserPoints = "Journey.RevokeJourneyUserPoints";
        /// <summary>
        /// Is journey completed by user
        /// </summary>
        public const string IsJourneyCompletedByUser = "Journey.IsJourneyCompletedByUser";
        /// <summary>
        /// Get journey user certificate
        /// </summary>
        public const string GetJourneyUserCertificate = "Journey.GetJourneyUserCertificate";
        /// <summary>
        /// Get lock status for a module in all the journeys in which it present
        /// </summary>
        public const string GetJourneyModuleLockStatus = "Journey.GetJourneyModuleLockStatus";
        /// <summary>
        /// Delete Journey scorecards
        /// </summary>
        public const string DeleteJourneyScorecard = "Journey.DeleteJourneyScorecard";
        /// <summary>
        /// Remove users from scorecard
        /// </summary>
        public const string RemoveUsersFromScorecard = "Journey.RemoveUsersFromScorecard";
        /// <summary>
        /// Get journey list for module
        /// </summary>
        public const string GetJourneyListForModule = "Journey.GetJourneyListForModule";
        /// <summary>
        /// Get journey count for a user
        /// </summary>
        public const string GetUserJourneysCount = "Journey.GetUserJourneysCount";
        /// <summary>
        /// Update journey sequence
        /// </summary>
        public const string UpdateJourneySequence = "Journey.UpdateJourneySequence";
        /// <summary>
        /// Update journey summary
        /// </summary>
        public const string UpdateJourneySummary = "Journey.UpdateJourneySummary";
        /// <summary>
        /// Delete module from journey
        /// </summary>
        public const string DeleteModuleFromJourney = "Journey.DeleteModuleFromJourney";
        /// <summary>
        /// Get completed journey users count
        /// </summary>
        public const string GetCompletedJourneyUsersCount = "Journey.GetCompletedJourneyUsersCount";
        /// <summary>
        /// Update journey points
        /// </summary>
        public const string UpdateJourneyPoints = "Journey.UpdateJourneyPoints";
        /// <summary>
        /// Remove users from journey user summary
        /// </summary>
        public const string RemoveUsersFromJourneyUserSummary = "Journey.RemoveUsersFromJourneyUserSummary";
        /// <summary>
        /// Get journey ids from item
        /// </summary>
        public const string GetJourneyIdsFromItem = "Journey.GetJourneyIdsFromItem";
        /// <summary>
        /// Checks whether the user has access to the journey
        /// </summary>
        public const string CanUserAccessJourney = "Journey.CanUserAccessJourney";
        /// <summary>
        /// Get user details under journey
        /// </summary>
        public const string GetJourneyUsers = "Journey.GetJourneyUsers";
        /// <summary>
        /// Get journey ids mapped to a module
        /// </summary>
        public const string GetJourneyIdsMappedToModule = "Journey.GetJourneyIdsMappedToModule";
        /// <summary>
        /// Get journey completion analytics
        /// </summary>
        public const string GetJourneyCompletionAnalytics = "Journey.GetJourneyCompletionAnalytics";
        /// <summary>
        /// Checks whether the learner and module are mapped with any journey
        /// </summary>
        public const string IsLearnerAndModuleMappedToJourney = "Journey.IsLearnerAndModuleMappedToJourney";
        /// <summary>
        /// Get learner journey completion details
        /// </summary>
        public const string GetLearnerJourneyCompletionDetails = "Journey.GetLearnerJourneyCompletionDetails";
        /// <summary>
        /// Get journey module completion details
        /// </summary>
        public const string GetJourneyModuleCompletionDetails = "Journey.GetJourneyModuleCompletionDetails";
        /// <summary>
        /// Get journey start date list
        /// </summary>
        public const string GetJourneyStartDateList = "Journey.GetJourneyStartDateList";
        /// <summary>
        /// Get completion percentage for standard journey
        /// </summary>
        public const string GetCompletionPercentageForStandardJourney = "Journey.GetCompletionPercentageForStandardJourney";
        /// <summary>
        /// Get learning item ids
        /// </summary>
        public const string GetLearningItemIds = "Journey.GetLearningItemIds";
        /// <summary>
        /// Delete journey summary records
        /// </summary>
        public const string DeleteJourneySummaryRecords = "Journey.DeleteJourneySummaryRecords";
        /// <summary>
        /// Get module details in a journey
        /// </summary>
        public const string GetJourneyModuleDetails = "Journey.GetJourneyModuleDetails";
        /// <summary>
        /// Get artifact details in a journey
        /// </summary>
        public const string GetJourneyArtifactsDetails = "Journey.GetJourneyArtifactsDetails";
        /// <summary>
        /// Get evaluation details in a journey
        /// </summary>
        public const string GetJourneyEvaluationDetails = "Journey.GetJourneyEvaluationDetails";
        /// <summary>
        /// Get ojt details in a journey
        /// </summary>
        public const string GetJourneyOJTDetails = "Journey.GetJourneyOJTDetails";
        /// <summary>
        /// Get journey name
        /// </summary>
        public const string GetJourneyName = "Journey.GetJourneyName";
        /// <summary>
        /// The get journey user sub admin count
        /// </summary>
        public const string GetJourneyUserSubAdminCount = "Journey.GetJourneyUserSubAdminCount";
        /// <summary>
        /// The get mandatory items for journey
        /// </summary>
        public const string GetMandatoryItemsForJourney = "Journey.GetMandatoryItemsForJourney";
        /// <summary>
        /// The update journey summary for user
        /// </summary>
        public const string UpdateJourneySummaryForUser = "Journey.UpdateJourneySummaryForUser";
        /// <summary>
        /// This will fetch the basic info for Periodic email remainder 
        /// </summary>
        public const string GetJourneyInfo = "Journey.GetJourneyInfo";
        #endregion

        #region Users
        /// <summary>
        /// Update user session file name
        /// </summary>
        public const string UpdateUserSessionFileName = "User.UpdateUserSession";
        /// <summary>
        /// Update users status file name
        /// </summary>
        public const string UpdateUsersStatus = "User.UpdateUsersStatus";
        /// <summary>
        /// Bulk import user certificates file name
        /// </summary>
        public const string BulkInsertCertificates = "User.BulkInsertCertificates";
        /// <summary>
        /// Gets users with their reportees
        /// </summary>
        public const string GetUsersWithReportees = "User.GetUsersWithReportees";
        /// <summary>
        /// Get user profile update restriction settings
        /// </summary>
        public const string GetUserProfileUpdateSettings = "User.GetUserProfileUpdateSettings";
        /// <summary>
        /// Checks whether user profile update is restricted in the instance
        /// </summary>
        public const string IsProfileUpdateRestricted = "User.IsProfileUpdateRestricted";
        /// <summary>
        /// Get user name using id
        /// </summary>
        public const string GetUserNamesFromUserIdsFileName = "User.GetUserNamesFromUserIds";
        /// <summary>
        /// Get users details from the allowed user statuses
        /// </summary>
        public const string GetUsersFromAllowedStatus = "User.GetUsersFromAllowedStatus";
        /// <summary>
        /// Get allowed udf values for an admin
        /// </summary>
        public const string GetAllowedUDFValues = "User.GetAllowedUDFValues";
        /// <summary>
        /// Get all user details
        /// </summary>
        public const string GetAllUserDetails = "User.GetAllUserDetails";
        /// <summary>
        /// Get user details from user name or email
        /// </summary>
        public const string GetUserDetailsFromUserNameOrEmail = "User.GetUserDetailsFromUserNameOrEmail";
        /// <summary>
        /// Get manager details from user ids
        /// </summary>
        public const string GetManagerDetailsFromUserId = "User.GetManagerDetailsFromUserId";
        /// <summary>
        /// Get udf list
        /// </summary>
        public const string GetUDFList = "User.GetUDFList";
        /// <summary>
        /// Get active users details
        /// </summary>
        public const string GetActiveUsersDetails = "User.GetActiveUsersDetails";
        /// <summary>
        /// Get all active users details
        /// </summary>
        public const string GetAllActiveUsersDetails = "User.GetAllActiveUsersDetails";
        /// <summary>
        /// Gets the count of unused user accounts in the platform
        /// </summary>
        public const string GetUnusedUserAccountsCount = "User.GetUnusedUserAccountsCount";
        /// <summary>
        /// Gets the list of unused user accounts in the platform
        /// </summary>
        public const string GetNotUsedUsersList = "User.GetNotUsedUsersList";
        /// <summary>
        /// Get unused user details in the platform
        /// </summary>
        public const string GetUnusedUserDetails = "User.GetUnusedUserDetails";
        /// <summary>
        /// Get user details with valid email
        /// </summary>
        public const string GetValidEmailUserDetailsFileName = "User.GetValidEmailUserDetails";
        /// <summary>
        /// Get user details with manager id
        /// </summary>
        public const string GetUserWIthManagerIdFileName = "User.GetUserWIthManagerId";
        /// <summary>
        /// TO get organization meta value by udf
        /// </summary>
        public const string GetOrganizationMetaValueByUDFFileName = "User.GetOrganizationMetaValueByUDF";
        /// <summary>
        /// Save manager to users
        /// </summary>
        public const string SaveManagersToUsers = "User.SaveManagersToUsers";
        /// <summary>
        /// Get assignment graded users
        /// </summary>
        public const string GetAssignmentGradedUsers = "User.GetAssignmentGradedUsers";
        /// <summary>
        /// Get user names mapper list
        /// </summary>
        public const string GetUserNamesMapperList = "User.GetUserNamesMapperList";
        /// <summary>
        /// Get user certificate details
        /// </summary>
        public const string GetUserCertificateDetails = "User.GetUserCertificateDetails";
        /// <summary>
        /// Get User Language Preference
        /// </summary>
        public const string GetUserLanguagePreference = "User.GetUserLanguagePreference";
        /// <summary>
        /// Get all super admin user ids in the platform
        /// </summary>
        public const string GetAllSuperAdminUserIds = "User.GetAllSuperAdminUserIds";
        /// <summary>
        /// Get super admin users from the input
        /// </summary>
        public const string GetSuperAdminUsers = "User.GetSuperAdminUsers";
        /// <summary>
        /// Get users with email id
        /// </summary>
        public const string GetUsersWithEmailId = "User.GetUsersWithEmailId";
        /// <summary>
        /// Get user preferred language
        /// </summary>
        public const string GetUserPreferredLanguage = "User.GetUserPreferredLanguage";
        /// <summary>
        /// Get user details
        /// </summary>
        public const string GetUserDetails = "User.GetUserDetails";
        /// <summary>
        /// Get user details from user ids
        /// </summary>
        public const string GetUserDetailsFromUserIds = "User.GetUserDetailsFromUserIds";
        /// <summary>
        /// Get display name of user
        /// </summary>
        public const string GetDisplayName = "User.GetDisplayName";
        /// <summary>
        /// Get user base details
        /// </summary>
        public const string GetUsersBaseInfo = "User.GetUsersBaseInfo";
        /// <summary>
        /// Get users with mobile number
        /// </summary>
        public const string GetUsersWithMobileNumber = "User.GetUsersWithMobileNumber";
        /// <summary>
        /// Get user details with email
        /// </summary>
        public const string GetUserDetailsWithEmail = "User.GetUserDetailsWithEmail";
        /// <summary>
        /// Get user preferred language details
        /// </summary>
        public const string GetUserPreferredLanguageDetails = "User.GetUserPreferredLanguageDetails";
        /// <summary>
        /// Insert user meta data
        /// </summary>
        public const string InsertUserMetaData = "User.InsertUserMetaData";
        /// <summary>
        /// Get manager list
        /// </summary>
        public const string GetManagerList = "User.GetManagerList";
        /// <summary>
        /// The get users details by user ids
        /// </summary>
        public const string GetUsersDetailsByUserIDs = "User.GetUsersDetailsByUserIDs";
        /// <summary>
        /// Manage manager mapping for a given user
        /// </summary>
        public const string ManageManagerMappingForUser = "User.ManageManagerMappingForUser";
        /// <summary>
        /// Create users details in master db
        /// </summary>
        public const string CreateUsersInMasterDB = "User.CreateUsersInMasterDB";
        /// <summary>
        /// Update users details in master db
        /// </summary>
        public const string UpdateUsersInMasterDB = "User.UpdateUsersInMasterDB";
        /// <summary>
        /// Get Udf value for user by user Id
        /// </summary>
        public const string GetUdfValueForUserById = "User.GetUdfValueForUserById";
        /// <summary>
        /// Check if Email and mobile number exists
        /// </summary>
        public const string CheckIfEmailAndMobileNumberExists = "User.CheckIfEmailAndMobileNumberExists";


        #endregion

        #region Buzz Posts
        /// <summary>
        /// Delete buzz post by Id file name
        /// </summary>
        public const string DeleteBuzzPostById = "Buzz.DeleteBuzzPostById";
        /// <summary>
        /// Save buzz post audience
        /// </summary>
        public const string SaveBuzzPostAudience = "Buzz.SaveBuzzPostAudience";
        /// <summary>
        /// Get buzz post attchments
        /// </summary>
        public const string GetBuzzPostAttachments = "Buzz.GetBuzzPostAttachments";
        /// <summary>
        /// Get buzz post comments
        /// </summary>
        public const string GetBuzzPostComments = "Buzz.GetBuzzPostComments";
        /// <summary>
        /// Get buzz post viewers
        /// </summary>
        public const string GetBuzzPostViewers = "Buzz.GetBuzzPostViewers";
        /// <summary>
        /// Get buzz post audiences
        /// </summary>
        public const string GetBuzzPostAudiences = "Buzz.GetBuzzPostAudiences";
        /// <summary>
        /// The save buzz post view
        /// </summary>
        public const string SaveBuzzPostView = "Buzz.SaveBuzzPostView";
        /// <summary>
        /// The update buzz post reply count by identifier
        /// </summary>
        public const string UpdateBuzzPostReplyCountById = "Buzz.UpdateBuzzPostReplyCountById";
        /// <summary>
        /// The get buzz post audience w ith org meta
        /// </summary>
        public const string GetBuzzPostAudienceWithOrgMeta = "Buzz.GetBuzzPostAudienceWithOrgMeta";
        #endregion

        #region OJT
        /// <summary>
        /// Get user certificate for OJT file name
        /// </summary>
        public const string GetOJTUserCertificate = "OJT.GetOJTUserCertificate";
        /// <summary>
        /// Get OJT completion certificates
        /// </summary>
        public const string GetOJTCompletionCertificates = "OJT.GetOJTCompletionCertificates";
        /// <summary>
        /// Get ojt details by ojt ids json
        /// </summary>
        public const string GetOJTDetailsByOJTIds = "OJT.GetOJTDetailsByOJTIds";
        /// <summary>
        /// Get completed ojt ids for a user
        /// </summary>
        public const string GetCompletedOJTIdsByUser = "OJT.GetCompletedOJTIdsByUser";
        /// <summary>
        /// Get ojt mentor mentee user ids
        /// </summary>
        public const string GetOJTMentorMenteeIds = "OJT.GetOJTMentorMenteeIds";
        /// <summary>
        /// Get ojt count for user
        /// </summary>
        public const string GetOJTCountForUser = "OJT.GetOJTCountForUser";
        /// <summary>
        /// Checks whether the OJT is completed
        /// </summary>
        public const string IsOJTCompleted = "OJT.IsOJTCompleted";
        /// <summary>
        /// Get learner ojt completion details
        /// </summary>
        public const string GetLearnerOJTCompletionDetails = "OJT.GetLearnerOJTCompletionDetails";
        /// <summary>
        /// Get ojt details
        /// </summary>
        public const string GetOJTDetails = "OJT.GetOJTDetails";
        #endregion

        #region Common
        /// <summary>
        /// Checks whether the permission to show user details is enabled in the instance
        /// </summary>
        public const string IsShowUserDetailsEnabled = "Common.IsShowUserDetailsEnabled";
        /// <summary>
        /// Checks whether creator economy enabled in the instance
        /// </summary>
        public const string IsCreatorEconomyEnabledFileName = "Common.IsCreatorEconomyEnabled";
        /// <summary>
        /// Get dbpointers by region
        /// </summary>
        public const string GetDbPointersByRegion = "Common.GetDbPointersByRegion";
        /// <summary>
        /// Get terminology strings
        /// </summary>
        public const string GetTerminologyStrings = "Common.GetTerminologyStrings";
        /// <summary>
        /// Get payment overdue details
        /// </summary>
        public const string GetPaymentOverdue = "Common.GetPaymentOverdue";
        /// <summary>
        /// Update License Consumed by license type
        /// </summary>
        public const string UpdateLicenseConsumedByLicenseType = "Common.UpdateLicenseConsumedByLicenseType";
        /// <summary>
        /// Get customer license details
        /// </summary>
        public const string GetCustomerLicenseDetails = "Common.GetCustomerLicenseDetails";
        /// <summary>
        /// Is multi skill tagging enabled
        /// </summary>
        public const string IsMultiSkillTaggingEnabled = "Common.IsMultiSkillTaggingEnabled";
        /// <summary>
        /// Get User's initial license value
        /// </summary>
        public const string GetInitialUserLicense = "Common.GetInitialUserLicense";

        #endregion

        #region Evaluations
        /// <summary>
        /// To get learner pending survey file name
        /// </summary>
        public const string GetLearnerPendingSurveysFileName = "Evaluations.GetLearnerPendingSurveys";
        /// <summary>
        /// Get evaluation status of user
        /// </summary>
        public const string GetEvaluationStatusOfUser = "Evaluations.GetEvaluationStatusOfUser";
        /// <summary>
        /// Get evaluation user run status
        /// </summary>
        public const string GetEvaluationUserRunStatus = "Evaluations.GetEvaluationUserRunStatus";
        #endregion

        #region Notifications
        /// <summary>
        /// Check whatsapp config is enable file name
        /// </summary>
        public const string CheckWhatsAppConfigurationIsEnabledFileNmae = "Notifications.IsWhatsAppConfigurationIsEnabled";
        /// <summary>
        /// Check whatsapp notification is enable by type file name
        /// </summary>
        public const string CheckWhatAppNotificationEnabledByTypeFilename = "Notifications.CheckWhatAppNotificationEnabledByType";
        /// <summary>
        /// Check sms notification is enable by type file name
        /// </summary>
        public const string CheckSmsNotificationIsEnabledByTypeFilename = "Notifications.CheckSmsNotificationIsEnabledByType";
        #endregion

        #region Modules
        /// <summary>
        /// Get completed module details by user id
        /// </summary>
        public const string GetCompletedModulesByUser = "Module.GetCompletedModulesByUser";
        /// <summary>
        /// Get module details from the module ids json
        /// </summary>
        public const string GetModuleDetailsFromModuleIds = "Module.GetModuleDetailsFromModuleIds";
        /// <summary>
        /// Update the estimation duration of self-paced module
        /// </summary>
        public const string UpdateSelfPacedActivityDuration = "Module.UpdateSelfPacedActivityDuration";
        /// <summary>
        /// The get module details for user
        /// </summary>
        public const string GetModuleDetailsForUserId = "Module.GetModuleDetailsForUserId";
        /// <summary>
        /// Insert to Module Activity Mapping Deleted table when activity is deleted
        /// </summary>
        public const string InsertToModuleActivityMappingDeleted = "Module.InsertToModuleActivityMappingDeleted";
        /// <summary>
        /// Delete from Module Activity Mapping table when activity is deleted
        /// </summary>
        public const string DeleteFromModuleActivityMapping = "Module.DeleteFromModuleActivityMapping";
        /// <summary>
        /// Get Module Info for a User
        /// </summary>
        public const string GetModuleStatusForAUser = "Module.GetModuleStatusForAUser";
        /// <summary>
        /// Get module completion due date and IsComplete
        /// </summary>
        public const string GetModuleCompletionDueDateandIsComplete = "Module.GetModuleCompletionDueDateandIsComplete";
        /// <summary>
        /// Get module record
        /// </summary>
        public const string GetModuleRecord = "Module.GetModuleRecord";
        /// <summary>
        /// Get view source for module user
        /// </summary>
        public const string GetViewSourceForModuleUser = "Module.GetViewSourceForModuleUser";
        /// <summary>
        /// Update versioning related columns on module creation
        /// </summary>
        public const string UpdateVersioningDetailsOnModuleCreation = "Module.UpdateVersioningDetailsOnModuleCreation";
        /// <summary>
        /// Update versioning related columns on module creation
        /// </summary>
        public const string GetLeaderBoardOverRideRecordsForModules = "Module.GetLeaderBoardOverRideRecordsForModules";
        /// <summary>
        /// Get completed module ids
        /// </summary>
        public const string GetCompletedModules = "Module.GetCompletedModules";
        /// <summary>
        /// Get prerequisite module details
        /// </summary>
        public const string GetPrerequisiteModuleDetails = "Module.GetPrerequisiteModuleDetails";
        /// <summary>
        /// Get parent module id
        /// </summary>
        public const string GetParentModuleId = "Module.GetParentModuleId";
        /// <summary>
        /// Get module version details
        /// </summary>
        public const string GetModuleVersionDetails = "Module.GetModuleVersionDetails";
        /// <summary>
        /// Get max version number of module
        /// </summary>
        public const string GetMaxVersionNumberOfModule = "Module.GetMaxVersionNumberOfModule";
        /// <summary>
        /// Get module version id
        /// </summary>
        public const string GetModuleVersionId = "Module.GetModuleVersionId";
        /// <summary>
        /// Get versions of module
        /// </summary>
        public const string GetAvailableVersionsOfModule = "Module.GetAvailableVersionsOfModule";
        /// <summary>
        /// Get max and enrolled module versions of learner
        /// </summary>
        public const string GetMaxAndEnrolledModuleVersionsForLearner = "Module.GetMaxAndEnrolledModuleVersionsForLearner";
        /// <summary>
        /// Checks whether any version of the module completed
        /// </summary>
        public const string IsAnyModuleVersionCompleted = "Module.IsAnyModuleVersionCompleted";
        /// <summary>
        /// Get module and survey details
        /// </summary>
        public const string GetModuleAndSurveyDetails = "Module.GetModuleAndSurveyDetails";
        /// <summary>
        /// Get module details of maximum version
        /// </summary>
        public const string GetMaxVersionDetails = "Module.GetMaxVersionDetails";
        /// <summary>
        /// Get max version of all module ids
        /// </summary>
        public const string GetAllMaxVersionModuleIds = "Module.GetAllMaxVersionModuleIds";
        /// <summary>
        /// Get new quiz ids in a module
        /// </summary>
        public const string GetQuizV2IdsByModule = "Module.GetQuizV2IdsByModule";
        /// <summary>
        /// Get module id of a maximum version
        /// </summary>
        public const string GetMaxVersionModuleId = "Module.GetMaxVersionModuleId";
        /// <summary>
        /// Get version details for module
        /// </summary>
        public const string GetVersionDetailForModule = "Module.GetVersionDetailForModule";
        /// <summary>
        /// Get mooc provider id by provider name
        /// </summary>
        public const string GetMOOCProviderIdByProviderName = "Module.GetMOOCProviderIdByProviderName";
        /// <summary>
        /// Add module unenrollment log
        /// </summary>
        public const string AddModuleUnenrollmentLog = "Module.AddModuleUnenrollmentLog";
        /// <summary>
        /// Get module details by activity id
        /// </summary>
        public const string GetModuleInfoByActivityId = "Module.GetModuleInfoByActivityId";
        /// <summary>
        /// Update prerequisite module
        /// </summary>
        public const string UpdatePrerequisitemodule = "Module.UpdatePrerequisitemodule";
        /// <summary>
        /// Update max version of a module
        /// </summary>
        public const string UpdateMaxVersionOfModule = "Module.UpdateMaxVersionOfModule";
        /// <summary>
        /// Get trainer calendar modules
        /// </summary>
        public const string GetTrainerCalendarModules = "Module.GetTrainerCalendarModules";
        /// <summary>
        /// Get learner calendar modules
        /// </summary>
        public const string GetLearnerCalendarModules = "Module.GetLearnerCalendarModules";
        /// <summary>
        /// Updates module assessment score
        /// </summary>
        public const string UpdateModuleAssessmentScore = "Module.UpdateModuleAssessmentScore";
        /// <summary>
        /// Get UDF values for MOOC partner
        /// </summary>
        public const string GetUDFValuesForMOOCPartner = "Module.GetUDFValuesForMOOCPartner";
        /// <summary>
        /// Get hosted module completion points
        /// </summary>
        public const string GetHostedModuleCompletionPoints = "Module.GetHostedModuleCompletionPoints";
        /// <summary>
        /// Get self paced module completion points
        /// </summary>
        public const string GetSelfpacedModuleCompletionPoints = "Module.GetSelfpacedModuleCompletionPoints";
        /// <summary>
        /// Get self paced module early completion points
        /// </summary>
        public const string GetSelfpacedModuleEarlyCompletionPoints = "Module.GetSelfpacedModuleEarlyCompletionPoints";
        /// <summary>
        /// Update the view source for the module
        /// </summary>
        public const string UpdateViewSourceForModule = "Module.UpdateViewSourceForModule";
        /// <summary>
        /// Get session record ids
        /// </summary>
        public const string GetSessionRecordIds = "Module.GetSessionRecordIds";
        /// <summary>
        /// Get module details
        /// </summary>
        public const string GetModuleDetails = "Module.GetModuleDetails";
        /// <summary>
        /// Get user ids to assign module
        /// </summary>
        public const string GetUserIdsToAssignModule = "Module.GetUserIdsToAssignModule";
        /// <summary>
        /// Get module information
        /// </summary>
        public const string GetModuleInfo = "Module.GetModuleInfo";
        /// <summary>
        /// Get module audience details
        /// </summary>
        public const string GetModuleAudienceDetails = "Module.GetModuleAudienceDetails";
        /// <summary>
        /// Updates module module audience data
        /// </summary>
        public const string UpdateModuleAudienceRecord = "Module.UpdateModuleAudienceRecord";
        /// <summary>
        /// Creates new module audience record
        /// </summary>
        public const string CreateNewAudience = "Module.CreateNewAudience";
        /// <summary>
        /// Checks whether the module mapped in any journey
        /// </summary>
        public const string IsModuleMappedToJourney = "Module.IsModuleMappedToJourney";
        /// <summary>
        /// Get user details enrolled in a module
        /// </summary>
        public const string GetUsersUnderModule = "Module.GetUsersUnderModule";
        /// <summary>
        /// Add module bulk unenrollment log
        /// </summary>
        public const string AddModuleBulkUnenrollmentLog = "Module.AddModuleBulkUnenrollmentLog";
        /// <summary>
        /// Delete module audience archive and invitee record
        /// </summary>
        public const string DeleteModuleAudienceArchiveAndInviteeRecord = "Module.DeleteModuleAudienceArchiveAndInviteeRecord";
        /// <summary>
        /// Get module attribute values
        /// </summary>
        public const string GetModuleAttributeValues = "Module.GetModuleAttributeValues";
        /// <summary>
        /// Get module activity view count
        /// </summary>
        public const string GetModuleActivityViewCount = "Module.GetModuleActivityViewCount";
        /// <summary>
        /// Updates module enrollment setting
        /// </summary>
        public const string UpdateModuleEnrollmentSetting = "Module.UpdateModuleEnrollmentSetting";
        /// <summary>
        /// Remove users from module nomination invitee
        /// </summary>
        public const string RemoveUserFromModuleNominationInvitee = "Module.RemoveUserFromModuleNominationInvitee";
        /// <summary>
        /// Updates latest remedial module id
        /// </summary>
        public const string UpdateLatestRemedialModuleId = "Module.UpdateLatestRemedialModuleId";
        /// <summary>
        /// Get modules for remedial
        /// </summary>
        public const string GetModulesForRemedial = "Module.GetModulesForRemedial";
        /// <summary>
        /// Get recommended modules for topic
        /// </summary>
        public const string GetRecommendedModulesForTopic = "Module.GetRecommendedModulesForTopic";
        /// <summary>
        /// Get learner module completion details
        /// </summary>
        public const string GetLearnerModuleCompletionDetails = "Module.GetLearnerModuleCompletionDetails";
        /// <summary>
        /// Get module name
        /// </summary>
        public const string GetModuleName = "Module.GetModuleName";
        /// <summary>
        /// Get archived module id
        /// </summary>
        public const string GetArchivedModuleId = "Module.GetArchivedModuleId";
        /// <summary>
        /// Remove users from module nomination invitees
        /// </summary>
        public const string RemoveUsersFromModuleNominationInvitees = "Module.RemoveUsersFromModuleNominationInvitees";
        /// <summary>
        /// Remove users from module audience
        /// </summary>
        public const string RemoveUsersFromModuleAudience = "Module.RemoveUsersFromModuleAudience";
        /// <summary>
        /// The update webhook response for user
        /// </summary>
        public const string UpdateWebhookResponseForUser = "Module.UpdateWebhookResponseForUser";
        /// <summary>
        /// The get module completed users by user ids
        /// </summary>
        public const string GetModuleCompletedUsersByUserIds = "Module.GetModuleCompletedUsersByUserIds";
        /// <summary>
        /// Get all modules for reset
        /// </summary>
        public const string GetAllModulesForReset = "Module.GetAllModulesForReset";
        /// <summary>
        /// Get mooc modules details
        /// </summary>
        public const string GetMOOCModulesDetails = "Module.GetMOOCModulesDetails";
        /// <summary>
        /// Get module audiences details from user ids and module ids
        /// </summary>
        public const string GetModuleAudiencesDetailsFromUserIdsAndModuleIds = "Module.GetModuleAudiencesDetailsFromUserIdsAndModuleIds";
        /// <summary>
        /// Insert module audience details
        /// </summary>
        public const string InsertModuleAudienceDetails = "Module.InsertModuleAudienceDetails";
        /// <summary>
        /// Updates module audience details
        /// </summary>
        public const string UpdateModuleAudienceDetails = "Module.UpdateModuleAudienceDetails";
        /// <summary>
        /// Updates learning context
        /// </summary>
        public const string UpdateLearningContext = "Module.UpdateLearningContext";
        /// <summary>
        /// query to check module has started on
        /// </summary>
        public const string CheckModuleHasStartedOn = "Module.CheckModuleHasStartedOn";
        /// <summary>
        /// Removes all the activity records of the learner for a module
        /// </summary>
        public const string RemoveActivityDataOfModuleUser = "Module.RemoveActivityDataOfModuleUser";
        /// <summary>
        /// Update due date for module audiences
        /// </summary>
        public const string UpdateDueDateForModuleAudiences = "Module.UpdateDueDateForModuleAudiences";
        /// <summary>
        /// Get Reportees module enrollment details
        /// </summary>
        public const string GetReporteesModuleEnrollmentDetails = "Module.GetReporteesModuleEnrollmentDetails";
        /// <summary>
        /// Get module attribute values
        /// </summary>
        public const string IsSurveyEnabled = "Module.IsSurveyEnabled";
        /// <summary>
        /// Reset the module due date for learners
        /// </summary>
        public const string ResetModuleDueDateForLearners = "Module.ResetModuleDueDateForLearners";
        /// <summary>
        /// Get prerequisite module completion status
        /// </summary>
        public const string GetPreRequisiteModuleCompletionStatus = "Module.GetPreRequisiteModuleCompletionStatus";
        /// <summary>
        /// Gets the modules and artifacts mapped in snapshot table.
        /// </summary>
        public const string GetModuleRecordsForReclassifiedSkill = "Module.GetModuleRecordsForReclassifiedSkill";
        /// <summary>
        /// This will get the module count for theuser from skill master view
        /// </summary>
        public const string GetModuleCountFromSkillMaster = "Module.GetModuleCountFromSkillMaster";
        #endregion

        #region Activity
        /// <summary>
        /// Get Group Ids from Activity Id and Group Id
        /// </summary>
        public const string GetGroupActivityIds = "Activity.GetGroupActivityIds";
        /// <summary>
        /// Insert values to Leaner Activity Analytics
        /// </summary>
        public const string InsertToLearnerActivityAnalytics = "Activity.InsertToLearnerActivityAnalytics";
        /// <summary>
        /// Get User List And Insert To Learner Activity Analytics
        /// </summary>
        public const string GetAndInsertUserlistForAnActivity = "Activity.GetAndInsertUserlistForAnActivity";
        /// <summary>
        /// Get Activity Status
        /// </summary>
        public const string GetActivityStatus = "Activity.GetActivityStatus";
        /// <summary>
        /// Get Activity Type from Activity Id
        /// </summary>
        public const string GetActivityTypeFromActivityId = "Activity.GetActivityTypeFromActivityId";
        /// <summary>
        /// Get Quiz Result for a User by ActivityId
        /// </summary>
        public const string GetQuizResultForAUserByActivity = "Activity.GetQuizResultForAUserByActivity";
        /// <summary>
        /// Update hideUrl Setting for Activities
        /// </summary>
        public const string UpdateHideUrlSetting = "Activity.UpdateHideUrlSetting";
        /// <summary>
        /// Update activities
        /// </summary>
        public const string UpdateActivities = "Activity.UpdateActivities";
        /// <summary>
        /// Checks whether the activity is completed by user or not
        /// </summary>
        public const string IsActivityCompleted = "Activity.IsActivityCompleted";
        /// <summary>
        /// Get Activity info
        /// </summary>
        public const string GetActivityInfo = "Activity.GetActivityInfo";
        /// <summary>
        /// Get Activity max score points
        /// </summary>
        public const string GetActivityMaxScorePoints = "Activity.GetActivityMaxScorePoints";
        /// <summary>
        /// Get Activity completion points
        /// </summary>
        public const string GetActivityCompletionPoints = "Activity.GetActivityCompletionPoints";
        /// <summary>
        /// Delete module activity mapping
        /// </summary>
        public const string DeleteModuleActivityMapping = "Activity.DeleteModuleActivityMapping";
        /// <summary>
        /// Checks whether any activity is mandatory in a module
        /// </summary>
        public const string IsAnyActivityMandatoryInModule = "Activity.IsAnyActivityMandatoryInModule";
        /// <summary>
        /// Updates activity meta data
        /// </summary>
        public const string UpdateActivityParsedMeta = "Activity.UpdateActivityParsedMeta";
        /// <summary>
        /// Get Activities under module
        /// </summary>
        public const string GetActivitiesUnderModule = "Activity.GetActivitiesUnderModule";
        /// <summary>
        /// Get document analytics
        /// </summary>
        public const string GetDocumentAnalytics = "Activity.GetDocumentAnalytics";
        /// <summary>
        /// The get score for learner activity by activity identifier
        /// </summary>
        public const string GetScoreForLearnerActivityByActivityId = "Activity.GetScoreForLearnerActivityByActivityId";
        /// <summary>
        /// The get learner activity completion by precentage
        /// </summary>
        public const string GetLearnerActivityCompletionByPrecentage = "Activity.GetLearnerActivityCompletionByPrecentage";
        /// <summary>
        /// To delete the learner Activity analytics
        /// </summary>
        public const string DeleteLearnerActivityAnalytics = "Activity.DeleteLearnerActivityAnalytics";
        /// <summary>
        /// Get all group activities id of a module
        /// </summary>
        public const string GetAllGroupActivityIdsOfaModule = "Activity.GetAllGroupActivityIdsOfaModule";
        #endregion

        #region Certificate
        /// <summary>
        /// Delete Module Certificates for the users
        /// </summary>
        public const string DeleteModuleCertificate = "Certificate.DeleteModuleCertificate";
        /// <summary>
        /// Get existing certificate
        /// </summary>
        public const string GetExistingCertificate = "Certificate.GetExistingCertificate";
        /// <summary>
        /// Get certificate configs
        /// </summary>
        public const string GetCertificateConfigs = "Certificate.GetCertificateConfigs";
        /// <summary>
        /// Get certificate configs by template id
        /// </summary>
        public const string GetCertificateConfigByTemplateId = "Certificate.GetCertificateConfigByTemplateId";
        /// <summary>
        /// Create user certificate entry
        /// </summary>
        public const string CreateUserCertificateEntry = "Certificate.CreateUserCertificateEntry";
        /// <summary>
        /// Get user module certificate
        /// </summary>
        public const string GetUserModuleCertificate = "Certificate.GetUserModuleCertificate";
        /// <summary>
        /// Get user module certificate for encrypted db
        /// </summary>
        public const string GetUserModuleCertificateForEncryptedDb = "Certificate.GetUserModuleCertificateForEncryptedDb";
        /// <summary>
        /// Checks whether certificate is enabled or not based on certificate type
        /// </summary>
        public const string IsCertificateEnabled = "Certificate.IsCertificateEnabled";
        /// <summary>
        /// Get completed learner ids for internal module certificate
        /// </summary>
        public const string GetCompletedLearnerIdsForInternalModuleCertficate = "Certificate.GetCompletedLearnerIdsForInternalModuleCertficate";
        /// <summary>
        /// Get completed learner ids for journey certificate
        /// </summary>
        public const string GetCompletedLearnerIdsForJourneyCertficate = "Certificate.GetCompletedLearnerIdsForJourneyCertficate";
        /// <summary>
        /// Get completed learner ids for OJT certificate
        /// </summary>
        public const string GetCompletedLearnerIdsForOJTCertficate = "Certificate.GetCompletedLearnerIdsForOJTCertficate";
        /// <summary>
        /// Get certificate designs
        /// </summary>
        public const string GetCertificateDesigns = "Certificate.GetCertificateDesigns";
        /// <summary>
        /// Bulk certificate insert by entities
        /// </summary>
        public const string BulkUserCertificateInsertByEntities = "Certificate.BulkUserCertificateInsertByEntities";
        /// <summary>
        /// Get module details for certificate
        /// </summary>
        public const string GetModuleDetailsForCertificate = "Certificate.GetModuleDetailsForCertificate";
        /// <summary>
        /// Get journey details for certificate
        /// </summary>
        public const string GetJourneyDetailsForCertificate = "Certificate.GetJourneyDetailsForCertificate";
        /// <summary>
        /// Get OJT details for certificate
        /// </summary>
        public const string GetOJTDetailsForCertificate = "Certificate.GetOJTDetailsForCertificate";
        #endregion

        #region Leaderboard
        /// <summary>
        /// Check if leader board log exists
        /// </summary>
        public const string IsLeaderboardLogExist = "Leaderboard.IsLeaderboardLogExist";
        /// <summary>
        /// Get leaderboard override point
        /// </summary>
        public const string GetLeaderboardOverridePoint = "Leaderboard.GetLeaderboardOverridePoint";
        /// <summary>
        /// Get leaderboard recompute data for live module users
        /// </summary>
        public const string GetLeaderboardRecomputeDataForLiveModuleUsers = "Leaderboard.GetLeaderboardRecomputeDataForLiveModuleUsers";
        /// <summary>
        /// Get leaderboard point definitions
        /// </summary>
        public const string GetLeaderboardPointDefinitions = "Leaderboard.GetLeaderboardPointDefinitions";
        /// <summary>
        /// Get leaderboard override record
        /// </summary>
        public const string GetLeaderboardOverrideRecord = "Leaderboard.GetLeaderboardOverrideRecord";
        /// <summary>
        /// Updates leaderboard log records
        /// </summary>
        public const string UpdateLeaderboardLog = "Leaderboard.UpdateLeaderboardLog";
        /// <summary>
        /// Updates leaderboard points
        /// </summary>
        public const string UpdateLeaderboardPointsOverride = "Leaderboard.UpdateLeaderboardPointsOverride";
        /// <summary>
        /// Get leaderboard points for journey completion
        /// </summary>
        public const string GetJourneyCompletionLeaderboardPoints = "Leaderboard.GetJourneyCompletionLeaderboardPoints";
        /// <summary>
        /// Add custom leaderboard point definitions
        /// </summary>
        public const string AddCustomLeaderboardPointDefinitions = "Leaderboard.AddCustomLeaderboardPointDefinitions";
        /// <summary>
        /// Updates custom leaderboard point definitions
        /// </summary>
        public const string UpdateCustomLeaderboardPointDefinitions = "Leaderboard.UpdateCustomLeaderboardPointDefinitions";
        /// <summary>
        /// Delete custom leaderboard point definitions
        /// </summary>
        public const string DeleteCustomLeaderboardPointDefinitions = "Leaderboard.DeleteCustomLeaderboardPointDefinitions";
        /// <summary>
        /// Updates user score for custom leaderboard point definitions
        /// </summary>
        public const string UpdateUserScoreForCustomLeaderboardPointDefinitons = "Leaderboard.UpdateUserScoreForCustomLeaderboardPointDefinitons";
        /// <summary>
        /// The remove leaderboard rewards
        /// </summary>
        public const string RemoveLeaderboardRewards = "Leaderboard.RemoveLeaderboardRewards";
        /// <summary>
        /// The remove reward for quiz
        /// </summary>
        public const string RemoveRewardForQuiz = "Leaderboard.RemoveRewardForQuiz";
        #endregion

        #region Classroom
        /// <summary>
        /// Get classroom batch details
        /// </summary>
        public const string GetClassroomBatchStatus = "Classroom.GetClassroomBatchStatus";
        /// <summary>
        /// Get user join details in ILT session
        /// </summary>
        public const string GetUserJoinDetailsForILTSession = "Classroom.GetUserJoinDetailsForILTSession";
        /// <summary>
        /// Get confirmed batch audiences in ILT module
        /// </summary>
        public const string GetConfirmedBatchAudiences = "Classroom.GetConfirmedBatchAudiences";
        /// <summary>
        /// Checks whether ILT batch has multiple audiences
        /// </summary>
        public const string IsBatchWithMultipleAudience = "Classroom.IsBatchWithMultipleAudience";
        /// <summary>
        /// Update classroom module audience details
        /// </summary>
        public const string UpdateClassroomModuleAudience = "Classroom.UpdateClassroomModuleAudience";
        /// <summary>
        /// Update classroom module participationLog details
        /// </summary>
        public const string UpdateParticipationLog = "Classroom.UpdateParticipationLog";
        /// <summary>
        /// Get classroom audience details
        /// </summary>
        public const string GetClassroomAudiences = "Classroom.GetClassroomAudiences";
        /// <summary>
        /// Checks whether strict adherence is required for learners
        /// </summary>
        public const string IsStrictAdherenceForLearners = "Classroom.IsStrictAdherenceForLearners";
        /// <summary>
        /// Get batch location
        /// </summary>
        public const string GetBatchLocation = "Classroom.GetBatchLocation";
        /// <summary>
        /// Get module batch details
        /// </summary>
        public const string GetModuleBatches = "Classroom.GetModuleBatches";
        /// <summary>
        /// Get module batch details for batch creator
        /// </summary>
        public const string GetModuleBatchesForBatchCreator = "Classroom.GetModuleBatchesForBatchCreator";
        /// <summary>
        /// Get module batch details for only instructor
        /// </summary>
        public const string GetModuleBatchesForInstructor = "Classroom.GetModuleBatchesForInstructor";
        /// <summary>
        /// Get instructor ILT modules
        /// </summary>
        public const string GetInstructorILTModules = "Classroom.GetInstructorILTModules";
        /// <summary>
        /// Get classroom module details
        /// </summary>
        public const string GetClassroomModuleDetails = "Classroom.GetClassroomModuleDetails";
        /// <summary>
        /// Get ILT batch instructors
        /// </summary>
        public const string GetILTBatchInstructors = "Classroom.GetILTBatchInstructors";
        /// <summary>
        /// Get Invitees record
        /// </summary>
        public const string GetInviteesRecord = "Classroom.GetInviteesRecord";
        /// <summary>
        /// Get Invitees record for exporting participants
        /// </summary>
        public const string GetInviteesRecordForExportParticipants = "Classroom.GetInviteesRecordForExportParticipants";
        /// <summary>
        /// Get buzz posts for batch participants
        /// </summary>
        public const string GetBuzzPostsForBatchParticipants = "Classroom.GetBuzzPostsForBatchParticipants";
        /// <summary>
        /// Get users present in batch
        /// </summary>
        public const string GetUsersPresentInBatch = "Classroom.GetUsersPresentInBatch";
        /// <summary>
        /// Mark absent for attendance unmarked users
        /// </summary>
        public const string MarkAbsentForAttendanceUnmarkedUsers = "Classroom.MarkAbsentForAttendanceUnmarkedUsers";
        /// <summary>
        /// Get batch participants
        /// </summary>
        public const string GetBatchParticipants = "Classroom.GetBatchParticipants";
        /// <summary>
        /// Delete module batches and instructors
        /// </summary>
        public const string DeleteModuleBatchesAndInstructors = "Classroom.DeleteModuleBatchesAndInstructors";
        /// <summary>
        /// Delete batch sessions
        /// </summary>
        public const string DeleteBatchSessions = "Classroom.DeleteBatchSessions";
        /// <summary>
        /// Get learner module batches
        /// </summary>
        public const string GetLearnerModuleBatches = "Classroom.GetLearnerModuleBatches";
        /// <summary>
        /// Get batch attachments
        /// </summary>
        public const string GetBatchAttachments = "Classroom.GetBatchAttachments";
        /// <summary>
        /// Get batch instructors
        /// </summary>
        public const string GetInstructors = "Classroom.GetInstructors";
        /// <summary>
        /// Get batch learner details
        /// </summary>
        public const string GetClassRoomModuleUsersDetails = "Classroom.GetClassRoomModuleUsersDetails";
        /// <summary>
        /// Get batch instructors
        /// </summary>
        public const string GetBatchSessions = "Classroom.GetBatchSessions";
        /// <summary>
        /// Get batch sessions for encrypted db
        /// </summary>
        public const string GetBatchSessionsForEncryptedDb = "Classroom.GetBatchSessionsForEncryptedDb";
        /// <summary>
        /// Get participants in module
        /// </summary>
        public const string GetParticipantsInModule = "Classroom.GetParticipantsInModule";
        /// <summary>
        /// Get batch session details
        /// </summary>
        public const string GetBatchSessionDetails = "Classroom.GetBatchSessionDetails";
        /// <summary>
        /// Get batch session details for encrypted db
        /// </summary>
        public const string GetBatchSessionDetailsForEncryptedDb = "Classroom.GetBatchSessionDetailsForEncryptedDb";
        /// <summary>
        /// Get batch session
        /// </summary>
        public const string GetILTBatchSessions = "Classroom.GetILTBatchSessions";
        /// <summary>
        /// Update session meta with job
        /// </summary>
        public const string UpdateSessionMetaWithJob = "Classroom.UpdateSessionMetaWithJob";
        /// <summary>
        /// Is batch name exists
        /// </summary>
        public const string IsBatchNameExists = "Classroom.IsBatchNameExists";
        /// <summary>
        /// Checks batch names exists
        /// </summary>
        public const string CheckBatchNamesExists = "Classroom.CheckBatchNamesExists";
        /// <summary>
        /// Get enrolled user ids
        /// </summary>
        public const string GetEnrolledUserIds = "Classroom.GetEnrolledUserIds";
        /// <summary>
        /// Get confirmed learners count in a batch
        /// </summary>
        public const string GetILTParticipantCountByStatus = "Classroom.GetILTParticipantCountByStatus";
        /// <summary>
        /// Get audiences from Classroom_Module_Users with locks
        /// </summary>
        public const string GetClassroomBatchAudienceWithLock = "Classroom.GetClassroomBatchAudienceWithLock";
        /// <summary>
        /// Generate batchname
        /// </summary>
        public const string CreateBatch = "Classroom.CreateBatch";
        /// <summary>
        /// Add Session Instructors
        /// </summary>
        public const string AddSessionInstructors = "Classroom.AddSessionInstructors";
        /// <summary>
        /// Update Session Instructors
        /// </summary>
        public const string UpdateSessionInstructors = "Classroom.UpdateSessionInstructors";
        /// <summary>
        /// Update Session Instructors Attendance
        /// </summary>
        public const string UpdateSessionInstructorsAttendance = "Classroom.UpdateSessionInstructorsAttendance";
        /// <summary>
        /// Get Batch Participants Username
        /// </summary>
        public const string GetBatchParticipantsUsername = "Classroom.GetBatchParticipantsUsername";
        /// <summary>
        /// Update the sync status for ILT live session 
        /// </summary>
        public const string UpdateSyncStatus = "Classroom.UpdateSyncStatus";
        /// <summary>
        /// Update the sync type for ILT live session 
        /// </summary>
        public const string UpdateSyncType = "Classroom.UpdateSyncType";
        /// <summary>
        /// Update the attendance updated by and date details of session 
        /// </summary>
        public const string UpdateAttendanceDetails = "Classroom.UpdateAttendanceDetails";
        /// <summary>
        /// To check whether any user has unmarked attendance
        /// </summary>
        public const string isUnmarkedUsersAvailable = "Classroom.isUnmarkedUsersAvailable";
        /// <summary>
        /// To get  unmarked user details
        /// </summary>
        public const string GetUnmarkedUserDetails = "Classroom.GetUnmarkedUserDetails"; 
        /// <summary>
        /// To get Module batches for skillmaster
        /// </summary>
        public const string GetModuleBatchesForSkillmaster = "Classroom.GetModuleBatchesForSkillMaster";
        /// <summary>
        /// To get module batches for learner
        /// </summary>
        public const string GetModuleBatchesForLearner = "Classroom.GetModuleBatchesForLearner";       
        /// <summary>
        /// To get  unmarked user details
        /// </summary>
        public const string CheckNominationNotificationsEnabled = "Classroom.CheckNominationNotificationsEnabled"; 

        #endregion

        #region Artifact
        /// <summary>
        /// The get artifact identifier from audiences file name
        /// </summary>
        public const string GetArtifactIdFromAudiencesFileName = "Artifact.GetArtifactIdFromAudiences";

        /// <summary>
        /// The Get ArtifactAudience For ReclassifiedSkill
        /// </summary>
        public const string GetArtifactAudienceForReclassifiedSkill = "Artifact.GetArtifactAudienceForReclassifiedSkill";
        #endregion

        #region Recommendations
        /// <summary>
        /// The get recommendation based on user skills
        /// </summary>
        public const string GetRecommendationBasedOnUserSkills = "Recommendations.GetRecommendationBasedOnUserSkills";
        /// <summary>
        /// The get recommendation based on udf for learner
        /// </summary>
        public const string GetRecommendationBasedOnUDFForLearner = "Recommendations.GetRecommendationBasedOnUDFForLearner";
        /// <summary>
        /// The get skill gap learning items
        /// </summary>
        public const string GetSkillGapLearningItems = "Recommendations.GetSkillGapLearningItems";
        /// <summary>
        /// The filter enrolled modules
        /// </summary>
        public const string FilterEnrolledModules = "Recommendations.FilterEnrolledModules";
        /// <summary>
        /// The check if user has rolebased skill content in recommendation
        /// </summary>
        public const string CheckIfUserHasRolebasedSkillContentInRecommendation = "Recommendations.CheckIfUserHasRolebasedSkillContentInRecommendation";
        /// <summary>
        /// The check user has role based skills
        /// </summary>
        public const string CheckUserHasRoleBasedSkills = "Recommendations.CheckUserHasRoleBasedSkills";
        /// <summary>
        /// The get recommendation based on newly added to skills
        /// </summary>
        public const string GetRecommendationBasedOnNewlyAddedToSkills = "Recommendations.GetRecommendationBasedOnNewlyAddedToSkills";
        /// <summary>
        /// The get recommendation based on manager content
        /// </summary>
        public const string GetRecommendationBasedOnManagerContent = "Recommendations.GetRecommendationBasedOnManagerContent";
        /// <summary>
        /// The check if manager has learner context
        /// </summary>
        public const string CheckIfManagerHasLearnerContext = "Recommendations.CheckIfManagerHasLearnerContext";
        /// <summary>
        /// The check and log artefact recommendation data
        /// </summary>
        public const string CheckAndLogArtefactRecommendationData = "Recommendations.CheckAndLogArtefactRecommendationData";
        #endregion

        #region Assignment
        /// <summary>
        /// Get assignment score details
        /// </summary>
        public const string GetAssignmentScoreDetails = "Assignment.GetAssignmentScoreDetails";
        /// <summary>
        /// Update assignment results
        /// </summary>
        public const string UpdateAssignmentResults = "Assignment.UpdateAssignmentResults";
        /// <summary>
        /// Checks if grading enabled for the assessment
        /// </summary>
        public const string IsGradedAssessment = "Assignment.IsGradedAssessment";
        /// <summary>
        /// Update assignment participant details
        /// </summary>
        public const string UpdateAssignmentParticipantMeta = "Assignment.UpdateAssignmentParticipantMeta";
        /// <summary>
        /// Update assignment evaluators details
        /// </summary>
        public const string UpdateAssignmentEvaluators = "Assignment.UpdateAssignmentEvaluators";
        /// <summary>
        /// Get assignment evaluator ids
        /// </summary>
        public const string GetAssignmentEvaluators = "Assignment.GetAssignmentEvaluators";
        /// <summary>
        /// Get assignment participant details
        /// </summary>
        public const string GetAssignmentParticipantDetails = "Assignment.GetAssignmentParticipantDetails";
        /// <summary>
        /// Get attempt number for assignment
        /// </summary>
        public const string GetAttemptNumber = "Assignment.GetAttemptNumber";
        /// <summary>
        /// Save past attempt for assignment
        /// </summary>
        public const string SavePastAttempt = "Assignment.SavePastAttempt";
        /// <summary>
        /// The get user response for the assignment
        /// </summary>
        public const string GetUserResponseForTheAssignment = "Assignment.GetUserResponseForTheAssignment";
        /// <summary>
        /// Update new managers as evaluators for grading pending assessments
        /// </summary>
        public const string UpdateNewManagerAsEvaluators = "Assignment.UpdateNewManagerAsEvaluators";
        /// <summary>
        /// The get assignment meta data for user
        /// </summary>
        public const string GetAssignmentMetaDataForUser = "Assignment.GetAssignmentMetaDataForUser";
        /// <summary>
        /// The add assignment meta for participants
        /// </summary>
        public const string AddAssignmentMetaForParticipants = "Assignment.AddAssignmentMetaForParticipants";
        /// <summary>
        /// The get assignment meta data for evaluator
        /// </summary>
        public const string GetAssignmentMetaDataForEvaluator = "Assignment.GetAssignmentMetaDataForEvaluator";
        /// <summary>
        /// The delete assignment meta data
        /// </summary>
        public const string DeleteAssignmentMetaData = "Assignment.DeleteAssignmentMetaData";
        /// <summary>
        /// The delete assignment meta data for user identifier
        /// </summary>
        public const string DeleteAssignmentMetaDataForUserId = "Assignment.DeleteAssignmentMetaDataForUserId";
        /// <summary>
        /// The delete assignment meta for users
        /// </summary>
        public const string DeleteAssignmentMetaForUsers = "Assignment.DeleteAssignmentMetaForUsers";
        #endregion

        #region Program
        /// <summary>
        /// Get all users under program
        /// </summary>
        public const string GetUsersUnderProgram = "Program.GetUsersUnderProgram";
        #endregion

        #region Quiz
        /// <summary>
        /// Get number of past attempts for a quiz
        /// </summary>
        public const string GetNoOfQuizPastAttempts = "Quiz.GetNoOfQuizPastAttempts";
        /// <summary>
        /// The add quiz participants
        /// </summary>
        public const string AddQuizParticipants = "Quiz.AddQuizParticipants";
        /// <summary>
        /// The get auiz participants answer
        /// </summary>
        public const string GetQuizParticipantsAnswer = "Quiz.GetQuizParticipantsAnswer";
        /// <summary>
        /// The update quiz participants
        /// </summary>
        public const string UpdateQuizParticipants = "Quiz.UpdateQuizParticipants";
        /// <summary>
        /// The get quiz section attempts by identifier
        /// </summary>
        public const string GetQuizSectionAttemptsById = "Quiz.GetQuizSectionAttemptsById";
        /// <summary>
        /// The get score analytics by identifier
        /// </summary>
        public const string GetScoreAnalyticsById = "Quiz.GetScoreAnalyticsById";
        /// <summary>
        /// The get activity ids by group identifier
        /// </summary>
        public const string GetActivityIdsByGroupId = "Quiz.GetActivityIdsByGroupId";
        /// <summary>
        /// The update quiz leader board points
        /// </summary>
        public const string UpdateQuizLeaderBoardPoints = "Quiz.UpdateQuizLeaderBoardPoints";
        /// <summary>
        /// The check whether the learner already submits the quiz in another language
        /// </summary>
        public const string IsQuizAlreadySubmitted = "Quiz.IsQuizAlreadySubmitted";

        #endregion

        #region Live
        /// <summary>
        /// Get live participants by module
        /// </summary>
        public const string GetLiveParticipantsByModule = "Live.GetLiveParticipantsByModule";
        /// <summary>
        /// Updates live module meeting details in module metadata
        /// </summary>
        public const string UpdateLiveInfoToMetadata = "Live.UpdateLiveInfoToMetadata";
        #endregion

        #region UDF
        /// <summary>
        /// Checks whether any user mapped with the udf
        /// </summary>
        public const string IsUserMappedWithUDF = "UDF.IsUserMappedWithUDF";
        /// <summary>
        /// Checks whether the udf mapped with skillmapping
        /// </summary>
        public const string IsUDFMappedwithSkillMapping = "UDF.IsUDFMappedwithSkillMapping";
        /// <summary>
        /// Checks whether the udf mapped with any KPI's
        /// </summary>
        public const string IsKPIMappedWithUDF = "UDF.IsKPIMappedWithUDF";
        /// <summary>
        /// Checks whether the udf mapped with any content permission
        /// </summary>
        public const string IsContentPermissionMappedWithUDF = "UDF.IsContentPermissionMappedWithUDF";
        /// <summary>
        /// Get Organisation Meta Data Definitions
        /// </summary>
        public const string GetOrganizationMetaData = "UDF.GetOrganisationMetaData";
        #endregion

        #region MOOC
        /// <summary>
        /// Get learning partners details
        /// </summary>
        public const string GetLearningPartners = "MOOC.GetLearningPartners";
        #endregion

        #region Email
        /// <summary>
        /// The save email footer settings
        /// </summary>
        public const string SaveEmailFooterSettings = "Email.SaveEmailFooterSettings";
        #endregion

        #region Metrics
        /// <summary>
        /// The get metrics by udf
        /// </summary>
        public const string GetMetricsByUDF = "Metrics.GetMetricsByUDF";
        /// <summary>
        /// The get metrics by user
        /// </summary>
        public const string GetMetricsByUser = "Metrics.GetMetricsByUser";
        #endregion

        #region Custom Email Notification
        /// <summary>
        /// This will check for the custom email notification.
        /// </summary>
        public const string CheckForCustomEmailNotification = "Module.GetCustomEmailNotification";
        #endregion

        #region Attachments
        ///<summary>
        /// Get the attachment details
        /// </summary>
        public const string GetAttachmentDetails = "Attachment.GetAttachmentDetails";
        #endregion

        #region E-Signature

        /// <summary>
        /// This will check for the custom email notification.
        /// </summary>
        public const string CheckForESignatureMapped = "Module.GetESignatureIDMapped";
        /// <summary>
        /// This will check for the mapped login e-signature for user.
        /// </summary>
        public const string GetMappedLoginESignatureForUser = "Module.GetMappedLoginESignatureForUser";

        #endregion

        #region Custom User Approval
        /// <summary>
        /// Create custom user creation approval request
        /// </summary>
        public const string CreateCustomUserCreationApprovalRequest = "CustomUserApproval.CreateCustomUserCreationApprovalRequest";
        /// <summary>
        /// Update user approval status
        /// </summary>
        public const string UpdateCustomUserApprovalStatus = "CustomUserApproval.UpdateCustomUserApprovalStatus";
        /// <summary>
        /// Delete record after approval
        /// </summary>
        public const string DeleteApproval = "CustomUserApproval.DeleteApproval";
        /// <summary>
        /// Get user approval records
        /// </summary>
        public const string GetPaginatedUserApproval = "CustomUserApproval.GetPaginatedUserApproval";
        /// <summary>
        /// Get user with matched fields
        /// </summary>
        public const string GetUserWithMatchedField = "CustomUserApproval.GetUserWithMatchedField";
        #endregion
    }
}