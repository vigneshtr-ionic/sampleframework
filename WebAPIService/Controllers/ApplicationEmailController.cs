using System;
using System.Linq;
using System.Web;
using System.Web.Mvc;
using WebApiService.AppClasses.Enums;
using WebApiService.AppClasses.Helpers;
using WebApiService.AppClasses.Notification;
using WebApiService.AppClasses.Notification.EmailTemplateHandlers;
using WebApiService.DbModels;
using WebApiService.DTOs.Admin.EmailSettings;
using WebApiService.DTOs.LiveAPI;
using Newtonsoft.Json;
using System.Collections.Generic;
using System.Configuration;
using System.Web.Http;
using System.Diagnostics;
using System.Globalization;
using WebApiService.AppClasses.Authentication;
using WebApiService.Models.UserSession;
using System.Net.Mail;
using System.IO;
using System.Text;
using System.Data;
using System.Drawing;
using OfficeOpenXml.Style;
using OfficeOpenXml;
using WebApiService.Controllers.Common;
using WebApiService.DTOs.K12;
using System.Threading;
using System.Web.UI.DataVisualization.Charting;
using System.Web.UI.WebControls;
using WebApiService.DTOs;
using System.Threading.Tasks;
using WebApiService.DTOs.Corporate;
using WebApiService.DTOs.Common;
using System.Dynamic;
using Cronos;
using WebApiService.AppClasses.Helpers.LiveHelpers;
using WebApiService.Controllers.Corporate;
using WebApiService.AppClasses.Recommendations;
using System.Text.RegularExpressions;
using Microsoft.WindowsAzure.Storage.Blob;
using System.Net;
using DisprzCommonLibrary.Models.Enums;
using EmailTypePreference = DisprzCommonLibrary.Models.EmailTypePreference;
using DisprzLibrary.NetFramework.CustomConfigurationProvider;
using WebApiService.Utils;

namespace WebApiService.Controllers
{
    [System.Web.Mvc.AllowAnonymous]
    public class ApplicationEmailController : ApiController
    {
        [System.Web.Http.HttpGet, System.Web.Http.Route("api/appemail/triggerEmail/{emailTypeId}/{dbPointer}/{today?}/{day?}")]
        public bool triggerEmail(int emailTypeId, string dbPointer, string today = "",int? day = null)
        {
            dynamic data = null;
            CultureInfo enUS = new CultureInfo("en-US");
            DateTime utcToday = DateTime.MinValue;
            if (!DateTime.TryParseExact(today, "yyyy-MM-dd", enUS, DateTimeStyles.None, out utcToday))
            {
                utcToday = DateTime.UtcNow;
            }

            using (var Db = new Skilltron_ClientConnection(dbPointer))
            {
                Db.Database.Log = s => Debug.WriteLine(s);
                EmailTypePreference emailTypePref = DBEntityHelper.getEmailTypePreference(emailTypeId, Db);
                var emailTypePrefs = DBEntityHelper.getEmailTypePreferenceVariants(emailTypeId, Db);

                switch ((EmailTemplateTypes)emailTypeId)
                {
                    case EmailTemplateTypes.DAILY_USAGE_REPORT_EMAIL:
                        var recipientList = Db.Application_Settings.First(s => s.Setting_Id == (int)ApplicationSettingTypes.DAILY_USAGE_REPORT_EMAIL_RECEPIENTS).Setting_Value.Split(',').Where(s => !string.IsNullOrEmpty(s.Trim())).ToList();
                        var includeZeroParticipants = Convert.ToBoolean(Db.Application_Settings.First(s => s.Setting_Id == (int)ApplicationSettingTypes.INCLUDE_ZERO_PARTICIPANT_SESSIONS_IN_DAILY_EMAIL).Setting_Value);

                        if (recipientList.Count > 0)
                        {
                            DailyUsageReportEmailDTO dailyReport = this.getDataForDailyUsageReportEmail(Db, includeZeroParticipants, dbPointer, utcToday);
                            if (dailyReport != null)
                            {
                                var recipients = new List<EmailRecipients>();
                                foreach (var recipient in recipientList)
                                {
                                    recipients.Add(new EmailRecipients() { emailAddress = recipient });
                                }
                                this.sendEmailNotification(Db, emailTypePref, dailyReport, dbPointer, recipients);
                            }
                        }
                        break;
                    case EmailTemplateTypes.WEEKLY_USAGE_REPORT_EMAIL:
                        data = this.getDataForWeeklyUsageReportEmail();
                        //this.sendEmailNotification(Db, emailTypePref, data, dbPointer);
                        break;
                    case EmailTemplateTypes.UPCOMING_CLASSES_EMAIL_FOR_TEACHERS:
                        var upcomingTeacherClasses = this.getUpcomingClassesForTeacher(Db, utcToday);
                        foreach (var upcomingClass in upcomingTeacherClasses)
                        {
                            var recipients = new List<EmailRecipients>() {new EmailRecipients
                                {
                                    emailAddress = data.email,
                                    displayName = data.firstName != null ? data.firstName + ' ' + data.lastName : "",
                                }};

                            this.sendEmailNotification(Db, emailTypePref, upcomingClass, dbPointer, recipients);
                        }
                        break;
                    case EmailTemplateTypes.UPCOMING_CLASSES_EMAIL_FOR_STUDENTS:
                        var upcomingClasses = this.getUpcomingClassesForStudent(Db, utcToday);
                        foreach (var upcomingClass in upcomingClasses)
                        {
                            var recipients = new List<EmailRecipients>() {new EmailRecipients
                                {
                                    emailAddress = data.email,
                                    displayName = data.firstName != null ? data.firstName + ' ' + data.lastName : "",
                                }};

                            this.sendEmailNotification(Db, emailTypePref, upcomingClass, dbPointer, recipients);
                        }
                        break;
                    case EmailTemplateTypes.LEARNER_RECOMMENDATION_EMAIL:
                        var defaultEmailTypePref = emailTypePrefs
                            .Where(w => string.IsNullOrWhiteSpace(w.LanguageCode))
                            .FirstOrDefault();
                        if (defaultEmailTypePref == null ||
                             !defaultEmailTypePref.IsEnabled.HasValue ||
                             !defaultEmailTypePref.IsEnabled.Value ||
                             String.IsNullOrWhiteSpace(defaultEmailTypePref.ConfigurationMetaData)
                            ) { return false; }
                        var emailConfig = JsonConvert.DeserializeObject<LearningRecommendationEmailConfig>(defaultEmailTypePref.ConfigurationMetaData);
                        //Cronos package doesn't support combination of days with Last day ("L"), so replacing "L" with Last day of month
                        DateTime now = DateTime.UtcNow;
                        if (emailConfig.timerConfig.Contains("L"))
                        {
                            int lastDayOfMonth = DateTime.DaysInMonth(now.Year, now.Month);
                            emailConfig.timerConfig = emailConfig.timerConfig.Replace("L", lastDayOfMonth.ToString());
                        }
                        var cronExpression = CronExpression.Parse(emailConfig.timerConfig);
                        var nextOccurance = cronExpression.GetNextOccurrence(DateTime.UtcNow);
                        if (nextOccurance == null || DateTime.UtcNow.Date != nextOccurance.Value.Date) { return false; }
                        var learnerContext = Convert.ToString((int)UserContexts.LEARNER);
                        var learners = (
                                from user in Db.Users
                                where user.User_Status == (int)UserStatus.ACTIVE &&
                                (user.User_Contexts.Contains(learnerContext)) &&
                                !String.IsNullOrEmpty(user.Email)
                                select new MinimalisticUser
                                {
                                    Email = user.Email,
                                    UserId = user.User_Id,
                                    FirstName = user.First_Name,
                                    LastName = user.Last_Name,
                                    userPreferredLanguage = user.User_Preferred_Language
                                }
                            )
                            .ToList()
                            .Where(u => AppHelpers.IsValidEmail(u.Email))
                            .ToList();

                        var recommendationCategoryList = AppHelpers.getLearnerRecommendationCategories(dbPointer);
                        var clientUrl = Db.Organization_Information.FirstOrDefault().Client_Url;
                        dynamic metaData = new ExpandoObject();
                        var recommendationViewUrl = $"/l/landingPage/fullscreen/learningRecommendations";
                        var mobileDeepLinkOptions = DBEntityHelper.getMobileDeepLinkOptions(Db);
                        recommendationViewUrl = AppHelpers.GetDynamicLinkHelper().GetDeviceNeutralUrl(recommendationViewUrl, clientUrl, dbPointer);
                        
                        var emailTrackingPixelBaseUrl = CustomConfigurationProvider.AppSettings("EmailTrackingPixelBaseUrl");
                        var terminologyMaster = DBEntityHelper.initTerminology(Db);
                        var recommendationQuotes = new List<RecommendationQuote>();
                        recommendationQuotes = getRecommendationQuoteFile();
                        TaskWithContext.Run(() =>
                        {
                            Parallel.ForEach(learners, new ParallelOptions { MaxDegreeOfParallelism = 5 }, learner =>
                            {
                                try
                                {
                                    var recipients = new List<EmailRecipients>() {new EmailRecipients
                                    {
                                        emailAddress = learner.Email,
                                        displayName = learner.DisplayName
                                    }};
                                    using (var _db = new Skilltron_ClientConnection(dbPointer))
                                    {
                                        int recommendationDay = day == null ? DateTime.Today.Day : (int)day;
                                        var learnerRecommendation = this.getLearnerRecommendations(_db, learner, dbPointer, recommendationViewUrl, terminologyMaster, recommendationCategoryList, recommendationDay, recommendationQuotes);
                                        if (learnerRecommendation != null)
                                        {
                                            learnerRecommendation.emailTrackingPixelUrl = $"{emailTrackingPixelBaseUrl}?app=skilltronapi&emailtype={emailTypeId}&user={learner.UserId}&email={learner.Email}&client={dbPointer}&timestamp={DateTime.UtcNow.ToString("yyyyMMddHHmmss")}";
                                            var userEmailTypePref = AppHelpers.GetUserLanguageEmailTypePreference(emailTypePrefs, learner.userPreferredLanguage);
                                            this.sendEmailNotification(_db, userEmailTypePref, learnerRecommendation, dbPointer, recipients);
                                        }
                                    }
                                } catch (Exception ex)
                                {
                                    LogHelper.logError("error on sending recommendation email", ex, new { dbPointer, learner.UserId });
                                }
                            });
                        });
                        break;
                }
            }

            return true;
        }

