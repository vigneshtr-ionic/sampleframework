using DisprzCommonLibrary.Models.Enums;
using System;
using System.Collections.Generic;
using System.Linq;
using WebApiService.AppClasses.Enums;
using WebApiService.AppClasses.Helpers;
using WebApiService.DTOs.Common;
using WebApiService.DTOs.Corporate;

namespace WebApiService.Models.UserSession
{
    [Serializable]
    public class AuthenticatedUser : User
    {
        public AuthenticatedUser()
        {
        }

        public AuthenticatedUser(dynamic userToLogin, List<UserPermission> userRoles, List<ApplicationSetting> appSettings)
           : this()
        {
            UserName = userToLogin.User_Name;
            UserId = userToLogin.User_Id;
            FirstName = userToLogin.First_Name;
            LastName = userToLogin.Last_Name;
            Password = userToLogin.Password; // Password need not be sent to Client
            Email = userToLogin.Email;
            productPermissions = userRoles;
            applicationSettings = appSettings;
            DBPointer = userToLogin.clientIdentifier;
            organizationName = userToLogin.Organization_Name;
            organizationLogo = userToLogin.Logo;
            organizationMetaFieldName = userToLogin.Field_Name;
            preference = userToLogin.userPrefence;
            UserImage = AppHelpers.getIoHelper().getAbsoluteUrl(userToLogin.Profile_Pic, false);
            RoleName = userToLogin.Role_Name;
            userStatus = userToLogin.userStatus;
            ClientSegment = userToLogin.Client_Segment;
            contexts = userToLogin.User_Contexts;
            createdOn = userToLogin.createdOn;
            userPreferredLanguage = userToLogin.userPreferredLanguage;
        }

        public string UserImage { get; set; }
        public string Password { get; set; }
        public string DBPointer { get; set; }
        public List<UserPermission> productPermissions { get; set; } = new List<UserPermission>();
        public List<ApplicationSetting> applicationSettings { get; set; }
        public List<ManagerTypeDefinition> managerTypeDefinitions { get; set; }
        public List<SurveyTemplate> pendingSurveys { get; set; }
        public UserPreference preference { get; set; }
        public string organizationName { get; set; }
        public string organizationLogo { get; set; }
        public string organizationMetaFieldName { get; set; }
        public string organizationMetaFieldValue { get; set; }
        public string ClientSegment { get; set; }
        public bool hasReportees { get; set; } = false; // Corp-only
        public bool hasManagers { get; set; } = false; // Corp-only
        public bool isAssignedSkills { get; set; } = false; // Corp-only
        public List<AllowedFieldListItemIds> restrictedAdminConfiguration { get; set; } = new List<AllowedFieldListItemIds>(); // Corp-only
        public int managerType { get; set; }
        public bool isAssignedJourneys { get; set; } = false; // Corp-only
        public string walletBalance { get; set; } // Learner wallet current balance
        public List<EntityTargetAudience> targetAudienceForBanners { get; set; } = new List<EntityTargetAudience>();

        public bool isSkillMaster()
        {
            bool toReturn;
            if (preference.lastLoggedInMode != 0)
            {
                toReturn = preference.lastLoggedInMode == (int)UserContexts.SKILLMASTER;
            }
            else // User never logged out of Skilltron even once, in which preference.lastLoggedInMode will not be set
            {
                toReturn = contexts.Contains(Convert.ToString((int)UserContexts.SKILLMASTER));
            }
            return toReturn;
        }

        public bool doesUserhasAdminRights()
        {
            return contexts.Contains(Convert.ToString((int)UserContexts.ADMIN)) ||
                   contexts.Contains(Convert.ToString((int)UserContexts.K12ADMIN));
        }
        public bool isLearner()
        {
            bool toReturn;
            if (preference != null &&  preference.lastLoggedInMode != 0)
            {
                toReturn = preference.lastLoggedInMode == (int)UserContexts.LEARNER ||
                           preference.lastLoggedInMode == (int)UserContexts.STUDENT;
            }
            else // User never logged out of Skilltron even once, in which preference.lastLoggedInMode will not be set
            {
                toReturn = contexts.Contains(Convert.ToString((int)UserContexts.LEARNER)) ||
                           contexts.Contains(Convert.ToString((int)UserContexts.STUDENT));
            }
            return toReturn;
        }

        public bool isK12Segment()
        {
            return ClientSegment.ToLower().Equals("k12");
        }

        public bool isTeacher()
        {
            bool toReturn;
            if (preference != null && preference.lastLoggedInMode != 0)
            {
                toReturn = preference.lastLoggedInMode == (int)UserContexts.TEACHER;
            }
            else // User never logged out of Skilltron even once, in which preference.lastLoggedInMode will not be set
            {
                toReturn = contexts.Contains(Convert.ToString((int)UserContexts.TEACHER));
            }
            return toReturn;
        }

       

        public string getApplicationSettingsValue(ApplicationSettingTypes settingId)
        {
            var applicationSetting = applicationSettings.FirstOrDefault(
                s => s.settingId == (int)settingId);
            return applicationSetting == null ? "" : applicationSetting.settingValue;
        }
    }
     
}