        [System.Web.Http.HttpGet, System.Web.Http.Route("api/appemail/triggerEndOfClassEmail/{sessionId}/{dbPointer}")]
        public bool triggerEndOfClassEmail(int sessionId, string dbPointer)
        {
            TaskWithContext.Run(() =>
            {
                Thread.Sleep(30000);// waiting for 30sec, due to the participants last 2minutes data is updating in the learntron database before sending the mail.
                try
                {

                    EndOfSessionEmailRequestModel requestModel = new EndOfSessionEmailRequestModel();

                    using (var Db = new Skilltron_ClientConnection(dbPointer))
                    {
                        var emailList = new List<string>(); 

                        var moduleDetail = (from module in Db.Modules
                                            where module.Module_LessonId == sessionId
                                            select new
                                            {
                                                module.Module_LessonId,
                                                module.Skills.Skill_Name,
                                                module.Skills.Skill_ID,
                                                module.Module_Metadata,
                                                module.Module_Name,
                                                module.Module_Author,
                                            }).FirstOrDefault();

                        var skillTrainers = (from skillUserMapping in Db.Skill_Users_Mapping
                                             where skillUserMapping.Skill_ID == moduleDetail.Skill_ID
                                             && skillUserMapping.User_Context_Id == (int)UserContexts.SKILLMASTER
                                             select skillUserMapping.User_Id).ToList();

                        var adminContext = Convert.ToString((int)UserContexts.ADMIN);

                        var adminUserIds = (from users in Db.Users
                                            where users.User_Contexts.Contains(adminContext) && users.Admin_User_Data_Access_Restrictions.Count() == 0
                                              && users.User_Status == (int)UserStatus.ACTIVE
                                            select users.User_Id).Distinct().ToList();


                        if (moduleDetail != null)
                        {
                            var recipientIds = new List<int>();
                            var metaInfo = JsonConvert.DeserializeObject<ModuleMetaData>(moduleDetail.Module_Metadata, new JsonSerializerSettings { NullValueHandling = NullValueHandling.Ignore });
                            if (metaInfo.sessionPresenterId > 0)
                            {
                                recipientIds.Add(metaInfo.sessionPresenterId);
                            }
                            if (metaInfo.moderators.Count() > 0)
                            {
                                recipientIds.AddRange(metaInfo.moderators.OfType<int>().ToList());
                            }
                            if (metaInfo.sessionPresenterId != moduleDetail.Module_Author)
                            {
                                recipientIds.Add(moduleDetail.Module_Author);
                            }
                            if (skillTrainers.Count() > 0)
                            {
                                recipientIds.AddRange(skillTrainers.Except(recipientIds));
                            }
                            if (adminUserIds.Count() > 0)
                            {
                                recipientIds.AddRange(adminUserIds.Except(recipientIds));
                            } 
                            emailList = (from users in Db.Users
                                         where recipientIds.Contains(users.User_Id) &&
                                         users.User_Status == (int)UserStatus.ACTIVE && 
                                         !String.IsNullOrEmpty(users.Email)
                                         select users.Email).ToList();

                            requestModel = new EndOfSessionEmailRequestModel
                            {
                                sessionId = (int)moduleDetail.Module_LessonId,
                                moduleName = moduleDetail.Module_Name,
                                skillName = moduleDetail.Skill_Name
                            };

                        }
                        var response = LiveAPIHelper.getEndOfClassEmailData(requestModel, dbPointer);
                        var chatClassification = (new ChatClassifierHelper().Classify(response).Result);
                        this.sendEmail(Db, response, chatClassification, emailList);
                    }
                }
                catch (Exception ex)
                {
                    LogHelper.logError("error on sending end of class email", ex, new { sessionId, dbPointer });
                }
            });

            return true;
        }

        [System.Web.Http.HttpPost, System.Web.Http.Route("api/appemail/updateLiveClassParticipantInformationForUser/")]
        public async Task<bool> updateLiveClassParticipantInformationForUser(LiveSessionParticipantInfo request)
        {
            Thread.Sleep(30000);// wait for 30sec
            using (var Db = new Skilltron_ClientConnection(request.dbPointer))
            {
                var orgInformation = (from dbOrginfo in Db.Organization_Information
                                      select dbOrginfo.Client_Segment).FirstOrDefault();
                bool isK12Segment = false;
                if (!string.IsNullOrEmpty(orgInformation))
                {
                    isK12Segment = orgInformation.ToLower().Equals("k12");
                }
                if (!isK12Segment)
                {
                    var userId = (from user in Db.Users
                                  where user.User_Name == request.userName
                                  select user.User_Id).FirstOrDefault();
                    AccessToken accessToken = new AccessToken
                    {
                        generatedOn = DateTime.UtcNow,
                        referrer = HttpContext.Current.Request.Headers["Referer"],
                        expiry = 5,
                        dbPointer = request.dbPointer,
                        userId = userId,
                        region = ConfigurationManager.AppSettings["DeploymentRegion"]
                    };
                    var accessTokenString = CryptoHelper.Encrypt(accessToken);

                    await DBEntityHelper.updateLiveClassCompletionForUser(request.sessionId, request.userName, Db, request.dbPointer, accessTokenString);
                }
            }
            return true;
        }

        [System.Web.Http.HttpGet, System.Web.Http.Route("api/appemail/updateLiveClassParticipantInformation/{sessionId}/{dbPointer}")]
        public bool updateLiveClassParticipantInformation(int sessionId, string dbPointer)
        {
            Thread.Sleep(30000);// wait for 30sec
            using (var Db = new Skilltron_ClientConnection(dbPointer))
            {
                var orgInformation = (from dbOrginfo in Db.Organization_Information
                                      select dbOrginfo.Client_Segment).FirstOrDefault();
                bool isK12Segment = false;
                if (!string.IsNullOrEmpty(orgInformation))
                {
                    isK12Segment = orgInformation.ToLower().Equals("k12");
                }
                if (isK12Segment)
                {
                    var requestModel = (from lessonExecution in Db.Lesson_Execution
                                        where lessonExecution.Live_Session_Id == sessionId
                                        select new EndOfSessionEmailRequestModel
                                        {
                                            sessionId = sessionId,
                                            batchName = lessonExecution.Batches.Batch_Name,
                                            courseName = lessonExecution.Lesson_Plans.Lessons.Courses.Course_Name,
                                            lessonName = lessonExecution.Lesson_Plans.Lessons.Lesson_Name
                                        }).FirstOrDefault();
                    var response = LiveAPIHelper.getEndOfClassEmailData(requestModel, dbPointer);

                    var participantsLog = (from classParticipation in Db.Learner_Class_Participation
                                           where classParticipation.Live_Session_Id == sessionId
                                           select classParticipation).ToList();

                    var participantUserNames = response.participants.Select(s => s.userName).ToList();

                    var participantUsers = (from users in Db.Users
                                            where participantUserNames.Contains(users.User_Name)
                                            select new
                                            {
                                                users.User_Name,
                                                users.User_Id
                                            }).ToList();

                    foreach (var attendedParticipant in response.participants)
                    {
                        var learnerParticipantLog = participantsLog.FirstOrDefault(participant => participant.Users.User_Name == attendedParticipant.userName);
                        var participantId = participantUsers.Where(user => user.User_Name == attendedParticipant.userName).Select(user => user.User_Id).FirstOrDefault();
                        if (learnerParticipantLog == null && participantId > 0)
                        {
                            learnerParticipantLog = Db.Learner_Class_Participation.Create();
                            learnerParticipantLog.Participant_Id = participantId;
                            learnerParticipantLog.Live_Session_Id = sessionId;
                            learnerParticipantLog.Participation_Date = DateTime.UtcNow;
                            learnerParticipantLog.Updated_On = DateTime.UtcNow;
                            Db.Learner_Class_Participation.Add(learnerParticipantLog);
                        }
                    }
                    Db.SaveChanges();
                }
                else
                {
                    int moduleId = (from module in Db.Modules
                                    where module.Module_LessonId == sessionId
                                    select module.Module_ID).First();

                    // This is an ananymous api call. Access Token is generated for first available admin user id.
                    var userId = (from user in Db.Users
                                  where user.User_Contexts.Contains("3")
                                  select user.User_Id).FirstOrDefault();

                    AccessToken accessToken = new AccessToken
                    {
                        generatedOn = DateTime.UtcNow,
                        referrer = HttpContext.Current.Request.Headers["Referer"],
                        expiry = 5,
                        dbPointer = dbPointer,
                        userId = userId,
                        region = ConfigurationManager.AppSettings["DeploymentRegion"]
                    };
                    var accessTokenString = CryptoHelper.Encrypt(accessToken);
                    DBEntityHelper.updateLiveClassCompletionForSessions(new List<int>() { moduleId }, Db, dbPointer, accessTokenString);
                }



            }
            return true;
        }

        #region Personalized Email Recommendations
        public LearnerRecommendations getLearnerRecommendations(
            Skilltron_ClientConnection Db,
            MinimalisticUser user,
            string dbPointer,
            string recommendationViewUrl,
            TerminologyMaster terminologyMaster,
            List<RecommendationCategories> recommendationCategories,
            int currentDay,
            List<RecommendationQuote> recommendationQuotes
        )
        {
            var currentItemNumber = currentDay % recommendationCategories.Count;
            var secondaryItemNumber = (currentDay + 2) % recommendationCategories.Count;
            var currentDayCategory = recommendationCategories[currentItemNumber];
            var secondaryCategory = recommendationCategories[secondaryItemNumber];
            var recoCollection = new ExplorableModulesCollection();
            var primaryData = RecommendationsProfileBuilder.getRecommendationData(currentDayCategory.id, user.UserId, dbPointer, currentDayCategory, currentDay);
            var primaryModules = primaryData.modules;
            var primaryArtifacts = primaryData.artefacts;
            if (primaryModules.Count == 0 && primaryArtifacts.Count == 0)
            {
                return null;
            }
            var secondaryData = RecommendationsProfileBuilder.getRecommendationData(secondaryCategory.id, user.UserId, dbPointer, secondaryCategory,currentDay);
            var currentDayQuote = new RecommendationQuote();
            recommendationQuotes = recommendationQuotes != null ? recommendationQuotes : new List<RecommendationQuote>();
            var currentQuoteNumber = currentDay % recommendationQuotes.Count;
            currentDayQuote = recommendationQuotes[currentQuoteNumber];

            var headerImages = RecommendationsProfileBuilder.getSubHeaderImagesForEmail();
            currentQuoteNumber = currentDay % headerImages.Count;
            var headerImage = headerImages[currentQuoteNumber];

            var canUseDefaultLanguage = user.userPreferredLanguage == LanguageCode.ENGLISH || !(currentDayCategory.locale?.ContainsKey(user.userPreferredLanguage) ?? false);
            var headerLbl = canUseDefaultLanguage ? currentDayCategory.headerLbl : (string)JsonConvert.DeserializeObject<dynamic>(currentDayCategory.locale[user.userPreferredLanguage]).headerLbl;
            var subHeaderLbl = canUseDefaultLanguage ? currentDayCategory.subHeaderLbl : (string)JsonConvert.DeserializeObject<dynamic>(currentDayCategory.locale[user.userPreferredLanguage]).subHeaderLbl;

            if (currentDayCategory.id == (int)RecommendationCategory.BASED_ON_UDF)
            {
                MatchCollection col = Regex.Matches(currentDayCategory.value, @"(?<!\w)udf_\w+");
                if (col.Count > 0)
                {
                    var udfId = col[0].Value.Split('_')[1];
                    var userDefinedFields = DBEntityHelper.getUserDefinedFieldsSummary(Db, dbPointer, null, true);
                    var currentUDF = userDefinedFields.Where(a => a.fieldId == int.Parse(udfId)).FirstOrDefault();
                    if(currentUDF != null)
                    {
                        subHeaderLbl = subHeaderLbl.Replace(col[0].Value, currentUDF.fieldName);
                    }
                }
            }

            var primaryRecos = new List<RecommendationModule>();
            var secondaryRecos = new List<RecommendationModule>();

            var secondaryModules = secondaryData.modules;
            var secondaryArtifacts = secondaryData.artefacts;
            var totalItemsCount = 3;
           

            primaryRecos = getMaxContent(terminologyMaster, dbPointer, primaryModules, primaryArtifacts, totalItemsCount, currentDayCategory.id);
            secondaryRecos = getMaxContent(terminologyMaster, dbPointer, secondaryModules, secondaryArtifacts, totalItemsCount, secondaryCategory.id);
            

            if (primaryRecos.Count == 0)
            {
                return null;
            }

            return new LearnerRecommendations
            {
                learnerFirstName = user.FirstName,
                learnerLastName = user.LastName,
                modules = primaryRecos,
                moreModules =  secondaryRecos.Count == 0 ? null : secondaryRecos,
                recommendationViewUrl = recommendationViewUrl,
                headerTag = currentDayQuote.quote,
                headerTagAuthor = currentDayQuote.author,
                headerLabel = terminologyMaster.curateText(headerLbl, user.userPreferredLanguage),
                subHeaderLabel = terminologyMaster.curateText(subHeaderLbl, user.userPreferredLanguage),
                headerImageUrl = headerImage
            };

        }

        public static List<RecommendationModule> getMaxContent(TerminologyMaster terminologyMaster, string dbPointer,List<ModuleSearchingResult> primaryModules,List<Artifact> primaryArtifacts,int totalItemsCount,int? categoryId)
        {
            var primaryRecos = new List<RecommendationModule>();
            using (var Db = new Skilltron_ClientConnection(dbPointer))
            {
                var dynamicLinkHelper = AppHelpers.GetDynamicLinkHelper();
                Func<Artifact, RecommendationModule> mapArtifact = (artifact) =>
                {
                    return new RecommendationModule
                    {
                        name = artifact.title,
                        provider = artifact.sourceDisplayName,
                        skill = artifact.skillName,
                        thumbnailUrl = String.IsNullOrWhiteSpace(artifact.imageUrl)
                            ? artifact.sourceImageUrl
                            : artifact.imageUrl,
                        description = artifact.description.Count() > 150 ? artifact.description.Substring(0, 150) + ".." : artifact.description,
                        sharableUrl = ArtifactEntityHelper.getArtifactShareLink(Db, artifact.id, artifact.type, artifact.title, dynamicLinkHelper, UserEventLoggerViewSource.EMAIL, categoryId)
                    };
                };

                Func<ModuleSearchingResult, RecommendationModule> mapModule = (module) =>
                {
                    return new RecommendationModule
                    {
                        name = module.name,
                        provider = String.IsNullOrWhiteSpace(module.moocCourseProviderName)
                            ? DBEntityHelper.getModuleTypeText(terminologyMaster, module.moduleType)
                            : module.moocCourseProviderName,  
                        skill = module.skillName,
                        thumbnailUrl = AppHelpers.getIoHelper().getAbsoluteUrl(module.moduleImageUrl, false),
                        description = module.description.Count() > 150 ? module.description.Substring(0, 150) + ".." : module.description,
                        sharableUrl = DBModuleEntityHelper.getSharableLink(Db, module.moduleId, dynamicLinkHelper, UserEventLoggerViewSource.EMAIL, categoryId)
                    };
                };

            
                var overlappingCount = Math.Min(primaryModules.Count, Math.Min(primaryArtifacts.Count, 2));
                for (int i = 0; i < overlappingCount; i++)
                {
                    var currentModule = primaryModules[i];
                    var currentArtifact = primaryArtifacts[i];
                    primaryRecos.Add(mapArtifact(currentArtifact));
                    primaryRecos.Add(mapModule(currentModule));
                }

                if (primaryRecos.Count < totalItemsCount && primaryArtifacts.Count > 0)
                {
                    var artifactCountToFillDeficit = Math.Max(totalItemsCount - (2 * overlappingCount), 0);
                    var availableArtifactToFillDeficit = Math.Min(primaryArtifacts.Count - 1, artifactCountToFillDeficit);
                    primaryRecos.AddRange(primaryArtifacts.GetRange(overlappingCount, availableArtifactToFillDeficit).Select(mapArtifact));
                }
                if (primaryRecos.Count < totalItemsCount && primaryModules.Count > 0)
                {
                    var moduleCountToFillDeficit = Math.Max(totalItemsCount - (2 * overlappingCount), 0);
                    var availableModuleToFillDeficit = Math.Min(primaryModules.Count - 1, moduleCountToFillDeficit);
                    primaryRecos.AddRange(primaryModules.GetRange(overlappingCount, availableModuleToFillDeficit).Select(mapModule));
                }
                if (primaryRecos.Count > totalItemsCount)
                {
                    primaryRecos = primaryRecos.GetRange(0, totalItemsCount);
                }
            }
            return primaryRecos;
        }
        #endregion


        #region Helper Methods 

        #region EndOfClassEmail

        private void sendEmail(Skilltron_ClientConnection Db, EndOfClassEmailModel model, List<ChatClassificaiton> chatClassification,  List<string> emailList)
        {
            string timeZoneKey = DBEntityHelper.getClientTimeZoneKey(Db);
            var timeZone = TimeZoneInfo.FindSystemTimeZoneById(timeZoneKey);
            List<string> durationInfoObj = new List<string>();
            model.sessionTimeDetails.ForEach((sessionTime) =>
            {
                durationInfoObj.Add($"{(TimeZoneInfo.ConvertTimeFromUtc(sessionTime.startTime, timeZone).ToString("h:mm tt"))} to {(TimeZoneInfo.ConvertTimeFromUtc(sessionTime.endTime, timeZone).ToString("h:mm tt"))}");
            });
            var durationInfo = string.Join(",", durationInfoObj);
            var orgInfo = (from organizationInformation in Db.Organization_Information select 
                                   new
                                   {
                                       organizationInformation.Terminology_Information,
                                       organizationInformation.Email_Title,
                                       organizationInformation.Email_From_Address
                                   }).FirstOrDefault();
            TerminologyMaster terminologyMaster = new TerminologyMaster { terminologyJSON = orgInfo.Terminology_Information };
            terminologyMaster.init();

            // Generating attachments
            List<Attachment> attachments = new List<Attachment>();
            if (model.noOfParticipants > 0)
            {
                MemoryStream reportMS = new MemoryStream(getParticipantLog(model.participants, model, timeZone, terminologyMaster, durationInfo));
                attachments.Add(new Attachment(reportMS, "Session-Participants.xlsx"));
            }
            if (model.chatMessages.Count > 0)
            {
                StringBuilder transcript = new StringBuilder();
                foreach (var chatMessage in model.chatMessages)
                {
                    var messageDate = TimeZoneInfo.ConvertTimeFromUtc(chatMessage.timeStamp, timeZone);

                    transcript.AppendLine(String.Format("[{0}]  {1} : {2}", (messageDate.ToShortDateString() + " " + messageDate.ToShortTimeString()), chatMessage.author, chatMessage.message));
                }

                MemoryStream ms = new MemoryStream(Encoding.UTF8.GetBytes(transcript.ToString()));
                attachments.Add(new Attachment(ms, "Chatconversations.txt"));
            }

            //sending email 

            EmailTypePreference emailTypePref = DBEntityHelper.getEmailTypePreference((int)EmailTemplateTypes.END_OF_SESSION_EMAIL, Db);
            EmailHelper emailHelper = new EmailHelper(emailTypePref, orgInfo.Email_Title, orgInfo.Email_From_Address); 

            var url = "";
            if (chatClassification.Count > 0)
            {
                var subjectRelated = (chatClassification.Count(s => s.category == "C") * 100f /
                                      Math.Max(model.noOfChatMessages, 1));
                var socialChatter = (chatClassification.Count(s => s.category == "O" || s.category == "G") * 100f /
                                     Math.Max(model.noOfChatMessages, 1));
                var technicalSupport = (chatClassification.Count(s => s.category == "T") * 100f /
                                        Math.Max(model.noOfChatMessages, 1));
                var questions = (chatClassification.Count(s => s.category == "Q") * 100f /
                                 Math.Max(model.noOfChatMessages, 1));

                var names = new string[]
                {
                    string.Format("Subject releated " + Environment.NewLine + "{0}%", Math.Round(subjectRelated)),
                    string.Format("Social chatter " + Environment.NewLine + "{0}%", Math.Round(socialChatter)),
                    string.Format("Technical support" + Environment.NewLine + " {0}%", Math.Round(technicalSupport)),
                    string.Format("Questions " + Environment.NewLine + "{0}%", Math.Round(questions))
                };
                var values = new double[] { subjectRelated, socialChatter, technicalSupport, questions };
                Chart myChart = new Chart();
                myChart.ChartAreas.Add(new ChartArea()
                {
                    Area3DStyle =
                    {
                        Enable3D = true,
                        Rotation = 10

                    }
                });
                myChart.Width = Unit.Pixel(500);
                myChart.Height = Unit.Pixel(500);
                myChart.Series.Add(new Series("Data"));
                myChart.Series["Data"].ChartType = SeriesChartType.Pie;
                myChart.Series["Data"]["PieLabelStyle"] = "Outside";
                myChart.Series["Data"]["PieLineColor"] = "Black";
                myChart.Series["Data"].Points.DataBindXY(names, values);
                System.IO.MemoryStream imgStream = new System.IO.MemoryStream();
                myChart.SaveImage(imgStream, ChartImageFormat.Png);

                var ser = new Series();

                var emailLink = "emailreports/" + DateTime.Today.ToString("yyyy-MM-dd") + Guid.NewGuid().ToString() +
                                ".png";
                url =
                    AppHelpers.getIoHelper()
                        .getAbsoluteUrl(AppHelpers.getIoHelper().saveFile(emailLink, imgStream, @"image/png", false),
                            false);
            }

            var data = new EndOfClassEmailData()
            {
                courseName = model.courseName,
                networkName = model.batchName,
                firstName = model.instructorFirstName,
                lastName = model.instructorLastName,
                skillTypeName = terminologyMaster.curateText("{term_skill_short_1}", "en"),
                lessonName = model.lessonName,
                skillName = model.skillName,
                moduleName = model.moduleName,
                dateOfSession = model.sessionDate.ToString("dd MMMM, yyyy"),
                durationInMins = (int)model.totalDuration,
                durationInfo = durationInfo,
                noOfParticipants = model.noOfParticipants,
                noOfMessages = model.noOfChatMessages,
                isSingleMessage = model.noOfChatMessages == 1,
                isEmptyMessage = model.noOfChatMessages == 0,
                singleParticipant = model.noOfParticipants == 1,
                noParticipant = model.noOfParticipants == 0,
                avgParticipationTime = (int)model.averageParticipationTime,
                activeParticipants = model.activeParticipants,
                mostlyActiveParticipants = model.mostlyActiveParticipants,
                mostlyInActiveParticipants = model.mostlyInactiveParticipants,
                inActiveParticipants = model.inactiveParticipants,
                activeStyle = (((double)model.activeParticipants / model.noOfParticipants) * 70),
                mostlyActiveStyle = (((double)model.mostlyActiveParticipants / model.noOfParticipants) * 70),
                mostlyInActiveStyle = (((double)model.mostlyInactiveParticipants / model.noOfParticipants) * 70),
                inActiveStyle = (((double)model.inactiveParticipants / model.noOfParticipants) * 70),
                showAverageParticipationTime = model.averageParticipationTime > 0,
                chatClassificationReportChartUrl = url,
                hasChartClassification = chatClassification.Count > 0
            };
           
            if (emailList.Count > 0)
            {
                var recipients = new List<EmailRecipients>();
                foreach (var recipient in emailList)
                {
                    recipients.Add(new EmailRecipients() { emailAddress = recipient });
                }

                var result = emailHelper.sendEmail(recipients, data, Db.DbPointer , attachments);

                if (result)
                {
                    LogHelper.logInfo(string.Format("Email type {0} send to {1}", emailTypePref.EmailTypeId, recipients));
                }
            }
            else
            {
                var result = emailHelper.sendEmail(new List<EmailRecipients>() { new EmailRecipients
                {
                    emailAddress = "liveclass@heuristix.in",
                    displayName = ""
                }}, data, Db.DbPointer , attachments);
            }

        }



        private static byte[] getParticipantLog(List<ParticipantModel> participants, EndOfClassEmailModel model, TimeZoneInfo timeZone, TerminologyMaster terminologyMaster, string durationInfo)
        {
            DataTable dataTable = new DataTable();
            List<string> columnHeader = new List<string> { "Participant Name", "Total Duration (in Mins)", "Logs" };
            foreach (var header in columnHeader)
            {
                dataTable.Columns.Add(header);
            }

            foreach (var participant in participants)
            {
                DataRow dataRow = dataTable.NewRow();
                dataRow[columnHeader[0]] = participant.firstName + " " + participant.lastName;
                dataRow[columnHeader[1]] = (int)participant.duration;
                var logs = "";
                foreach (var log in participant.participantLog)
                {
                    logs += (TimeZoneInfo.ConvertTimeFromUtc(log.startTime, timeZone)).ToString("h:mm tt") + " to " + (TimeZoneInfo.ConvertTimeFromUtc(log.endTime, timeZone)).ToString("h:mm tt") + Environment.NewLine;
                }
                dataRow[columnHeader[2]] = logs;

                dataTable.Rows.Add(dataRow);
            }


            using (ExcelPackage package = new ExcelPackage())
            {
                SetWorkBookProperties(package);
                ExcelWorksheet ws = createSheet(package, "Session Participant Logs");

                ws.Cells[1, 1].Value = model.clientName;
                ws.Cells[2, 1].Value = "Session Participant Logs";
                ws.Cells[4, 1].Value =  terminologyMaster.curateText("{term_skill_short_1} Name", "en");
                ws.Cells[5, 1].Value = "Presenter";
                ws.Cells[6, 1].Value = terminologyMaster.curateText("{term_live_module_1} Name", "en");
                ws.Cells[7, 1].Value = "Session Date";
                ws.Cells[8, 1].Value = "Duration";

                ws.Cells[4, 2].Value =  model.skillName;
                ws.Cells[5, 2].Value = model.instructorFirstName + " " + model.instructorLastName;
                ws.Cells[6, 2].Value =  model.moduleName;
                ws.Cells[7, 2].Value = (TimeZoneInfo.ConvertTimeFromUtc(model.sessionDate, timeZone)).ToString("dd MMMM, yyyy");
                ws.Cells[8, 2].Value = $"{(int)(model.totalDuration)} minutes ({durationInfo})";

                ws.Cells[1, 1].Style.Font.Size = 14;

                ws.Cells[1, 1, 1, dataTable.Columns.Count].Merge = true;
                ws.Cells[2, 1, 2, dataTable.Columns.Count].Merge = true;
                ws.Cells[1, 1, 1, dataTable.Columns.Count].Style.Font.Bold = true;
                ws.Cells[2, 1].Style.Font.Size = 11;
                ws.Cells[4, 1, 8, 1].Style.Font.Size = 10;
                ws.Cells[4, 2, 8, 2].Style.Font.Size = 10;

                ws.Cells[2, 1].Style.Font.Bold = true;
                ws.Cells[4, 1, 8, 1].Style.Font.Bold = true;


                ws.Cells[2, 1].Style.Font.Color.SetColor(Color.DarkCyan);

                ws.Cells[10, 1, 10, dataTable.Columns.Count].Style.Font.Bold = true;


                int rowIndex = 10;


                CreateHeader(ws, ref rowIndex, dataTable);
                CreateData(ws, ref rowIndex, dataTable);
                CreateFooter(participants, ws, ref rowIndex, dataTable);


                return package.GetAsByteArray();
            }

        }

        private static void CreateHeader(ExcelWorksheet ws, ref int rowIndex, DataTable dt)
        {
            int colIndex = 1;
            foreach (DataColumn dc in dt.Columns) //Creating Headings
            {
                var cell = ws.Cells[rowIndex, colIndex];

                cell.Style.Font.Color.SetColor(Color.White);
                cell.Style.HorizontalAlignment = ExcelHorizontalAlignment.Center;

                //Setting the background color of header cells to Gray
                var fill = cell.Style.Fill;
                fill.PatternType = ExcelFillStyle.Solid;
                fill.BackgroundColor.SetColor(Color.DarkCyan);

                //Setting Top/left,right/bottom borders.
                var border = cell.Style.Border;
                border.Bottom.Style = border.Top.Style = border.Left.Style = border.Right.Style = ExcelBorderStyle.Thin;

                //Setting Value in cell
                cell.Value = dc.ColumnName;


                colIndex++;
            }
        }

        private static void CreateData(ExcelWorksheet ws, ref int rowIndex, DataTable dt)
        {
            int colIndex = 0;
            foreach (DataRow dr in dt.Rows) // Adding Data into rows
            {
                colIndex = 1;
                rowIndex++;

                foreach (DataColumn dc in dt.Columns)
                {
                    var cell = ws.Cells[rowIndex, colIndex];

                    // Setting Value in cell

                    if (dc.ColumnName == "Logs")
                    {
                        cell.Style.WrapText = true;
                        cell.Style.HorizontalAlignment = ExcelHorizontalAlignment.Center;
                        cell.Value = dr[dc.ColumnName].ToString();

                    }
                    else if (dc.ColumnName == "Total Duration (in Mins)")
                    {
                        cell.Style.HorizontalAlignment = ExcelHorizontalAlignment.Center;
                        cell.Value = dr[dc.ColumnName].ToString();
                    }
                    else
                    {
                        cell.Value = dr[dc.ColumnName].ToString();
                    }

                    cell.Style.Font.Size = 10;

                    // Setting borders of cell                   
                    var border = cell.Style.Border;
                    border.Left.Style = border.Right.Style = ExcelBorderStyle.Thin;
                    colIndex++;
                }
            }
        }

        private static void CreateFooter(List<ParticipantModel> participants, ExcelWorksheet ws, ref int rowIndex, DataTable dt)
        {

            int colIndex = 0;
            rowIndex++;
            ws.Row(rowIndex).Height = 40;

            foreach (DataColumn dc in dt.Columns) //Creating Formula in footers
            {
                colIndex++;
                var cell = ws.Cells[rowIndex, colIndex];

                if (colIndex == 1)
                {
                    if (participants.Count == 0 || participants.Count == 1)
                    {
                        cell.Value = "Total Participant: " + participants.Count;
                    }
                    else
                    {
                        cell.Value = "Total Participants: " + participants.Count;
                    }
                }
                else if (colIndex == 2)
                {
                    double averageDuration = 0;
                    if (participants.Count > 0)
                    {
                        averageDuration = participants.Sum(p => p.duration) / participants.Count;
                    }
                    cell.Value = "Average Duration: " + (int)averageDuration;
                    if (averageDuration == 0 || averageDuration == 1)
                    {
                        cell.Value += " Minute";
                    }
                    else
                    {
                        cell.Value += " mins";
                    }
                }
                else
                {
                    cell.Value = "";
                }


                //Setting Background fill color to Gray
                cell.Style.Font.Color.SetColor(Color.White);
                cell.Style.Border.BorderAround(ExcelBorderStyle.None);
                cell.Style.Font.Bold = true;
                cell.Style.Fill.PatternType = ExcelFillStyle.Solid;
                cell.Style.Fill.BackgroundColor.SetColor(Color.DarkCyan);

            }
        }

        private static void SetWorkBookProperties(ExcelPackage package)
        {
            package.Workbook.Properties.Author = "Learntron";
            package.Workbook.Properties.Title = "Participation Logs";
        }

        private static ExcelWorksheet createSheet(ExcelPackage package, string sheetName)
        {
            package.Workbook.Worksheets.Add(sheetName);
            ExcelWorksheet ws = package.Workbook.Worksheets[1];
            ws.Name = sheetName; // Setting Sheet's name
            ws.Cells.Style.Font.Size = 11; // Default font size for whole sheet
            ws.Cells.Style.Font.Name = "Arial"; // Default font name for whole sheet
            ws.Cells.Style.VerticalAlignment = ExcelVerticalAlignment.Center;
            //ws.CustomHeight = true;
            ws.Column(1).Width = 40;
            ws.Column(2).Width = 35;
            ws.Column(3).Width = 25;
            ws.Row(1).Height = 40;
            ws.Row(2).Height = 40;
            ws.Row(10).Height = 50;
            return ws;
        }
        #endregion

        public UserSessionIdentity getCurrentUserSession()
        {
            try
            {
                var authRepo = new AuthRepository();
                var currentSessionIdentifier = authRepo.getCurrentSessionIdentifier(HttpContext.Current);
                return authRepo.getUserIdentity(currentSessionIdentifier);
            }
            catch (Exception)
            {
                return null;
            }
        }

        private void sendEmailNotification(Skilltron_ClientConnection Db, EmailTypePreference emailTypePref, dynamic data, string dbPointer, List<EmailRecipients> recipients)
        {
            if (data != null && recipients.Count > 0 && (bool)emailTypePref.IsEnabled)
            {
                var orgInfo = (from dbOrgInfo in Db.Organization_Information
                               select
                               new
                               {
                                   dbOrgInfo.Email_Title,
                                   dbOrgInfo.Email_From_Address
                               }).First();
                EmailHelper emailHelper = new EmailHelper(emailTypePref, orgInfo.Email_Title, orgInfo.Email_From_Address);

                //var bccEmail = CustomConfigurationProvider.AppSettings("BccEmailAddress");
                //var bccRecipients = new List<EmailRecipients>();
                //if (!string.IsNullOrEmpty(bccEmail))
                //{
                //    var bccEmailAddress = bccEmail.Replace("@", "+" + dbPointer + "@");
                //    bccRecipients = new List<EmailRecipients>()
                //    {
                //        new EmailRecipients() {emailAddress = bccEmailAddress, displayName = ""}
                //    };
                //}

                var result = emailHelper.sendEmail(recipients, data, dbPointer, null);

                if (result)
                {
                    LogHelper.logInfo(string.Format("Email type {0} send", emailTypePref.EmailTypeId));
                }
            }
        }

        private List<UpcomingClassesEmailDTO> getUpcomingClassesForStudent(Skilltron_ClientConnection Db, DateTime today)
        {
            return getScheduledLiveClasses(Db, (int)UserContexts.STUDENT, today);
        }

        private List<UpcomingClassesEmailDTO> getUpcomingClassesForTeacher(Skilltron_ClientConnection Db, DateTime today)
        {

            return getScheduledLiveClasses(Db, (int)UserContexts.TEACHER, today);
        }

        private object getDataForWeeklyUsageReportEmail()
        {
            throw new NotImplementedException();
        }

        private DailyUsageReportEmailDTO getDataForDailyUsageReportEmail(Skilltron_ClientConnection Db, bool includeZeroParticipants, string dbPointer, DateTime today)
        {

            string timeZoneKey = DBEntityHelper.getClientTimeZoneKey(Db);
            var timeZone = TimeZoneInfo.FindSystemTimeZoneById(timeZoneKey);
            // TODO: Later read this varialble from application settings
            DateTime startDateIst =
                TimeZoneInfo.ConvertTimeBySystemTimeZoneId(today, timeZoneKey).Date;

            DateTime endDateIst =
               startDateIst.AddDays(1).AddSeconds(-1);

            DateTime startDateUtc = TimeZoneInfo.ConvertTimeToUtc(startDateIst, TimeZoneInfo.FindSystemTimeZoneById(timeZoneKey));
            DateTime endDateUtc = TimeZoneInfo.ConvertTimeToUtc(endDateIst, TimeZoneInfo.FindSystemTimeZoneById(timeZoneKey));


            var launchedClassesInfo = (from lessonExecution in Db.Lesson_Execution
                                       join lessonPlan in Db.Lesson_Plans on lessonExecution.Plan_Item_Key equals lessonPlan.Plan_Item_Key
                                       where lessonExecution.Is_Launched && lessonExecution.Launch_Date >= startDateUtc && lessonExecution.Launch_Date <= endDateUtc
                                       && lessonPlan.Item_Type == (int)LessonTopicItemTypes.CLASS
                                       select new
                                       {
                                           lessonName = lessonPlan.Lessons.Lesson_Name,
                                           courseName = lessonPlan.Lessons.Courses.Course_Name,
                                           programName = lessonPlan.Lessons.Courses.Programs.Program_Name,
                                           batchName = lessonExecution.Batches.Batch_Name,
                                           planItemkey = lessonExecution.Plan_Item_Key,
                                           liveSessionId = lessonExecution.Live_Session_Id,
                                       }).Distinct().ToList();

            var result = new DailyUsageReportEmailDTO()
            {
                emailDate = startDateIst.ToString("MMMM dd, yyyy (dddd)")
            };


            var requestModel = new LiveSessionDetailsRequestModel();
            requestModel.liveSessionIds = launchedClassesInfo.Select(s => s.liveSessionId).ToList();
            requestModel.StartDate = startDateUtc;
            requestModel.EndDate = endDateUtc;
            var response = LiveAPIHelper.getLiveSessionDetails(requestModel, dbPointer);
            if (response.continueLiveSessionIds.Count > 0)
            {
                var continuedClassInfo = (from lessonExecution in Db.Lesson_Execution
                                          join lessonPlan in Db.Lesson_Plans on lessonExecution.Plan_Item_Key equals lessonPlan.Plan_Item_Key
                                          where lessonExecution.Is_Launched && response.continueLiveSessionIds.Contains(lessonExecution.Live_Session_Id)
                                          && lessonPlan.Item_Type == (int)LessonTopicItemTypes.CLASS
                                          select new
                                          {
                                              lessonName = lessonPlan.Lessons.Lesson_Name,
                                              courseName = lessonPlan.Lessons.Courses.Course_Name,
                                              programName = lessonPlan.Lessons.Courses.Programs.Program_Name,
                                              batchName = lessonExecution.Batches.Batch_Name,
                                              planItemkey = lessonExecution.Plan_Item_Key,
                                              liveSessionId = lessonExecution.Live_Session_Id,
                                          }).Distinct().ToList();

                launchedClassesInfo.AddRange(continuedClassInfo);
            }

            foreach (var launchedClass in launchedClassesInfo)
            {
                var liveSessionDetail = response.liveSessionDetailList.FirstOrDefault(s => s.liveSessionId == launchedClass.liveSessionId);
                if (liveSessionDetail != null)
                {
                    foreach (var deliveryLog in liveSessionDetail.deliveryLogs)
                    {
                        if (deliveryLog.participantsCount > 0 || includeZeroParticipants)
                        {
                            var currentItem = new TodaysClassDetails()
                            {
                                batchName = launchedClass.batchName,
                                courseName = launchedClass.courseName,
                                lessonName = launchedClass.lessonName,
                                programName = launchedClass.programName,
                                teacherName = deliveryLog.instructorFirstName + ' ' + deliveryLog.instructorLastName
                            };
                            currentItem.participantCount = deliveryLog.participantsCount;
                            var totalMinutes = ((int)deliveryLog.endTime.Subtract(deliveryLog.startTime).TotalMinutes);
                            if (totalMinutes > 0)
                            {

                                var localStartTime = TimeZoneInfo.ConvertTimeFromUtc(deliveryLog.startTime,
                                    timeZone);
                                var localEndTime = TimeZoneInfo.ConvertTimeFromUtc(deliveryLog.endTime,
                                    timeZone);
                                if ((localEndTime - localStartTime).TotalMinutes > 0)
                                {
                                    currentItem.durationAndTime += localStartTime.ToString("hh:mm tt") + " - " +
                                                                   localEndTime.ToString("hh:mm tt") + "<br/>";
                                }

                                currentItem.durationAndTime += totalMinutes.ToString() + " min(s)";

                                result.classes.Add(currentItem);
                            }
                        }

                    }
                }
            }
            result.hasClasses = result.classes.Count > 0;
            return result;

        }

        private List<UpcomingClassesEmailDTO> getScheduledLiveClasses(Skilltron_ClientConnection Db, int userContext, DateTime today)
        {

            var batchDetails = (from batchUserMapping in Db.Batches_User_Mapping
                                where batchUserMapping.User_Context_Id == userContext
                                select new
                                {
                                    batchId = batchUserMapping.Batch_Id,
                                    userId = batchUserMapping.User_Id,
                                    email = batchUserMapping.Users.Email,
                                    firstName = batchUserMapping.Users.First_Name,
                                    lastName = batchUserMapping.Users.Last_Name
                                }).ToList();

            var batchIds = batchDetails.Select(s => s.batchId).Distinct().ToList();


            var plannedLiveClassCollection = (from lessonExecution in Db.Lesson_Execution
                                              join classItem in Db.Classes
                                              on lessonExecution.Lesson_Plans.Item_Id equals classItem.Class_Id
                                              where batchIds.Contains(lessonExecution.Batch_Id)
                                              && lessonExecution.Lesson_Plans.Item_Type == (int)LessonTopicItemTypes.CLASS
                                              && !lessonExecution.Is_Launched
                                              select new
                                              {
                                                  classId = classItem.Class_Id,
                                                  planItemkey = lessonExecution.Plan_Item_Key,
                                                  metaData = lessonExecution.Execution_Meta_Data,
                                                  classDescription = classItem.Class_Description,
                                                  courseName = lessonExecution.Lesson_Plans.Lessons.Courses.Course_Name,
                                                  batchId = lessonExecution.Batch_Id,
                                                  lessonName = lessonExecution.Lesson_Plans.Lessons.Lesson_Name
                                              }).ToList();

            string timeZoneKey = DBEntityHelper.getClientTimeZoneKey(Db);
            // TODO: Later read this varialble from application settings
            DateTime startDate =
                TimeZoneInfo.ConvertTimeBySystemTimeZoneId(today, timeZoneKey).AddDays(1).Date;

            DateTime endDate =
               startDate.AddDays(1).AddSeconds(-1);

            var plannedLiveClasses = plannedLiveClassCollection.Select(s => new
            {
                classId = s.classId,
                planItemkey = s.planItemkey,
                classDescription = s.classDescription,
                courseName = s.courseName,
                batchId = s.batchId,
                lessonName = s.lessonName,
                scheduleDetails = JsonConvert.DeserializeObject<LiveSession>(s.metaData)
            }).Where(s =>
                s.scheduleDetails.sessionStartDate.HasValue &&
                TimeZoneInfo.ConvertTimeBySystemTimeZoneId(s.scheduleDetails.sessionStartDate.Value, timeZoneKey) >= startDate &&
                TimeZoneInfo.ConvertTimeBySystemTimeZoneId(s.scheduleDetails.sessionStartDate.Value, timeZoneKey) <= endDate
            ).OrderBy(s => s.scheduleDetails.sessionStartDate).ToList();

            var userGroups = batchDetails.GroupBy(s => s.userId).ToList();
            var result = new List<UpcomingClassesEmailDTO>();
            foreach (var userGroup in userGroups)
            {
                var batchItem = userGroup.First();
                var userPlannedLiveClass = new UpcomingClassesEmailDTO()
                {
                    email = batchItem.email,
                    firstName = batchItem.firstName,
                    lastName = batchItem.lastName,
                    tomorrowDate = startDate.ToString("MMMM dd, yyyy (dddd)")
                };
                foreach (var batch in userGroup.ToList())
                {
                    var batchClasses = plannedLiveClasses.Where(s => s.batchId == batch.batchId).ToList();
                    if (batchClasses.Count > 0)
                    {
                        foreach (var plannedLiveClass in batchClasses)
                        {
                            var localTime = TimeZoneInfo.ConvertTimeBySystemTimeZoneId(plannedLiveClass.scheduleDetails.sessionStartDate.Value, timeZoneKey);
                            userPlannedLiveClass.classes.Add(new TomorrowsClass()
                            {
                                courseName = plannedLiveClass.courseName,
                                lessonName = plannedLiveClass.lessonName,
                                startTime = localTime.ToString("hh:mm tt"),
                                endTime = localTime.AddMinutes(plannedLiveClass.scheduleDetails.sessionDuration).ToString("hh:mm tt")
                            });
                        }

                    }
                }

                if (userPlannedLiveClass.classes.Count > 0)
                {
                    result.Add(userPlannedLiveClass);
                }
            }

            return result;
        }

        public List<RecommendationQuote> getRecommendationQuoteFile()
        {
            var webClient = new WebClient
            {
                Headers =
                {
                    ["Content-type"] = "application/json"
                },
                Encoding = Encoding.UTF8
            };

            string response = webClient.DownloadString("https://disprzblobindia.blob.core.windows.net/clientcontents/EmailAssets/skilltron/Recommendation/RecommendationQuotes.json");
            var file = JsonConvert.DeserializeObject<List<RecommendationQuote>>(response);

            return file;
        }

        #endregion
    }
}