using Dapper;
using DeviceDetectorNET;
using DisprzCommonLibrary.Dapper.Interface;
using DisprzCommonLibrary.DbHelper.Interfaces;
using DisprzCommonLibrary.Helpers.Interfaces;
using DisprzCommonLibrary.Models.Enums;
using DisprzEventCore.Enums;
using DisprzEventCore.Models;
using DisprzEventCore.Utils;
using DisprzLibrary.NetFramework.CustomConfigurationProvider;
using Microsoft.Ajax.Utilities;
using Newtonsoft.Json;
using System;
using System.Collections;
using System.Collections.Generic;
using System.Configuration;
using System.Data;
using System.Data.Entity;
using System.Data.SqlClient;
using System.IO;
using System.Linq;
using System.Net;
using System.Net.Http;
using System.Net.Mail;
using System.Runtime.Remoting.Messaging;
using System.Text;
using System.Text.RegularExpressions;
using System.Threading.Tasks;
using System.Web;
using System.Web.Http;
using Unity;
using WebApiService.App_Start;
using WebApiService.AppClasses.Authentication;
using WebApiService.AppClasses.Authorization;
using WebApiService.AppClasses.Constants;
using WebApiService.AppClasses.Enums;
using WebApiService.AppClasses.Helpers.ContentParserHelper;
using WebApiService.AppClasses.Helpers.DateHelpers;
using WebApiService.AppClasses.Helpers.LiveHelpers;
using WebApiService.AppClasses.Helpers.mooc;
using WebApiService.AppClasses.Helpers.QuizV2Helper;
using WebApiService.AppClasses.Helpers.TypeHandler;
using WebApiService.AppClasses.Helpers.UserHelpers;
using WebApiService.AppClasses.Notification;
using WebApiService.AppClasses.Observables;
using WebApiService.Controllers.Corporate;
using WebApiService.DbModels;
using WebApiService.DTOs;
using WebApiService.DTOs.Activity;
using WebApiService.DTOs.Common;
using WebApiService.DTOs.Corporate;
using WebApiService.DTOs.Corporate.Calendar;
using WebApiService.DTOs.Corporate.Versioning;
using WebApiService.DTOs.Leaderboard;
using WebApiService.DTOs.LearnerWallet;
using WebApiService.DTOs.LiveAPI;
using WebApiService.DTOs.MyJourney;
using WebApiService.DTOs.Notification;
using WebApiService.DTOs.SSO;
using WebApiService.DTOs.WebHook;
using WebApiService.Models;
using WebApiService.Models.UserSession;
using WebApiService.SQLFiles;
using WebApiService.Utils;
using WebGrease.Css.Extensions;
using ModuleRecommendationConfig = DisprzCommonLibrary.Models.ModuleRecommendationConfig;
using PlatformModuleConfiguration = DisprzCommonLibrary.Models.PlatformModuleConfiguration;

namespace WebApiService.AppClasses.Helpers
{
    public static class DBModuleEntityHelper
    {
        // This method call SaveChanges conditionally for quiz/assignment submissions
        public static async Task<Module_Audiences> removeModuleUsageForUser(Skilltron_ClientConnection Db, int moduleId, int userId, string dbPointer, string accessTokenString)
        {
            var moduleRecord = (from moduleAudience in Db.Module_Audiences
                                where moduleAudience.Module_ID == moduleId && moduleAudience.User_Id == userId
                                select new
                                {
                                   moduleAudience,
                                }).FirstOrDefault();

            if (moduleRecord != null)
            {
                try
                {
                    var sqlFileHelper = UnityConfig.GetService<ISqlFileHelper>();
                    await sqlFileHelper.ExecuteQuery(sqlFileHelper.GetSqlFile()(SQLFileConstants.RemoveActivityDataOfModuleUser), queries =>
                    {
                        return UnityConfig.GetService<IDapperHelper>().ExecuteAsync(queries, new { moduleId, userId }, dbPointer);
                    });
                }
                catch(Exception ex)
                {
                    LogHelper.logError($"Module Usage Remove :: Error occured while trying to remove module/activity the data of user {moduleId} for client {dbPointer}", ex, new
                    {
                        moduleId
                    }, dbPointer: dbPointer);
                }

                //Assignment Progress
                var assignmentIds = (from map in Db.Module_Activities_Mapping
                                     where map.Module_ID == moduleId &&  map.Activities.Activity_Type_ID == (int)ActivityTypes.ASSIGNMENT
                                     select map.Activity_ID).ToList();

                if (assignmentIds.Any())
                {
                    var assignmentParticipantRecords = Db.Assignment_Participants.Where(a => assignmentIds.Contains(a.Assignment_Id) && a.Participant_User_Id == userId);
                    var questionResponseCollection = (from questionResponse in Db.Question_User_Responses
                                                      where questionResponse.Question_Collection.Question_Context_Type ==
                                                      (int)QuestionCollectionContextTypes.ASSIGNMENT && assignmentIds.Contains(questionResponse.Question_Collection.Question_Context_Id)
                                                      && questionResponse.User_Id == userId
                                                      select questionResponse).ToList();

                    var questionIds = questionResponseCollection.Select(a => a.Question_Id).ToList();
                    var responseAttachments = (from attachment in Db.File_Attachments
                                               where questionIds.Contains(attachment.Attachment_Context_Id) &&
                                               (
                                                    (
                                                        attachment.Attachment_Context_Type == (int)ContextTypes.ASSIGNMENT_QUESTION_RESPONSE
                                                        && attachment.Uploaded_By == userId
                                                    )
                                                    || (
                                                        attachment.Attachment_Context_Type == (int)ContextTypes.ASSIGNMENT_RESPONSE_FEEDBACK
                                                        && attachment.Uploaded_For == userId
                                                    )
                                               )
                                               select attachment).ToList();

                    if (responseAttachments.Count > 0)
                    {
                        var attachmentIds = responseAttachments.Select(a => a.Attachment_Id).ToList();
                        var attachmentPages = (from attachmentPage in Db.File_Attachment_Pages where attachmentIds.Contains(attachmentPage.Attachment_Id) select attachmentPage).ToList();
                        var ioHelper = AppHelpers.getIoHelper();
                        responseAttachments.ForEach(attachment =>
                        {
                            ioHelper.moveFilestoDeletedStorage(attachment.Orginal_File_Url, true);
                        });
                        attachmentPages.ForEach(page =>
                        {
                            ioHelper.moveFilestoDeletedStorage(page.Page_Url, true);
                        });
                        Db.File_Attachment_Pages.RemoveRange(attachmentPages);
                        Db.File_Attachments.RemoveRange(responseAttachments);
                    }
                    var moduleDetails = Db.Modules.Find(moduleId);
                    await DBEntityHelper.removeAssignmentNotificationForUser(dbPointer, assignmentIds, userId, moduleDetails.Module_Author, accessTokenString);

                    Db.Question_User_Responses.RemoveRange(questionResponseCollection);
                    Db.Assignment_Participants.RemoveRange(assignmentParticipantRecords);
                    await DBEntityHelper.DeleteAssignmentMetaForUserId(assignmentIds,userId, Db.DbPointer);

                }

                var userPreferenceForParticipant = (from userPrefence in Db.User_Preference
                                                    where userPrefence.User_Id == userId
                                                    select userPrefence).FirstOrDefault();
                if (userPreferenceForParticipant == null)
                {
                    UserPreference userPreferenceString = new UserPreference();
                    userPreferenceString.unEnrolledModulesCumulativeTimeSpent = moduleRecord.moduleAudience.Cumulative_Time_Spent;
                    userPreferenceForParticipant = Db.User_Preference.Create();
                    userPreferenceForParticipant.User_Id = userId;
                    userPreferenceForParticipant.User_Preference1 = JsonConvert.SerializeObject(userPreferenceString);
                    userPreferenceForParticipant.Updated_On = DateTime.UtcNow;
                    Db.User_Preference.Add(userPreferenceForParticipant);
                }
                else
                {
                    var userPreferenceString = new UserPreference();
                    if (!string.IsNullOrEmpty(userPreferenceForParticipant.User_Preference1))
                    {
                        userPreferenceString = JsonConvert.DeserializeObject<UserPreference>(userPreferenceForParticipant.User_Preference1);
                    }
                    userPreferenceString.unEnrolledModulesCumulativeTimeSpent += moduleRecord.moduleAudience.Cumulative_Time_Spent;
                    userPreferenceForParticipant.User_Preference1 = JsonConvert.SerializeObject(userPreferenceString);
                }

                var quizIds = (from map in Db.Module_Activities_Mapping
                               where map.Module_ID == moduleId && map.Activities.Activity_Type_ID == (int)ActivityTypes.QUIZ
                               select map.Activity_ID).ToList();
                if (quizIds.Any() || assignmentIds.Any())
                {
                    // Need to call this, since we need to make the activity draft if there are no submissions
                    Db.SaveChanges();

                    if (quizIds.Any())
                    {
                        var quizRecords = (from quiz in Db.Quizzes where quizIds.Contains(quiz.Quiz_ID) select quiz).ToList();
                        var submissions = (from participant in Db.Quiz_Participants
                                           where quizIds.Contains(participant.Quiz_ID) &&
                                           participant.Participant_Status == 2
                                           select new { quizId = participant.Quiz_ID }).ToList();
                        foreach (var quiz in quizRecords)
                        {
                            var isQuizhasSubmissions = submissions.Any(a => a.quizId == quiz.Quiz_ID);
                            if (!isQuizhasSubmissions)
                            {
                                quiz.Quiz_Status = 1;  // DRAFT
                                quiz.Is_Published = false;
                                quiz.Quiz_Launched_On = null;
                            }
                        }
                    }

                    if (assignmentIds.Any())
                    {
                        var assignmentRecords = (from assignment in Db.Assignments where assignmentIds.Contains(assignment.Assignment_Id) select assignment).ToList();
                        var submissions = (from participant in Db.Assignment_Participants
                                           where participant.Participant_Status >= (int)ParticipantAssignmentQuestionStatus.INPROGRESS
                                            && assignmentIds.Contains(participant.Assignment_Id)
                                           select new { participant.Assignment_Id }).ToList();

                        foreach (var assignment in assignmentRecords)
                        {
                            var isAssignmenthasSubmissions = submissions.Any(a => a.Assignment_Id == assignment.Assignment_Id);
                            if (!isAssignmenthasSubmissions)
                            {
                                assignment.Assignment_Status = 1;  // DRAFT
                            }
                        }
                    }
                }

                return moduleRecord.moduleAudience;
            }

            return null;
        }

        public static void sendModuleCertificateNotification(ModuleCertificateDTO userCertificate, string pdfPath, string dbPointer, int emailTypeId)
        {
            using (var Db = new Skilltron_ClientConnection(dbPointer))
            {
                var emailTypePref = DBEntityHelper.getEmailTypePreference(emailTypeId, Db, userCertificate.userPreferredLanguage);
                if ((bool)emailTypePref.IsEnabled)
                {
                    var moduleCompletionDate = DateTime.Parse(userCertificate.moduleCompletionDate);
                    userCertificate.moduleCompletionDate = DateFormatHelpers.FormatDateForEmailBodyBasedOnUserLanguage(moduleCompletionDate, userCertificate.userPreferredLanguage, true, false);
                    var orgInfo = Db.Organization_Information.FirstOrDefault();
                    var ioHelper = AppHelpers.getIoHelper();
                    var attachments = new List<Attachment>();
                    attachments.Add(new Attachment(ioHelper.getFileAsStream(pdfPath, "", true), Path.GetFileName(pdfPath)));
                    var emailHelper = new EmailHelper(emailTypePref, orgInfo.Email_Title, orgInfo.Email_From_Address);
                    emailHelper.sendEmail(new List<EmailRecipients>()
                    {
                        new EmailRecipients
                            {
                                emailAddress = userCertificate.email,
                                displayName = userCertificate.userFullName
                            }
                    }, userCertificate, dbPointer, attachments);
                }
            }
        }

        public static async Task<int> GetParentModuleIdAsync(int moduleId, string dbPointer)
        {
            var sqlFileHelper = UnityConfig.GetService<ISqlFileHelper>();
            return await sqlFileHelper.ExecuteQuery(sqlFileHelper.GetSqlFile()(SQLFileConstants.GetParentModuleId), queries =>
            {
                return UnityConfig.GetService<IDapperHelper>().QueryAsync<int>(queries, new { moduleId }, dbPointer);
            });
        }

        public static async Task<VersionDetail> GetModuleVersionDetailAsync(int moduleId, string dbPointer)
        {
            var sqlFileHelper = UnityConfig.GetService<ISqlFileHelper>();
            return await sqlFileHelper.ExecuteQuery(sqlFileHelper.GetSqlFile()(SQLFileConstants.GetModuleVersionDetails), queries =>
            {
                return UnityConfig.GetService<IDapperHelper>().QueryAsync<VersionDetail>(queries, new { moduleId }, dbPointer);
            });
        }

        public static async Task<int> GetMaxVersionNumberOfModuleAsync(int parentModuleId, string dbPointer)
        {
            int maxVersion = 1;
            var sqlFileHelper = UnityConfig.GetService<ISqlFileHelper>();
            maxVersion = await sqlFileHelper.ExecuteQuery(sqlFileHelper.GetSqlFile()(SQLFileConstants.GetMaxVersionNumberOfModule), queries =>
            {
                return UnityConfig.GetService<IDapperHelper>().QueryAsync<int>(queries, new { parentModuleId }, dbPointer);
            });
            return maxVersion;
        }

        public static async Task<int> GetModuleVersionIdAsync(int parentModuleId, int versionNumber, string dbPointer)
        {
            var sqlFileHelper = UnityConfig.GetService<ISqlFileHelper>();
            return await sqlFileHelper.ExecuteQuery(sqlFileHelper.GetSqlFile()(SQLFileConstants.GetModuleVersionId), queries =>
            {
                return UnityConfig.GetService<IDapperHelper>().QueryAsync<int>(queries, new { parentModuleId, versionNumber }, dbPointer);
            });
        }

        public static async Task<VersionDetail> GetMaxVersionDetailAsync(int parentModuleId, string dbPointer, bool onlyPublishedVersion = false)
        {
            var sqlFileHelper = UnityConfig.GetService<ISqlFileHelper>();
            return await sqlFileHelper.ExecuteQuery(sqlFileHelper.GetSqlFile()(SQLFileConstants.GetMaxVersionDetails), queries =>
            {
                return UnityConfig.GetService<IDapperHelper>().QueryAsync<VersionDetail>(queries, new { parentModuleId, onlyPublishedVersion }, dbPointer);
            });
        }

        /// <summary>
        /// To know whether the module is the latest version
        /// </summary>
        /// <param name="parentModuleId"></param>
        /// <param name="moduleId"></param>
        /// <param name="dbPointer"></param>
        /// <returns></returns>
        public static async Task<bool> IsModuleVersionIsLatestAsync(int? parentModuleId, int moduleId, string dbPointer, bool onlyPublishedVersion = false)
        {
            var maxVersionDetail = await GetMaxVersionDetailAsync((int)parentModuleId, dbPointer, onlyPublishedVersion);
            return maxVersionDetail.moduleId == moduleId;
        }

        /// <summary>
        /// Method to get List of versions available for a module
        /// </summary>
        /// <param name="parentModuleId"></param>
        /// <param name="getOnlyPublished"></param>
        /// <param name="dbPointer"></param>
        /// <returns></returns>
        public static List<VersionDetail> GetAvailableVersionsOfModule(int parentModuleId, string dbPointer, int userId, bool getOnlyEnrolled = false, bool getOnlyPublished = false)
        {
            var sqlFileHelper = UnityConfig.GetService<ISqlFileHelper>();
            return sqlFileHelper.ExecuteQuery(sqlFileHelper.GetSqlFile()(SQLFileConstants.GetAvailableVersionsOfModule), queries =>
            {
                return UnityConfig.GetService<IDapperHelper>().QueryList<VersionDetail>(queries, new { parentModuleId, userId, getOnlyEnrolled, getOnlyPublished }, dbPointer);
            });
        }

        public static List<VersionDetail> GetMaxAndEnrolledModuleVersionsForLearner(int parentModuleId, int userId, string dbPointer, bool getOnlyEnrolled = false)
        {
            var sqlFileHelper = UnityConfig.GetService<ISqlFileHelper>();
            return sqlFileHelper.ExecuteQuery(sqlFileHelper.GetSqlFile()(SQLFileConstants.GetMaxAndEnrolledModuleVersionsForLearner), queries =>
            {
                return UnityConfig.GetService<IDapperHelper>().QueryList<VersionDetail>(queries, new { parentModuleId, userId }, dbPointer);
            });
        }

        public static List<int> GetAllMaxVersionModuleIds(string dbPointer)
        {
            var sqlFileHelper = UnityConfig.GetService<ISqlFileHelper>();
            return sqlFileHelper.ExecuteQuery(sqlFileHelper.GetSqlFile()(SQLFileConstants.GetAllMaxVersionModuleIds), queries =>
            {
                return UnityConfig.GetService<IDapperHelper>().QueryList<int>(queries, dbPointer: dbPointer);
            });
        }

        /// <summary>
        /// Returns a boolean saying whether any module version is
        /// completed by a learner
        /// </summary>
        /// <param name="parentModuleId"></param>
        /// <param name="userId"></param>
        /// <param name="dbPointer"></param>
        /// <returns>Task of bool</returns>
        public static async Task<bool> IsAnyModuleVersionCompleted(int parentModuleId, int userId, string dbPointer)
        {
            var sqlFileHelper = UnityConfig.GetService<ISqlFileHelper>();
            return await sqlFileHelper.ExecuteQuery(sqlFileHelper.GetSqlFile()(SQLFileConstants.IsAnyModuleVersionCompleted), queries =>
            {
                var result = UnityConfig.GetService<IDapperHelper>().Query<bool>(queries, new { parentModuleId, userId }, dbPointer);
                return Task.FromResult(result);
            });
        }

        public static async Task<List<PreRequisiteModuleDetails>> GetPrerequisiteModuleDetails(List<int> preRequisiteModuleIds, int userId, string dbPointer)
        {
            var sqlFileHelper = UnityConfig.GetService<ISqlFileHelper>();
            return await sqlFileHelper.ExecuteQuery(sqlFileHelper.GetSqlFile()(SQLFileConstants.GetPrerequisiteModuleDetails), queries =>
            {
                return UnityConfig.GetService<IDapperHelper>().QueryListAsync<PreRequisiteModuleDetails>(queries, new { jsonPreRequisiteIds = JsonConvert.SerializeObject(preRequisiteModuleIds), userid = userId }, dbPointer);
            });
        }

        public static void removeLearnerModuleProgress(string dbPointer, int moduleId, List<int> userIds, string accessTokenString, MinimalisticUser adminUser, int unEnrollmentContext, bool isUnEnroll)
        {
            var sqlFileHelper = UnityConfig.GetService<ISqlFileHelper>();
            using (var Db = new Skilltron_ClientConnection(dbPointer))
            {
                var moduleRecord = sqlFileHelper.ExecuteQuery(sqlFileHelper.GetSqlFile()(SQLFileConstants.GetModuleAndSurveyDetails), queries =>
                {
                    return UnityConfig.GetService<IDapperHelper>().Query<ResetModule>(queries, new { moduleId }, dbPointer);
                });

                var quizV2List = sqlFileHelper.ExecuteQuery(sqlFileHelper.GetSqlFile()(SQLFileConstants.GetQuizV2IdsByModule), queries =>
                {
                    return UnityConfig.GetService<IDapperHelper>().QueryList<string>(queries, new { moduleId }, dbPointer);
                });

                if (moduleRecord != null)
                {
                    try
                    {
                        var evaluationApiUrl = AppHelpers.getExternalConfigUrl(ExternalConfigs.EVALUATIONSERVICEURL, dbPointer);
                        var chunks = userIds
                                    .Select((userId, index) => new { userId, index })
                                    .GroupBy(g => g.index / 10000)
                                    .Select(g => g.Select(u => u.userId).ToList())
                                    .ToList();
                        var modulesEvaluationDetail = getEvaluationAndRunDetails(dbPointer, accessTokenString, evaluationApiUrl, new List<int> { moduleId });
                        var blobUrls = new List<string>();
                        var assignmentIds = new List<int>();
                        var surveyResponseTokens = new List<string>();
                        var resetCount = 0;
                        var surveyResponsesToReset = new Dictionary<int, List<string>>();
                        chunks.ForEach(usersToResetModule =>
                        {
                            var moduleUsageResetSucceeded = true;
                            DynamicParameters queryParameters = new DynamicParameters();
                            queryParameters.Add("@userIdsJson", JsonConvert.SerializeObject(usersToResetModule));
                            queryParameters.Add("@moduleId", moduleId);
                            queryParameters.Add("@isAutoReset", false);
                            queryParameters.Add("@isUnenrollment", isUnEnroll);
                            queryParameters.Add("@resetType", null);
                            queryParameters.Add("@canDeleteCertificate", false);
                            var gridReader = Db.Database.Connection.QueryMultiple("SelfPacedAudienceBulkReset @userIdsJson, @moduleId, @isAutoReset, @isUnenrollment, @resetType, @canDeleteCertificate", queryParameters, commandTimeout: 600);
                            var errors = gridReader.Read<string>();
                            if (errors.Any(e => !string.IsNullOrWhiteSpace(e)))
                            {
                                moduleUsageResetSucceeded = false;
                                LogHelper.logError($"Module Usage Remove :: Error occured while doing bulk reset form module {moduleId}", new Exception(errors.Where(e => !String.IsNullOrWhiteSpace(e)).FirstOrDefault()), new
                                {
                                    moduleId,
                                    userIds = string.Join(",", usersToResetModule),
                                }, dbPointer);
                            }
                            else
                            {
                                quizV2List.ForEach(quizId =>
                                {
                                    ModularQuizServiceHelper.resetQuizParticipants(quizId, usersToResetModule, dbPointer, accessTokenString);
                                });

                                resetCount += usersToResetModule.Count;
                                assignmentIds.AddRange(gridReader.Read<int>());
                                blobUrls.AddRange(gridReader.Read<string>());
                                surveyResponseTokens.AddRange(gridReader.Read<string>());
                            }

                            if (moduleUsageResetSucceeded)
                            {
                                //capture all the survey responses that needs to be reset
                                if (!string.IsNullOrWhiteSpace(moduleRecord.surveyId) && surveyResponseTokens.Count > 0)
                                {
                                    if (!surveyResponsesToReset.ContainsKey(moduleId))
                                    {
                                        surveyResponsesToReset.Add(moduleId, new List<string>());
                                    }
                                    surveyResponsesToReset[moduleId].AddRange(surveyResponseTokens);
                                }

                                var evaluationDetailOfModule = modulesEvaluationDetail.Where(a => a.evaluationEntityId == moduleId).FirstOrDefault();
                                if (evaluationDetailOfModule != null)
                                {
                                    removeEvaluationResponses(dbPointer, evaluationApiUrl, accessTokenString, new DeleteEvaluationResponsesRequest
                                    {
                                        evaluationAudiences = usersToResetModule,
                                        evaluationId = evaluationDetailOfModule.evaluationId,
                                        evaluationRunId = evaluationDetailOfModule.evaluationRunId
                                    });
                                }

                                //remove assignment notifications if any
                                if (assignmentIds.Count > 0 && moduleRecord.authorUserId > 0 && !string.IsNullOrEmpty(accessTokenString))
                                {
                                    TaskWithContext.Run(async () =>
                                    {
                                        List<Func<Task>> notificationRemoveTasks = new List<Func<Task>>();
                                        foreach (var userId in userIds)
                                        {
                                            notificationRemoveTasks.Add(new Func<Task>(() => DBEntityHelper.removeAssignmentNotificationForUser(dbPointer, assignmentIds, userId, moduleRecord.authorUserId, accessTokenString)));

                                        }
                                        await AppHelpers.ParallelForEachAsync(notificationRemoveTasks, 20, async notificationRemoveTask =>
                                        {
                                            await notificationRemoveTask();
                                        });

                                    });
                                }

                                // Define the CloudEventType based on the isUnEnroll flag
                                string eventType = isUnEnroll
                                    ? CloudEventTypes.E_SIGNATURE_AUDIT_DELETE
                                    : CloudEventTypes.E_SIGNATURE_AUDIT_RESET;

                                // Run the task with the determined eventType
                                // If the module is mapped with e-Signature, reset the learners to the e-signature audit for reset.
                                TaskWithContext.Run(async () =>
                                {
                                    // This Task.run will use a separate thread to execute the operation
                                    await DBModuleEntityHelper.TriggerActionForESignatureIfModuleIsMapped(eventType, moduleId, usersToResetModule, dbPointer);
                                });


                                TaskWithContext.Run(() =>
                                {
                                    using (var clientDb = new Skilltron_ClientConnection(dbPointer))
                                    {
                                        if (resetCount > 0 && moduleRecord.skillId > 0)
                                        {
                                            DBEntityHelper.updateLearnerSkillAnalyticsForSkill(dbPointer, moduleRecord.skillId);
                                        }
                                    }
                                });

                                LogHelper.logInfo($"Module Usage Remove :: Successfully resetted modules for a total of {resetCount}", new
                                {
                                    moduleId
                                }, dbPointer: dbPointer);
                            }
                        });
                    }
                    catch (Exception ex)
                    {
                        LogHelper.logError($"Module Usage Remove :: Error occured while trying to auto reset users of module {moduleId} for client {dbPointer}", ex, new
                        {
                            moduleId
                        }, dbPointer: dbPointer);
                    }

                    if (isUnEnroll)
                    {
                        //Add audit log for module unenrollment
                        List<List<int>> learnerIdChunks = AppHelpers.ListPartitionToChunks<int>(userIds, 1000);
                        var moduleName = DBEntityHelper.getModuleName(moduleId, dbPointer);
                        var auditlogEvent = AuditLogEvents.MODULEUNENROLLMENT;
                        var terminology = DBEntityHelper.getTerminologyStrings(dbPointer);
                        var uniqueIdentifier = Guid.NewGuid();
                        var auditRequest = new
                        {
                            auditEvent = auditlogEvent.ToString(),
                            auditLogInfo = new
                            {
                                moduleId = moduleId,
                                actionDetail = $"{userIds.Count} {(userIds.Count > 1 ? "users" : "user")} unenrolled from {terminology.module} - {moduleName}",
                                moduleName = Regex.Replace(moduleName.ToLower(), @"\s", "")
                            },
                            performedBy = adminUser.UserId,
                            performedByName = adminUser.FirstName + (!string.IsNullOrWhiteSpace(adminUser.LastName) ? $" {adminUser.LastName}" : ""),
                            performedOn = DateTime.UtcNow,
                            dbPointer,
                            uniqueIdentifier
                        };
                        AppHelpers.pushtoAuditLogAsync(auditRequest, dbPointer);
                        foreach (var learnerIdsToLog in learnerIdChunks)
                        {
                            var auditDetailedRequest = new
                            {
                                auditEvent = auditlogEvent.ToString() + "_DETAILED",
                                auditLogInfo = new
                                {
                                    userId = learnerIdsToLog,
                                },
                                dbPointer,
                                uniqueIdentifier
                            };
                            AppHelpers.pushtoAuditLogAsync(auditDetailedRequest, dbPointer);
                        }

                        DBEntityHelper.AddModuleUnEnrollmentLogAsync(Db, dbPointer, moduleId, userIds, adminUser.UserId, unEnrollmentContext);
                    }
                }
            }
        }

        public static void resetLearnerModuleProgress(string dbPointer, int moduleId, List<int> userIds, string accessTokenString, MinimalisticUser adminUser)
        {
            var sqlFileHelper = UnityConfig.GetService<ISqlFileHelper>();
            using (var Db = new Skilltron_ClientConnection(dbPointer))
            {
                var moduleRecord = sqlFileHelper.ExecuteQuery(sqlFileHelper.GetSqlFile()(SQLFileConstants.GetModuleAndSurveyDetails), queries =>
                {
                    return UnityConfig.GetService<IDapperHelper>().Query<ResetModule>(queries, new { moduleId }, dbPointer);
                });

                var quizV2List = sqlFileHelper.ExecuteQuery(sqlFileHelper.GetSqlFile()(SQLFileConstants.GetQuizV2IdsByModule), queries =>
                {
                    return UnityConfig.GetService<IDapperHelper>().QueryList<string>(queries, new { moduleId }, dbPointer);
                });

                if (moduleRecord != null)
                {
                    try
                    {
                        var evaluationApiUrl = AppHelpers.getExternalConfigUrl(ExternalConfigs.EVALUATIONSERVICEURL, dbPointer);
                        var chunks = userIds
                                    .Select((userId, index) => new { userId, index })
                                    .GroupBy(g => g.index / 10000)
                                    .Select(g => g.Select(u => u.userId).ToList())
                                    .ToList();
                        var modulesEvaluationDetail = getEvaluationAndRunDetails(dbPointer, accessTokenString, evaluationApiUrl, new List<int> { moduleId });
                        var blobUrls = new List<string>();
                        var assignmentIds = new List<int>();
                        var surveyResponseTokens = new List<string>();
                        var resetCount = 0;
                        var surveyResponsesToReset = new Dictionary<int, List<string>>();
                        chunks.ForEach(usersToResetModule =>
                        {
                            var moduleUsageResetSucceeded = true;
                            DynamicParameters queryParameters = new DynamicParameters();
                            queryParameters.Add("@userIdsJson", JsonConvert.SerializeObject(usersToResetModule));
                            queryParameters.Add("@moduleId", moduleId);
                            queryParameters.Add("@isAutoReset", false);
                            queryParameters.Add("@isUnenrollment", false);
                            queryParameters.Add("@resetType", (int)ModuleResetTypes.MANUAL_RESET); //To insert records in Module_Audiences_Archive record as per the SP
                            var gridReader = Db.Database.Connection.QueryMultiple("SelfPacedAudienceBulkReset @userIdsJson, @moduleId, @isAutoReset,@isUnenrollment,@resetType", queryParameters, commandTimeout: 600);
                            var errors = gridReader.Read<string>();
                            if (errors.Any(e => !string.IsNullOrWhiteSpace(e)))
                            {
                                moduleUsageResetSucceeded = false;
                                LogHelper.logError($"Module Usage Remove :: Error occured while doing bulk reset form module {moduleId}", new Exception(errors.Where(e => !String.IsNullOrWhiteSpace(e)).FirstOrDefault()), new
                                {
                                    moduleId,
                                    userIds = string.Join(",", usersToResetModule),
                                }, dbPointer);
                            }
                            else
                            {
                                quizV2List.ForEach(quizId =>
                                {
                                    ModularQuizServiceHelper.resetQuizParticipants(quizId, usersToResetModule, dbPointer, accessTokenString);
                                });

                                resetCount += usersToResetModule.Count;
                                assignmentIds.AddRange(gridReader.Read<int>());
                                blobUrls.AddRange(gridReader.Read<string>());
                                surveyResponseTokens.AddRange(gridReader.Read<string>());
                            }

                            if (moduleUsageResetSucceeded)
                            {
                                //capture all the survey responses that needs to be reset
                                if (!string.IsNullOrWhiteSpace(moduleRecord.surveyId) && surveyResponseTokens.Count > 0)
                                {
                                    if (!surveyResponsesToReset.ContainsKey(moduleId))
                                    {
                                        surveyResponsesToReset.Add(moduleId, new List<string>());
                                    }
                                    surveyResponsesToReset[moduleId].AddRange(surveyResponseTokens);
                                }

                                var evaluationDetailOfModule = modulesEvaluationDetail.Where(a => a.evaluationEntityId == moduleId).FirstOrDefault();
                                if (evaluationDetailOfModule != null)
                                {
                                    removeEvaluationResponses(dbPointer, evaluationApiUrl, accessTokenString, new DeleteEvaluationResponsesRequest
                                    {
                                        evaluationAudiences = usersToResetModule,
                                        evaluationId = evaluationDetailOfModule.evaluationId,
                                        evaluationRunId = evaluationDetailOfModule.evaluationRunId
                                    });
                                }

                                //remove assignment notifications if any
                                if (assignmentIds.Count > 0 && moduleRecord.authorUserId > 0 && !string.IsNullOrEmpty(accessTokenString))
                                {
                                    TaskWithContext.Run(async () =>
                                    {
                                        List<Func<Task>> notificationRemoveTasks = new List<Func<Task>>();
                                        foreach (var userId in userIds)
                                        {
                                            notificationRemoveTasks.Add(new Func<Task>(() => DBEntityHelper.removeAssignmentNotificationForUser(dbPointer, assignmentIds, userId, moduleRecord.authorUserId, accessTokenString)));

                                        }
                                        await AppHelpers.ParallelForEachAsync(notificationRemoveTasks, 20, async notificationRemoveTask =>
                                        {
                                            await notificationRemoveTask();
                                        });

                                    });
                                }

                                //if the module mapped with e-Signature then we need to reset the learnrs to the e-signature audit.
                                TaskWithContext.Run(async () =>
                                {
                                    //This Task.run will use separate thread to execute the operation
                                    await DBModuleEntityHelper.TriggerActionForESignatureIfModuleIsMapped(CloudEventTypes.E_SIGNATURE_AUDIT_RESET, moduleId, usersToResetModule , dbPointer);
                                    await TriggerActionToRemoveRewardsOnModuleReset(usersToResetModule, moduleId,dbPointer);
                                });

                                TaskWithContext.Run(() =>
                                {
                                    using (var clientDb = new Skilltron_ClientConnection(dbPointer))
                                    {
                                        if (resetCount > 0 && moduleRecord.skillId > 0)
                                        {
                                            DBEntityHelper.updateLearnerSkillAnalyticsForSkill(dbPointer, moduleRecord.skillId);
                                        }
                                    }
                                });

                                LogHelper.logInfo($"Module Usage Remove :: Successfully resetted modules for a total of {resetCount}", new
                                {
                                    moduleId
                                }, dbPointer: dbPointer);
                                //Audit log for module reset
                                var auditlogEvent = AuditLogEvents.MODULERESET;
                                var moduleName = DBEntityHelper.getModuleName(moduleId, dbPointer);
                                var terminology = DBEntityHelper.getTerminologyStrings(dbPointer);
                                var uniqueIdentifier = Guid.NewGuid();
                                var auditRequest = new
                                {
                                    auditEvent = auditlogEvent.ToString(),
                                    auditLogInfo = new
                                    {
                                        moduleId = moduleId,
                                        actionDetail = $"{terminology.module} - {moduleName} was reset for {userIds.Count} {(userIds.Count > 1 ? "users" : "user")}",
                                        moduleName = Regex.Replace(moduleName.ToLower(), @"\s", "")
                                    },
                                    performedBy = adminUser.UserId,
                                    performedByName = adminUser.FirstName + (!string.IsNullOrWhiteSpace(adminUser.LastName) ? $" {adminUser.LastName}" : ""),
                                    performedOn = DateTime.UtcNow,
                                    dbPointer,
                                    uniqueIdentifier
                                };
                                AppHelpers.pushtoAuditLogAsync(auditRequest, dbPointer);
                                var learnerIdChunks = AppHelpers.ListPartitionToChunks<int>(userIds, 1000);
                                foreach (var learnerIdsToLog in learnerIdChunks)
                                {
                                    var auditDetailedRequest = new
                                    {
                                        auditEvent = auditlogEvent.ToString() + "_DETAILED",
                                        auditLogInfo = new
                                        {
                                            userId = learnerIdsToLog
                                        },
                                        dbPointer,
                                        uniqueIdentifier
                                    };
                                    AppHelpers.pushtoAuditLogAsync(auditDetailedRequest, dbPointer);
                                }
                            }
                        });
                    }
                    catch (Exception ex)
                    {
                        LogHelper.logError($"Module Usage Remove :: Error occured while trying to auto reset users of module {moduleId} for client {dbPointer}", ex, new
                        {
                            moduleId
                        }, dbPointer: dbPointer);
                    }

                }
            }
        }


        public static void removeEvaluationResponses(string dbPointer, string apiUrl, string accessTokenString, DeleteEvaluationResponsesRequest deleteEvaluationResponsesRequest)
        {
            TaskWithContext.Run(() =>
            {
                try
                {
                    apiUrl = $"{apiUrl}api/evaluation/deleteEvaluationResponses";
                    using (var webclient = AppHelpers.getAccessTokenClient(accessTokenString))
                    {
                        webclient.UploadString(apiUrl, "DELETE", JsonConvert.SerializeObject(deleteEvaluationResponsesRequest));
                    }
                }
                catch (Exception ex)
                {
                    LogHelper.logError($"Evaluation response deletion failed on Reset flow: {deleteEvaluationResponsesRequest.evaluationId}", ex, null, dbPointer);
                }
            });
        }
        public static void checkAndAddLearnersToPreReadModules(string dbPointer, string accessTokenString, int moduleId, List<int> learnerIds, List<int> preReqsToAssign = null)
        {
            using (var Db = new Skilltron_ClientConnection(dbPointer))
            {
                var preRequisiteModules = (from preReqModule in Db.Module_Prerequisites
                                           join module in Db.Modules on preReqModule.Prerequesite_Module_Id
                                           equals module.Module_ID
                                           where preReqModule.Module_Id == moduleId
                                           select new
                                           {
                                               preReqModule.Prerequesite_Module_Id,
                                               module.Skill_ID,
                                               module.Module_Due_Date,
                                               module.Module_Publish_Date,
                                               module.Module_Metadata,
                                               module.Module_Completion_Days,
                                               module.Module_Type
                                           }).ToList();

                if (preReqsToAssign != null && preReqsToAssign.Any())
                {
                    preRequisiteModules = preRequisiteModules.Where(a => preReqsToAssign.Contains(a.Prerequesite_Module_Id)).ToList();
                }

                preRequisiteModules.ForEach(preReq =>
                {
                    DBEntityHelper.checkAndMapUsersToSkill(Db, dbPointer, learnerIds, preReq.Skill_ID, accessTokenString, false, preRequisiteModules.Select(a => a.Prerequesite_Module_Id).ToList());
                });

                if (preRequisiteModules.Any())
                {
                    preRequisiteModules.ForEach(async moduleToassign =>
                    {
                        if (moduleToassign.Module_Type == (int)ModuleTypes.SELFPACED)
                        {
                            var moduleMeta = (!string.IsNullOrEmpty(moduleToassign.Module_Metadata)) ? JsonConvert.DeserializeObject<ClassRoomMetaData>(moduleToassign.Module_Metadata) : new ClassRoomMetaData();
                            // All learners should get the same number of days due
                            DateTime dueDateToAssign = DBModuleEntityHelper.getDueDateForLearner(moduleToassign.Module_Completion_Days, (DateTime)moduleToassign.Module_Due_Date, (DateTime)moduleToassign.Module_Publish_Date, moduleMeta.isFixedDueDate);
                            var recCount = 0;
                            var learnersToAddInModule = new List<List<int>>();
                            while (recCount < learnerIds.Count)
                            {
                                var usersToInsert = learnerIds.Skip(recCount).Take(1000).ToList();
                                learnersToAddInModule.Add(usersToInsert);
                                recCount += usersToInsert.Count;
                            }

                            Parallel.ForEach(learnersToAddInModule, new ParallelOptions { MaxDegreeOfParallelism = 20 }, learnersToAdd =>
                            {
                                using (var sqlConnection = new SqlConnection(Db.Database.Connection.ConnectionString))
                                {
                                    DynamicParameters queryParameters = new DynamicParameters();
                                    queryParameters.Add("@userIdsJson", JsonConvert.SerializeObject(learnersToAdd));
                                    queryParameters.Add("@moduleId", moduleToassign.Prerequesite_Module_Id);
                                    queryParameters.Add("@dueDate", dueDateToAssign);
                                    queryParameters.Add("@publishedOn", DateTime.UtcNow);
                                    queryParameters.Add("@enrollmentType", (int)ModuleEnrollmentTypes.PUSH_ENROLLMENT);
                                    sqlConnection.Query("SelfPacedAudienceBulkInsert @userIdsJson,@moduleId,@dueDate,@publishedOn,@enrollmentType", queryParameters, commandTimeout: 600);
                                }
                            });

                            //if the module mapped with e-Signature then we need to reset the learnrs to the e-signature audit.
                            TaskWithContext.Run(async () =>
                            {
                                //This Task.run will use separate thread to execute the operation
                                await DBModuleEntityHelper.TriggerActionForESignatureIfModuleIsMapped(CloudEventTypes.E_SIGNATURE_AUDIT_ENROLL, moduleToassign.Prerequesite_Module_Id, learnerIds, dbPointer);
                            });
                        }
                        else if (moduleToassign.Module_Type == (int)ModuleTypes.MOOC)
                        {
                            await DBEntityHelper.publishMoocModuleToUsers(dbPointer, new ModulePublishRequest
                            {
                                selectedLearnerIds = learnerIds,
                                moduleId = moduleToassign.Prerequesite_Module_Id
                            }, accessTokenString);
                        }
                    });
                }
            }
        }


        public static dynamic assignMoocModule(string dbPointer, int moduleId, int userId, int enrollmentType, string accessTokenString, bool isJourneyMode = false)
        {
            using (var Db = new Skilltron_ClientConnection(dbPointer))
            {
                //Check whether the module is already enrolled to the user only when it is not in journey Mode
                Module_Audiences moduleAudience = null;
                if (!isJourneyMode)
                {
                    moduleAudience = (from dbModuleAudience in Db.Module_Audiences
                                      where dbModuleAudience.User_Id == userId
                                            && dbModuleAudience.Module_ID == moduleId
                                      select dbModuleAudience).FirstOrDefault();
                }
                bool isAlreadyRegistered = false;
                if (moduleAudience == null)
                {
                    moduleAudience = Db.Module_Audiences.Create();
                    moduleAudience.Module_ID = moduleId;
                    moduleAudience.User_Id = userId;
                    moduleAudience.Completion_Due_Date = DateTime.UtcNow.AddDays(1);
                    moduleAudience.Published_On = DateTime.UtcNow;
                    moduleAudience.Is_Complete = false;
                    moduleAudience.Updated_On = DateTime.UtcNow;
                    moduleAudience.Enrollment_Type = enrollmentType;
                    Db.Module_Audiences.Add(moduleAudience);
                    Db.SaveChanges();
                    TaskWithContext.Run(() =>
                    {
                        IOCContainer
                            .getAll<IUserEvents>()
                            .ToList()
                            .ForEach(async us => await us.onModuleEnroll(userId, dbPointer, moduleId, ModuleTypes.MOOC, null));
                    });
                }
                else
                {
                    isAlreadyRegistered = true;
                }
                var module = Db.Modules.Find(moduleId);
                var moocModule = (from dbMoocModule in Db.MOOC_Course_Catalog
                                  where dbMoocModule.MOOC_Course_ID == module.Module_LessonId
                                  select new
                                  {
                                      partnerID = dbMoocModule.Partner_ID,
                                      moduleUrl = dbMoocModule.Course_Url,
                                      metadata = dbMoocModule.Course_Meta_Data
                                  }).FirstOrDefault();

                if (!isAlreadyRegistered)
                {
                    DBModuleEntityHelper.addEvaluationAudiences(dbPointer, accessTokenString, moduleId, new List<int>() { userId });
                }

                if (moocModule != null && moocModule.partnerID == (int)MoocPartners.ROSETTA_STONE && dbPointer.Equals("myacademy", StringComparison.InvariantCultureIgnoreCase))
                {
                    var moocPartnerInfo = Db.MOOC_Partners.Find(moocModule.partnerID);
                    RosettaStoneMetaData courseMetaData =
                        JsonConvert.DeserializeObject<RosettaStoneMetaData>(moocModule.metadata);
                    if (moocPartnerInfo != null && !isAlreadyRegistered)
                    {

                        var user = Db.Users.Find(userId);
                        MoocMetaData metadata = JsonConvert.DeserializeObject<MoocMetaData>(moocPartnerInfo.Meta_Data);
                        var service = new RosettaStoneServiceHelper();
                        var response = service.CreateLearner(new RsmCreateLearnerRequest()
                        {
                            api_key = metadata.apiKey,
                            email = user.Email,
                            language = courseMetaData.lang,
                            user_id = user.User_Name,
                            dry_run = false,
                            first_name = user.First_Name,
                            last_name = user.Last_Name,
                            group_id = metadata.group,
                            password = "rosetta"

                        });
                    }
                }
                if (moocModule != null)
                {
                    DBEntityHelper.updateUserWalletBalanceInThread(dbPointer, new List<int> { userId }, moduleId);
                }
                return moocModule;
            }
        }


        public static LiveClassConfig assignLiveClass(string dbPointer, int moduleId, int userId, int enrollmentType, string logoIdentifier, string accessTokenString, bool isJourneyMode = false)
        {
            using (var Db = new Skilltron_ClientConnection(dbPointer))
            {
                var currentUser = Db.Users.Find(userId);
                var participant = new LiveSessionParticipant
                {
                    participantUniqueName = currentUser.User_Name,
                    participantDisplayName = $"{currentUser.First_Name} {currentUser.Last_Name}",
                    participantEmail = currentUser.Email,
                    userId = currentUser.User_Id
                };
                var module = (from moduleRecord in Db.Modules where moduleRecord.Module_ID == moduleId select moduleRecord).FirstOrDefault();
                var moduleIds = new List<int>();
                moduleIds.Add(moduleId);
                Module_Audiences existingRecord = null;
                var isNewAudience = false;
                //check module is enrolled only when its not in journey mode
                if (!isJourneyMode)
                {
                    existingRecord = (from moduleAudience in Db.Module_Audiences
                                      where moduleAudience.Module_ID == moduleId &&
                                      moduleAudience.User_Id == userId
                                      select moduleAudience).FirstOrDefault();
                }
                if (existingRecord == null)
                {
                    var newAudience = createModuleAudience(Db, userId, moduleId, enrollmentType);
                    Db.Module_Audiences.Add(newAudience);
                    var metaInfoObject = System.Web.Helpers.Json.Decode(module.Module_Metadata);
                    metaInfoObject.learnerCount = (metaInfoObject.learnerCount ?? 0) + 1;
                    module.Module_Metadata = System.Web.Helpers.Json.Encode(metaInfoObject); //metadata string for live modules, learner count needs to be incremented here.
                    Db.SaveChanges();

                    //to add user to evaluation
                    isNewAudience = true;
                    
                    TaskWithContext.Run(() =>
                    {
                        using (var clientDb = new Skilltron_ClientConnection(dbPointer))
                        {
                            var createdByUser = clientDb.Users.Find(module.Module_Author);
                            var moduleEntity = new SkillModuleRequest
                            {
                                lessonId = module.Module_LessonId,
                                metaInformation = module.Module_Metadata,
                                moduleId = module.Module_ID,
                                description = module.Module_Description,
                                skillId = module.Skill_ID,
                                name = module.Module_Name,
                                logoIdentifier = logoIdentifier
                            };
                            DBEntityHelper.sendLiveModuleInvitesInThread(new List<int> { currentUser.User_Id }.ToArray(), moduleEntity, (int)EmailTemplateTypes.LEARNER_LIVE_SESSION_INVITE, dbPointer, new MinimalisticUser { Email = (createdByUser != null) ? createdByUser.Email : currentUser.Email }, accessTokenString);
                        }
                    });                    
                }


                LiveMicroServiceHelper.addParticipanttoSessions(participant, moduleIds, dbPointer, accessTokenString);

                if (isNewAudience)
                {
                    addEvaluationAudiences(dbPointer, accessTokenString, moduleId, new List<int> { userId });
                }

                if (existingRecord == null)
                {
                    return getLiveClassConfig(Db, dbPointer);
                }
                else
                {
                    return null;
                }
            }
        }
        public static LiveClassConfig getLiveClassConfig(Skilltron_ClientConnection Db, string dbPointer)
        {
            var socketSetting = (from applicationSetting in Db.Application_Settings
                                 where applicationSetting.Setting_Id == (int)ApplicationSettingTypes.API_SOCKET_SERVER_URL
                                 select new ApplicationSetting
                                 {
                                     settingId = applicationSetting.Setting_Id,
                                     settingValue = applicationSetting.Setting_Value
                                 }).FirstOrDefault();
            var socketServerUrl = socketSetting != null ?
                socketSetting.settingValue : CustomConfigurationProvider.AppSettings("APISocketServerUrl");

            return new LiveClassConfig
            {
                communicationServerUrl = socketServerUrl,
                clientShortName = dbPointer
            };
        }


        public static async Task<bool> assignSelfpacedModule(string dbPointer, int moduleId, int userId, int enrollmentType, string accessTokenString, bool isJourneyMode = false, DateTime? enrollmentDate = null)
        {
            using (var Db = new Skilltron_ClientConnection(dbPointer))
            {
                Module_Audiences existingRecord = null;
                //Check module is assigned to the user only when is not in journeyMode
                if (!isJourneyMode)
                {
                    existingRecord = (from moduleAudience in Db.Module_Audiences where moduleAudience.Module_ID == moduleId && moduleAudience.User_Id == userId select moduleAudience).FirstOrDefault();
                }
                if (existingRecord == null)
                {
                    var moduleRecord = Db.Modules.Find(moduleId);

                    var skillName = moduleRecord?.Skills.Skill_Name;
                    var skillImageUrl = moduleRecord?.Skills.Skill_Image_URL;

                    var moduleMeta = (!string.IsNullOrEmpty(moduleRecord.Module_Metadata)) ? JsonConvert.DeserializeObject<ClassRoomMetaData>(moduleRecord.Module_Metadata) : new ClassRoomMetaData();
                    if (!isJourneyMode && moduleMeta.isFixedDueDate && moduleRecord.Module_Due_Date < DateTime.UtcNow)
                    {
                        return false;
                    }
                    var ioHelper = AppHelpers.getIoHelper();
                    var moduleDueDate = moduleRecord.Module_Due_Date ?? DateTime.UtcNow;
                    var modulePublishDate = moduleRecord.Module_Publish_Date ?? DateTime.UtcNow;


                    DateTime dueDateToAssign = getDueDateForLearner(moduleRecord.Module_Completion_Days, moduleDueDate, modulePublishDate, moduleMeta.isFixedDueDate);

                    var newAudience = Db.Module_Audiences.Create();
                    newAudience.Module_ID = moduleId;
                    newAudience.User_Id = userId;
                    newAudience.Updated_On = DateTime.UtcNow;
                    newAudience.Published_On = enrollmentDate ?? DateTime.UtcNow;
                    newAudience.Completion_Due_Date = dueDateToAssign;
                    newAudience.Is_Replay_Accessible = true;
                    newAudience.Enrollment_Type = enrollmentType;
                    Db.Module_Audiences.Add(newAudience);
                    Db.SaveChanges();


                    //if the module mapped with e-Signature then we need to add the learnrs to the e-signature audit.
                    await DBModuleEntityHelper.TriggerActionForESignatureIfModuleIsMapped(CloudEventTypes.E_SIGNATURE_AUDIT_ENROLL, moduleId, new List<int> { userId }, dbPointer);


                    DBModuleEntityHelper.addEvaluationAudiences(dbPointer, accessTokenString, moduleId, new List<int>() { userId });


                    using (var clientDb = new Skilltron_ClientConnection(dbPointer))
                    {
                        var emailType = enrollmentType == (int)ModuleEnrollmentTypes.SELF_ENROLLED ? (int)EmailTemplateTypes.SELFPACED_SELF_ENROLLMENT_NOTIFICATION : (int)EmailTemplateTypes.LEARNER_MODULE_PUBLISHED_INTIMATION;
                        var moduleInfo = moduleRecord;
                        var currentUserId = CryptoHelper.Decrpt<AccessToken>(accessTokenString).userId;
                        var imageUrl = !string.IsNullOrEmpty(moduleInfo.Module_Image_URL) ? ioHelper.getAbsoluteUrl(moduleInfo.Module_Image_URL, false) : ioHelper.getAbsoluteUrl(skillImageUrl, false);
                        // Send Published notification to the learners
                         await DBEntityHelper.TriggerSelfpaceModuleEmailNotification( dbPointer, new List<int> { userId }, new SkillModule
                        {
                            name = moduleInfo.Module_Name,
                            publishDate = newAudience.Published_On,
                            moduleId = moduleId,
                            description = moduleInfo.Module_Description,
                            skillId = moduleInfo.Skill_ID,
                            moduleType = moduleInfo.Module_Type,
                            moduleDueDate = dueDateToAssign,
                            versionNumber = moduleInfo.Version_Number ?? 1,
                            metaInformation = moduleInfo.Module_Metadata
                        }, skillName, imageUrl, emailType, enrollmentType, currentUserId);
                    }
                    DBEntityHelper.updateUserWalletBalanceInThread(dbPointer, new List<int> { userId }, moduleId);
                    return true;
                }
                else
                {
                    return false;
                }
            }
        }

        public static Module_Audiences createModuleAudience(Skilltron_ClientConnection Db, int enrollingUserId, int moduleId, int moduleEnrollmentType)
        {
            var moduleRecord = Db.Modules.Find(moduleId);
            var newAudience = Db.Module_Audiences.Create();
            newAudience.Module_ID = moduleId;
            newAudience.User_Id = enrollingUserId;
            newAudience.Updated_On = DateTime.UtcNow;
            newAudience.Published_On = DateTime.UtcNow;
            newAudience.Completion_Due_Date = moduleRecord.Module_Due_Date ?? DateTime.UtcNow;
            newAudience.Is_Replay_Accessible = true;
            newAudience.Enrollment_Type = moduleEnrollmentType;
            return newAudience;
        }

        public static DateTime getDueDateForLearner(int completionDays, DateTime moduleDueDate, DateTime modulePublishDate, bool isFixedDue)
        {
            var dueDateForAudience = DateTime.UtcNow;
            if (isFixedDue)
            {
                dueDateForAudience = moduleDueDate;
            }
            else
            {
                // All learners should get the same number of days due
                // Get the current DateTime, add the completionDays to it
                DateTime dueDateToAssign = DateTime.UtcNow;
                dueDateToAssign = dueDateToAssign.AddDays(completionDays);
                dueDateForAudience = dueDateToAssign;
            }
            return dueDateForAudience;
        }

        public static bool hasRestrictedAdmin(int userId, Skilltron_ClientConnection Db)
        {
            return Db.Admin_User_Data_Access_Restrictions
                .Where(r => r.Admin_User_Id == userId)
                .GroupBy(r => r.Field_Id)
                .Select(entry => new AllowedFieldListItemIds
                {
                    fieldId = entry.Key,
                    listItemIds = entry.Select(value => value.List_Item_Id).ToList()
                })
                .Any();
        }

        public static bool isRestrictedPushModule(string metaData)
        {
            var isRestrictedPush = false;
            if (!string.IsNullOrEmpty(metaData))
            {
                var moduleMeta = JsonConvert.DeserializeObject<ClassRoomMetaData>(metaData);
                isRestrictedPush = moduleMeta.targetAudienceFor == (int)TargetAudienceOptions.BOTH || moduleMeta.targetAudienceFor == (int)TargetAudienceOptions.PUSH_ONLY;
            }
            return isRestrictedPush;
        }

        public static dynamic getModuleCompletionAnalytics(AudienceAnalyticsRequest request, Skilltron_ClientConnection Db, int searchUserId)
        {
            var startTime = DateTime.Now;
            int limit = request.limit;
            int offset = request.offset;
            var sortBy = request.sortBy;
            var order = request.order;
            var details = request.details;
            int moduleType = request.moduleType;
            var sortVal = sortBy.Length > 0 ? sortBy.Last() : String.Empty;
            var moduleId = request.moduleId;
            var completionStatus = request.completionStatus;
            var userStatus = request.userStatus;
            var searchReq = request.userSearchRequest;
            var sortCol = sortBy.First() == "udf" ? sortBy.Last() : sortBy.First();

            var userDefinedFields = (from umd in Db.Organisation_Meta_Data_Definitions
                                     select new
                                     {
                                         fieldId = umd.Field_ID,
                                         fieldName = umd.Field_Name,
                                         fieldType = umd.Field_Type
                                     }).ToList();

            var attributeFields = (from attDef in Db.Module_Attribute_Definitions
                                   join attValue in Db.Module_Attribute_Values
                                   on attDef.Attribute_Id equals attValue.Attribute_Id
                                   where attValue.Module_Id == moduleId && attValue.Attribute_Value != ""
                                   select new
                                   {
                                       attDef.Attribute_Id,
                                       attDef.Attribute_Name
                                   }).ToList();

            var resultMap = new List<Dictionary<string, object>>();
            var countMap = new Dictionary<string, object>();
            var storedProc = "GetModuleAnalyticsReport";
            var connectionString = UnityConfig.GetService<IConnectionHelper>().GetConnectionString(Db.DbPointer, ConfigurationManager.AppSettings["DeploymentRegion"], true, true);
            using (var sqlConnection = new SqlConnection(connectionString))
            {
                DynamicParameters queryParameters = new DynamicParameters();
                queryParameters.Add("@moduleId", moduleId);
                queryParameters.Add("@limit", limit);
                queryParameters.Add("@offset", offset);
                queryParameters.Add("@sortBy", sortCol);
                queryParameters.Add("@sortDirection", order);
                queryParameters.Add("@firstname", searchReq.firstName);
                queryParameters.Add("@lastname", searchReq.lastName);
                queryParameters.Add("@userId", searchReq.userId);
                queryParameters.Add("@email", searchReq.email);
                queryParameters.Add("@searchString", searchReq.searchString);
                if (searchReq.userFieldFilters.Count > 0)
                {
                    queryParameters.Add("@udfFilters", JsonConvert.SerializeObject(searchReq.userFieldFilters.Select(udf => new
                    {
                        udf.fieldId,
                        udf.fieldType,
                        stringVal = udf.fieldType == "String" ? udf.fieldValueSearchString : null,
                        listVal = udf.fieldType == "List" ? String.Join(",", udf.listItemIds) : null
                    })));
                }
                queryParameters.Add("@status", (int)completionStatus);
                queryParameters.Add("@userStatus", userStatus);
                queryParameters.Add("@details", details);
                queryParameters.Add("@adminUserId", searchUserId);

                var q = sqlConnection.QueryMultiple(storedProc, queryParameters, commandTimeout: 600, commandType: CommandType.StoredProcedure);
                resultMap = q.Read().Select(x => (Dictionary<string, object>)AppHelpers.ToDictionaryObj(x)).ToList();
                countMap = q.Read().Select(x => (Dictionary<string, object>)AppHelpers.ToDictionaryObj(x)).ToList().FirstOrDefault();
            }

            if (details == false)
            {
                return resultMap.Select(rec => rec["userid"]).ToList();
            }

            var attributeIds = attributeFields.ToDictionary(att => att.Attribute_Name);
            var fieldIds = userDefinedFields.ToDictionary(udf => udf.fieldName);
            var parseDate = new Func<object, DateTime?>(dateObj =>
            {
                if (dateObj == null)
                {
                    return null;
                }
                return DateTime.Parse(dateObj.ToString());
            });
            var results = resultMap.Select(rec => new
            {
                userId = rec["userid"],
                userStatus = rec["userstatus"],
                moduleId,
                userName = rec["username"],
                userFullName = rec["userfullname"],
                enrolledOn = AppHelpers.getDateInUTCFormatForClient(parseDate(rec["enrolledon"].ToString())),
                enrollmentType = rec["enrollmenttype"],
                moduleDueDate = AppHelpers.getDateInUTCFormatForClient(parseDate(rec["moduleduedate"])),
                completedOn = AppHelpers.getDateInUTCFormatForClient(parseDate(rec["completedon"])),
                completionPercentage = rec["completionpercentage"],
                startTime = AppHelpers.getDateInUTCFormatForClient(parseDate(rec["startedon"])),
                startedOn = AppHelpers.getDateInUTCFormatForClient(parseDate(rec["startedon"])),
                userDefinedFields = fieldIds.Select(f => new
                {
                    fieldId = f.Key,
                    f.Value.fieldType,
                    fieldValue = rec[f.Key.ToString()]
                }),
                attributes = attributeIds.Select(a => new
                {
                    Attribute_Name = a.Key,
                    fieldValue = rec[a.Key.ToString()]

                }),
                isComplete = rec["iscomplete"]
            });

            var totalCount = int.Parse(countMap["TotalCount"].ToString());
            var completedCount = int.Parse(countMap["CompletedCount"].ToString());
            var inprogressCount = int.Parse(countMap["InProgressCount"].ToString());
            var notStartedCount = int.Parse(countMap["NotStartedCount"].ToString());
            var filteredResultCount = 0;

            switch (completionStatus)
            {
                case ModuleCompletionStates.NOT_STARTED:
                    filteredResultCount = notStartedCount;
                    break;
                case ModuleCompletionStates.INPROGRESS:
                    filteredResultCount = inprogressCount;
                    break;
                case ModuleCompletionStates.COMPLETED:
                    filteredResultCount = completedCount;
                    break;
                case ModuleCompletionStates.ALL:
                default:
                    filteredResultCount = totalCount;
                    break;
            }
            return new
            {
                results,
                userDefinedFields,
                moduleStatusCount = new
                {
                    totalCount,
                    completedCount,
                    inprogressCount,
                    notStartedCount
                },
                filteredResultCount,
                pageInfo = new { limit, offset },
                executionTime = (DateTime.Now - startTime).TotalSeconds
            };
        }

        public static List<Dictionary<string, string>> getExcelExportableModuleCompletionAnalytics(
            AudienceAnalyticsRequest request,
            string moduleName,
            Skilltron_ClientConnection Db,
            int searchUserId,
            int timezoneOffsetInMins,
            bool displayTime
        )
        {
            var fieldValues = new List<Dictionary<string, string>>();
            //format for export

            var data = DBModuleEntityHelper.getModuleCompletionAnalytics(request, Db, searchUserId);
            var formatTimeToLocalTimeZone = displayTime ? AppHelpers.formatDateTimeForExport(timezoneOffsetInMins) : AppHelpers.formatDateForExport(timezoneOffsetInMins);

            foreach (var module in data.results)
            {
                var dict = new System.Web.Routing.RouteValueDictionary(module);
                dynamic userDefinedFields = dict["userDefinedFields"];
                dict.Remove("userDefinedFields");
                dynamic attributeFields = dict["attributes"];
                dict.Remove("attributes");
                dict.Remove("startTime");
                switch ((ModuleEnrollmentTypes)dict["enrollmentType"])
                {
                    case ModuleEnrollmentTypes.PUSH_ENROLLMENT:
                        dict["enrollmentType"] = "PUSH";
                        break;
                    case ModuleEnrollmentTypes.SELF_ENROLLED:
                        dict["enrollmentType"] = "SELF";
                        break;
                    case ModuleEnrollmentTypes.MANAGER_ENROLLED:
                        dict["enrollmentType"] = "MANAGER";
                        break;
                }

                dict["startedOn"] = formatTimeToLocalTimeZone(dict["startedOn"]);
                dict["completedOn"] = formatTimeToLocalTimeZone(dict["completedOn"]);
                dict["enrolledOn"] = formatTimeToLocalTimeZone(dict["enrolledOn"]);
                dict["moduleDueDate"] = formatTimeToLocalTimeZone(dict["moduleDueDate"]);
                dict["moduleName"] = moduleName;
                dict["userStatus"] = AppHelpers.getUserStatus((int)dict["userStatus"]);

                if(dict["startedOn"] == null && dict["completedOn"] == null)
                {
                    dict["moduleStatus"]="Not-Started";

                }
                else if(dict["startedOn"] != null && dict["completedOn"] != null)
                {
                    dict["moduleStatus"]="Completed";
                }
                else if(dict["startedOn"] != null)
                {
                    dict["moduleStatus"]="In-Progress";

                }
                foreach (var field in userDefinedFields)
                {
                    dict[field.fieldId.ToString()] = field.fieldValue == null ? "" : field.fieldValue.ToString();
                }

                foreach (var field in attributeFields)
                {
                    dict[field.Attribute_Name.ToString()] = field.fieldValue == null ? "" : field.fieldValue.ToString();
                }

                fieldValues.Add(dict.ToDictionary(d => d.Key, d =>
                {
                    if (d.Value == null)
                    {
                        return "";
                    }
                    return d.Value.ToString();
                }));
            }
            return fieldValues;
        }

        public static void checkModuleActivitiesAndUpdateProgress(int moduleId, int userId, Skilltron_ClientConnection Db, string dbPointer, string accessTokenString)
        {
            var moduleActivityIds = (from moduleactivity in Db.Module_Activities_Mapping
                                     where moduleactivity.Module_ID == moduleId
                                     select moduleactivity.Activity_ID);

            var moduleActivityDetails = (from moduleAudience in Db.Module_Audiences
                                         where moduleAudience.Module_ID == moduleId && moduleAudience.User_Id == userId
                                         select new
                                         {
                                             moduleAudience,
                                             moduleType = moduleAudience.Modules.Module_Type,
                                             totalActivitiesCount = moduleAudience.Modules.Module_Activities_Mapping.Count(),
                                             completedActivityIds = Db.Learner_Activity_Completion
                                                .Where(a => moduleActivityIds.Contains(a.Activity_Id) && a.User_Id == userId && a.Is_Complete)
                                                .Select(a => a.Activity_Id).ToList(),
                                             startedActivityIds = Db.Learner_Activity_Analytics
                                                .Where(a => moduleActivityIds.Contains(a.Activity_Id) && a.User_Id == userId)
                                                .Select(a => a.Activity_Id).ToList(),
                                         }).FirstOrDefault();
            if (moduleActivityDetails != null && moduleActivityDetails.moduleAudience.Completion_Percentage < 100)
            {
                var completedActivitiesCount = moduleActivityDetails.completedActivityIds.Distinct().Count();
                var startedButNotCompletedCount = moduleActivityDetails.startedActivityIds.Except(moduleActivityDetails.completedActivityIds).Distinct().Count();
                var fraction = (completedActivitiesCount + (startedButNotCompletedCount * 0.5)) / (double)moduleActivityDetails.totalActivitiesCount;
                moduleActivityDetails.moduleAudience.Completion_Percentage = (float)Math.Round(fraction * 100, 2);
                moduleActivityDetails.moduleAudience.Updated_On = DateTime.UtcNow;
                Db.SaveChanges();

                IOCContainer
                .getAll<IUserEvents>()
                .ToList()
                .ForEach(s => s.onModuleView(userId, dbPointer, moduleId, (ModuleTypes)moduleActivityDetails.moduleType, new
                {
                    moduleId,
                    accessTokenString,
                    meta = new
                    {
                        moduleType = moduleActivityDetails.moduleType
                    }
                }));

            }
        }

        public static List<UnCompletedLearner> GetUnCompletedLearners(Skilltron_ClientConnection Db, ModuleChangeRequest moduleChangeRequest, int forMedium)
        {
            List<UnCompletedLearner> unCompletedLearners = new List<UnCompletedLearner>();
            int skipCount = 0;
            int takeCount = 1000;
            string checkNotEmpty = "";
            while (skipCount < moduleChangeRequest.userIds.Count)
            {
                var userIds = moduleChangeRequest.userIds.Skip(skipCount).Take(takeCount).ToList();
                var batchUnCompletedLearners = (from moduleAudience in Db.Module_Audiences
                                                where moduleAudience.Module_ID == moduleChangeRequest.moduleId &&
                                                userIds.Contains(moduleAudience.User_Id) &&
                                                !moduleAudience.Is_Complete &&
                                                 ((forMedium == (int)NotificationMediums.EMAIL && moduleAudience.Users.Email != checkNotEmpty) ||
                                                 (forMedium == (int)NotificationMediums.SMS && moduleAudience.Users.Mobile_Number != checkNotEmpty) ||
                                                 (forMedium == (int)NotificationMediums.MOBILE_PUSH) ||
                                                 (forMedium == (int)NotificationMediums.INAPP))
                                                select new UnCompletedLearner
                                                {
                                                    userId = moduleAudience.User_Id,
                                                    userName = moduleAudience.Users.User_Name,
                                                    firstName = moduleAudience.Users.First_Name,
                                                    lastName = moduleAudience.Users.Last_Name,
                                                    moduleId = moduleAudience.Module_ID,
                                                    email = moduleAudience.Users.Email,
                                                    mobileNumber = moduleAudience.Users.Mobile_Number,
                                                    moduleName = moduleAudience.Modules.Module_Name,
                                                    skillName = moduleAudience.Modules.Skills.Skill_Name,
                                                    completionDueDate = moduleAudience.Completion_Due_Date,
                                                    programId = moduleAudience.Modules.Skills.Program_Id,
                                                    moduleImageUrl = moduleAudience.Modules.Module_Image_URL,
                                                    skillImageUrl = moduleAudience.Modules.Skills.Skill_Image_URL,
                                                    userPreferredLanguage = moduleAudience.Users.User_Preferred_Language ?? "en",
                                                    completionPercentage = moduleAudience.Completion_Percentage,
                                                    moduleMetadata = moduleAudience.Modules.Module_Metadata,
                                                    versionNumber = moduleAudience.Modules.Version_Number ?? 1
                                                }).ToList();

                if (batchUnCompletedLearners != null && batchUnCompletedLearners.Count > 0)
                {
                    unCompletedLearners.AddRange(batchUnCompletedLearners);
                }
                skipCount = skipCount + takeCount;
            }

            return unCompletedLearners;
        }


        public static BasicModuleInfo getModulePriceAndRewardPoint(Skilltron_ClientConnection Db, int moduleId)
        {

            var module = (from moduleRecord in Db.Modules where moduleRecord.Module_ID == moduleId select new { moduleRecord.Module_ID, moduleRecord.Module_Type, moduleRecord.Module_LessonId }).FirstOrDefault();
            var moocCatalog = (from moocCourse in Db.MOOC_Course_Catalog
                                where moocCourse.MOOC_Course_ID == module.Module_LessonId
                                select new
                                {
                                    moocPartnerId = moocCourse.Partner_ID
                                }).FirstOrDefault();
            var providerModulePricings = (from modulePrice in Db.Wallet_Budget_Breakup
                                            select new ProviderModulePricing
                                            {
                                                moduleType = modulePrice.Module_Type,
                                                partnerId = modulePrice.Provider_Type,
                                                costPerModule = modulePrice.Cost_Per_Module,
                                                completionReward = modulePrice.Completion_Reward,
                                                moduleId = modulePrice.Module_Id
                                            }).ToList();
            return populateModulePrice(new BasicModuleInfo { moduleId = module.Module_ID, moduleType = module.Module_Type, moocPartnerId = (moocCatalog != null) ? moocCatalog.moocPartnerId : 0 }, providerModulePricings);
        }

        public static BasicModuleInfo populateModulePrice(BasicModuleInfo basicModuleInfo, List<ProviderModulePricing> providerModulePricings)
        {
            var customPriceEntry = providerModulePricings.Where(a => a.moduleId == basicModuleInfo.moduleId).FirstOrDefault();
            if (customPriceEntry != null)
            {
                basicModuleInfo.modulePrice = customPriceEntry.costPerModule;
                basicModuleInfo.rewardPoint = customPriceEntry.completionReward;
            }

            if (!basicModuleInfo.modulePrice.HasValue)
            {
                var providerTypePrice = providerModulePricings.Where(a => a.partnerId == basicModuleInfo.moocPartnerId && a.moduleType == basicModuleInfo.moduleType).FirstOrDefault();
                if (providerTypePrice != null)
                {
                    basicModuleInfo.modulePrice = providerTypePrice.costPerModule;
                    basicModuleInfo.rewardPoint = providerTypePrice.completionReward;
                }
                else
                {
                    var moduleTypePrice = providerModulePricings.Where(a => a.moduleType == basicModuleInfo.moduleType).FirstOrDefault();
                    if (moduleTypePrice != null)
                    {
                        basicModuleInfo.modulePrice = moduleTypePrice.costPerModule;
                        basicModuleInfo.rewardPoint = moduleTypePrice.completionReward;
                    }
                }
            }
            return basicModuleInfo;
        }

        public static void checkAndCloneModulePrice(Skilltron_ClientConnection Db, string sessionIdentityString, int moduleId, int newModuleId)
        {

            // Updating Custom price to this module
            var modulePriceDetail = getModulePriceAndRewardPoint(Db, moduleId);
            if (modulePriceDetail.modulePrice != null || modulePriceDetail.rewardPoint != null)
            {
                updateModulePrice(Db, sessionIdentityString, new ProviderModulePricing
                {
                    moduleId = newModuleId,
                    costPerModule = modulePriceDetail.modulePrice,
                    completionReward = modulePriceDetail.rewardPoint
                });
            }
        }

        public static bool updateModuleCompletionPoint(Skilltron_ClientConnection Db, LeaderBoardOverrideRequest leaderBoardOverrideRequest)
        {
            var sqlFileHelper = UnityConfig.GetService<ISqlFileHelper>();
            var dbPointer = Db.DbPointer;

            var existingPoint = sqlFileHelper.ExecuteQuery(sqlFileHelper.GetSqlFile()(SQLFileConstants.GetLeaderboardOverridePoint), queries =>
            {
                return UnityConfig.GetService<IDapperHelper>().Query<decimal?>(queries, new { eventEntityId = leaderBoardOverrideRequest.entityId, leaderBoardOverrideRequest.eventName }, dbPointer);
            });

            sqlFileHelper.ExecuteQuery(sqlFileHelper.GetSqlFile()(SQLFileConstants.UpdateLeaderboardPointsOverride), queries =>
            {
                return UnityConfig.GetService<IDapperHelper>().Execute(queries, new { leaderBoardOverrideRequest.points, eventEntityId = leaderBoardOverrideRequest.entityId, leaderBoardOverrideRequest.eventName }, dbPointer);
            });

            if (existingPoint != leaderBoardOverrideRequest.points)
            {
                var anyUserCompletedModule = (from moduleAudience in Db.Module_Audiences
                                              where moduleAudience.Module_ID
                                              == leaderBoardOverrideRequest.entityId
                                              && moduleAudience.Is_Complete
                                              select moduleAudience.User_Id).Any();

                // Updating leaderboard log only if atleast one learner completed the module, since the leaderboard log is huge compared to the audinces of single module
                if (anyUserCompletedModule)
                {
                    var eventName = getEventIdentifierByEventName(leaderBoardOverrideRequest.eventName);
                    sqlFileHelper.ExecuteQuery(sqlFileHelper.GetSqlFile()(SQLFileConstants.UpdateLeaderboardLog), queries =>
                    {
                        return UnityConfig.GetService<IDapperHelper>().Execute(queries, new
                        {
                            pointsEarned = leaderBoardOverrideRequest.points,
                            leaderBoardOverrideRequest.entityId,
                            eventName
                        }, dbPointer);
                    });
                }
            }
            return true;
        }

        // This needs to be handled in this approach since there are two kinds of naming for every events
        private static string getEventIdentifierByEventName(string eventName)
        {
            string eventIdentifier = string.Empty;
            switch (eventName)
            {
                case "selfPacedModuleCompletion":
                    eventIdentifier = "onSelfPacedModuleCompleted";
                    break;
                case "moocModuleCompletion":
                    break;
                case "classroomModuleCompletion":
                    eventIdentifier = "onClassroomModuleCompletion";
                    break;
            }
            return eventIdentifier;
        }
        public static LeaderBoardOverrideRequest getLeaderBoardOverRideRecord(string dbPointer, SkillModule module)
        {
            var sqlFileHelper = UnityConfig.GetService<ISqlFileHelper>();
            return sqlFileHelper.ExecuteQuery(sqlFileHelper.GetSqlFile()(SQLFileConstants.GetLeaderboardOverrideRecord), queries =>
            {
                return UnityConfig.GetService<IDapperHelper>().Query<LeaderBoardOverrideRequest>(queries, new { eventEntityId = module.moduleId, eventName = module.getLeaderboardEventNameByType() }, dbPointer);
            });
        }

        public static List<LeaderBoardOverrideRequest> getLeaderBoardOverRideRecordsForModules(string dbPointer, List<int> moduleIds)
        {
            var sqlFileHelper = UnityConfig.GetService<ISqlFileHelper>();
            return sqlFileHelper.ExecuteQuery(sqlFileHelper.GetSqlFile()(SQLFileConstants.GetLeaderBoardOverRideRecordsForModules), queries =>
            {
                return UnityConfig.GetService<IDapperHelper>().QueryList<LeaderBoardOverrideRequest>(queries, new { moduleIds = string.Join(",", moduleIds) }, dbPointer);
            });
        }

        public static void DeleteJourneyScorecard(int journeyId, Skilltron_ClientConnection db, string dbPointer)
        {
            try
            {
                var sqlFileHelper = UnityConfig.GetService<ISqlFileHelper>();
                sqlFileHelper.ExecuteQuery(sqlFileHelper.GetSqlFile()(SQLFileConstants.DeleteJourneyScorecard), queries =>
                {
                    return UnityConfig.GetService<IDapperHelper>().Execute(queries, new { journeyId }, dbPointer);
                });
            }
            catch (Exception ex)
            {
                LogHelper.logError($"Error On deleting Journey Scorecard journeyId {journeyId}", ex, dbPointer);
            }
        }
        public static async Task<decimal?> getLeaderBoardOverRidePoint(string dbPointer, int moduleId, string eventName)
        {
            var sqlFileHelper = UnityConfig.GetService<ISqlFileHelper>();
            return await sqlFileHelper.ExecuteQuery(sqlFileHelper.GetSqlFile()(SQLFileConstants.GetLeaderboardOverridePoint), queries =>
            {
                return UnityConfig.GetService<IDapperHelper>().QueryAsync<decimal?>(queries, new { eventEntityId = moduleId, eventName }, dbPointer);
            });
        }
        public static bool updateModulePrice(Skilltron_ClientConnection Db, string sessionIdentityString, ProviderModulePricing providerModulePricing)
        {

            var customPriceEntry = (from priceAllocation in Db.Wallet_Budget_Breakup where priceAllocation.Module_Id == providerModulePricing.moduleId select priceAllocation).FirstOrDefault();
            if (customPriceEntry != null)
            {
                customPriceEntry.Cost_Per_Module = (decimal)providerModulePricing.costPerModule;
                customPriceEntry.Completion_Reward = providerModulePricing.completionReward.HasValue ? (decimal)providerModulePricing.completionReward : 0;
                customPriceEntry.Updated_On = DateTime.UtcNow;
                customPriceEntry.Updated_Session_Id = sessionIdentityString;
            }
            else
            {
                var newCustomEntry = Db.Wallet_Budget_Breakup.Create();
                newCustomEntry.Cost_Per_Module = (decimal)providerModulePricing.costPerModule;
                newCustomEntry.Completion_Reward = providerModulePricing.completionReward.HasValue ? (decimal)providerModulePricing.completionReward : 0;
                newCustomEntry.Created_On = DateTime.UtcNow;
                newCustomEntry.Module_Id = providerModulePricing.moduleId;
                newCustomEntry.Updated_Session_Id = sessionIdentityString;
                newCustomEntry.Updated_On = DateTime.UtcNow;
                Db.Wallet_Budget_Breakup.Add(newCustomEntry);
            }
            Db.SaveChanges();
            return true;
        }

        public static async Task recomputeModuleAndSkillAnalyticsInThread(string dbPointer, int moduleId, int skillId, int userId)
        {
            var eventConfig = AppHelpers.getEventConfig();
            var recomputeModuleAndSkillAnalyticsData = new
            {
                skillId = skillId,
                moduleId = moduleId,
                task = "recompute-moduleandskill-analytics"
            };
            try
            {
                var disprzMessageBase = new DisprzMessage(null, CustomConfigurationProvider.AppSettings("ApiUrl"), "EVENT", "com.skilltronapi.recompute.moduleandskill.analytics", null, recomputeModuleAndSkillAnalyticsData, new MessageContext(
                        dbPointer, ConfigurationManager.AppSettings["DeploymentRegion"], userId, AgentType.WEB_UI
                    )
                );
                await DisprzEventServiceProvider.CloudEventHelper.PublishEvent(eventConfig.EventGridEndpoint, eventConfig.EventGridKey, disprzMessageBase);
            }
            catch (Exception e)
            {
                LogHelper.logError(EventCoreConstants.EventHandlerCode + " - Error while perfoming recomputeModuleAndSkillAnalytics ", e, recomputeModuleAndSkillAnalyticsData, dbPointer);
                throw e;
            }
        }

        // this method recomputes:
        // Learner_Module_Summary table - Completed_Activities count
        // Module_Audiences table - Percentage_Completion column using activity counts - completed / total
        // Module_Audiences table - Is_Complete column using mandatory activity counts - mandatory-completed / mandatory-total
        // For all users in a module
        public static void recomputeSelfPacedModuleProgressWithCompletion(string dbPointer, int moduleId)
        {
            using (var Db = new Skilltron_ClientConnection(dbPointer))
            {
                var parameters = new
                {
                    moduleId = moduleId
                };
                var queries = new SqlQueries
                {
                    SqlQueryString = "EXEC RecomputeSelfPacedModuleProgressWithCompletion @moduleId",
                    PostgreSqlQueryString = "CALL public.recompute_self_paced_module_progress_with_completion(@moduleId)"
                };

                UnityConfig.GetService<IDapperHelper>().Execute(queries, parameters, dbPointer);

                DBEntityHelper.deleteModuleCertificates(dbPointer, moduleId, null);
                var authorId = (from modules in Db.Modules where modules.Module_ID == moduleId select modules.Module_Author).FirstOrDefault();
                AccessToken accessToken = new AccessToken
                {
                    generatedOn = DateTime.UtcNow,
                    expiry = 5,
                    dbPointer = dbPointer,
                    userId = authorId, // Is this correct?
                    region = ConfigurationManager.AppSettings["DeploymentRegion"]
                };
                var accessTokenString = CryptoHelper.Encrypt(accessToken);
                DBEntityHelper.UpdateModuleChangesToJourney(moduleId, dbPointer, canUpdatePoints: true, accessTokenString, true);
            }
        }

        public static async Task recomputeSelfPacedModuleProgressWithCompletionForUser(string dbPointer, int moduleId, int userId, ModuleTypes moduleType, int activityId)
        {
            var eventConfig = AppHelpers.getEventConfig();
            var recomputeSelfpacedModulewithUserCompletion = new
            {
                moduleId = moduleId,
                userId = userId,
                activityId = activityId,
                task = "recompute-selfpacedmodule-user-completion"
            };
            try
            {
                var disprzMessageBase = new DisprzMessage(null, CustomConfigurationProvider.AppSettings("ApiUrl"), "EVENT", "com.skilltronapi.recompute.selfpacedmodule.userCompletion", null, recomputeSelfpacedModulewithUserCompletion, new MessageContext(
                        dbPointer, ConfigurationManager.AppSettings["DeploymentRegion"], userId, AgentType.WEB_UI
                    )
                );
                await DisprzEventServiceProvider.CloudEventHelper.PublishEvent(eventConfig.EventGridEndpoint, eventConfig.EventGridKey, disprzMessageBase);
            }
            catch (Exception e)
            {
                LogHelper.logError(EventCoreConstants.EventHandlerCode + " - Error while perfoming recomputeSelfpacedModulewithUserCompletion ", e, recomputeSelfpacedModulewithUserCompletion, dbPointer);
                throw e;
            }
            //IOCContainer.getAll<IUserEvents>()
            //            .ToList()
            //            .ForEach(s => s.onModuleProgress(userId, dbPointer,
            //                moduleId, moduleType, null));
        }

        public static dynamic getTrendingModules(Skilltron_ClientConnection Db, int userId, Boolean getCount)
        {
            var publishedModuleStates = new List<int>
            {
                (int) ModuleStates.PUBLISHED,
                (int) ModuleStates.REPUBLISHED
            };

            var allowedProviders = getProvidersForUser(Db.Database.Connection.ConnectionString, userId, Db.DbPointer)?.moocPartnerIds?.Select(int.Parse)?.ToList();
            var dateLimitToGet = DateTime.UtcNow.AddDays(-30);
            var trendingModules = (from module in Db.Modules
                                   join program in Db.Programs on module.Skills.Program_Id equals program.Program_Id
                                   join provider in Db.Content_Providers_Modules_View on module.Module_ID equals provider.Module_ID
                                   where module.Allow_Self_Enrollment && !module.Module_Auto_Publish &&
                                   !module.Module_Audiences.Any(audience => audience.User_Id == userId) &&
                                   module.Module_Audiences.Count(a => a.Enrollment_Type.Equals((int)ModuleEnrollmentTypes.SELF_ENROLLED)) >
                                   module.Module_Audiences.Count(a => a.Enrollment_Type.Equals((int)ModuleEnrollmentTypes.PUSH_ENROLLMENT) || a.Enrollment_Type.Equals((int)ModuleEnrollmentTypes.MANAGER_ENROLLED)) &&
                                   module.Module_Audiences.Any(audience => audience.Published_On >= dateLimitToGet && audience.Enrollment_Type.Equals((int)ModuleEnrollmentTypes.SELF_ENROLLED)) &&
                                   (module.Module_Type == (int)ModuleTypes.LIVE || publishedModuleStates.Contains(module.Module_State))
                                   orderby module.Module_Audiences.Count(a => a.Published_On >= dateLimitToGet && a.Enrollment_Type.Equals((int)ModuleEnrollmentTypes.SELF_ENROLLED)) descending
                                   select new ModuleSearchingResult
                                   {
                                       moocPartnerId = provider.Provider_Id,
                                       moduleId = module.Module_ID,
                                       name = module.Module_Name,
                                       description = module.Module_Description,
                                       isEnrolledAlready = module.Module_Audiences.Any(audience => audience.User_Id == userId),
                                       completedLearnersCount = module.Module_Audiences.Count(audience => audience.Is_Complete),
                                       allLearnersCount = module.Module_Audiences.Count(),
                                       isEnrolledInSkill = module.Skills.Skill_Users_Mapping.Any(m => m.User_Id == userId),
                                       targetCompetencyLevel = module.Skills.Skill_Users_Mapping.Any(m => m.User_Id == userId && m.User_Context_Id == (int)SkillEngagementTypes.LEARNER) ?
                                                  module.Skills.Skill_Users_Mapping.FirstOrDefault(m => m.User_Id == userId && m.User_Context_Id == (int)SkillEngagementTypes.LEARNER).Current_Competency_Level : 0,
                                       lessonId = module.Module_LessonId,
                                       rating = module.Average_Rating,
                                       preRequisiteCount = module.Module_Prerequisites.Count(),
                                       metaInformation = module.Module_Metadata,
                                       moduleDueDate = module.Module_Due_Date,
                                       moduleType = module.Module_Type,
                                       skillId = module.Skill_ID,
                                       allowSelfEnrollment = module.Allow_Self_Enrollment,
                                       skillName = module.Skills.Skill_Name,
                                       programName = program.Program_Name,
                                       programType = program.Program_Type,
                                       moduleImageUrl = module.Module_Image_URL,
                                       moduleCost = module.Module_Cost,
                                       discoverabilityData = new DiscoverabilitySettings
                                       {
                                           isSelfEnrollmentAllowed = module.Allow_Self_Enrollment,
                                           competencyLevel = module.Target_Competency_Level,
                                           searchKeyWords = module.Search_Keywords,
                                           moduleTags = module.Module_Tag_Mapping.Select(tag => new ModuleTag
                                           {
                                               tagId = tag.Module_Tags.Tag_Id,
                                               tagName = tag.Module_Tags.Tag_Name,
                                               isPrimary = tag.Module_Tags.Is_Primary
                                           }).ToList()
                                       }
                                   }).ToList();

            var currUser = DBEntityHelper.getLoggedInUser(userId, Db);

            if (allowedProviders != null)
            {
                trendingModules = trendingModules.Where(m => allowedProviders.Contains((int)m.moocPartnerId)).ToList();
            }

            trendingModules = DBEntityHelper.curateSearchResults(Db, currUser, trendingModules);

            trendingModules.ForEach(a => { a.moduleDueDate = AppHelpers.getDateInUTCFormatForClient(a.moduleDueDate); });

            if (getCount)
            {
                return trendingModules.Count();
            }
            else
            {
                return trendingModules.Take(50).ToList();
            }
        }

        public static void RemoveUsersFromScorecard(int journeyId, List<int> userIdsToRemove, Skilltron_ClientConnection db)
        {
            var sqlFileHelper = UnityConfig.GetService<ISqlFileHelper>();
            sqlFileHelper.ExecuteQuery(sqlFileHelper.GetSqlFile()(SQLFileConstants.RemoveUsersFromScorecard), queries =>
            {
                return UnityConfig.GetService<IDapperHelper>().Execute(queries, new { journeyId, userRequest = JsonConvert.SerializeObject(userIdsToRemove) }, db.DbPointer);
            });
        }

        public static string getModuleProviderMetaData(Skilltron_ClientConnection Db, string moduleMeta)
        {
            var moocPartnerMeta = "";
            if (!string.IsNullOrEmpty(moduleMeta))
            {
                var metaObject = JsonConvert.DeserializeObject<ClassRoomMetaData>(moduleMeta);
                if (metaObject.moduleCourseType != 0)
                {
                    moocPartnerMeta = (from moocPartner in Db.MOOC_Partners where moocPartner.Partner_Id == metaObject.moduleCourseType select moocPartner.Meta_Data).FirstOrDefault();
                }
            }
            return moocPartnerMeta;
        }

        public static string getModuleProviderCoureName(Skilltron_ClientConnection Db, string moduleMeta)
        {
            var moocPartnerName = "";
            if (!string.IsNullOrEmpty(moduleMeta))
            {
                var metaObject = JsonConvert.DeserializeObject<ClassRoomMetaData>(moduleMeta);
                if (metaObject.moduleCourseType != 0)
                {
                    moocPartnerName = (from moocPartner in Db.MOOC_Partners where moocPartner.Partner_Id == metaObject.moduleCourseType select moocPartner.Partner_Name).FirstOrDefault();
                }
            }
            return moocPartnerName;
        }

        public static List<Modules> getMandatoryModulesInSkill(Skilltron_ClientConnection Db, int skillId)
        {
            var ioHelper = AppHelpers.getIoHelper();
            var modulesList = new List<Modules>();
            var modulesInSkill = (from module in Db.Modules
                                  where module.Skill_ID == skillId
                                  && module.Module_Auto_Publish
                                  && (module.Module_State != (int)ModuleStates.DRAFT
                                  && module.Module_State != (int)ModuleStates.REOPENED)
                                  select new { module, module.Skills.Skill_Image_URL }).ToList();
            foreach (var moduleRecord in modulesInSkill)
            {
                if (!string.IsNullOrEmpty(moduleRecord.module.Module_Metadata))
                {
                    var moduleMeta = JsonConvert.DeserializeObject<ClassRoomMetaData>(moduleRecord.module.Module_Metadata);
                    if (moduleMeta.isFixedDueDate && (moduleRecord.module.Module_Due_Date < DateTime.UtcNow))
                    {
                        continue;
                    }
                    moduleRecord.module.Module_Image_URL = !string.IsNullOrEmpty(moduleRecord.module.Module_Image_URL) ? ioHelper.getAbsoluteUrl(moduleRecord.module.Module_Image_URL, false) : ioHelper.getAbsoluteUrl(moduleRecord.Skill_Image_URL, false);
                    modulesList.Add(moduleRecord.module);
                }
            }
            return modulesList;
        }

        // THIS method does NOT call SaveChanges
        public static async Task<User_Certificates> generateUserCertificateEntityForModule(Skilltron_ClientConnection Db, int userId, int moduleId, DateTime issuedOn, string dbPointer, int certificateType, bool forStorage = true)
        {
            var certPaths = await DBEntityHelper.generateCertificateForUser(Db, userId, dbPointer, new CertificateRequestObject { courseId = moduleId }, forStorage, certificateType);
            if (certPaths != null)
            {
                return createUserCertificateEntry(Db, userId, moduleId, issuedOn, dbPointer, certPaths.imagePath, certPaths.pdfPath, certificateType);
            }
            return null;
        }
        /// <summary>
        /// Create user certificate entry in DB
        /// </summary>
        /// <param name="Db"></param>
        /// <param name="userId"></param>
        /// <param name="moduleId"></param>
        /// <param name="issuedOn"></param>
        /// <param name="dbPointer"></param>
        /// <param name="imagePath"></param>
        /// <param name="pdfPath"></param>
        /// <param name="certificateType"></param>
        /// <param name="expiryDate"></param>
        /// <returns></returns>
        public static User_Certificates createUserCertificateEntry(Skilltron_ClientConnection Db, int userId, int moduleId, DateTime issuedOn, string dbPointer, string imagePath, string pdfPath, int certificateType, DateTime? expiryDate = null)
        {
            var certificateToSave = new User_Certificates();
            certificateToSave.User_Id = userId;
            certificateToSave.Certificate_Type = certificateType;
            certificateToSave.Certificate_Image_Url = imagePath;
            certificateToSave.Certificate_PDF_Url = pdfPath;
            certificateToSave.Certificate_Entity_Id = moduleId;
            certificateToSave.Issuing_Authority = "disprz-platform";
            certificateToSave.Course_Accreditation_Name = "";
            certificateToSave.Issued_On = issuedOn;
            certificateToSave.Valid_Until = expiryDate;
            certificateToSave.MetaData = "";
            certificateToSave.Updated_On = DateTime.UtcNow;
            var sqlFileHelper = UnityConfig.GetService<ISqlFileHelper>();
            sqlFileHelper.ExecuteQuery(sqlFileHelper.GetSqlFile()(SQLFileConstants.CreateUserCertificateEntry), queries =>
            {
                return UnityConfig.GetService<IDapperHelper>().Execute(queries, new
                {
                    userId = userId,
                    certificateType = certificateType,
                    moduleId = moduleId,
                    certificateImageUrl = imagePath,
                    issuingAuthority = "disprz-platform",
                    courseAccreditationName = "",
                    issuedOn = issuedOn,
                    updatedOn = DateTime.UtcNow,
                    metaData = "",
                    certificatePDFUrl = pdfPath,
                    validUntil = expiryDate
                }, dbPointer);
            });
            return certificateToSave;
        }

        public static async void ProcessJourneyEntitySync(int userId, string dbPointer, int itemId, LearningItemType learningItemType)
        {
            var user = new MinimalisticUser
            {
                UserId = userId,
                dbPointer = dbPointer
            };
            await checkAndTriggerJourneyCompletionForUser(user, itemId, (int)learningItemType);
        }

        public static async Task checkAndTriggerJourneyCompletionForUser(MinimalisticUser user, int itemId, int learningItemType = 1, string accessToken = "")
        {
            using (var Db = new Skilltron_ClientConnection(user.dbPointer))
            {
                try
                {
                    LogHelper.logDebug($"Executing journey sync for element {itemId} element type {learningItemType}", user, user.dbPointer);
                    // Get those User's Journeys, which contain 'itemId'
                    var userJourneys = await DBEntityHelper.getJourneyIdsFromItem(user, Db, itemId, learningItemType);
                    if (userJourneys.Count > 0)
                    {
                        var subscribers = IOCContainer.getAll<IApplicationEvents>();
                        foreach (var journey in userJourneys)
                        {
                            foreach (var s in subscribers)
                            {
                                var userIds = new List<int>();
                                userIds.Add(user.UserId);
                                await s.onJourneyProgress(user.dbPointer, userIds, journey.journeyId); //triggers Journey_User_Summary Procedure
                            }
                            var isCompleted = await DBEntityHelper.isUserCompleted(user, Db, journey.journeyId);
                            if (isCompleted)
                            {
                                foreach (var s in subscribers)
                                {
                                    await s.onJourneyCompleted(user, journey.journeyId, journey.journeyName);
                                }
                                //Publishing journey completion Event
                                await DBEntityHelper.OnJourneyCompletion(user, journey.journeyId, journey.journeyName);
                                //App-In Notification
                                var pointsEarned = await Db.Leaderboard_Log.Where(x => x.Event_Entity_Id == journey.journeyId && x.User_Id == user.UserId
                                                        && x.Event_Identifier.Equals("onJourneyCompleted")).Select(x => x.Points_Earned).FirstOrDefaultAsync();
                                var notificationEventData = new JourneyComplete
                                {
                                    journeyId = journey.journeyId,
                                    journeyName = journey.journeyName,
                                    points = pointsEarned != null ? pointsEarned : 0
                                };
                                var accessTokenString = !string.IsNullOrEmpty(accessToken) ? accessToken : AccessHelper.getAccessTokenString(HttpContext.Current.Request);
                                notificationEventData.PrepareAndInsertNotifications<JourneyComplete>(new List<int> { user.UserId },
                                            notificationEventData.journeyId, user.dbPointer, accessTokenString);
                            }
                        }
                    }
                }
                catch (Exception e)
                {
                    LogHelper.logError($"Error occured on Journey Sync on element completion for elementId {itemId} element type {learningItemType}", e, user, user.dbPointer);
                }
            }
        }
        public static JourneyUserCertificate getJourneyUserCertificate(int journeyId, int userId, string journeyName, Skilltron_ClientConnection Db)
        {
            var sqlFileHelper = UnityConfig.GetService<ISqlFileHelper>();
            var results = sqlFileHelper.ExecuteQuery(sqlFileHelper.GetSqlFile()(SQLFileConstants.GetJourneyUserCertificate), queries =>
            {
                return UnityConfig.GetService<IDapperHelper>().Query<JourneyUserCertificate>(queries, new { userId = userId, journeyId = journeyId, journeyName = journeyName }, Db.DbPointer);
            });
            return results;
        }
        public static async Task updateCoachingCompletion(string dbPointer, int moduleId, int userId, bool isDeleteModule = false)
        {
            var dbContext = new Skilltron_ClientConnection(dbPointer);
            dbContext.Database.CommandTimeout = 600;
            string query = "EXEC UpdateCoachingProgress null,@moduleId,@userId,@isDeleteModule";
            await dbContext.Database.Connection.ExecuteAsync(query, new { moduleId = moduleId, userId = userId, isDeleteModule = isDeleteModule });
        }

        public static string getSharableLinkForBuzz(Skilltron_ClientConnection db, int buzzId)
        {
            var clientUrl = db.Organization_Information.FirstOrDefault().Client_Url;
            return AppHelpers.GetDynamicLinkHelper().GetDeviceNeutralUrl($"/programs/0/buzz/{buzzId}", clientUrl, db.DbPointer);
        }

        public static bool checkForSkillMasterUser(int sessionRecordId, MinimalisticUser user, Skilltron_ClientConnection Db)
        {
            if (user.isSkillMaster())
            {
                var batchSession = Db.Batch_Sessions.Find(sessionRecordId); 
                var isSessionInstructor = Db.Session_Instructors
                    .Any(si => si.Session_Id == sessionRecordId && si.Instructor_Id == user.UserId);

                if (isSessionInstructor)
                {
                    return true;
                }

                var checkInstructor = (from instructors in Db.Module_Batch_Instructors
                                       where instructors.Module_Id == batchSession.Module_Id && instructors.Instructor_User_Id == user.UserId
                                       select instructors).Any();
                if (checkInstructor)
                {
                    throw new HttpResponseException(new HttpResponseMessage(HttpStatusCode.BadRequest)
                    {
                        Content = new StringContent(JsonConvert.SerializeObject(new { message = "You are already an instructor for another or this batch session" }))
                    });
                }
            }
            if (!user.isLearner())
            {
                throw new HttpResponseException(new HttpResponseMessage(HttpStatusCode.BadRequest)
                {
                    Content = new StringContent(JsonConvert.SerializeObject(new { message = "You do not have the required Learner permission to join this session" }))
                });
            }

            return true;
        }
        public static bool checkAndAddUserToClassroomBatch(int userId, int sessionRecordId, string dbPointer, string accessTokenString, string graphAccessToken)
        {
            TaskWithContext.Run(async () =>
            {
                using (var clientDb = new Skilltron_ClientConnection(dbPointer))
                {
                    var currUser = DBEntityHelper.getLoggedInUser(userId, clientDb);
                    var timeZoneKey = DBEntityHelper.getClientTimeZoneKey(clientDb);

                    var batchSession = clientDb.Batch_Sessions.Find(sessionRecordId);
                    if (batchSession != null)
                    {
                        DBEntityHelper.checkAndMapUsersToSkill(clientDb, dbPointer, new List<int> { currUser.UserId }, batchSession.Module_Batches.Modules.Skill_ID, accessTokenString);
                        var isUserExistInBatch = (from classRoomModuleUser in clientDb.Classroom_Module_Users
                                                  where classRoomModuleUser.User_Id == userId && classRoomModuleUser.batch_id == batchSession.Batch_id
                                                  && classRoomModuleUser.Module_Id == batchSession.Module_Id
                                                  select classRoomModuleUser).FirstOrDefault();
                        if (isUserExistInBatch == null)
                        {

                            var modulebatchRequest = (from batch in DBModuleEntityHelper.getModuleBatchesForUserByPermission(clientDb, new List<int> { batchSession.Module_Id }, userId)
                                                      join user in clientDb.Users on batch.createdBy equals user.User_Id
                                                      where batch.moduleId == batchSession.Module_Id && batch.batchId == batchSession.Batch_id
                                                      && (batch.batchStatus != (int)ModuleStates.DRAFT)
                                                      select new ModuleBatchRequest
                                                      {
                                                          batchId = batch.batchId,
                                                          batchName = batch.batchName,
                                                          batchStartDate = batch.batchStartDate,
                                                          batchEndDate = batch.batchEndDate,
                                                          batchMetaData = batch.batchMetaData,
                                                          batchStatus = batch.batchStatus,
                                                          batchAuthorName = user.Display_Name,
                                                          batchInstructors = (from batchInstructor in clientDb.Module_Batch_Instructors
                                                                              where batchInstructor.Batch_Id == batch.batchId
                                                                              select new ModuleBatchInstructor
                                                                              {
                                                                                  batchId = batchInstructor.Batch_Id,
                                                                                  UserId = batchInstructor.Instructor_User_Id,
                                                                                  instructorId = batchInstructor.Instructor_User_Id,
                                                                                  UserName = batchInstructor.Users.User_Name,
                                                                                  instructorName = batchInstructor.Users.Display_Name
                                                                              }).ToList(),
                                                          moduleId = batch.moduleId,
                                                          iltBatchSessions = (from batchSessions in clientDb.Batch_Sessions
                                                                              where batchSessions.Batch_id == batch.batchId
                                                                              select new ILTBatchSession
                                                                              {
                                                                                  batchId = batchSessions.Batch_id,
                                                                                  moduleId = batchSessions.Module_Id,
                                                                                  moduleSessionRecordId = batchSessions.Module_SessionRecord_Id,
                                                                                  sessionStartDate = batchSessions.Session_Start_Date,
                                                                                  sessionEndDate = batchSessions.Session_End_Date,
                                                                                  sessionName = batchSessions.Session_Name,
                                                                                  iltBatchSessionMeta = batchSessions.Session_metadata
                                                                              }).ToList()
                                                      }).FirstOrDefault();
                            if (modulebatchRequest != null)
                            {
                                modulebatchRequest.batchParticipants.Add(new ClassRoomAudienceDetail
                                {
                                    batchId = batchSession.Batch_id,
                                    moduleId = batchSession.Module_Id,
                                    participantId = userId,
                                    UserId = userId,
                                    metaInfo = "{\"batchId\":" + batchSession.Batch_id + ",\"enrollmentType\":1,\"participantMode\":1}",
                                    participationLog = "{\"batchId\":" + batchSession.Batch_id + ",\"attendance\":2,\"comments\":\"\"}",
                                });
                            }
                            var dbBatchDetail = (from batch in clientDb.Module_Batches
                                                 where batch.Batch_Id == batchSession.Batch_id
                                                 select new
                                                 {
                                                     batch,
                                                     batch.Modules.Skill_ID
                                                 }).FirstOrDefault();
                            await addParticipantsToClassroomModule(modulebatchRequest, dbBatchDetail.batch, dbBatchDetail.Skill_ID, currUser, timeZoneKey, clientDb, dbPointer, accessTokenString, graphAccessToken);
                        }
                    }
                }
            });
            return true;
        }

        public static (bool isValid, string message) ValidateBatchCapacity(List<Classroom_Module_Users> existingAudiences, int newAudienceToAdd, ClassRoomMetaData batchMeta, ClassroomAudienceMeta metaInfo)
        {
            var currentConfirmed = DBEntityHelper.getCountUnderEnrollment(existingAudiences, (int)AudienceEnrollmentMode.CONFIRMED);
            var currentWaitlist = DBEntityHelper.getCountUnderEnrollment(existingAudiences, (int)AudienceEnrollmentMode.WAITING);

            var totalCapacity = Int32.Parse(batchMeta.capacity);
            var remainingCapacity = totalCapacity - currentConfirmed;
            if(totalCapacity > 0)
            {
                if (newAudienceToAdd > remainingCapacity)
                {
                    return (false, $"Cannot enroll {newAudienceToAdd} users. Only {remainingCapacity} spots available.");
                }

                var statusObject = batchMeta.setParticipantMode(existingAudiences, metaInfo);
                if (statusObject != null)
                {
                    return (false, "Batch Seat Availability has updated");
                }
            }

            return (true, string.Empty);
        }

        public static async Task<bool> addParticipantsToClassroomModule(ModuleBatchRequest moduleBatchRequest, Module_Batches oldbatchRecord, int skillId,
           MinimalisticUser currUser, string timeZoneKey, Skilltron_ClientConnection Db, string dbPointer, string accessTokenString, string graphAccessToken)
        {
            var classroomAudiences = moduleBatchRequest.batchParticipants;
            var orgInfo = DBEntityHelper.getOrganizationalInformation(Db);
            var organizerEmail = orgInfo.emailFromAddress;
            var clientUrl = orgInfo.clientUrl;
            var batchMeta = JsonConvert.DeserializeObject<ClassRoomMetaData>(moduleBatchRequest.batchMetaData);
            var oldBatchMeta = JsonConvert.DeserializeObject<ClassRoomMetaData>(oldbatchRecord.Batch_MetaData);
            var learnerIds = classroomAudiences.Select(a => a.participantId).ToList();

            var sqlFileHelper = UnityConfig.GetService<ISqlFileHelper>();
            List<Classroom_Module_Users> moduleAudiences;
            using (var transaction = Db.Database.BeginTransaction())
            {
                moduleAudiences = sqlFileHelper.ExecuteQuery(sqlFileHelper.GetSqlFile()(SQLFileConstants.GetClassroomBatchAudienceWithLock), queries =>
                {
                    return UnityConfig.GetService<IDapperHelper>().QueryList<Classroom_Module_Users>(queries, new { moduleBatchRequest.batchId, moduleBatchRequest.moduleId }, dbPointer);
                });
            }
            var metaInfo = new ClassroomAudienceMeta
            {
                enrollmentType = (int)ModuleEnrollmentTypes.PUSH_ENROLLMENT,
                batchId = moduleBatchRequest.batchId
            };
            var existingLearnerIds = moduleAudiences.Select(a => a.User_Id).ToList();
            var newLearnerIds = learnerIds.Except(existingLearnerIds).ToList();
            var (isCapacityAvailable, errMsg) = ValidateBatchCapacity(moduleAudiences, newLearnerIds.Count(), batchMeta, metaInfo);
            if (!isCapacityAvailable)
            {
                throw AppHelpers.getHttpException(HttpStatusCode.ExpectationFailed, "BATCH_CAPACITY_FULL", $"{errMsg}");
            }

            var preReads = DBModuleEntityHelper.getIltActivitiesUnderSection(dbPointer, moduleBatchRequest.moduleId, (int)ActivityMappingTypes.PRE_MODULE);
            var batchSessions = new List<ILTBatchSessionRecord>();
            moduleBatchRequest.iltBatchSessions.ForEach(a =>
            {
                var additionalNote = "";
                if (!string.IsNullOrEmpty(a.iltBatchSessionMeta))
                {
                    var metaObject = JsonConvert.DeserializeObject<ILTBatchSessionMeta>(a.iltBatchSessionMeta);
                    additionalNote = metaObject.additionalNote;
                }
                DateTime sessionStart = TimeZoneInfo.ConvertTimeBySystemTimeZoneId(DateTime.SpecifyKind(a.sessionStartDate, DateTimeKind.Utc), timeZoneKey);
                DateTime sessionEnd = TimeZoneInfo.ConvertTimeBySystemTimeZoneId(DateTime.SpecifyKind(a.sessionEndDate, DateTimeKind.Utc), timeZoneKey);

                batchSessions.Add(new ILTBatchSessionRecord
                {
                    sessionName = a.sessionName,
                    sessionId = a.moduleSessionRecordId,
                    sessionStartDate = sessionStart.ToString("dd MMM,yyyy hh:mm tt"),
                    sessionEndDate = sessionEnd.ToString("dd MMM,yyyy hh:mm tt"),
                    additionalNote = additionalNote
                });
            });
            var optimizeEmailsForOutlook = DBEntityHelper.isEmailOptimizationForOutLookRequired(dbPointer);
            var isSessionLevelInvite = batchSessions.Any() && optimizeEmailsForOutlook;

            var userRoleName = (from userRoles in Db.User_Roles
                                where userRoles.User_Role_Context_Id == (int)UserContexts.LEARNER
                                select userRoles.User_Role_Name).Distinct().FirstOrDefault();

            var learnerRequest = new AddLearnerRequest
            {
                learnerIds = learnerIds,
                skillId = skillId,
                userContext = (int)UserContexts.LEARNER,
                userRoleName = userRoleName,
                moduleIdsToExclude = new List<int> { moduleBatchRequest.moduleId },
                competencyLevel = 0
            };

            DBEntityHelper.mapUserstoSkill(learnerRequest, Db, dbPointer, false, accessTokenString, true);

            if (classroomAudiences.Count() > 0)
            {
                // Batch and Module level attachments
                var attachmentFileStrings = DBEntityHelper.getILTModuleAndBatchAttachments(moduleBatchRequest.moduleId, new List<int> { moduleBatchRequest.batchId }, dbPointer).Select(a => a.Orginal_File_Url).ToList();

                // Convert this to client specific timezone
                DateTime startTimeLocal =
                    TimeZoneInfo.ConvertTimeBySystemTimeZoneId(moduleBatchRequest.batchStartDate.HasValue ? DateTime.SpecifyKind((DateTime)moduleBatchRequest.batchStartDate, DateTimeKind.Utc) : DateTime.UtcNow, timeZoneKey);
                DateTime endTimeLocal = TimeZoneInfo.ConvertTimeBySystemTimeZoneId(moduleBatchRequest.batchEndDate.HasValue ? DateTime.SpecifyKind((DateTime)moduleBatchRequest.batchEndDate, DateTimeKind.Utc) : DateTime.UtcNow, timeZoneKey);
                int moduleId = classroomAudiences.Select(a => a.moduleId).First();
                var moduleRecord = (from module in Db.Modules
                                    where module.Module_ID == moduleId
                                    select new
                                    {
                                        module,
                                        module.Skills.Skill_Name,
                                        module.Skills.Skill_Image_URL
                                    }).FirstOrDefault();

                if (moduleRecord != null)
                {
                    var batchAuthorEmail = getBatchAuthorEmails(dbPointer, new List<int> { moduleBatchRequest.batchId });
                    if (batchAuthorEmail.Any())
                    {
                        organizerEmail = batchAuthorEmail.FirstOrDefault().emailId;
                    }
                    var ioHelper = AppHelpers.getIoHelper();
                    var moduleImageUrl = !string.IsNullOrEmpty(moduleRecord.module.Module_Image_URL) ? ioHelper.getAbsoluteUrl(moduleRecord.module.Module_Image_URL, false) : ioHelper.getAbsoluteUrl(moduleRecord.Skill_Image_URL, false);

                    SqlMapper.AddTypeHandler<Module_Audiences>(new CustomTypeHandler<Module_Audiences>());
                    var moduleAndAudiences = sqlFileHelper.ExecuteQuery(sqlFileHelper.GetSqlFile()(SQLFileConstants.GetModuleAudienceDetails), queries =>
                    {
                        return UnityConfig.GetService<IDapperHelper>().QueryList<ILTModuleAndAudienceDetail>(queries, new { moduleBatchRequest.moduleId }, dbPointer);
                    });

                    var statusChangeParticipants = new List<ClassroomEmailNotifications>();
                    var newParticipants = new List<ClassroomEmailNotifications>();
                    var reScheduleNotifications = new List<ClassroomEmailNotifications>();
                    var availableNumberOfSpaces = new List<int>();

                    var confirmedParticipants = new List<int>();
                    var usersToTriggerEnrolledEvent = new List<int>();

                    var subscribers = IOCContainer.getAll<IApplicationEvents>();
                    var dynamicLinkHelper = AppHelpers.GetDynamicLinkHelper();
                    var moduleUrl = dynamicLinkHelper.GetShareableLinkForModule(moduleRecord.module.Module_ID, dbPointer);
                    var moduleAudienceIds = moduleAndAudiences.Select(a => a.audienceRecord.User_Id).ToList();
                    var newAudiences = learnerIds.Except(moduleAudienceIds).ToList();
                    var newAudienceRequests = classroomAudiences.Where(a => newAudiences.Contains(a.participantId)).ToList();

                    var existingAudiences = classroomAudiences.Where(a => moduleAudienceIds.Contains(a.participantId)).ToList();
                    var sessionJoinDetails = new List<ILTLiveSessionUserDetail>();
                    if (newAudienceRequests.Any())
                    {
                        using (var clientDb = new Skilltron_ClientConnection(dbPointer))
                        {
                            createNewAudienceRecord(clientDb, moduleRecord.module, moduleBatchRequest, newAudienceRequests);
                            usersToTriggerEnrolledEvent.AddRange(newAudienceRequests.Select(a => a.participantId).ToList());
                        }

                        await LiveSessionEntityHelper.AddParticipantsToClassRoomLiveModule(Db,
                                                                                     dbPointer,
                                                                                     accessTokenString,
                                                                                     newAudienceRequests.Select(user => user.UserId).ToList(),
                                                                                     moduleBatchRequest.iltBatchSessions,
                                                                                     clientUrl,
                                                                                     graphAccessToken,
                                                                                     moduleBatchRequest.batchStatus != (int)ModuleStates.PUBLISHED,
                                                                                     currUser.UserId,
                                                                                     dynamicLinkHelper);



                        if (!moduleBatchRequest.isBackDatedBatch() && moduleBatchRequest.batchStatus == (int)ModuleStates.PUBLISHED)
                        {
                            if (moduleBatchRequest.iltBatchSessions.Any())
                            {
                                sessionJoinDetails = getIltUserJoinDetails(dbPointer, moduleId, moduleBatchRequest.batchId);
                            }
                            var newAudienceIds = newAudienceRequests.Select(a => a.participantId).ToList();
                            var newLearnersDetail = sqlFileHelper.ExecuteQuery(sqlFileHelper.GetSqlFile()(SQLFileConstants.GetUserDetailsFromUserIds), queries =>
                            {
                                return UnityConfig.GetService<IDapperHelper>().QueryList<Users>(queries, new { userIds = string.Join(",", newAudienceIds) }, dbPointer);
                            });

                            foreach (var classroomAudience in newAudienceRequests)
                            {
                                var userRecord = newLearnersDetail.Where(a => a.User_Id == classroomAudience.participantId).FirstOrDefault();
                                var audienceMeta = JsonConvert.DeserializeObject<ClassroomAudienceMeta>(classroomAudience.metaInfo);
                                var userDetail = new User
                                {
                                    UserId = classroomAudience.participantId,
                                    Email = userRecord.Email,
                                    LastName = userRecord.Last_Name,
                                    FirstName = userRecord.First_Name
                                };
                                if (isSessionLevelInvite)
                                {
                                    batchSessions.ForEach(batchSession =>
                                    {
                                        var batchRequestCopy = JsonConvert.DeserializeObject<ModuleBatchRequest>(JsonConvert.SerializeObject(moduleBatchRequest));
                                        var currentSession = batchRequestCopy.iltBatchSessions.Where(a => a.moduleSessionRecordId == batchSession.sessionId).FirstOrDefault();
                                        var batchRequestSession = new ModuleBatchRequest
                                        {
                                            batchMetaData = batchRequestCopy.batchMetaData,
                                            batchId = batchRequestCopy.batchId,
                                            moduleId = batchRequestCopy.moduleId,
                                            batchStartDate = currentSession?.sessionStartDate,
                                            batchEndDate = currentSession?.sessionEndDate,
                                            batchName = batchRequestCopy.batchName,
                                            iltBatchSessions = new List<ILTBatchSession> { currentSession }
                                        };
                                        var sessionJoinDetail = sessionJoinDetails.Where(a => a.sessionId == batchSession.sessionId).FirstOrDefault();
                                        var emailNotification = getEmailNotificationsForLearner(
                                            userDetail,
                                            audienceMeta.isParticipantConfirmed(),
                                            batchSession.sessionName,
                                            moduleRecord.module.Module_Description,
                                            moduleImageUrl, moduleUrl,
                                            moduleRecord.Skill_Name,
                                            batchRequestSession,
                                            new List<ILTBatchSessionRecord> { batchSession },
                                            sessionJoinDetails,
                                            sessionJoinDetail?.joinUrl,
                                            attachmentFileStrings,
                                            timeZoneKey,
                                            organizerEmail,
                                            dbPointer,
                                            optimizeEmailsForOutlook,
                                            null,
                                            preReads,
                                            "REQUEST",
                                            currUser.DisplayName
                                        );
                                        newParticipants.AddRange(emailNotification);
                                    });
                                }
                                else
                                {
                                    newParticipants.AddRange(getEmailNotificationsForLearner(
                                        userDetail,
                                        audienceMeta.isParticipantConfirmed(),
                                        moduleRecord.module.Module_Name,
                                        moduleRecord.module.Module_Description,
                                        moduleImageUrl,
                                        moduleUrl,
                                        moduleRecord.Skill_Name,
                                        moduleBatchRequest,
                                        batchSessions,
                                        sessionJoinDetails,
                                        string.Empty,
                                        attachmentFileStrings,
                                        timeZoneKey,
                                        organizerEmail,
                                        dbPointer,
                                        optimizeEmailsForOutlook,
                                        null,
                                        preReads,
                                        "REQUEST",
                                        currUser.DisplayName
                                    ));
                                }


                                if (audienceMeta.isParticipantConfirmed())
                                {
                                    confirmedParticipants.Add(classroomAudience.participantId);
                                }
                            }

                            if (moduleBatchRequest.batchStatus == (int)ModuleStates.PUBLISHED)
                            {
                                DBEntityHelper.updateUserWalletBalanceInThread(dbPointer, confirmedParticipants, moduleRecord.module.Module_ID);
                            }
                        }
                    }


                    if (existingAudiences.Any())
                    {
                        var updateModuleAudiences = new List<Module_Audiences>();
                        foreach (var classAudience in existingAudiences)
                        {
                            var existingRecord = moduleAndAudiences.Where(audience => audience.audienceRecord.User_Id == classAudience.participantId).FirstOrDefault();
                            if (existingRecord != null)
                            {
                                var newMeta = JsonConvert.DeserializeObject<AudienceMetaInfo>(classAudience.metaInfo);
                                var existingMeta = JsonConvert.DeserializeObject<ClassroomAudienceMeta>(existingRecord.audienceRecord.Audience_Metadata);

                                if (existingMeta.batchId != moduleBatchRequest.batchId)
                                {
                                    if (newMeta.isParticipantConfirmed())
                                    {
                                        confirmedParticipants.Add(classAudience.participantId);
                                    }
                                    var newBatchExist = existingMeta.additionalBatches.Where(audience => audience.batchId == moduleBatchRequest.batchId).FirstOrDefault();
                                    if (newBatchExist == null)
                                    {
                                        existingMeta.changePrimaryBatchForUser(newMeta);
                                        existingRecord.audienceRecord.Audience_Metadata = JsonConvert.SerializeObject(existingMeta);
                                        existingRecord.audienceRecord.Updated_On = DateTime.UtcNow;
                                        existingRecord.audienceRecord.Is_Complete = false;
                                        existingRecord.audienceRecord.Completed_On = null;
                                        existingRecord.audienceRecord.Completion_Percentage = 0;
                                        existingRecord.audienceRecord.Started_On = null;
                                        existingRecord.audienceRecord.Cumulative_Time_Spent = 0;

                                        if (!string.IsNullOrEmpty(existingRecord.audienceRecord.Participation_Log))
                                        {
                                            var existingParticipationLog = JsonConvert.DeserializeObject<ClassRoomParticipationLog>(existingRecord.audienceRecord.Participation_Log);
                                            var newParticipationLog = !string.IsNullOrEmpty(classAudience.participationLog) ? JsonConvert.DeserializeObject<ParticipantLogRequest>(classAudience.participationLog) : new ParticipantLogRequest { batchId = moduleBatchRequest.batchId };
                                            existingParticipationLog.swapParticipantsLog(newParticipationLog);
                                            existingRecord.audienceRecord.Participation_Log = JsonConvert.SerializeObject(existingParticipationLog);
                                        }
                                        existingRecord.audienceRecord.Updated_On = DateTime.UtcNow;
                                    }
                                }
                                else
                                {
                                    if (moduleBatchRequest.batchStatus == (int)ModuleStates.PUBLISHED)
                                    {
                                        if (existingMeta.participantMode != newMeta.participantMode)
                                        {
                                            if (newMeta.isParticipantConfirmed() && moduleBatchRequest.batchStatus == (int)ModuleStates.PUBLISHED)
                                            {
                                                availableNumberOfSpaces.Add(newMeta.batchId);
                                            }
                                        }
                                    }
                                    existingRecord.audienceRecord.Updated_On = DateTime.UtcNow;
                                }
                                updateModuleAudiences.Add(existingRecord.audienceRecord);
                            }
                        }

                        SqlMapper.AddTypeHandler<List<Module_Audiences>>(new CustomTypeHandler<List<Module_Audiences>>());
                        var skipCount = 0;
                        var takeCount = 1000;

                        while (skipCount < updateModuleAudiences.Count)
                        {
                            var filterdModuleAudience = updateModuleAudiences.Skip(skipCount).Take(takeCount).ToList();
                            sqlFileHelper.ExecuteQuery(sqlFileHelper.GetSqlFile()(SQLFileConstants.UpdateModuleAudienceRecord), queries =>
                            {
                                return UnityConfig.GetService<IDapperHelper>().Execute(queries, new { updateModuleAudience = filterdModuleAudience }, dbPointer);
                            });
                            skipCount += takeCount;
                        }


                        await LiveSessionEntityHelper.AddParticipantsToClassRoomLiveModule(Db,
                                                                                    dbPointer,
                                                                                    accessTokenString,
                                                                                    confirmedParticipants,
                                                                                    moduleBatchRequest.iltBatchSessions,
                                                                                    clientUrl,
                                                                                    graphAccessToken,
                                                                                    moduleBatchRequest.batchStatus != (int)ModuleStates.PUBLISHED,
                                                                                    currUser.UserId,
                                                                                    dynamicLinkHelper);
                        if (moduleBatchRequest.batchStatus == (int)ModuleStates.PUBLISHED)
                        {
                            if (moduleBatchRequest.iltBatchSessions.Any())
                            {
                                sessionJoinDetails = getIltUserJoinDetails(dbPointer, moduleId, moduleBatchRequest.batchId);
                            }
                            existingAudiences.ForEach(audience =>
                            {
                                var existingRecord = moduleAndAudiences.Where(moduleaudience => moduleaudience.audienceRecord.User_Id == audience.participantId).FirstOrDefault();
                                if (existingRecord != null)
                                {
                                    var newMeta = JsonConvert.DeserializeObject<AudienceMetaInfo>(audience.metaInfo);
                                    var userDetail = new User
                                    {
                                        UserId = existingRecord.user_id,
                                        Email = existingRecord.email,
                                        LastName = existingRecord.last_name,
                                        FirstName = existingRecord.first_name
                                    };

                                    var addedBy = newMeta.enrollmentType == (int)ModuleEnrollmentTypes.PUSH_ENROLLMENT ? currUser.DisplayName : "self-enrollment";

                                    if (newMeta.isParticipantConfirmed())
                                    {
                                        usersToTriggerEnrolledEvent.Add(existingRecord.audienceRecord.User_Id);
                                        if (isSessionLevelInvite)
                                        {
                                            batchSessions.ForEach(batchSession =>
                                            {
                                                var batchRequestCopy = JsonConvert.DeserializeObject<ModuleBatchRequest>(JsonConvert.SerializeObject(moduleBatchRequest));
                                                var currentSession = batchRequestCopy.iltBatchSessions.Where(a => a.moduleSessionRecordId == batchSession.sessionId).FirstOrDefault();
                                                var batchRequestSession = new ModuleBatchRequest
                                                {
                                                    batchMetaData = batchRequestCopy.batchMetaData,
                                                    batchId = batchRequestCopy.batchId,
                                                    moduleId = batchRequestCopy.moduleId,
                                                    batchStartDate = currentSession?.sessionStartDate,
                                                    batchEndDate = currentSession?.sessionEndDate,
                                                    batchName = batchRequestCopy?.batchName,
                                                    iltBatchSessions = new List<ILTBatchSession> { currentSession }
                                                };
                                                var sessionJoinDetail = sessionJoinDetails.Where(a => a.sessionId == batchSession.sessionId).FirstOrDefault();
                                                var emailNotification = getEmailNotificationsForLearner(
                                                    userDetail,
                                                    newMeta.isParticipantConfirmed(),
                                                    batchSession.sessionName,
                                                    moduleRecord.module.Module_Description,
                                                    moduleImageUrl,
                                                    moduleUrl,
                                                    moduleRecord.Skill_Name,
                                                    batchRequestSession,
                                                    new List<ILTBatchSessionRecord> { batchSession },
                                                    sessionJoinDetails,
                                                    sessionJoinDetail?.joinUrl,
                                                    attachmentFileStrings,
                                                    timeZoneKey,
                                                    organizerEmail,
                                                    dbPointer,
                                                    optimizeEmailsForOutlook,
                                                    null,
                                                    preReads,
                                                    "REQUEST",
                                                    addedBy
                                                );
                                                newParticipants.AddRange(emailNotification);
                                            });
                                        }
                                        else
                                        {
                                            newParticipants.AddRange(getEmailNotificationsForLearner(
                                                userDetail,
                                                newMeta.isParticipantConfirmed(),
                                                moduleRecord.module.Module_Name,
                                                moduleRecord.module.Module_Description,
                                                moduleImageUrl,
                                                moduleUrl,
                                                moduleRecord.Skill_Name,
                                                moduleBatchRequest,
                                                batchSessions,
                                                sessionJoinDetails,
                                                string.Empty,
                                                attachmentFileStrings,
                                                timeZoneKey,
                                                organizerEmail,
                                                dbPointer,
                                                optimizeEmailsForOutlook,
                                                null,
                                                preReads,
                                                "REQUEST",
                                                addedBy
                                            ));
                                        }
                                    }
                                    else
                                    {
                                        newParticipants.AddRange(getEmailNotificationsForLearner(
                                            userDetail,
                                            newMeta.isParticipantConfirmed(),
                                            moduleRecord.module.Module_Name,
                                            moduleRecord.module.Module_Description,
                                            moduleImageUrl,
                                            moduleUrl,
                                            moduleRecord.Skill_Name,
                                            moduleBatchRequest,
                                            batchSessions,
                                            sessionJoinDetails,
                                            string.Empty,
                                            attachmentFileStrings,
                                            timeZoneKey,
                                            organizerEmail,
                                            dbPointer,
                                            optimizeEmailsForOutlook,
                                            null,
                                            preReads,
                                            "REQUEST",
                                            addedBy
                                        ));
                                    }
                                }
                            });
                        }
                    }
                    TaskWithContext.Run(() =>
                    {
                        if (newAudiences.Any() && moduleBatchRequest.batchStatus == (int)ModuleStates.PUBLISHED)
                        {
                            newAudiences.ForEach(userId =>
                            {
                                subscribers.ForEach(async s =>
                                {
                                    await s.onClassroomModuleEnrolled(new MinimalisticUser
                                    {
                                        UserId = userId,
                                        dbPointer = currUser.dbPointer,
                                    }, moduleRecord.module.Module_ID, moduleBatchRequest.batchId, false);
                                });
                            });
                        }
                    });
                    if (!moduleBatchRequest.isBackDatedBatch()) // For future dated batch only
                    {
                        var terminologyMaster = DBEntityHelper.initTerminology(Db);
                        string language = "en";
                        TaskWithContext.Run(async() =>
                        {
                            if (moduleBatchRequest.batchStatus == (int)ModuleStates.PUBLISHED)
                            {
                                DBEntityHelper.updateUserWalletBalanceInThread(dbPointer, confirmedParticipants, moduleRecord.module.Module_ID);
                                checkAndAddLearnersToPreReadModules(dbPointer, accessTokenString, moduleRecord.module.Module_ID, newAudiences);
                            }

                            if (moduleBatchRequest.batchStatus == (int)ModuleStates.PUBLISHED || moduleBatchRequest.batchStatus == (int)ModuleStates.COMPLETED)
                            {
                                var preReadModules = DBModuleEntityHelper.getPreReadModulesForEmail(dbPointer, moduleBatchRequest.moduleId);

                                if (statusChangeParticipants.Count > 0)
                                {
                                    statusChangeParticipants.ForEach(participant =>
                                    {
                                        participant.preReadModules = preReadModules;
                                        participant.modulesTerminology = terminologyMaster.curateText("{term_module_n}", language);
                                        if (participant.status.ToLower() == "confirmed")
                                        {
                                            participant.activities = preReads;
                                        }
                                    });
                                    DBEntityHelper.prepareStatusChangeNotifications(dbPointer, accessTokenString, moduleRecord.module.Module_ID, moduleRecord.module.Skill_ID, statusChangeParticipants);
                                    await sendClassroomNotifications(statusChangeParticipants, (int)EmailTemplateTypes.CLASSROOM_MODULE_PARTICIPANT_STATUS_CHANGED_NOTIFICATION, dbPointer);
                                }
                                if (newParticipants.Count > 0)
                                {
                                    newParticipants.ForEach(participant =>
                                    {
                                        participant.preReadModules = preReadModules;
                                        participant.modulesTerminology = terminologyMaster.curateText("{term_module_n}", language);
                                        if (participant.status.ToLower() == "confirmed")
                                        {
                                            participant.activities = preReads;
                                        }
                                    });
                                    DBEntityHelper.prepareInviteNotifications(dbPointer, accessTokenString, moduleRecord.module.Module_ID, moduleRecord.module.Skill_ID, newParticipants);
                                    await sendClassroomNotifications(newParticipants, (int)EmailTemplateTypes.CLASSROOM_MODULE_PARTICIPANT_ADDED_NOTIFICATION, dbPointer);
                                }
                                if (reScheduleNotifications.Count() > 0)
                                {
                                    reScheduleNotifications.ForEach(participant =>
                                    {
                                        participant.preReadModules = preReadModules;
                                        participant.modulesTerminology = terminologyMaster.curateText("{term_module_n}", language);
                                        if (participant.status.ToLower() == "confirmed")
                                        {
                                            participant.activities = preReads;
                                        }
                                    });
                                    prepareRescheduleNotifications(moduleRecord.module.Module_ID, moduleRecord.module.Skill_ID, reScheduleNotifications, dbPointer, accessTokenString);
                                    await sendClassroomNotifications(reScheduleNotifications, (int)EmailTemplateTypes.CLASSROOM_MODULE_BATCH_UPDATED_NOTIFICATION, dbPointer);
                                }
                                if (availableNumberOfSpaces.Count() > 0)
                                {
                                    await notifySpaceToAllWaitingParticipants(dbPointer, moduleId, availableNumberOfSpaces, accessTokenString);
                                }
                            }
                            TaskWithContext.Run(() =>
                            {
                                IOCContainer
                               .getAll<IModuleEvents>()
                               .ToList()
                               .ForEach(s => s.onModuleUpdate(dbPointer, moduleRecord.module.Module_ID));
                            });

                        });
                    }
                    var eventConfig = AppHelpers.getEventConfig();
                    var batchIds = batchMeta.isNominationBatch == false ? new List<int> { moduleBatchRequest.batchId } : null;
                    var userIds = newAudienceRequests.Select(user => user.participantId).ToList();

                    if (newAudienceRequests.Count > 0 && moduleBatchRequest.batchStatus == (int)ModuleStates.PUBLISHED)
                    {
                        //Add audit log for module enrollment
                        var moduleName = (string.IsNullOrWhiteSpace(moduleBatchRequest.moduleName) ? DBEntityHelper.getModuleName(moduleBatchRequest.moduleId, dbPointer) : moduleBatchRequest.moduleName);
                        var learnerIdchunks = AppHelpers.ListPartitionToChunks<int>(newAudiences, 1000);
                        var auditlogEvent = AuditLogEvents.MODULEENROLLMENT;
                        var terminology = DBEntityHelper.getTerminologyStrings(dbPointer);
                        var uniqueIdentifier = Guid.NewGuid();
                        var auditRequest = new
                        {
                            auditEvent = auditlogEvent.ToString(),
                            auditLogInfo = new
                            {
                                moduleId = moduleBatchRequest.moduleId,
                                actionDetail = $"{newAudiences.Count} {(newAudiences.Count > 1 ? "users" : "user")} enrolled to {terminology.module} - {moduleName}",
                                moduleName = Regex.Replace(moduleName.ToLower(), @"\s", "")
                            },
                            performedBy = currUser.UserId,
                            performedByName = currUser.FirstName + (!string.IsNullOrWhiteSpace(currUser.LastName) ? $" {currUser.LastName}" : ""),
                            performedOn = DateTime.UtcNow,
                            dbPointer,
                            uniqueIdentifier
                        };
                        AppHelpers.pushtoAuditLogAsync(auditRequest, dbPointer);
                        foreach (var learnerIdsToLog in learnerIdchunks)
                        {
                            var auditDetailedRequest = new
                            {
                                auditEvent = auditlogEvent.ToString() + "_DETAILED",
                                auditLogInfo = new
                                {
                                    userId = learnerIdsToLog
                                },
                                dbPointer,
                                uniqueIdentifier
                            };
                            AppHelpers.pushtoAuditLogAsync(auditDetailedRequest, dbPointer);
                        }
                    }
                }
            }
            await DBEntityHelper.updateModuleChangeInJourneyInSeparateThread(moduleBatchRequest.moduleId, true, dbPointer);
            return true;
        }


        public static List<ILTLiveSessionUserDetail> getIltUserJoinDetails(string dbPointer, int moduleId, int batchId, int? userId = null)
        {
            var userJoinDetails = new List<ILTLiveSessionUserDetail>();

            using (var Db = new Skilltron_ClientConnection(dbPointer))
            {
                var isInstantAppEnabled = AppHelpers.isInstantAppEnabled(Db);
                if (AppHelpers.isHybridClassroomEnabled(Db))
                {
                    var sqlFileHelper = UnityConfig.GetService<ISqlFileHelper>();
                    userJoinDetails = sqlFileHelper.ExecuteQuery(sqlFileHelper.GetSqlFile()(SQLFileConstants.GetUserJoinDetailsForILTSession), queries =>
                    {
                        return UnityConfig.GetService<IDapperHelper>().QueryList<ILTLiveSessionUserDetail>(queries, new { batchId, moduleId, isInstantAppEnabled, userId }, dbPointer);
                    });
                }
                string clientUrl = Db.Organization_Information.First()?.Client_Url;
                var dynamicLinkHelper = AppHelpers.GetDynamicLinkHelper();
                if (clientUrl != null && !isInstantAppEnabled)
                {
                    foreach (var detail in userJoinDetails)
                    {
                        if (detail.providerType != (int)MoocPartners.DISPRZ_LIVE_V2)
                        {
                            string url = $"/l/classroom/liveprovider/getmeetinglink/1/{detail.userId}/{detail.sessionId}";
                            detail.joinUrl = dynamicLinkHelper.GetDeviceNeutralUrl(url, clientUrl, dbPointer);
                        }
                    }
                }
                return userJoinDetails;
            }
        }

        public static ModuleActivityInfoWithUserContext getActivityInfo(Skilltron_ClientConnection Db, int activityId, int userId, int userContext)
        {
            ModuleActivityInfoWithUserContext activityInfo;
            var sqlFileHelper = UnityConfig.GetService<ISqlFileHelper>();
            activityInfo = sqlFileHelper.ExecuteQuery(sqlFileHelper.GetSqlFile()(SQLFileConstants.GetActivityInfo), queries =>
            {
                return UnityConfig.GetService<IDapperHelper>().Query<ModuleActivityInfoWithUserContext>(queries, new { userId, activityId }, Db.DbPointer);
            });
            if (activityInfo == null)
            {
                throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, "", $"No Document_Activity exists with Activity Id: {activityId}");
            }
            if (!activityInfo.userContext.Contains(userContext.ToString()) || (userContext == (int)UserContexts.LEARNER && !activityInfo.userStatus))
            {
                throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, "", $"User is not a learner/Skillmaster  for this module");
            }
            if (!activityInfo.isDownloadable && userContext == (int)UserContexts.LEARNER)
            {
                throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, "", $"Download is restricted for this activity: {activityId}");
            }
            if (activityInfo.isPrivate && userContext == (int)UserContexts.SKILLMASTER && userId != activityInfo.author)
            {
                throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, "", $"This activity: {activityId} has readonly access only.");
            }
            return activityInfo;
        }

        public static void checkAndAddRuns(string dbPointer, string accessTokenString, int moduleId)
        {
            using (var Db = new Skilltron_ClientConnection(dbPointer))
            {
                string evaluationApiUrl = AppHelpers.getExternalConfigUrl(ExternalConfigs.EVALUATIONSERVICEURL, dbPointer);
                if (!string.IsNullOrEmpty(evaluationApiUrl))
                {
                    var moduleEvaluationDetail = new List<EvaluationAndRunDetail>();
                    moduleEvaluationDetail = getEvaluationAndRunDetails(dbPointer, accessTokenString, evaluationApiUrl, new List<int> { moduleId });
                }
            }
        }

        public static List<EvaluationRun> getRunsOfAnEvaluation(string dbPointer, string apiUrl, int evaluationId, string accessTokenString)
        {
            try
            {
                apiUrl = $"{apiUrl}api/evaluation/getEvaluationRuns?evaluationId={evaluationId}";
                using (var webclient = AppHelpers.getAccessTokenClient(accessTokenString))
                {
                    var runsResponse = webclient.DownloadString(apiUrl);
                    if (!string.IsNullOrEmpty(runsResponse))
                    {

                        return JsonConvert.DeserializeObject<List<EvaluationRun>>(runsResponse);
                    }
                }
            }
            catch (Exception ex)
            {
                LogHelper.logError($"Evaluation runs retrieve flow error: {evaluationId}", ex, null, dbPointer);
            }
            return null;
        }

        public static bool addAllConfirmedLearnersToEvaluation(string dbPointer, int moduleId, string moduleName, int batchId, string batchName, string accessTokenString, List<int> confirmedBatchAudiences = null)
        {
            string evaluationApiUrl = AppHelpers.getExternalConfigUrl(ExternalConfigs.EVALUATIONSERVICEURL, dbPointer);
            if (confirmedBatchAudiences == null || !confirmedBatchAudiences.Any())
            {
                var sqlFileHelper = UnityConfig.GetService<ISqlFileHelper>();
                confirmedBatchAudiences = sqlFileHelper.ExecuteQuery(sqlFileHelper.GetSqlFile()(SQLFileConstants.GetConfirmedBatchAudiences), queries =>
                {
                    return UnityConfig.GetService<IDapperHelper>().QueryList<int>(queries, new { batchId, moduleId }, dbPointer);
                });
            }
            if (!string.IsNullOrEmpty(evaluationApiUrl) && (confirmedBatchAudiences != null && confirmedBatchAudiences.Any()))
            {
                var moduleEvaluationDetail = new List<EvaluationAndRunDetail>();
                moduleEvaluationDetail = getEvaluationAndRunDetails(dbPointer, accessTokenString, evaluationApiUrl, new List<int> { moduleId }, (int)batchId);
                if (moduleEvaluationDetail != null && moduleEvaluationDetail.Any())
                {
                    var evaluationDetailOfBatch = moduleEvaluationDetail.Where(a => a.evaluationEntityId == moduleId && a.evaluationRunEntityId == (int)batchId).FirstOrDefault();
                    if (evaluationDetailOfBatch == null)
                    {
                        var evaluationRun = addEvaluationRunAndGet(dbPointer, evaluationApiUrl, accessTokenString, new EvaluationRun
                        {
                            EvaluationId = moduleEvaluationDetail[0].evaluationId,
                            EvaluationRunDescription = batchName,
                            EvaluationRunEntityId = batchId,
                            EvaluationRunLaunchDate = DateTime.UtcNow,
                            EvaluationRunType = EvaluationRunType.FULL,
                            LocaleText = "{}",
                        });
                        if (evaluationRun != null)
                        {
                            evaluationDetailOfBatch = new EvaluationAndRunDetail
                            {
                                evaluationId = evaluationRun.EvaluationId,
                                evaluationRunId = evaluationRun.EvaluationRunId
                            };
                        }
                    }
                    if (evaluationDetailOfBatch != null)
                    {
                        addEvaluationAudiences(dbPointer, accessTokenString, moduleId, confirmedBatchAudiences, evaluationDetailOfBatch.evaluationRunId, evaluationDetailOfBatch);
                    }
                }
            }
            return true;
        }

        public static async Task deleteEvaluationRunsOfModuleBatches(List<int> batchIds, string dbPointer, int moduleId, string accessTokenString)
        {
            using (var Db = new Skilltron_ClientConnection(dbPointer))
            {
                string evaluationApiUrl = AppHelpers.getExternalConfigUrl(ExternalConfigs.EVALUATIONSERVICEURL, dbPointer);
                var moduleEvaluationDetail = new List<EvaluationAndRunDetail>();
                moduleEvaluationDetail = getEvaluationAndRunDetails(dbPointer, accessTokenString, evaluationApiUrl, new List<int> { moduleId });

                if (moduleEvaluationDetail != null)
                {
                    var eventConfig = AppHelpers.getEventConfig();
                    foreach (var batchId in batchIds)
                    {
                        var evaluationDetailOfBatch = moduleEvaluationDetail.Where(a => a.evaluationEntityId == moduleId && a.evaluationRunEntityId == (int)batchId).FirstOrDefault();
                        if (evaluationDetailOfBatch != null)
                        {
                            try
                            {
                                var data = new { evaluationDetailOfBatch.evaluationId, evaluationRunEntityId = batchId };
                                var disprzMessageBase = new DisprzMessage(null, CustomConfigurationProvider.AppSettings("ApiUrl"), "EVENT", "com.skilltronapi.evaluation.run.delete", null, data: data, new MessageContext(
                                                dbPointer, ConfigurationManager.AppSettings["DeploymentRegion"], null, AgentType.WEB_UI
                                            )
                                        );
                                await DisprzEventServiceProvider.CloudEventHelper.PublishEvent(eventConfig.EventGridEndpoint, eventConfig.EventGridKey, disprzMessageBase);

                            }
                            catch (Exception ex)
                            {
                                LogHelper.logError($"Evaluation Run deletion event grid push failed: {evaluationDetailOfBatch.evaluationId}", ex, null, dbPointer);
                            }
                        }
                    }
                }
            }
        }

        public static async Task PrepareBatchDeletionEmailPayloadAndSend(List<Module_Batches> publishedBatches,
            List<BatchParticipantWithEnrollmentMode> batchParticipants,
            List<ModuleBatchInstructor> batchInstructors,
            List<Batch_Sessions> batchSessions,
            int moduleId,
            string moduleImageUrl,
            string dbPointer)
        {
            foreach (var batch in publishedBatches)
            {
                var confirmedLearners = batchParticipants.Where(a =>
                a.BatchId == batch.Batch_Id
                && a.EnrollmentMode == (int)AudienceEnrollmentMode.CONFIRMED
                ).Select(b => b.UserId).ToList();
                var waitListLearners = batchParticipants.Where(a =>
                a.BatchId == batch.Batch_Id
                && a.EnrollmentMode == (int)AudienceEnrollmentMode.WAITING
                ).Select(b => b.UserId).ToList();
                var instructors = batchInstructors.Where(b => b.batchId == batch.Batch_Id).Select(a => a.instructorId).ToList();
                var currentBatchSessions = batchSessions.Where(a => a.Batch_id == batch.Batch_Id).ToList();

                var confirmedLeanersChunk = AppHelpers.ListPartitionToChunks(confirmedLearners, 1000);

                foreach (var learnerChunk in confirmedLeanersChunk)
                {
                    var isLastIndex = confirmedLeanersChunk.IndexOf(learnerChunk) == confirmedLeanersChunk.Count - 1;

                    var waitListLearnerIds = new List<int>();
                    var instructorIds = new List<int>();
                    if (isLastIndex)
                    {
                        waitListLearnerIds = waitListLearners;
                        instructorIds = instructors;
                    }

                    await sendBatchDeletionEmail(new BatchDeletionEmailRequest
                    {
                        Learners = new LearnersByEnrollment
                        {
                            ConfirmedLearnerIds = confirmedLearners,
                            WaitListedLearnerIds = waitListLearnerIds
                        },
                        InstructorIds = instructorIds,
                        BatchInformation = new BatchData
                        {
                            BatchId = batch.Batch_Id,
                            BatchStartDate = (DateTime)batch.Batch_Start_Date,
                            BatchEndDate = (DateTime)batch.Batch_End_Date,
                            BatchMetaData = batch.Batch_MetaData,
                            BatchName = batch.Batch_Name,
                            CreatedBy = (int)batch.Created_By,
                            ModuleId = batch.Module_Id
                        },
                        ModuleInformation = new ModuleInformation
                        {
                            ModuleId = moduleId,
                            ModuleImageURL = moduleImageUrl
                        },
                        SessionsInformation = currentBatchSessions.Select(a =>
                        new SessionData
                        {
                            SessionId = a.Module_SessionRecord_Id,
                            SessionName = a.Session_Name,
                            ModuleId = a.Module_Id,
                            BatchId = a.Batch_id,
                            SessionMetaData = a.Session_metadata,
                            SessionStartDate = a.Session_Start_Date,
                            SessionEndDate = a.Session_End_Date
                        }).ToList(),
                        EventIdentifierPrefix = dbPointer
                    }, dbPointer);
                }
            }
        }

        public static async Task sendBatchDeletionEmail(BatchDeletionEmailRequest batchDeletionEmailRequest, string dbPointer)
        {
            var eventConfig = AppHelpers.getEventConfig();
            try
            {
                var data = new { data = batchDeletionEmailRequest };
                var disprzMessageBase = new DisprzMessage(null, CustomConfigurationProvider.AppSettings("ApiUrl"), "EVENT", "com.skilltronapi.classroom.batch.delete.email", null, data: data, new MessageContext(
                                dbPointer, ConfigurationManager.AppSettings["DeploymentRegion"], null, AgentType.WEB_UI
                            )
                        );
                var response = await DisprzEventServiceProvider.CloudEventHelper.PublishEvent(eventConfig.EventGridEndpoint, eventConfig.EventGridKey, disprzMessageBase);

            }
            catch (Exception ex)
            {
                LogHelper.logError($"Batch deletion email event grid push failed: {batchDeletionEmailRequest.ModuleInformation.ModuleId}-{batchDeletionEmailRequest.BatchInformation.BatchId}", ex, null, dbPointer);
            }
        }

        public static void RemoveLearnerFromEvaulation(List<int> userIdsToDelete, int moduleId, string dbPointer, string accessTokenString)
        {
            string evaluationApiUrl = AppHelpers.getExternalConfigUrl(ExternalConfigs.EVALUATIONSERVICEURL, dbPointer);
            var moduleEvaluationDetail = getEvaluationAndRunDetails(dbPointer, accessTokenString, evaluationApiUrl, new List<int> { moduleId }).FirstOrDefault();

            if (moduleEvaluationDetail != null)
            {
                try
                {
                    var apiUrl = $"{evaluationApiUrl}v1/api/evaluations/{moduleEvaluationDetail.evaluationId}/runs/{moduleEvaluationDetail.evaluationRunId}/audiences/bulk";
                    using (var webclient = AppHelpers.getAccessTokenClient(accessTokenString))
                    {
                        webclient.UploadString(apiUrl, "DELETE", JsonConvert.SerializeObject(userIdsToDelete));
                    }
                }
                catch (Exception ex)
                {
                    LogHelper.logError($"Evaluation Run deletion flow failed: {moduleEvaluationDetail.evaluationId}", ex, null, dbPointer);
                }

            }
        }

        public static void deleteEvaluationAudienceOfRun(int batchId, List<int> userIdsToDelete, int moduleId, string dbPointer, string accessTokenString)
        {
            using (var Db = new Skilltron_ClientConnection(dbPointer))
            {
                string evaluationApiUrl = AppHelpers.getExternalConfigUrl(ExternalConfigs.EVALUATIONSERVICEURL, dbPointer);
                var moduleEvaluationDetail = new List<EvaluationAndRunDetail>();
                moduleEvaluationDetail = getEvaluationAndRunDetails(dbPointer, accessTokenString, evaluationApiUrl, new List<int> { moduleId }, batchId);

                if (moduleEvaluationDetail != null)
                {
                    TaskWithContext.Run(() =>
                    {
                        var evaluationDetailOfBatch = moduleEvaluationDetail.Where(a => a.evaluationEntityId == moduleId && a.evaluationRunEntityId == (int)batchId).FirstOrDefault();
                        if (evaluationDetailOfBatch != null)
                        {
                            try
                            {
                                var apiUrl = $"{evaluationApiUrl}v1/api/evaluations/{evaluationDetailOfBatch.evaluationId}/runs/{evaluationDetailOfBatch.evaluationRunId}/audiences/bulk";
                                using (var webclient = AppHelpers.getAccessTokenClient(accessTokenString))
                                {
                                    webclient.UploadString(apiUrl, "DELETE", JsonConvert.SerializeObject(userIdsToDelete));
                                }
                            }
                            catch (Exception ex)
                            {
                                LogHelper.logError($"Evaluation Run deletion flow failed: {evaluationDetailOfBatch.evaluationId}", ex, null, dbPointer);
                            }
                        }
                    });
                }
            }
        }

        public static async Task<bool> notifySpaceToAllWaitingParticipants(string dbPointer, int moduleId, List<int> batchIds, string accessTokenString)
        {
            using (var Db = new Skilltron_ClientConnection(dbPointer))
            {
                var moduleAudiences = (from audience in Db.Classroom_Module_Users
                                       join moduleAudience in Db.Module_Audiences on
                                       new { moduleId = audience.Module_Id, userId = audience.User_Id }
                                       equals
                                       new { moduleId = moduleAudience.Module_ID, userId = moduleAudience.User_Id }
                                       join module in Db.Modules on audience.Module_Id equals module.Module_ID
                                       join user in Db.Users on audience.User_Id equals user.User_Id
                                       where audience.Module_Id == moduleId
                                       && audience.batchStatus == (int)ModuleStates.PUBLISHED
                                       && audience.Batch_user_status == (int)AudienceEnrollmentMode.WAITING
                                       && moduleAudience.Enrollment_Type == (int)ModuleEnrollmentTypes.SELF_ENROLLED
                                       select new
                                       {
                                           audience.User_Id,
                                           moduleAudience.Audience_Metadata,
                                           learnerFirstName = user.First_Name,
                                           learnerLastName = user.Last_Name,
                                           learnerEmail = user.Email,
                                           audience.batch_id,
                                           audience.Module_Id,
                                           moduleName = module.Module_Name,
                                           skillImageUrl = module.Skills.Skill_Image_URL,
                                           moduleImageUrl = module.Module_Image_URL,
                                           description = module.Module_Description,
                                           skillName = module.Skills.Skill_Name,
                                           skillId = module.Skill_ID
                                       }).ToList();
                if (moduleAudiences.Any())
                {
                    var spaceUpdateNotifications = new List<ClassroomEmailNotifications>();
                    var nominatedAudienceNotifications = new List<ClassroomEmailNotifications>();

                    var moduleBatches = (from batch in Db.Module_Batches where batch.Module_Id == moduleId select batch).ToList();
                    var ioHelper = AppHelpers.getIoHelper();
                    string timeZoneKey = DBEntityHelper.getClientTimeZoneKey(Db);
                    var clientUrl = Db.Organization_Information.FirstOrDefault().Client_Url;
                    var imageUrl = !string.IsNullOrEmpty(moduleAudiences[0].moduleImageUrl) ? ioHelper.getAbsoluteUrl(moduleAudiences[0].moduleImageUrl, false) :
                        ioHelper.getAbsoluteUrl(moduleAudiences[0].skillImageUrl, false);
                    var moduleUrl = AppHelpers.GetDynamicLinkHelper().GetShareableLinkForModule(moduleId, dbPointer, forLandingPage: true);

                    foreach (var audienceRecord in moduleAudiences)
                    {
                        var registeredBatch = moduleBatches.Where(a => a.Batch_Id == audienceRecord.batch_id).FirstOrDefault();
                        var batchMeta = JsonConvert.DeserializeObject<ClassRoomMetaData>(registeredBatch.Batch_MetaData);

                        DateTime startTimeLocal = TimeZoneInfo.ConvertTimeBySystemTimeZoneId(registeredBatch.Batch_Start_Date.HasValue ?
                            DateTime.SpecifyKind((DateTime)registeredBatch.Batch_Start_Date, DateTimeKind.Utc) : DateTime.UtcNow, timeZoneKey);
                        DateTime endTimeLocal = TimeZoneInfo.ConvertTimeBySystemTimeZoneId(registeredBatch.Batch_End_Date.HasValue ?
                            DateTime.SpecifyKind((DateTime)registeredBatch.Batch_End_Date, DateTimeKind.Utc) : DateTime.UtcNow, timeZoneKey);
                        ClassroomEmailNotifications classRoomEmailNotification = new ClassroomEmailNotifications
                        {
                            userId = audienceRecord.User_Id,
                            emailId = audienceRecord.learnerEmail,
                            classroomModuleName = audienceRecord.moduleName,
                            skillName = audienceRecord.skillName,
                            learnerLastName = audienceRecord.learnerLastName,
                            moduleDescription = audienceRecord.description,
                            venue = string.IsNullOrEmpty(batchMeta.venue) ? LocaleConstants.TO_BE_ANNOUNCED : batchMeta.venue,
                            locationName = batchMeta.location.locationName,
                            lat = batchMeta.location.lat,
                            lng = batchMeta.location.lng,
                            startDateAndTime = (!registeredBatch.Batch_Start_Date.HasValue) ? LocaleConstants.TO_BE_ANNOUNCED : startTimeLocal.ToString("dd MMM,yyyy hh:mm tt"),
                            endDateAndTime = (!registeredBatch.Batch_Start_Date.HasValue) ? "" : endTimeLocal.ToString("dd MMM,yyyy hh:mm tt"),
                            classroomModuleUrl = moduleUrl,
                            learnerFirstName = audienceRecord.learnerFirstName,
                            skillImageUrl = imageUrl,
                            moduleUrl = moduleUrl,
                            clientTimeZone = timeZoneKey
                        };
                        if (batchMeta.isNominationBatch)
                        {
                            classRoomEmailNotification.startDateAndTime = "";
                            classRoomEmailNotification.venue = "";
                            nominatedAudienceNotifications.Add(classRoomEmailNotification);
                        }
                        else
                        {
                            spaceUpdateNotifications.Add(classRoomEmailNotification);
                        }
                    }

                    if (spaceUpdateNotifications.Count() > 0)
                    {
                        prepareSpaceAvailableNotifications(moduleId, moduleAudiences[0].skillId, spaceUpdateNotifications, dbPointer, accessTokenString);
                            await sendClassroomNotifications(spaceUpdateNotifications, (int)EmailTemplateTypes.CLASSROOM_MODULE_OPEN_SPOT_AVAILABLE_NOTIFICATION, dbPointer);
                        }
                    if (nominatedAudienceNotifications.Count > 0)
                    {
                        prepareSpaceAvailableNotifications(moduleId, moduleAudiences[0].skillId, nominatedAudienceNotifications, dbPointer, accessTokenString);
                        var emailTypePrefs = DBEntityHelper.getEmailTypePreferenceVariants((int)EmailTemplateTypes.CLASSROOM_MODULE_OPEN_SPOT_AVAILABLE_FOR_NOMINATED_NOTIFICATION, Db);
                        var emailTypePrefForStatus = emailTypePrefs.FirstOrDefault();
                        if ((bool)emailTypePrefForStatus.IsEnabled)
                        {
                           await sendClassroomNotifications(nominatedAudienceNotifications, (int)EmailTemplateTypes.CLASSROOM_MODULE_OPEN_SPOT_AVAILABLE_FOR_NOMINATED_NOTIFICATION, dbPointer);
                        }
                    }
                }
            }
            return true;
        }

        internal static string getSharableLinkForJourney(Skilltron_ClientConnection Db, int journeyId)
        {
            var clientUrl = Db.Organization_Information.FirstOrDefault().Client_Url;
            return AppHelpers.GetDynamicLinkHelper().GetDeviceNeutralUrl($"/landingpage/journey/{journeyId}", clientUrl, Db.DbPointer);
        }

        public static void prepareSpaceAvailableNotifications(int moduleId, int skillId, List<ClassroomEmailNotifications> notifications, string dbPointer, string accessTokenString)
        {
            TaskWithContext.Run(async () =>
            {
                using (var clientDb = new Skilltron_ClientConnection(dbPointer))
                {
                    foreach (var notification in notifications)
                    {
                        var learnerInvitedEventData = new ClassroomBatchSpaceAvailable
                        {
                            moduleId = moduleId,
                            moduleName = notification.classroomModuleName,
                            skillId = skillId,
                            status = notification.status
                        };
                        var userIds = notifications.Select(a => a.userId).ToList();

                        await NotificationService.RemoveNotification(dbPointer, notification.userId, moduleId, (int)NotificationEventTypes.CLASSROOM_BATCH_SPACE_AVAILABLE, accessTokenString);
                        learnerInvitedEventData.PrepareAndInsertNotifications<ClassroomBatchSpaceAvailable>(new List<int> { notification.userId }, moduleId, dbPointer, accessTokenString);
                    }
                    clientDb.SaveChanges();
                }
            });
        }


        public static async Task sendSessionRemoveNotification(string dbPointer, int batchId, int moduleId, List<Batch_Sessions> sessionRecordList, string skillName, Modules module)
        {
            using (var Db = new Skilltron_ClientConnection(dbPointer))
            {
                var preReads = getIltActivitiesUnderSection(dbPointer, moduleId, (int)ActivityMappingTypes.PRE_MODULE);
                var trainingMaterial = getIltActivitiesUnderSection(dbPointer, moduleId, (int)ActivityMappingTypes.TRAINING_MATERIAL);
                var usersOfBatch = (from moduleUser in Db.Classroom_Module_Users
                                    join user in Db.Users on moduleUser.User_Id equals user.User_Id
                                    where moduleUser.Module_Id == moduleId
                                    && moduleUser.batch_id == batchId
                                    && moduleUser.batchStatus == (int)ModuleStates.PUBLISHED
                                    && moduleUser.Batch_user_status == (int)AudienceEnrollmentMode.CONFIRMED
                                    && !string.IsNullOrEmpty(user.Email)
                                    select new
                                    {
                                        user.User_Id,
                                        user.Email,
                                        user.Last_Name,
                                        user.First_Name
                                    }).ToList();


                var instructorsOfBatch = (from instructor in Db.Module_Batch_Instructors
                                          join user in Db.Users on instructor.Instructor_User_Id equals user.User_Id
                                          where instructor.Batch_Id == batchId
                                          && instructor.Module_Batches.Batch_Status == (int)ModuleStates.PUBLISHED
                                          && instructor.Module_Id == moduleId
                                          && !string.IsNullOrEmpty(user.Email)
                                          select new
                                          {
                                              user.User_Id,
                                              user.Email,
                                              user.Last_Name,
                                              user.First_Name
                                          }).ToList();



                if (usersOfBatch.Any() || instructorsOfBatch.Any())
                {
                    var orgInfo = DBEntityHelper.getOrganizationalInformation(Db);
                    var batchRecordDetail = (from moduleBatch in Db.Module_Batches
                                             where moduleBatch.Batch_Id == batchId
                                             select new
                                             {
                                                 moduleName = moduleBatch.Modules.Module_Name,
                                                 skillName = moduleBatch.Modules.Skills.Skill_Name,
                                                 batchMetaData = moduleBatch.Batch_MetaData,
                                                 batchStartDate = moduleBatch.Batch_Start_Date,
                                                 batchEndDate = moduleBatch.Batch_End_Date,
                                                 batchName = moduleBatch.Batch_Name
                                             }).FirstOrDefault();
                    var organizerEmail = orgInfo.emailFromAddress;
                    var currentAuthorEmail = "";
                    var defaultOrganizerEmail = orgInfo.emailFromAddress;
                    var batchAuthorEmail = DBModuleEntityHelper.getBatchAuthorEmails(dbPointer, new List<int> { batchId });
                    if (batchAuthorEmail.Any())
                    {
                        currentAuthorEmail = batchAuthorEmail.FirstOrDefault().emailId;
                    }
                    var batchMeta = JsonConvert.DeserializeObject<ClassRoomMetaData>(batchRecordDetail.batchMetaData);
                    var iOHelper = AppHelpers.getIoHelper();
                    var timeZoneKey = DBEntityHelper.getClientTimeZoneKey(Db);
                    var sessionCancelNotifications = new List<ClassroomEmailNotifications>();
                    var sessionCancelNotificationsForInstructors = new List<ClassroomEmailNotifications>();

                    var moduleUrl = AppHelpers.GetDynamicLinkHelper().GetShareableLinkForModule(moduleId, dbPointer);
                    var optimizeEmailsForOutlook = DBEntityHelper.isEmailOptimizationForOutLookRequired(dbPointer);
                    DateTime startTimeLocal =
                    TimeZoneInfo.ConvertTimeBySystemTimeZoneId(batchRecordDetail.batchStartDate.HasValue ? DateTime.SpecifyKind((DateTime)batchRecordDetail.batchStartDate, DateTimeKind.Utc) : DateTime.UtcNow, timeZoneKey);
                    DateTime endTimeLocal = TimeZoneInfo.ConvertTimeBySystemTimeZoneId(batchRecordDetail.batchEndDate.HasValue ? DateTime.SpecifyKind((DateTime)batchRecordDetail.batchEndDate, DateTimeKind.Utc) : DateTime.UtcNow, timeZoneKey);

                    var batchSessionRecords = (from batchSession in Db.Batch_Sessions
                                               where batchSession.Module_Id == moduleId
                                               && batchSession.Batch_id == batchId
                                               select batchSession).ToList();

                    var batchSessions = new List<ILTBatchSessionRecord>();

                    batchSessionRecords.ForEach(batchSession =>
                    {
                        string additionalNote = string.Empty;
                        if (!string.IsNullOrEmpty(batchSession.Session_metadata))
                        {
                            var metaObject = JsonConvert.DeserializeObject<ILTBatchSessionMeta>(batchSession.Session_metadata);
                            additionalNote = metaObject.additionalNote;
                        }
                        batchSessions.Add(new ILTBatchSessionRecord
                        {
                            sessionName = batchSession.Session_Name,
                            sessionId = batchSession.Module_SessionRecord_Id,
                            sessionStartDate = batchSession.Session_Start_Date.ToString("dd MMM,yyyy hh:mm tt"),
                            sessionEndDate = batchSession.Session_End_Date.ToString("dd MMM,yyyy hh:mm tt"),
                            additionalNote = additionalNote
                        });
                    });

                    var moduleBatchRequest = new ModuleBatchRequest
                    {
                        batchId = batchId,
                        moduleId = moduleId,
                        batchStartDate = batchRecordDetail.batchStartDate,
                        batchEndDate = batchRecordDetail.batchEndDate,
                        batchMetaData = batchRecordDetail.batchMetaData,
                        batchName = batchRecordDetail.batchName,
                        iltBatchSessions = sessionRecordList.Select(a =>
                        new ILTBatchSession
                        {
                            moduleSessionRecordId = a.Module_SessionRecord_Id,
                            sessionName = a.Session_Name,
                            sessionStartDate = a.Session_Start_Date,
                            sessionEndDate = a.Session_End_Date
                        }).ToList()
                    };
                    var sessionJoinDetails = new List<ILTLiveSessionUserDetail>();
                    sessionJoinDetails = getIltUserJoinDetails(dbPointer, moduleId, batchId);


                    usersOfBatch.ForEach(userDetail =>
                    {
                        organizerEmail = string.IsNullOrEmpty(currentAuthorEmail) ? defaultOrganizerEmail : currentAuthorEmail;

                        var userInfo = new User
                        {
                            UserId = userDetail.User_Id,
                            Email = userDetail.Email,
                            LastName = userDetail.Last_Name,
                            FirstName = userDetail.First_Name
                        };

                        if (optimizeEmailsForOutlook && sessionRecordList.Any())
                        {
                            sessionRecordList.ForEach(batchSession =>
                            {
                                var emailNotification = getSessionRemoveEmailNotification(Db, dbPointer, skillName, module, userInfo, organizerEmail, moduleBatchRequest, batchSession, sessionJoinDetails,preReads);
                                if (!batchSessions.Any())
                                {
                                    emailNotification = addBatchLevelInvites(emailNotification, timeZoneKey, moduleId, batchId, batchRecordDetail.batchStartDate, batchRecordDetail.batchEndDate, organizerEmail, dbPointer);
                                }
                                sessionCancelNotifications.Add(emailNotification);
                            });
                        }
                        else
                        {
                            var emailNotification = getEmailNotificationsForLearner(
                                userInfo,
                                isConfirmed: true,
                                module.Module_Name,
                                module.Module_Description,
                                iOHelper.getAbsoluteUrl(module.Module_Image_URL, false),
                                string.Empty,
                                skillName,
                                moduleBatchRequest,
                                batchSessions,
                                sessionJoinDetails,
                                string.Empty,
                                null,
                                timeZoneKey,
                                organizerEmail,
                                dbPointer,
                                false,
                                null,
                                preReads,
                                "CANCEL"
                            ).FirstOrDefault();
                            if (!batchSessions.Any())
                            {
                                emailNotification = addBatchLevelInvites(emailNotification, timeZoneKey, moduleId, batchId, batchRecordDetail.batchStartDate, batchRecordDetail.batchEndDate, organizerEmail, dbPointer);
                            }
                            sessionCancelNotifications.Add(emailNotification);
                        }
                    });

                    instructorsOfBatch.ForEach(userDetail =>
                    {
                        if (userDetail.Email == currentAuthorEmail || string.IsNullOrEmpty(currentAuthorEmail))
                        {
                            organizerEmail = defaultOrganizerEmail;
                        }
                        else
                        {
                            organizerEmail = currentAuthorEmail;
                        }

                        var userInfo = new User
                        {
                            UserId = userDetail.User_Id,
                            Email = userDetail.Email,
                            LastName = userDetail.Last_Name,
                            FirstName = userDetail.First_Name
                        };

                        if (optimizeEmailsForOutlook && sessionRecordList.Any())
                        {
                            sessionRecordList.ForEach(batchSession =>
                            {
                                var emailNotification = getSessionRemoveEmailNotification(Db, dbPointer, skillName, module, userInfo, organizerEmail, moduleBatchRequest, batchSession, sessionJoinDetails, trainingMaterial);
                                if (!batchSessions.Any())
                                {
                                    emailNotification = addBatchLevelInvites(emailNotification, timeZoneKey, moduleId, batchId, batchRecordDetail.batchStartDate, batchRecordDetail.batchEndDate, organizerEmail, dbPointer);
                                }
                                sessionCancelNotificationsForInstructors.Add(emailNotification);
                            });
                        }
                        else
                        {
                            var emailNotification = getEmailNotificationsForLearner(
                                userInfo,
                                isConfirmed: true,
                                module.Module_Name,
                                module.Module_Description,
                                iOHelper.getAbsoluteUrl(module.Module_Image_URL, false),
                                string.Empty,
                                skillName,
                                moduleBatchRequest,
                                batchSessions,
                                sessionJoinDetails,
                                string.Empty,
                                null,
                                timeZoneKey,
                                organizerEmail,
                                dbPointer,
                                false,
                                null,
                                trainingMaterial,
                                "CANCEL"
                            ).FirstOrDefault();
                            if (!batchSessions.Any())
                            {
                                emailNotification = addBatchLevelInvites(emailNotification, timeZoneKey, moduleId, batchId, batchRecordDetail.batchStartDate, batchRecordDetail.batchEndDate, organizerEmail, dbPointer);
                            }
                            sessionCancelNotificationsForInstructors.Add(emailNotification);
                        }
                    });

                    if (sessionCancelNotifications.Any())
                    {
                        await sendClassroomNotifications(sessionCancelNotifications, (int)EmailTemplateTypes.CLASSROOM_MODULE_BATCH_UPDATED_NOTIFICATION, dbPointer);
                    }
                    if (sessionCancelNotificationsForInstructors.Any())
                    {
                        await sendClassroomNotifications(sessionCancelNotificationsForInstructors, (int)EmailTemplateTypes.CLASSROOM_MODULE_INSTRUCTOR_BATCH_UPDATE, dbPointer);
                    }
                }
            }
        }

        public static async Task sendClassroomNotifications(List<ClassroomEmailNotifications> emailNotifications, int emailType, string dbPointer)
        {
            try
            {
                var isSessionLevelInviteExists = emailNotifications.Any(a => a.invitations.Any(b => b.eventId.Replace(dbPointer, "").Contains("S") && b.method == "REQUEST"));
                if (isSessionLevelInviteExists)
                {
                    emailNotifications.ForEach(notification =>
                    {
                        var invitation = notification.invitations.FirstOrDefault();
                        if (invitation == null)
                        {
                            return;
                        }
                        var batchInviteRemoveInvite = new LearnerLiveSessionInvitationData
                        {
                            liveModuleName = notification.classroomModuleName,
                            attendee = notification.emailId,
                            eventId = invitation.eventId.Substring(0, invitation.eventId.LastIndexOf("S")),
                            location = invitation.location,
                            organizer = invitation.organizer,
                            method = "CANCEL",
                            description = String.Empty,
                            clientTimeZone = invitation.clientTimeZone
                        };
                        if (notification.batchStartDate != null)
                        {
                            batchInviteRemoveInvite.icalStartDateTime = notification.batchStartDate.Value;
                        }
                        if (notification.batchEndDate != null)
                        {
                            batchInviteRemoveInvite.icalEndDateTime = notification.batchEndDate.Value;
                        }
                        notification.invitations.Add(batchInviteRemoveInvite);
                    });
                }

                var userIds = emailNotifications.Select(a => a.userId).ToList();
                var userPreferredLanguages = DBUserEntityHelper.GetUserPreferredLanguageDetails(userIds, dbPointer);

                var groupedUserDetails = userPreferredLanguages
                                            .GroupBy(user => user.userPreferredLanguage ?? "en")
                                            .ToDictionary(group => group.Key, group => group.ToList());

                var userLevelEmailNotifications = new List<ClassroomEmailNotifications>();
                var toBeAnnouncedText = LocaleConstants.TO_BE_ANNOUNCED;
                var participantStatusPath = "courseManagementView.batchDetails.{0}Label";
                var displayTimeZone = "";
                using (var Db = new Skilltron_ClientConnection(dbPointer))
                {
                    try
                    {
                        displayTimeZone = DBEntityHelper.getClientDisplayTimeZoneKey(Db);
                    }catch(Exception ex)
                    {
                        LogHelper.logError($"Error on getting displaytimezone for client - {emailNotifications[0]?.moduleId} and batch -{emailNotifications[0]?.batchId}", ex, null, dbPointer);
                    }
                }

                foreach (var languageGroup in groupedUserDetails)
                {
                    var userLanguage = languageGroup.Key;
                    var userData = languageGroup.Value.ToList();

                    var localizeTextMaster = LocalizeTextHelper.GetLocalizedJsonDataAsync(userLanguage, dbPointer).Result;
                    var toBeAnnouncedLocaleText = localizeTextMaster.GetLocaleText("exploreView.moduleDetailedPopup.venueToBeAnnounced");
                    var notificationGroup = emailNotifications.Where(notification => userData.Any(u => u.userId == notification.userId)).ToList();

                    foreach (var notification in notificationGroup)
                    {
                        var userNotificationObject = JsonConvert.DeserializeObject<ClassroomEmailNotifications>(JsonConvert.SerializeObject(notification));
                        userNotificationObject.preferredLanguage = userLanguage;

                        if (!string.IsNullOrEmpty(userNotificationObject.status))
                        {
                            userNotificationObject.status = localizeTextMaster.GetLocaleText(string.Format(participantStatusPath, userNotificationObject.status.ToLower()));
                        }
                        if (!string.IsNullOrEmpty(userNotificationObject.fromStatus))
                        {
                            userNotificationObject.fromStatus = localizeTextMaster.GetLocaleText(string.Format(participantStatusPath, userNotificationObject.fromStatus.ToLower()));
                        }
                        if (!string.IsNullOrEmpty(userNotificationObject.toStatus))
                        {
                            userNotificationObject.toStatus = localizeTextMaster.GetLocaleText(string.Format(participantStatusPath, userNotificationObject.toStatus.ToLower()));
                        }

                        if (!string.IsNullOrEmpty(userNotificationObject.venue) && userNotificationObject.venue.ToLower() == toBeAnnouncedText)
                        {
                            userNotificationObject.venue = toBeAnnouncedLocaleText;
                        }

                        if (userNotificationObject.invitations != null)
                        {
                            userNotificationObject.invitations.ForEach(invite =>
                            {
                                if (!string.IsNullOrEmpty(invite.location) && invite.location == toBeAnnouncedText)
                                {
                                    invite.location = toBeAnnouncedLocaleText;
                                }
                            });
                        }

                        if (userNotificationObject.batchStartDate.HasValue)
                        {
                            userNotificationObject.startDateAndTime = DateFormatHelpers.FormatDateForEmailBodyBasedOnUserLanguage((DateTime)userNotificationObject.batchStartDate, userLanguage, true, true, userNotificationObject.clientTimeZone);
                        }
                        else if (!string.IsNullOrEmpty(userNotificationObject.startDateAndTime) && userNotificationObject.startDateAndTime.ToLower() == toBeAnnouncedText)
                        {
                            userNotificationObject.startDateAndTime = toBeAnnouncedLocaleText;
                        }

                        if (userNotificationObject.batchEndDate.HasValue)
                        {
                            userNotificationObject.endDateAndTime = DateFormatHelpers.FormatDateForEmailBodyBasedOnUserLanguage((DateTime)userNotificationObject.batchEndDate, userLanguage, true, true, userNotificationObject.clientTimeZone);
                        }

                        if (userNotificationObject.iltBatchsessions != null)
                        {
                            userNotificationObject.iltBatchsessions.ForEach(batchSession =>
                            {
                                DateTime sessionEndDateTime = DateTime.Parse(batchSession.sessionEndDate);
                                DateTime sessionStartDateTime = DateTime.Parse(batchSession.sessionStartDate);
                                batchSession.sessionEndDate = DateFormatHelpers.FormatDateForEmailBodyBasedOnUserLanguage(sessionEndDateTime, userLanguage, true, true);
                                batchSession.sessionStartDate = DateFormatHelpers.FormatDateForEmailBodyBasedOnUserLanguage(sessionStartDateTime, userLanguage, true, true);
                            });
                        }
                        userNotificationObject.clientTimeZone = DateFormatHelpers.GetTimeZoneString(userLanguage, string.IsNullOrEmpty(displayTimeZone) ? userNotificationObject.clientTimeZone : displayTimeZone) ;
                        userLevelEmailNotifications.Add(userNotificationObject);
                    }
                }

                if (userLevelEmailNotifications?.Any() == true && emailType == (int)EmailTemplateTypes.CLASSROOM_MODULE_PARTICIPANT_ADDED_NOTIFICATION
                    || emailType == (int)EmailTemplateTypes.CLASSROOM_MODULE_BATCH_UPDATED_NOTIFICATION
                    || emailType == (int)EmailTemplateTypes.CLASSROOM_MODULE_SELF_ENROLL_NOTIFICATION
                    || emailType == (int)EmailTemplateTypes.CLASSROOM_MODULE_PARTICIPANT_STATUS_CHANGED_NOTIFICATION)
                {
                    var moduleBatchsToCheck = userLevelEmailNotifications.GroupBy(x => new { x.moduleId, x.batchId }).Select(g => g.First()).Select(x => new { moduleId = x.moduleId, batchId = x.batchId }).ToList();
                    if (moduleBatchsToCheck.Any())
                    {
                        foreach (var moduleBatch in moduleBatchsToCheck)
                        {
                            bool isMulti = false;
                            //If the notification as More than one user then we are skipping the DB hit and assign as True
                            if (userLevelEmailNotifications.Count(x => x.moduleId == moduleBatch.moduleId && x.batchId == moduleBatch.batchId) > 1 && userLevelEmailNotifications.Select(x => x.userId).Distinct().Count() > 1)
                                isMulti = true;
                            else
                            {
                                isMulti = isBatchWithMultipleAudience(moduleBatch.moduleId, moduleBatch.batchId, dbPointer);
                            }
                            if (isMulti)
                            {
                                userLevelEmailNotifications.Where(x => x.moduleId == moduleBatch.moduleId && x.batchId == moduleBatch.batchId)
                                                 .ToList()
                                                 .ForEach(x => x.isMultiAttendee = true);
                            }
                        }
                    }
                }
                await DBEntityHelper.TriggerClassroomModuleEmailNotification(userLevelEmailNotifications, emailType, dbPointer);
                
            }
            catch (Exception ex)
            {
                LogHelper.logError($"Error on sending classroom natification for module - {emailNotifications[0]?.moduleId} and batch -{emailNotifications[0]?.batchId}", ex, null, dbPointer);
            }
        }

        /// <summary>
        /// Return true if there are more than 1 learner in the Batch
        /// </summary>
        /// <param name="moduleId"></param>
        /// <param name="batchId"></param>
        /// <param name="dbPointer"></param>
        /// <returns></returns>
        public static bool isBatchWithMultipleAudience(int moduleId, int batchId, string dbPointer)
        {
            var sqlFileHelper = UnityConfig.GetService<ISqlFileHelper>();
            return sqlFileHelper.ExecuteQuery(sqlFileHelper.GetSqlFile()(SQLFileConstants.IsBatchWithMultipleAudience), queries =>
            {
                return UnityConfig.GetService<IDapperHelper>().Query<bool>(queries, new { moduleId, batchId }, dbPointer);
            });
        }
        public static ClassroomEmailNotifications addNotificationInvites(ClassroomEmailNotifications notification, List<ILTBatchSession> iLTBatchSessions, List<ILTLiveSessionUserDetail> sessionJoinDetails, string timeZoneKey, int moduleId, int batchId, string organizerEmail, string dbPointer, bool isOutlookOptimizedInvite, string methodType = "REQUEST")
        {
            iLTBatchSessions.ForEach(batchSession =>
            {
                var userSessionJoinDetail = sessionJoinDetails.Where(a => a.sessionId == batchSession.moduleSessionRecordId && a.userId == notification.userId).FirstOrDefault();

                var description = notification.moduleDescription;
                if (userSessionJoinDetail != null && methodType == "REQUEST")
                {
                    if (!isOutlookOptimizedInvite)
                    {
                        description = $"{notification.moduleDescription}\n<a href={userSessionJoinDetail.joinUrl}>Join Link</a>";
                    }
                }

                var startTimeLocal =
TimeZoneInfo.ConvertTimeBySystemTimeZoneId(DateTime.SpecifyKind((DateTime)batchSession.sessionStartDate, DateTimeKind.Utc), timeZoneKey);
                var endTimeLocal = TimeZoneInfo.ConvertTimeBySystemTimeZoneId(DateTime.SpecifyKind((DateTime)batchSession.sessionEndDate, DateTimeKind.Utc), timeZoneKey);

                notification.invitations.Add(new LearnerLiveSessionInvitationData
                {
                    liveModuleName = $"{notification.batchName} - {batchSession.sessionName}",
                    attendee = notification.emailId,
                    eventId = $"{dbPointer}CL{moduleId}B{batchId}S{batchSession.moduleSessionRecordId}",
                    organizer = organizerEmail,
                    location = notification.venue,
                    description = description,
                    method = methodType,
                    icalStartDateTime = batchSession.sessionStartDate,
                    icalEndDateTime = batchSession.sessionEndDate,
                    calendarEndDate = endTimeLocal,
                    calendarStartDate = startTimeLocal,
                    sessionDate = startTimeLocal.ToString("MMMM dd, yyyy (dddd)"),
                    sessionStartTime = startTimeLocal.ToString("hh:mm tt"),
                    sessionEndTime = endTimeLocal.ToString("hh:mm tt"),
                    skillName = notification.skillName,
                    clientTimeZone = timeZoneKey
                });
                if (methodType == "REQUEST" && (notification.iltBatchsessions != null && notification.iltBatchsessions.Any()))
                {
                    var sesssionRecord = notification.iltBatchsessions.Where(a => a.sessionId == batchSession.moduleSessionRecordId).FirstOrDefault();
                    if (sesssionRecord != null)
                    {
                        sesssionRecord.sessionJoinLink = (userSessionJoinDetail != null && !string.IsNullOrEmpty(userSessionJoinDetail?.joinUrl)) ? $"<a href={userSessionJoinDetail.joinUrl}>Join Link</a>" : "-";
                    }
                }
            });
            return notification;
        }

        public static ClassroomEmailNotifications addBatchLevelInvites(ClassroomEmailNotifications notification, string timeZoneKey, int moduleId, int batchId, DateTime? batchStartDate, DateTime? batchEndDate, string organizerEmail, string dbPointer, string methodType = "REQUEST")
        {
            DateTime startTimeLocal = TimeZoneInfo.ConvertTimeBySystemTimeZoneId(DateTime.SpecifyKind((DateTime)batchStartDate, DateTimeKind.Utc), timeZoneKey);
            DateTime endTimeLocal = TimeZoneInfo.ConvertTimeBySystemTimeZoneId(DateTime.SpecifyKind((DateTime)batchEndDate, DateTimeKind.Utc), timeZoneKey);
            notification.invitations.Add(new LearnerLiveSessionInvitationData
            {
                liveModuleName = $"{notification.classroomModuleName} - {notification.batchName}",
                attendee = notification.emailId,
                eventId = $"{dbPointer}CL{moduleId}B{batchId}",
                organizer = organizerEmail,
                location = notification.venue,
                calendarEndDate = endTimeLocal,
                calendarStartDate = startTimeLocal,
                icalStartDateTime = (DateTime)batchStartDate,
                icalEndDateTime = (DateTime)batchEndDate,
                method = methodType,
                description = notification.moduleDescription,
                sessionDate = startTimeLocal.ToString("MMMM dd, yyyy (dddd)"),
                sessionStartTime = startTimeLocal.ToString("hh:mm tt"),
                sessionEndTime = endTimeLocal.ToString("hh:mm tt"),
                skillName = notification.skillName,
                clientTimeZone = timeZoneKey
            });
            return notification;
        }

        public static List<ClassroomEmailNotifications> getEmailNotificationsForLearner(User user, bool isConfirmed, string moduleName, string moduleDescription, string imageUrl, string moduleUrl, string skillName, ModuleBatchRequest moduleBatchRequest, List<ILTBatchSessionRecord> batchSessions, List<ILTLiveSessionUserDetail> sessionJoinDetails, string joinLink, List<string> attachmentStrings, string timeZoneKey, string organizerEmail, string dbPointer, bool optimizeEmailsForOutlook, List<LearnerPublishedModuleData> preReadModules = null, List<ActivityEntityDTO> preReadActivities = null, string inviteType = "REQUEST", string addedBy = "")
        {
            var emailNotifications = new List<ClassroomEmailNotifications>();
            var batchMeta = JsonConvert.DeserializeObject<ClassRoomMetaData>(moduleBatchRequest.batchMetaData);

            DateTime startTimeLocal =
                     TimeZoneInfo.ConvertTimeBySystemTimeZoneId(moduleBatchRequest.batchStartDate.HasValue ? DateTime.SpecifyKind((DateTime)moduleBatchRequest.batchStartDate, DateTimeKind.Utc) : DateTime.UtcNow, timeZoneKey);
            DateTime endTimeLocal = TimeZoneInfo.ConvertTimeBySystemTimeZoneId(moduleBatchRequest.batchEndDate.HasValue ? DateTime.SpecifyKind((DateTime)moduleBatchRequest.batchEndDate, DateTimeKind.Utc) : DateTime.UtcNow, timeZoneKey);

            ClassroomEmailNotifications classRoomEmailNotification = new ClassroomEmailNotifications
            {
                userId = user.UserId,
                emailId = user.Email,
                classroomModuleName = moduleName,
                skillName = skillName,
                status = isConfirmed ? LocaleConstants.CONFIRMED : LocaleConstants.WAITLISTED,
                fromStatus = isConfirmed ? LocaleConstants.WAITLISTED : LocaleConstants.CONFIRMED,
                toStatus = isConfirmed ? LocaleConstants.CONFIRMED : LocaleConstants.WAITLISTED,
                learnerLastName = user.LastName,
                venue = string.IsNullOrEmpty(batchMeta.venue) ? LocaleConstants.TO_BE_ANNOUNCED : batchMeta.venue,
                locationName = batchMeta.location.locationName,
                lat = batchMeta.location.lat,
                lng = batchMeta.location.lng,
                moduleDescription = moduleDescription,
                startDateAndTime = (!moduleBatchRequest.batchStartDate.HasValue) ? LocaleConstants.TO_BE_ANNOUNCED : startTimeLocal.ToString("dd MMM,yyyy hh:mm tt"),
                endDateAndTime = (!moduleBatchRequest.batchStartDate.HasValue) ? "" : endTimeLocal.ToString("dd MMM,yyyy hh:mm tt"),
                batchStartDate = moduleBatchRequest.batchStartDate,
                batchEndDate = moduleBatchRequest.batchEndDate,
                learnerFirstName = user.FirstName,
                skillImageUrl = imageUrl,
                joinLink = joinLink,
                moduleUrl = moduleUrl,
                iltBatchsessions = batchSessions,
                clientTimeZone = timeZoneKey,
                batchName = moduleBatchRequest.batchName,
                addedBy = addedBy,
                moduleId = moduleBatchRequest.moduleId,
                batchId = moduleBatchRequest.batchId
            };
            if (preReadModules != null && preReadModules.Any())
            {
                classRoomEmailNotification.preReadModules = preReadModules;
            }
            if (isConfirmed)
            {
                if (preReadActivities != null && preReadActivities.Any())
                {
                    classRoomEmailNotification.activities = preReadActivities;
                }
                classRoomEmailNotification.attachments = attachmentStrings;

                if (moduleBatchRequest.iltBatchSessions.Any())
                {
                    classRoomEmailNotification = addNotificationInvites(classRoomEmailNotification, moduleBatchRequest.iltBatchSessions, sessionJoinDetails, timeZoneKey, moduleBatchRequest.moduleId, moduleBatchRequest.batchId, organizerEmail, dbPointer, optimizeEmailsForOutlook, inviteType);
                }
                else if (moduleBatchRequest.batchStartDate.HasValue)
                {
                    classRoomEmailNotification = addBatchLevelInvites(classRoomEmailNotification, timeZoneKey, moduleBatchRequest.moduleId, moduleBatchRequest.batchId, moduleBatchRequest.batchStartDate, moduleBatchRequest.batchEndDate, organizerEmail, dbPointer, inviteType);
                }
            }
            emailNotifications.Add(classRoomEmailNotification);
            return emailNotifications;
        }

        public static void prepareRescheduleNotifications(int moduleId, int skillId, List<ClassroomEmailNotifications> notifications, string dbPointer, string accessTokenString)
        {
            TaskWithContext.Run(async () =>
            {
                using (var clientDb = new Skilltron_ClientConnection(dbPointer))
                {
                    foreach (var notification in notifications)
                    {
                        var learnerInvitedEventData = new ClassroomLearnerBatchDetailChanged
                        {
                            moduleId = moduleId,
                            moduleName = notification.classroomModuleName,
                            skillId = skillId,
                            status = notification.status
                        };
                        var userIds = notifications.Select(a => a.userId).ToList();

                        await NotificationService.RemoveNotification(dbPointer, notification.userId, moduleId, (int)NotificationEventTypes.CLASSROOM_LEARNER_BATCH_DETAIL_CHANGED, accessTokenString);
                        learnerInvitedEventData.PrepareAndInsertNotifications<ClassroomLearnerBatchDetailChanged>(new List<int> { notification.userId }, moduleId, dbPointer, accessTokenString);
                    }
                    clientDb.SaveChanges();
                }
            });
        }

        public static void createNewAudienceRecord(Skilltron_ClientConnection clientDb, Modules module, ModuleBatchRequest moduleBatchRequest,
        List<ClassRoomAudienceDetail> classRoomAudiences)
        {

            bool isBackDatedBatch = moduleBatchRequest.isBackDatedBatch();
            var participationLog = new ClassRoomParticipationLog { batchId = moduleBatchRequest.batchId, attendance = (int)Attendance.UNMARKED };
            var newMeta = JsonConvert.DeserializeObject<ClassroomAudienceMeta>(classRoomAudiences.Select(a => a.metaInfo).FirstOrDefault());
            var batchMeta = (!string.IsNullOrEmpty(moduleBatchRequest.batchMetaData)) ? JsonConvert.DeserializeObject<ClassRoomMetaData>(moduleBatchRequest.batchMetaData) : new ClassRoomMetaData();
            var publishedDate = isBackDatedBatch ? moduleBatchRequest.batchStartDate : DateTime.UtcNow;
            var dueDate = module.Module_Due_Date ?? DateTime.UtcNow;
            var moduleid = module.Module_ID;
            var UserIds = classRoomAudiences.Select(a => a.participantId).ToList();

            var sqlFileHelper = UnityConfig.GetService<ISqlFileHelper>();
            sqlFileHelper.ExecuteQuery(sqlFileHelper.GetSqlFile()(SQLFileConstants.CreateNewAudience), queries =>
            {
                return UnityConfig.GetService<IDapperHelper>().Execute(queries, new
                {
                    moduleId = moduleid,
                    userIds = JsonConvert.SerializeObject(UserIds),
                    metaData = JsonConvert.SerializeObject(newMeta),
                    time = DateTime.UtcNow,
                    publishedDate = publishedDate,
                    dueDate = dueDate,
                    IsReplyAccessible = 1,
                    enrollment = (int)ModuleEnrollmentTypes.PUSH_ENROLLMENT,
                    participantlog = JsonConvert.SerializeObject(participationLog)

                }, clientDb.DbPointer);
            });
            if (int.Parse(batchMeta.capacity) > 0)
            {
                var confirmedLearnersCount = DBEntityHelper.GetILTParticipantCountByStatus(moduleBatchRequest.batchId, moduleid, (int)AudienceEnrollmentMode.CONFIRMED, clientDb.DbPointer);
                LogHelper.logInfo($"The learner - {UserIds} has been added as a {newMeta.participantMode} participant in the batch - {moduleBatchRequest.batchId} while the capacity is - {batchMeta.capacity}  and ConfirmedUsers count is - {confirmedLearnersCount} and dbPointer = {clientDb.DbPointer}", new { userId = UserIds }, clientDb.DbPointer);
            }
        }

        public static async Task<List<int>> pushModulesToLearner(ModulePublishToLearners request)
        {
            using (var Db = new Skilltron_ClientConnection(request.dbPointer))

            {
                var assignedUserIds = new List<int>();
                var sqlFileHelper = UnityConfig.GetService<ISqlFileHelper>();
                var moduleToAssign = sqlFileHelper.ExecuteQuery(sqlFileHelper.GetSqlFile()(SQLFileConstants.GetModuleInfo), queries =>
                {
                    return UnityConfig.GetService<IDapperHelper>().Query<SkillModuleInfoDto>(queries, new { request.moduleId }, Db.DbPointer);
                });
                if(moduleToAssign == null)
                {
                    return new List<int>();
                }

                var userIdsToAssign = sqlFileHelper.ExecuteQuery(sqlFileHelper.GetSqlFile()(SQLFileConstants.GetUserIdsToAssignModule), queries =>
                {
                    return UnityConfig.GetService<IDapperHelper>().QueryList<int>(queries, new { userIds = string.Join(",", request.userIds), request.moduleId, assignUserToSkillIfNotMapped = request.assignUserToSkillIfNotMapped ? 1 : 0 }, Db.DbPointer);
                });

                if (moduleToAssign.moduleType != (int)ModuleTypes.CLASSROOM || (!DBEntityHelper.isMultiBatchSupportAvailable(Db) && (moduleToAssign.moduleType == (int)ModuleTypes.CLASSROOM)))
                    request.userIds = userIdsToAssign;

                var moduleMeta = (!string.IsNullOrEmpty(moduleToAssign.metaInformation)) ? JsonConvert.DeserializeObject<ClassRoomMetaData>(moduleToAssign.metaInformation) : new ClassRoomMetaData();
                bool isNonLiveModuleUnPublished = moduleToAssign.moduleType != (int)ModuleTypes.LIVE && (moduleToAssign.state == (int)ModuleStates.DRAFT || moduleToAssign.state == (int)ModuleStates.REOPENED);
                if (request.userIds.Count == 0 || isNonLiveModuleUnPublished || (!request.isJourneyMode && moduleMeta.isFixedDueDate && (moduleToAssign.moduleDueDate < DateTime.UtcNow)) /*Checking fixed due date*/)
                {
                    return assignedUserIds;
                }
                // Commenting this,since this routine should check Udf restrictions for all the modules to be assigned
                //if (DBModuleEntityHelper.isRestrictedPushModule(moduleToAssign.module.Module_Metadata))
                //{
                var modulesInfo = new List<ModuleSearchingResult> {
                    new ModuleSearchingResult {
                        moduleId = moduleToAssign.moduleId,
                        discoverabilityData = new DiscoverabilitySettings
                        {
                            moduleId =  moduleToAssign.moduleId,
                            competencyLevel =  moduleToAssign.targetCompetencyLevel,
                            isSelfEnrollmentAllowed =  moduleToAssign.allowSelfEnrollment,
                            searchKeyWords = moduleToAssign.searchKeywords
                        }
                       }
                    };
                var moduleApplicabilityRestrictions = DBEntityHelper.getModulesRestrictions(Db, modulesInfo);
                var usersUdfValues = new List<User_Meta_Data>();
                if (moduleApplicabilityRestrictions.Count > 0 && !request.isJourneyMode)
                {
                    usersUdfValues = DBEntityHelper.getUsersUdfs(Db, request.userIds);

                    var moduleDiscovarability = moduleApplicabilityRestrictions.Where(mar => mar.moduleId == request.moduleId).FirstOrDefault();
                    var learnerIdsApplicable = new List<int>();
                    if (moduleDiscovarability != null)
                    {
                        foreach (var learnerId in request.userIds)
                        {
                            var userUdf = usersUdfValues.Where(uu => uu.User_Id == learnerId).ToList();
                            if (DBEntityHelper.checkUserCanBeAssignedToThisModule(moduleDiscovarability, userUdf))
                            {
                                learnerIdsApplicable.Add(learnerId);
                            }
                        }
                        if (learnerIdsApplicable.Count == 0)
                        {
                            return assignedUserIds;
                        }
                        request.userIds = learnerIdsApplicable;
                    }
                }
                // }
                string accessTokenString = "";
                AccessToken accessToken = new AccessToken
                {
                    generatedOn = DateTime.UtcNow,
                    referrer = HttpContext.Current.Request.Headers["Referer"],
                    expiry = 5,
                    dbPointer = request.dbPointer,
                    userId = request.userIds[0],
                    region = ConfigurationManager.AppSettings["DeploymentRegion"],
                    isSystemLogin = true
                };
                accessTokenString = CryptoHelper.Encrypt(accessToken);
                if (moduleToAssign.moduleType == (int)ModuleTypes.SELFPACED)
                {
                    DateTime publishedOn = moduleToAssign.publishDate.Value;
                    DateTime moduleDueDate = moduleMeta.isFixedDueDate == true && moduleToAssign.moduleDueDate != null ? moduleToAssign.moduleDueDate.Value : DateTime.UtcNow;
                    // All learners should get the same number of days due
                    DateTime dueDateToAssign = DBModuleEntityHelper.getDueDateForLearner(moduleToAssign.moduleCompletionDays, moduleDueDate, publishedOn, moduleMeta.isFixedDueDate);

                    await DBEntityHelper.addUsersToSelfpacedModule(request.dbPointer, new ModulePublishRequest
                    {
                        moduleId = request.moduleId,
                        moduleDueDate = dueDateToAssign,
                        selectedLearnerIds = request.userIds,
                        moduleEnrollmentType = (int)request.enrollmentType,
                    }, accessTokenString, request.sendEmail, true, true);
                }
                else if (moduleToAssign.moduleType == (int)ModuleTypes.MOOC )
                {
                    DBEntityHelper.checkAndMapUsersToSkill(Db, request.dbPointer, request.userIds, moduleToAssign.skillId, accessTokenString);
                    await AssignMoocModuleToUsers(request.dbPointer, moduleToAssign.skillId, request.moduleId, request.userIds, accessTokenString, (int)request.enrollmentType, request.isJourneyMode);
                }
                else if (moduleToAssign.moduleType == (int)ModuleTypes.CLASSROOM)
                {
                    DBEntityHelper.checkAndMapUsersToSkill(Db, request.dbPointer, request.userIds, moduleToAssign.skillId, accessTokenString);
                    foreach (var userId in request.userIds)
                    {
                        var response = await DBEntityHelper.enrolltoClassroomModule(Db, moduleToAssign.moduleId, request.batchId, userId, (int)request.enrollmentType, null, request.dbPointer, accessTokenString);
                        if ((bool)response.status)
                        {
                            var learnerInvitedEventData = new ClassroomInvitedata
                            {
                                moduleId = moduleToAssign.moduleId,
                                moduleName = moduleToAssign.name,
                                skillId = moduleToAssign.skillId,
                                status = ((int)response.messageCode == 6 || (int)response.messageCode == 7) ? "Confirmed" : "Waitlisted"
                            };

                            await NotificationService.RemoveNotification(request.dbPointer, userId, learnerInvitedEventData.moduleId, (int)NotificationEventTypes.CLASSROOM_INVITED, accessTokenString);
                            learnerInvitedEventData.PrepareAndInsertNotifications<ClassroomInvitedata>(new List<int> { userId }, learnerInvitedEventData.moduleId, request.dbPointer, accessTokenString);
                        }
                    }
                    checkAndAddLearnersToPreReadModules(request.dbPointer, accessTokenString, request.moduleId, request.userIds);
                }
                else if (moduleToAssign.moduleType == (int)ModuleTypes.LIVE)
                {
                    DBEntityHelper.checkAndMapUsersToSkill(Db, request.dbPointer, request.userIds, moduleToAssign.skillId, accessTokenString);
                    request.userIds.ForEach((userId) =>
                    {
                        assignLiveClass(request.dbPointer, request.moduleId, userId, (int)request.enrollmentType, request.logoIdentifier, accessTokenString, request.isJourneyMode);
                    });
                }

                await DBEntityHelper.updateModuleChangesToJourneyByUsers(request.moduleId, request.dbPointer, request.userIds);
                assignedUserIds = request.userIds;
                return assignedUserIds;
            }
        }

        public static List<ModuleBatches> getModuleBatchesForUserByPermission(Skilltron_ClientConnection Db, List<int> moduleIds, int trainerUserId, int offset = 0, int fetchCount = 0)
        {
            var skillPermissions = (from permission in Db.User_Roles
                                    join skillUser in Db.Skill_Users_Mapping on permission.User_Role_Name equals skillUser.Skill_User_Role_Name
                                    join module in Db.Modules on skillUser.Skill_ID equals module.Skill_ID
                                    where moduleIds.Contains(module.Module_ID) &&
                                    skillUser.User_Id == trainerUserId &&
                                    skillUser.User_Context_Id == (int)UserContexts.SKILLMASTER
                                    select permission.User_Role_Permission_Id).Distinct().ToList();

            var isOnlyInstructor = skillPermissions.Contains((int)SkillLevelPermissionTypes.DELIVER_CLASSROOM_MODULES) &&
                !skillPermissions.Contains((int)SkillLevelPermissionTypes.ADD_CLASSROOM_MODULES) &&
                !skillPermissions.Contains((int)SkillLevelPermissionTypes.VIEW_CLASSROOM_MODULES) &&
                !skillPermissions.Contains((int)SkillLevelPermissionTypes.ADD_CLASSROOM_BATCHES);

            var isBatchCreator = skillPermissions.Contains((int)SkillLevelPermissionTypes.ADD_CLASSROOM_BATCHES) &&
                !skillPermissions.Contains((int)SkillLevelPermissionTypes.ADD_CLASSROOM_MODULES) &&
                !skillPermissions.Contains((int)SkillLevelPermissionTypes.VIEW_CLASSROOM_MODULES);

            var moduleBatches = new List<ModuleBatches>();

            var sqlFileHelper = UnityConfig.GetService<ISqlFileHelper>();
            if (isBatchCreator)
            {
                moduleBatches = sqlFileHelper.ExecuteQuery(sqlFileHelper.GetSqlFile()(SQLFileConstants.GetModuleBatchesForBatchCreator), queries =>
                {
                    return UnityConfig.GetService<IDapperHelper>().QueryList<ModuleBatches>(queries, new { trainerId = trainerUserId, module = JsonConvert.SerializeObject(moduleIds), fetchCount = fetchCount, skipCount = offset }, Db.DbPointer);
                });
            }

            else if (isOnlyInstructor)
            {
                moduleBatches = sqlFileHelper.ExecuteQuery(sqlFileHelper.GetSqlFile()(SQLFileConstants.GetModuleBatchesForInstructor), queries =>
                {
                    return UnityConfig.GetService<IDapperHelper>().QueryList<ModuleBatches>(queries, new { trainerId = trainerUserId, module = JsonConvert.SerializeObject(moduleIds), fetchCount = fetchCount, skipCount = offset }, Db.DbPointer);
                });
            }
            else
            {
                moduleBatches = sqlFileHelper.ExecuteQuery(sqlFileHelper.GetSqlFile()(SQLFileConstants.GetModuleBatches), queries =>
                {
                    return UnityConfig.GetService<IDapperHelper>().QueryList<ModuleBatches>(queries, new { trainerId = trainerUserId, module = JsonConvert.SerializeObject(moduleIds), fetchCount = fetchCount, skipCount = offset }, Db.DbPointer);
                });
            }
            return moduleBatches;
        }


        public static void sendEvaluatorInvites(string dbPointer, List<int> newEvaluators, string trainerModuleUrl, string assignmentName, SkillModule moduleInfo, List<ActivityEntityDTO> activityEntities, bool isSpecificPeople)
        {
            using (var clientDb = new Skilltron_ClientConnection(dbPointer))
            {
                string emptyEmailCheck = "";
                var evaluatorNames = (from user in clientDb.Users
                                      where newEvaluators.Contains(user.User_Id)
                                      && user.Email != null
                                      && user.Email != emptyEmailCheck

                                      select new
                                      {
                                          trainerName = user.Display_Name,
                                          trainerEmail = user.Email,
                                          trainerContext = user.User_Contexts
                                      }).ToList();
                if (evaluatorNames.Any())
                {
                    var emailTypePref = DBEntityHelper.getEmailTypePreference((int)EmailTemplateTypes.ASSIGNMENT_GRADING_INVITE, clientDb);
                    if ((bool)emailTypePref.IsEnabled)
                    {
                        var ioHelper = AppHelpers.getIoHelper();

                        var orgInfo = (from dbOrgInfo in clientDb.Organization_Information
                                       select new
                                       {
                                           dbOrgInfo.Email_Title,
                                           dbOrgInfo.Email_From_Address,
                                           dbOrgInfo.Client_Url,
                                           dbOrgInfo.Terminology_Information
                                       }).First();


                        TerminologyMaster terminologyMaster = new TerminologyMaster { terminologyJSON = orgInfo.Terminology_Information };
                        terminologyMaster.init();
                        // TODO: Send Email and notification to newEvaluators

                        var versionInfo = DBEntityHelper.getModuleVersionInfoForEmail(dbPointer, moduleInfo.versionNumber, moduleInfo.metaInformation);
                        var dynamicLinkHelper = AppHelpers.GetDynamicLinkHelper();
                        var gradingInviteEmailObject = new AssignmentGradingInviteData
                        {
                            assignmentName = assignmentName,
                            courseTypeName = DBEntityHelper.getModuleTypeText(terminologyMaster, moduleInfo.moduleType),
                            activities = activityEntities,
                            moduleDescription = moduleInfo.description,
                            skillImageUrl = ioHelper.getAbsoluteUrl(moduleInfo.imageUrl, false),
                            moduleUrl = dynamicLinkHelper.GetDeviceNeutralUrl(trainerModuleUrl, orgInfo.Client_Url, dbPointer),
                            selfpacedModuleName = $"{moduleInfo.name}{versionInfo}"
                        };
                        EmailHelper emailHelper = new EmailHelper(emailTypePref, orgInfo.Email_Title, orgInfo.Email_From_Address);

                        evaluatorNames.ForEach(evaluator =>
                        {
                            if (!evaluator.trainerContext.Contains(Convert.ToString((int)UserContexts.SKILLMASTER)) || !isSpecificPeople)
                            {
                                gradingInviteEmailObject.moduleUrl = dynamicLinkHelper.GetDeviceNeutralUrl("/l/landingpage", orgInfo.Client_Url, dbPointer);
                            }
                            gradingInviteEmailObject.trainerName = evaluator.trainerName;
                            emailHelper.sendEmail(new List<EmailRecipients>() { new EmailRecipients()
                                            {
                                                emailAddress = evaluator.trainerEmail,
                                                displayName = evaluator.trainerName
                                            }}, gradingInviteEmailObject, dbPointer);
                        });
                    }
                }
            }
        }

        public static async Task<bool> publishSelfpacedModule(ModulePublishRequest request, string dbPointer, string accessTokenString, bool isScheduledPublish = false)
        {
            using (var Db = new Skilltron_ClientConnection(dbPointer))
            {
                if (DBEntityHelper.isMultiLanguageContentEnabled(Db))
                {
                    await checkInvalidActivitiesAndDelete(dbPointer, request.moduleId, accessTokenString);
                    DBModuleEntityHelper.updateSelfPacedModuleEstimatedDuration(dbPointer, request.moduleId);
                }
                var moduleDetails = (from module in Db.Modules
                                     join program in Db.Programs on module.Skills.Program_Id equals program.Program_Id
                                     where module.Module_ID == request.moduleId
                                     select new
                                     {
                                         module,
                                         skill = module.Skills,
                                         programName = program.Program_Name
                                     }).FirstOrDefault();
                var ioHelper = AppHelpers.getIoHelper();
                if (moduleDetails == null)
                {
                    throw new Exception("Invalid Module Id : " + request.moduleId);
                }

                var moduleMeta = !string.IsNullOrEmpty(moduleDetails.module.Module_Metadata) ? JsonConvert.DeserializeObject<ClassRoomMetaData>(moduleDetails.module.Module_Metadata) : new ClassRoomMetaData();

                //If the new module version is published , remove the azure index for the latest module version
                int parentModuleId = moduleDetails.module.Parent_Module_Id ?? 0;
                int previousVersionModuleId = 0;
                if (parentModuleId > 0 && parentModuleId != moduleDetails.module.Module_ID && moduleMeta.versionSetting.isVersionEnabled)
                {
                    int maxVersionOfModule = moduleDetails.module.Version_Number ?? 1;
                    if (maxVersionOfModule > 1)
                    {
                        previousVersionModuleId = await GetModuleVersionIdAsync(parentModuleId, maxVersionOfModule - 1, dbPointer);
                        UnityConfig.GetConfiguredContainer().Resolve<IModuleEvents>("azureIndexerActions").onBeforeModuleDelete(dbPointer, previousVersionModuleId);
                        await SearchHelper.DeleteModuleFromIndexAsync(previousVersionModuleId, dbPointer, accessTokenString);

                        //updating module enrollment settings of previous versions only on publishing new version
                        await DBEntityHelper.updateModuleEnrollmentSetting(Db, moduleDetails.module.Module_ID, parentModuleId);
                    }
                }

                // Setting Published details on the Module
                DateTime publishedDate = request.publishDate == null ? DateTime.UtcNow :
                    Convert.ToDateTime(request.publishDate).ToUniversalTime();
                var moduleCompletionDate = moduleDetails.module.Module_Completion_Days > 0 ? moduleDetails.module.Module_Completion_Days : 5;
                var moduleDueDate = request.moduleDueDate == null ? DateTime.UtcNow.AddDays(moduleCompletionDate) : Convert.ToDateTime(request.moduleDueDate).ToUniversalTime();
                if (!string.IsNullOrEmpty(moduleMeta.scheduleJobId))
                {
                    // We cannot update a specific field of a job. So, taking the job detail and updating the entire
                    var jobDetail = AppHelpers.getScheduledJob(dbPointer, moduleMeta.scheduleJobId);
                    if (jobDetail != null)
                    {
                        // Deleting Job is not implemented yet, so making inactive for now.
                        jobDetail.IsActive = false;
                        AppHelpers.CreateOrUpdateScheduledJob(jobDetail);
                    }
                }
                moduleMeta.isOptedPublishLater = isScheduledPublish;
                moduleMeta.scheduleJobId = string.Empty;
                moduleDetails.module.Module_Metadata = JsonConvert.SerializeObject(moduleMeta);
                //  moduleDetails.module.Module_Completion_Days = 0; // This column will be phased out\
                moduleDetails.module.Module_State = (int)ModuleStates.PUBLISHED;
                moduleDetails.module.Module_Publish_Date = publishedDate;
                moduleDetails.module.Updated_On = publishedDate;
                moduleDetails.module.Module_Due_Date = moduleDueDate;
                moduleDetails.module.Latest_Version_Id = moduleDetails.module.Module_ID;

                Db.SaveChanges();

                // Update these learners as audience under this Module
                LiveModuleLearners learners = new LiveModuleLearners
                {
                    moduleId = request.moduleId,
                    skillId = moduleDetails.module.Skill_ID,
                    learnerIds = new List<int>(),
                    moduleEnrollmentType = request.moduleEnrollmentType,
                    dbPointer = dbPointer
                };
                if (request.toAllLearnersUnderSkill)
                {
                    var allSkillUserIds = (from skillUser in Db.Skill_Users_Mapping
                                           where skillUser.Skill_ID == moduleDetails.module.Skill_ID &&
                                               skillUser.User_Context_Id == (int)UserContexts.LEARNER &&
                                               skillUser.Users.User_Status != (int)UserStatus.INACTIVE
                                               && skillUser.Users.User_Status != (int)UserStatus.GUEST
                                           select skillUser.User_Id).ToList();

                    if (DBModuleEntityHelper.isRestrictedPushModule(moduleDetails.module.Module_Metadata))
                    {
                        var moduleApplicabilityRestrictions = DBEntityHelper.getModulesRestrictions(Db, new List<ModuleSearchingResult> { new ModuleSearchingResult { moduleId = moduleDetails.module.Module_ID } });
                        var usersUdfValues = new List<User_Meta_Data>();
                        if (moduleApplicabilityRestrictions.Any())
                        {
                            usersUdfValues = DBEntityHelper.getUsersUdfs(Db, allSkillUserIds);
                            var moduleDiscovarability = moduleApplicabilityRestrictions.Where(mar => mar.moduleId == request.moduleId).FirstOrDefault();
                            foreach (var learnerId in allSkillUserIds)
                            {
                                var userUdf = usersUdfValues.Where(uu => uu.User_Id == learnerId).ToList();
                                if (DBEntityHelper.checkUserCanBeAssignedToThisModule(moduleDiscovarability, userUdf) && !learners.learnerIds.Contains(learnerId))
                                {
                                    learners.learnerIds.Add(learnerId);
                                }
                            }
                        }
                        else
                        {
                            learners.learnerIds.AddRange(allSkillUserIds);
                        }
                    }
                    else
                    {
                        learners.learnerIds.AddRange(allSkillUserIds);
                    }
                }

                var additionalLearnersToAdd = new List<int>();

                if (request.selectedLearnerIds.Any())
                {
                    additionalLearnersToAdd.AddRange(request.selectedLearnerIds);
                    learners.learnerIds.AddRange(request.selectedLearnerIds.Except(learners.learnerIds));
                }
                if (request.additionalLearnerIds.Any())
                {
                    additionalLearnersToAdd.AddRange(request.additionalLearnerIds);
                    learners.learnerIds.AddRange(request.additionalLearnerIds.Except(learners.learnerIds));
                }

                if (additionalLearnersToAdd.Any())
                {
                    var userRoleName = (from userRoles in Db.User_Roles
                                        where userRoles.User_Role_Context_Id == (int)UserContexts.LEARNER
                                        select userRoles.User_Role_Name).Distinct().FirstOrDefault();

                    var learnerRequest = new AddLearnerRequest
                    {
                        learnerIds = additionalLearnersToAdd,
                        skillId = moduleDetails.module.Skill_ID,
                        userContext = (int)UserContexts.LEARNER,
                        userRoleName = userRoleName,
                        moduleIdsToExclude = new List<int> { request.moduleId },
                        isSkillDrivenEnrolment = request.isSkillDrivenEnrolment,
                        competencyLevel = 0
                    };

                    DBEntityHelper.mapUserstoSkill(learnerRequest, Db, dbPointer, false, accessTokenString, true);
                }

                // Check and remove module author from learners.learnerIds
                if (learners.learnerIds.Contains(moduleDetails.module.Module_Author))
                {
                    learners.learnerIds.Remove(moduleDetails.module.Module_Author);
                }

                // Check and remove any assignment evaluators
                var assignmentEvaluatorsInModule = DBEntityHelper.getAssignmentEvaluatorsInModule(dbPointer, request.moduleId);
                if (assignmentEvaluatorsInModule.Any())
                {
                    learners.learnerIds = learners.learnerIds.Except(assignmentEvaluatorsInModule).ToList();
                }

                var learnersToInvite = DBEntityHelper.publishToLearners(Db, learners, publishedDate, moduleDueDate);

                Db.SaveChanges();
                //Audit log for module enrollment
                var userId = CryptoHelper.Decrpt<AccessToken>(accessTokenString).userId;
                var userInfo = DBEntityHelper.getUserInfo(userId, Db, dbPointer);
                var userName = userInfo.FirstName + (!string.IsNullOrWhiteSpace(userInfo.LastName) ? $" {userInfo.LastName}" : "");
                var auditlogEvent = AuditLogEvents.MODULEENROLLMENT;
                var terminology = DBEntityHelper.getTerminologyStrings(dbPointer);
                var uniqueIdentifier = Guid.NewGuid();
                var auditRequest = new
                {
                    auditEvent = auditlogEvent.ToString(),
                    auditLogInfo = new
                    {
                        moduleId = request.moduleId,
                        actionDetail = $"{learners.learnerIds.Count} {(learners.learnerIds.Count > 1 ? "users" : "user")} enrolled to {terminology.module} - {moduleDetails.module.Module_Name}",
                        moduleName = Regex.Replace(moduleDetails.module.Module_Name.ToLower(), @"\s", "")
                    },
                    performedBy = userId,
                    performedByName = userName,
                    performedOn = DateTime.UtcNow,
                    dbPointer,
                    uniqueIdentifier
                };
                AppHelpers.pushtoAuditLogAsync(auditRequest, dbPointer);
                List<List<int>> learnerIdChunks = AppHelpers.ListPartitionToChunks<int>(learners.learnerIds, 1000);
                foreach (var learnerIdsToLog in learnerIdChunks)
                {
                    var auditDetailedRequest = new
                    {
                        auditEvent = auditlogEvent.ToString() + "_DETAILED",
                        auditLogInfo = new
                        {
                            userId = learnerIdsToLog
                        },
                        dbPointer,
                        uniqueIdentifier
                    };
                    AppHelpers.pushtoAuditLogAsync(auditDetailedRequest, dbPointer);
                }
                await DBEntityHelper.OnSelfpacedModulePublishAddMessageAsync(request.moduleId, moduleMeta.moduleCourseType, moduleDetails.module.Module_Author, dbPointer);

                var imageUrl = (!string.IsNullOrEmpty(moduleDetails.module.Module_Image_URL)) ? ioHelper.getAbsoluteUrl(moduleDetails.module.Module_Image_URL, false) : ioHelper.getAbsoluteUrl(moduleDetails.skill.Skill_Image_URL, false);

                var moduleInfo = moduleDetails.module;
                var moduleSkillInfo = moduleDetails.skill;
                // Send Published notification to the learners
                 await DBEntityHelper.TriggerSelfpaceModuleEmailNotification(dbPointer, learnersToInvite.newUsers, new SkillModule
                {
                    name = moduleInfo.Module_Name,
                    publishDate = publishedDate,
                    moduleId = request.moduleId,
                    skillId = moduleInfo.Skill_ID,
                    moduleType = moduleInfo.Module_Type,
                    description = moduleInfo.Module_Description,
                    moduleDueDate = request.moduleDueDate,
                    versionNumber = moduleInfo.Version_Number ?? 1,
                    metaInformation = moduleInfo.Module_Metadata
                }, moduleSkillInfo.Skill_Name, imageUrl, (int)EmailTemplateTypes.LEARNER_MODULE_PUBLISHED_INTIMATION, request.moduleEnrollmentType, userId);

                try {
                    if (moduleDetails.module.Module_Type == (int)ModuleTypes.SELFPACED)
                    {
                        if (moduleMeta.versionSetting.isVersionEnabled && previousVersionModuleId > 0)
                        {
                            DBEntityHelper.updateLatestRemedialModuleId(Db, previousVersionModuleId, moduleDetails.module.Module_ID);
                        }
                        var platformEmailNotificationChunk = Convert.ToInt32(CustomConfigurationProvider.AppSettings("platformNotificationChunkCount") ?? "50");
                        List<List<int>> newUserChunks = AppHelpers.ListPartitionToChunks(learnersToInvite.newUsers, platformEmailNotificationChunk);
                        foreach(var newUserChunk in newUserChunks){
                            await DBEntityHelper.sendPublishedModuleSmsAndWhatsAppNotification(Db, dbPointer, newUserChunk.ToArray(), new SkillModule
                            {
                                name = moduleInfo.Module_Name,
                                publishDate = publishedDate,
                                moduleId = request.moduleId,
                                skillId = moduleInfo.Skill_ID,
                                moduleType = moduleInfo.Module_Type,
                                description = moduleInfo.Module_Description,
                                moduleDueDate = request.moduleDueDate
                            }, accessTokenString);
                        }


                        // version-info for selfpaced module published email and notification.
                        var versionInfo = DBEntityHelper.getModuleVersionInfoForEmail(dbPointer, moduleDetails.module.Version_Number, moduleDetails.module.Module_Metadata);
                        var eventData = new SelfpacedPublishedEventData()
                        {
                            moduleName = $"{moduleDetails.module.Module_Name}{versionInfo}",
                            skillName = moduleDetails.skill.Skill_Name,
                            skillImageUrl = imageUrl,
                            programId = moduleDetails.skill.Program_Id
                        };
                        List<List<int>> insertUserChunks = AppHelpers.ListPartitionToChunks(learners.learnerIds, platformEmailNotificationChunk);
                        foreach(var insertUserChunk in insertUserChunks)
                        {
                            eventData.PrepareAndInsertNotifications<SelfpacedPublishedEventData>(insertUserChunk, moduleDetails.module.Module_ID, dbPointer, accessTokenString);
                        }

                    }

                    sendEvaluatorInviteToModuleAssignments(dbPointer, new SkillModule
                    {
                        skillId = moduleDetails.skill.Skill_ID,
                        skillName = moduleDetails.skill.Skill_Name,
                        programId = moduleDetails.skill.Program_Id,
                        programName = moduleDetails.programName,
                        moduleId = moduleDetails.module.Module_ID,
                        name = moduleDetails.module.Module_Name,
                        description = moduleDetails.module.Module_Description,
                        moduleType = moduleDetails.module.Module_Type,
                        imageUrl = moduleDetails.module.Module_Image_URL,
                        versionNumber = moduleDetails.module.Version_Number ?? 1,
                        metaInformation = moduleDetails.module.Module_Metadata
                    });

                    DBEntityHelper.updateUserWalletBalanceInThread(dbPointer, learnersToInvite.newUsers, request.moduleId);

                    IOCContainer
                            .getAll<IModuleEvents>()
                            .ToList()
                            .ForEach(s => s.onModuleUpdate(dbPointer, moduleDetails.module.Module_ID));
                }
                catch (Exception ex)
                {
                    LogHelper.logError($"Error on notification in publish selfplaced module {request.moduleId}", ex, null, dbPointer);
                }

                //publish evaluation for the learners
                RunEvaluationForModule(Db, dbPointer, accessTokenString, moduleDetails.module);

                return true;
            }

        }

        public static List<LearnerDetailedModuleInfo> getUserModulesDetail(List<int> moduleIds, int userId, string dbPointer)
        {
            var modulesList = new List<LearnerDetailedModuleInfo>();
            using (var Db = new Skilltron_ClientConnection(dbPointer))
            {
                var enumerableModuleIds = moduleIds.AsEnumerable();
                var modules = (from module in Db.Modules
                               join enumerableModuleId in enumerableModuleIds on module.Module_ID equals enumerableModuleId
                               join moduleAudience in Db.Module_Audiences on
                               new
                               {
                                   moduleId = module.Module_ID,
                                   userId = userId
                               }
                               equals
                               new
                               {
                                   moduleId = moduleAudience.Module_ID,
                                   userId = moduleAudience.User_Id
                               }
                               into audienceCollection
                               from audience in audienceCollection.DefaultIfEmpty()
                               select new
                               {
                                   moduleInfo = module,
                                   moduleUdfMappings = module.Module_User_Defined_Field_Associations.Select(moduleudfMap => new UserDefinedFieldListItem
                                   {
                                       fieldId = moduleudfMap.Field_Id,
                                       listItemId = moduleudfMap.List_Item_Id
                                   }).ToList(),
                                   moduleTagMappings = module.Module_Tag_Mapping.Select(moduleTagMap => new ModuleTag
                                   {
                                       tagId = moduleTagMap.Tag_Id,
                                       tagName = moduleTagMap.Module_Tags.Tag_Name,
                                       isPrimary = moduleTagMap.Module_Tags.Is_Primary
                                   }).ToList(),
                                   skillInfo = module.Skills,
                                   modulePrerequisites = module.Module_Prerequisites,
                                   metaInformation = module.Module_Metadata,
                                   activities = module.Module_Activities_Mapping.Select(a => new ModuleActivity
                                   {
                                       activityId = a.Activities.Activity_ID,
                                       activityType = a.Activities.Activity_Type_ID,
                                       mappingMetadata = a.Mapping_Meta_Data,
                                       volume = a.Activities.Activity_Volume ?? 0
                                   }).ToList(),
                                   completedLearnerCount = module.Module_Audiences.Count(maudience => maudience.Is_Complete),
                                   liveModuleConfiguration = module.Live_Module_Configuration,
                                   completionDueDate = audience != null ? audience.Completion_Due_Date : module.Module_Due_Date,
                                   publishedOn = audience != null ? audience.Published_On : module.Module_Publish_Date,
                                   completedOn = audience != null ? audience.Completed_On : module.Module_Due_Date,
                                   enrollmentType = audience != null ? audience.Enrollment_Type : 0,
                                   audience.Audience_Metadata,
                                   audience.Participation_Log,
                                   isComplete = audience != null ? audience.Is_Complete : false,
                                   completionPercentage = audience != null ? audience.Completion_Percentage : 0,
                                   isEnrolledAlready = (audience != null)
                               }).ToList();

                var selfPacedModuleIds = modules
                                                .Where(m => m.moduleInfo.Module_Type == (int)ModuleTypes.SELFPACED && m.moduleInfo.Parent_Module_Id != null)
                                                .Select(m => m.moduleInfo.Module_ID).ToList();
                var versionList = new List<VersionDetail>();
                if (selfPacedModuleIds.Any())
                {
                    versionList = GetVersionDetailForModule(selfPacedModuleIds, dbPointer);
                }


                foreach (var module in modules)
                {
                    DateTime? dueDateForLearner = module.completionDueDate;
                    var modulePublishedOn = module.publishedOn;
                    var learnerSkillModule = new LearnerDetailedModuleInfo
                    {
                        moduleId = module.moduleInfo.Module_ID,
                        discoverabilityData = new DiscoverabilitySettings
                        {
                            moduleId = module.moduleInfo.Module_ID,
                            competencyLevel = module.moduleInfo.Target_Competency_Level,
                            isSelfEnrollmentAllowed = module.moduleInfo.Allow_Self_Enrollment,
                            moduleTags = module.moduleTagMappings,
                            searchKeyWords = module.moduleInfo.Search_Keywords,
                            udfValues = module.moduleUdfMappings
                        },
                        programId = module.skillInfo.Program_Id,
                        skillId = module.moduleInfo.Skill_ID,
                        name = module.moduleInfo.Module_Name,
                        description = module.moduleInfo.Module_Description,
                        skillName = module.skillInfo.Skill_Name,
                        publishDate = modulePublishedOn != null ? AppHelpers.getDateInUTCFormatForClient(modulePublishedOn) : null,
                        moduleDueDate = dueDateForLearner != null ? AppHelpers.getDateInUTCFormatForClient(dueDateForLearner) : null,
                        completedOn = module.completedOn != null ? AppHelpers.getDateInUTCFormatForClient(module.completedOn) : null,
                        activityCount = module.moduleInfo.Module_Activity_Count,
                        moduleType = module.moduleInfo.Module_Type,
                        enrollmentType = module.enrollmentType,
                        metaInformation = module.metaInformation,
                        completedLearnersCount = module.completedLearnerCount,
                        lessonId = module.moduleInfo.Module_LessonId,
                        estimatedTime = module.moduleInfo.Module_Est_Time,
                        audienceMeta = module.Audience_Metadata,
                        participationLog = module.Participation_Log,
                        activities = module.activities,
                        moduleImageUrl = AppHelpers.getIoHelper().getAbsoluteUrl(module.moduleInfo.Module_Image_URL, false),
                        isComplete = (bool)module.isComplete,
                        state = module.moduleInfo.Module_State,
                        completionPercentage = (double)module.completionPercentage,
                        isEnrolledAlready = module.isEnrolledAlready
                    };


                    var isAccessible = true;
                    if (learnerSkillModule.moduleType == (int)ModuleTypes.SELFPACED && !string.IsNullOrEmpty(learnerSkillModule.metaInformation))
                    {
                        var moduleMeta = JsonConvert.DeserializeObject<ClassRoomMetaData>(learnerSkillModule.metaInformation);
                        isAccessible = (!moduleMeta.isDueLockNeeded || (moduleMeta.isDueLockNeeded && DateTime.UtcNow < learnerSkillModule.moduleDueDate) || learnerSkillModule.isComplete);

                        if (moduleMeta.versionSetting.isVersionEnabled)
                        {
                            var versionDetail = versionList.Where(v => v.moduleId == learnerSkillModule.moduleId).FirstOrDefault();
                            if (versionDetail != null)
                            {
                                learnerSkillModule.versionName = versionDetail.versionName;
                                learnerSkillModule.versionNumber = versionDetail.versionNumber;
                            }
                        }
                    }
                    learnerSkillModule.isAccessible = isAccessible;
                    modulesList.Add(learnerSkillModule);
                }
                var currUser = DBEntityHelper.getLoggedInUser(userId, Db);
                DBEntityHelper.updateCourseTypeAndMoocDetailsOnModules<LearnerDetailedModuleInfo>(modulesList, Db, currUser);
                return modulesList;
            }
        }

        public static async Task checkInvalidActivitiesAndDelete(string dbPointer, int moduleId, string accessTokenString)
        {
            using (var Db = new Skilltron_ClientConnection(dbPointer))
            {
                var invalidActivities = (from activityMap in Db.Module_Activities_Mapping
                                         join activity in Db.Activities on activityMap.Activity_ID equals activity.Activity_ID
                                         where activityMap.Module_ID == moduleId && !activity.Is_Valid
                                         select activity).ToList();
                if (invalidActivities.Any())
                {
                    var activityIdString = string.Join(",", invalidActivities.Select(a => a.Activity_ID).ToList());
                    var sqlFileHelper = UnityConfig.GetService<ISqlFileHelper>();
                    sqlFileHelper.ExecuteQuery(sqlFileHelper.GetSqlFile()(SQLFileConstants.DeleteModuleActivityMapping), queries =>
                    {
                        return UnityConfig.GetService<IDapperHelper>().Execute(queries, new { activityIdString, moduleId }, dbPointer);
                    });
                    await DBEntityHelper.deleteActivities(Db, invalidActivities, accessTokenString, dbPointer);
                }

            }
        }

        public static List<EvaluationAndRunDetail> getEvaluationAndRunDetails(string dbPointer, string accessTokenString, string apiUrl, List<int> moduleIds, int evaluationRunEntityId = 0, int evaluationType = 1)
        {
            List<EvaluationAndRunDetail> evaluationAndRunDetails = new List<EvaluationAndRunDetail>();
            if (!string.IsNullOrEmpty(apiUrl))
            {
                try
                {
                    apiUrl = $"{apiUrl}api/evaluation/getEvaluationDetailsOfEntities";
                    using (var webclient = AppHelpers.getAccessTokenClient(accessTokenString))
                    {
                        var response = webclient.UploadString(apiUrl, "POST", JsonConvert.SerializeObject(new
                        {
                            entityIds = moduleIds,
                            evaluationType = evaluationType,
                            evaluationRunEntityId = evaluationRunEntityId
                        }));
                        evaluationAndRunDetails = JsonConvert.DeserializeObject<List<EvaluationAndRunDetail>>(response);
                    }
                }
                catch (Exception ex)
                {
                    LogHelper.logError($"Evaluation detail retrieval failed in Auto-Reset flow", ex, null, dbPointer);
                }
            }
            return evaluationAndRunDetails;
        }
        /// <summary>
        /// This method will check and return signatureId if it is mapped with module
        /// </summary>
        /// <param name="moduleId"></param>
        /// <param name="dbPointer"></param>
        /// <returns></returns>
        public static async Task<Guid> CheckForESignatureMappedAsync(int moduleId, string dbPointer)
        {
            var sqlFileHelper = UnityConfig.GetService<ISqlFileHelper>();
            return await sqlFileHelper.ExecuteQuery(sqlFileHelper.GetSqlFile()(SQLFileConstants.CheckForESignatureMapped), queries =>
            {
                return UnityConfig.GetService<IDapperHelper>().QueryAsync<Guid>(queries, new { entityId = moduleId, entitytype = (int)ModuleTypes.SELFPACED }, dbPointer);
            });
        }

        /// <summary>
        /// Triggers a specific action for an e-signature module if the specified module is mapped to an e-signature.
        /// </summary>
        /// <param name="ActionType">The type of action to be triggered (e.g.,reset, enroll, delete).</param>
        /// <param name="moduleId">The ID of the module to check for e-signature mapping.</param>
        /// <param name="userIds">A list of user IDs for whom the action will be performed.</param>
        /// <param name="dbPointer">The database pointer used for context during the operation.</param>
        /// <returns>A task representing the asynchronous operation.</returns>
        /// <remarks>
        /// This method checks if the given module is mapped to an e-signature by retrieving its signature ID.
        /// If a valid signature ID is found, it triggers the specified action for the provided list of user IDs.
        /// </remarks>
        public static async Task TriggerActionForESignatureIfModuleIsMapped(string ActionType,int moduleId, List<int> userIds, string dbPointer)
        {
            if ((userIds?.Any() != true) || moduleId == 0)
                return;

            // Check if the module is mapped to an e-signature and retrieve the signature ID.
            var signatureId = await CheckForESignatureMappedAsync(moduleId, dbPointer);

            if (signatureId is Guid guid && guid != Guid.Empty)
            {
                var eventConfig = AppHelpers.getEventConfig();

                //chunk users here to
                var learnersToTrigger =  AppHelpers.ListPartitionToChunks(userIds,1000);
                foreach (var learnerIds in learnersToTrigger)
                {
                    // Prepare the data to be sent in the event.
                    var data = new
                    {
                        data = new
                        {
                            signatureId = signatureId,
                            entityId = moduleId,
                            entityType = (int)ModuleTypes.SELFPACED,
                            learnerId = learnerIds
                        }
                    };

                    try
                    {
                        var disprzMessageBase = new DisprzMessage(
                            null,
                            CustomConfigurationProvider.AppSettings("ApiUrl"),
                            "EVENT",
                            ActionType,
                            null,
                            data,
                            new MessageContext(
                                dbPointer,
                                ConfigurationManager.AppSettings["DeploymentRegion"],
                                null,
                                AgentType.BACKEND_PROCESS
                            )
                        );

                        await DisprzEventServiceProvider.CloudEventHelper.PublishEvent(
                            eventConfig.EventGridEndpoint,
                            eventConfig.EventGridKey,
                            disprzMessageBase
                        );
                    }
                    catch (Exception e)
                    {
                        LogHelper.logError(
                            EventCoreConstants.EventHandlerCode + " - Error while publishing event to e-signature audit users",
                            e,
                            data,
                            dbPointer
                        );
                    }
                }
            }
        }

        public static List<EvaluationUserRunStatus> getEvaluationStatusOfUsers(string dbPointer, int runEntityId, int entityId, List<int> userIds)
        {
            var sqlFileHelper = UnityConfig.GetService<ISqlFileHelper>();
            return sqlFileHelper.ExecuteQuery(sqlFileHelper.GetSqlFile()(SQLFileConstants.GetEvaluationStatusOfUser), queries =>
            {
                return UnityConfig.GetService<IDapperHelper>().QueryList<EvaluationUserRunStatus>(queries, new { entityId, runEntityId, userIds = JsonConvert.SerializeObject(userIds) }, dbPointer);
            });
        }

        public static void updateEvaluationNameAndDescription(string dbPointer, string accessTokenString, string evaluationName, string description, int moduleId)
        {
            string evaluationApiUrl = "";
            using (var Db = new Skilltron_ClientConnection(dbPointer))
            {
                evaluationApiUrl = AppHelpers.getExternalConfigUrl(ExternalConfigs.EVALUATIONSERVICEURL, dbPointer);
            }
            var moduleEvaluationDetail = getEvaluationAndRunDetails(dbPointer, accessTokenString, evaluationApiUrl, new List<int> { moduleId });
            if (moduleEvaluationDetail.Any())
            {
                var evaluationDetailOfModule = moduleEvaluationDetail.Where(a => a.evaluationEntityId == moduleId).FirstOrDefault();
                if (evaluationDetailOfModule != null)
                {
                    evaluationApiUrl = $"{evaluationApiUrl}v1/api/evaluations/update/details";
                    try
                    {
                        using (var webclient = AppHelpers.getAccessTokenClient(accessTokenString))
                        {
                            var response = webclient.UploadString(evaluationApiUrl, "PATCH",
                            JsonConvert.SerializeObject(new {EvaluationId = evaluationDetailOfModule.evaluationId, EvaluationName = evaluationName, Description = description }));
                        }
                    }

                    catch (Exception ex)
                    {
                        LogHelper.logError($"Updating Evaluation Name failed.", ex, new { moduleId = moduleId }, dbPointer);
                    }
                }
            }
        }
        public static void addEvaluationAudiences(string dbPointer, string accessTokenString, int moduleId, List<int> userIds, int evaluationRunId = 0, EvaluationAndRunDetail evaluationDetailOfModule = null)
        {
            using (var Db = new Skilltron_ClientConnection(dbPointer))
            {
                try
                {
                    string evaluationApiUrl = AppHelpers.getExternalConfigUrl(ExternalConfigs.EVALUATIONSERVICEURL, dbPointer);
                    if (evaluationDetailOfModule == null)
                    {
                        var moduleEvaluationDetail = getEvaluationAndRunDetails(dbPointer, accessTokenString, evaluationApiUrl, new List<int> { moduleId });
                        if (moduleEvaluationDetail.Any())
                        {
                            evaluationDetailOfModule = moduleEvaluationDetail.Where(a => a.evaluationEntityId == moduleId).FirstOrDefault();
                        }
                    }
                    if (evaluationDetailOfModule != null)
                    {
                        List<EvaluationAudience> evaluationAudiences = new List<EvaluationAudience>();
                        userIds.ForEach(learnerUserId =>
                        {
                            evaluationAudiences.Add(new EvaluationAudience
                            {
                                EvaluationAudienceId = learnerUserId,
                                EvaluationId = evaluationDetailOfModule.evaluationId,
                                EvaluationRunId = evaluationRunId,
                                EvaluatorUserId = learnerUserId,
                                EvaluateeUserId = learnerUserId,
                                EvaluationCategory = EvaluationCategory.SELF
                            });
                        });
                        addEvaluationAudienes(dbPointer, evaluationApiUrl, accessTokenString, new AddAudienceToEvaluationRequest
                        {
                            EvaluationId = evaluationDetailOfModule.evaluationId,
                            EvaluationRunId = evaluationDetailOfModule.evaluationRunId,
                            EvaluationAudiences = evaluationAudiences
                        });
                    }
                }
                catch (Exception ex)
                {
                    LogHelper.logError($"Evaluation Audience add flow failed for Module: {moduleId}", ex, null, dbPointer);
                }
            }
        }
        public static void addEvaluationAudienes(string dbPointer, string apiUrl, string accessTokenString, AddAudienceToEvaluationRequest addAudienceToEvaluationRequest)
        {
            TaskWithContext.Run(() =>
            {
                try
                {
                    apiUrl = $"{apiUrl}api/evaluation/addAudiencesForEvaluation";
                    using (var webclient = AppHelpers.getAccessTokenClient(accessTokenString))
                    {
                        webclient.UploadString(apiUrl, "POST", JsonConvert.SerializeObject(addAudienceToEvaluationRequest));
                    }
                }
                catch (Exception ex)
                {
                    LogHelper.logError($"Evaluation Audience add flow failed: {addAudienceToEvaluationRequest.EvaluationId}", ex, null, dbPointer);
                }
            });
        }

        public static void updateSelfPacedModuleEstimatedDuration(string dbPointer, int moduleId)
        {
            var sqlFileHelper = UnityConfig.GetService<ISqlFileHelper>();
            sqlFileHelper.ExecuteQuery(sqlFileHelper.GetSqlFile()(SQLFileConstants.UpdateSelfPacedActivityDuration), queries =>
            {
                return UnityConfig.GetService<IDapperHelper>().Execute(queries, new { moduleId }, dbPointer);
            });
        }

        public static void RunEvaluationForModule(Skilltron_ClientConnection db, string dbPointer, string accessTokenString, Modules module)
        {
            try
            {
                string evaluationApiUrl = AppHelpers.getExternalConfigUrl(ExternalConfigs.EVALUATIONSERVICEURL, dbPointer);
                var moduleEvaluationDetail = getEvaluationAndRunDetails(dbPointer, accessTokenString, evaluationApiUrl, new List<int> { module.Module_ID }).FirstOrDefault();
                if (moduleEvaluationDetail != null && moduleEvaluationDetail.evaluationId > 0 && moduleEvaluationDetail.evaluationRunId == 0)
                {
                    checkEvaluationAndSyncPublish(dbPointer, evaluationApiUrl, accessTokenString, moduleEvaluationDetail.evaluationId, module.Module_Name);
                }
            }
            catch (Exception ex)
            {
                LogHelper.logError($"Evaluation run flow failed for module: {module.Module_ID}", ex, null, dbPointer);
            }
        }

        public static void CheckAndRunEvaluationForJourney( string dbPointer, string accessTokenString, Learner_Journeys journey)
        {
            try
            {
                string evaluationApiUrl = AppHelpers.getExternalConfigUrl(ExternalConfigs.EVALUATIONSERVICEURL, dbPointer);
                var moduleEvaluationDetail = getEvaluationAndRunDetails(dbPointer, accessTokenString, evaluationApiUrl, new List<int> { journey.Journey_Id }, 0, (int)EvaluationContextTypes.JOURNEY).FirstOrDefault();
                if (moduleEvaluationDetail != null && moduleEvaluationDetail.evaluationId > 0 && moduleEvaluationDetail.evaluationRunId == 0)
                {
                    checkEvaluationAndSyncPublish(dbPointer, evaluationApiUrl, accessTokenString, moduleEvaluationDetail.evaluationId, journey.Journey_Name, true, true);
                }
            }
            catch (Exception ex)
            {
                LogHelper.logError($"Evaluation run flow failed for journey: {journey.Journey_Id}", ex, null, dbPointer);
            }
        }


        public static void checkAndPublishEvaluation(string dbPointer, string apiBaseUrl, string accessTokenString, int evalId, string moduleName, bool addRun = true)
        {
            TaskWithContext.Run(() =>
            {
                checkEvaluationAndSyncPublish(dbPointer, apiBaseUrl, accessTokenString, evalId, moduleName, addRun);
            });
        }

        public static void checkEvaluationAndSyncPublish(string dbPointer, string apiBaseUrl, string accessTokenString, int evalId, string moduleName, bool addRun = true, bool isJourney = false)
        {
            try
            {
                var apiUrl = $"{apiBaseUrl}api/evaluation/getEvaluationQuestionsForEvaluationId?evaluationId={evalId}";
                using (var webclient = AppHelpers.getAccessTokenClient(accessTokenString))
                {
                    string response = webclient.DownloadString(apiUrl);
                    var evaluationQuestions = JsonConvert.DeserializeObject<List<Dictionary<string, object>>>(response);
                    if (evaluationQuestions.Any())
                    {
                        publishEvaluation(dbPointer, apiBaseUrl, accessTokenString, evalId, moduleName, addRun, isJourney);
                    }
                }
            }
            catch (Exception ex)
            {
                LogHelper.logError($"Get Evaluation Question flow failed: {evalId}", ex, null, dbPointer);
            }
        }

        public static void publishEvaluation(string dbPointer, string apiBaseUrl, string accessTokenString, int evalId, string moduleName, bool addRun = true, bool isJourney = false)
        {
            try
            {
                var apiUrl = $"{apiBaseUrl}api/evaluation/publishEvaluation?evaluationId={evalId}";
                using (var webclient = AppHelpers.getAccessTokenClient(accessTokenString))
                {
                    webclient.DownloadString(apiUrl);
                }
                if (addRun)
                {
                    addEvaluationRun(dbPointer, apiBaseUrl, accessTokenString, new EvaluationRun
                    {
                        EvaluationId = evalId,
                        EvaluationRunDescription = moduleName + "-Survey-Run",
                        EvaluationRunLaunchDate = DateTime.UtcNow,
                        EvaluationRunType = EvaluationRunType.FULL,
                        LocaleText = "{}",
                    }, isJourney);
                }
            }
            catch (Exception ex)
            {
                LogHelper.logError($"Evaluation Audience add flow failed: {evalId}", ex, null, dbPointer);
            }
        }

        public static void addEvaluationRun(string dbPointer, string apiUrl, string accessTokenString, EvaluationRun evalRun, bool isJourney = false)
        {
            try
            {
                apiUrl = $"{apiUrl}api/evaluation/addEvaluationRun?isJourney={isJourney}";
                using (var webclient = AppHelpers.getAccessTokenClient(accessTokenString))
                {
                    webclient.UploadString(apiUrl, "POST", JsonConvert.SerializeObject(evalRun));
                }
            }
            catch (Exception ex)
            {
                LogHelper.logError($"Evaluation add run flow failed: {evalRun.EvaluationId}", ex, null, dbPointer);
            }
        }

        public static EvaluationRun addEvaluationRunAndGet(string dbPointer, string apiUrl, string accessTokenString, EvaluationRun evalRun)
        {
            try
            {
                apiUrl = $"{apiUrl}api/evaluation/addEvaluationRun";
                using (var webclient = AppHelpers.getAccessTokenClient(accessTokenString))
                {
                    var responseString = webclient.UploadString(apiUrl, "POST", JsonConvert.SerializeObject(evalRun));
                    if (!string.IsNullOrEmpty(responseString))
                    {
                        return JsonConvert.DeserializeObject<EvaluationRun>(responseString);
                    }
                }
            }
            catch (Exception ex)
            {
                LogHelper.logError($"Evaluation add run flow failed: {evalRun.EvaluationId}", ex, null, dbPointer);
            }
            return null;
        }

        private static void sendEvaluatorInviteToModuleAssignments(string dbPointer, SkillModule skillModule)
        {
            TaskWithContext.Run(() =>
            {
                using (var clientDb = new Skilltron_ClientConnection(dbPointer))
                {
                    var assignmentActivities = (from activity in clientDb.Module_Activities_Mapping
                                                where activity.Module_ID == skillModule.moduleId &&
                                                activity.Activities.Activity_Type_ID == (int)ActivityTypes.ASSIGNMENT
                                                select new
                                                {
                                                    activityName = activity.Activities.Activity_Name,
                                                    activityMeta = activity.Activities.Activity_Meta_Information
                                                }).ToList();
                    if (assignmentActivities.Any())
                    {
                        var activities = getActivitiesForLearnerModuleEmail(dbPointer, skillModule.moduleId);
                        var moduleMetaObject = new
                        {
                            skillModule.skillId,
                            skillModule.skillName,
                            skillModule.programId,
                            skillModule.programName,
                            skillPermissions = ""
                        };
                        var base64StringWithUrlEncode = AppHelpers.EncodeTo64(JsonConvert.SerializeObject(moduleMetaObject));
                        var trainerModuleUrl = $"/selfpaced/create/{skillModule.skillId}/{skillModule.moduleId}/1/{base64StringWithUrlEncode}";
                        assignmentActivities.ForEach(assignment =>
                        {
                            AssignmentMetaData meta = JsonConvert.DeserializeObject<AssignmentMetaData>(assignment.activityMeta);
                            if (meta.evaluatorType > 0)
                            {
                                var evaluators = (from manager in clientDb.User_Managers
                                                  join module_Audience in clientDb.Module_Audiences
                                                  on manager.User_Id equals module_Audience.User_Id
                                                  where (manager.Manager_Type_Id == meta.evaluatorType) &&
                                                  (module_Audience.Module_ID == skillModule.moduleId)
                                                  select manager.Manager_Id).ToList();

                                sendEvaluatorInvites(dbPointer, evaluators, trainerModuleUrl, assignment.activityName, skillModule, activities, false);
                            }
                            else if (meta.evaluators.Any())
                            {
                                sendEvaluatorInvites(dbPointer, meta.evaluators, trainerModuleUrl, assignment.activityName, skillModule, activities, true);
                            }

                        });
                    }
                }
            });
        }

        private static async Task<bool> AssignMoocModuleToUsers(string dbPointer, int skillId, int moduleId, List<int> userIds, string accessTokenString, int enrollmentType = (int)ModuleEnrollmentTypes.PUSH_ENROLLMENT, bool isJourneyMode = false)
        {
            var context = HttpContext.Current;
            TaskWithContext.Run(() =>
            {
                CallContext.HostContext = context;
                foreach (var userId in userIds)
                {
                    try
                    {
                        var helper = new MOOCPartnerActionsManager(moduleId.ToString(), dbPointer, userId, accessTokenString);
                        helper.enrollUserToPartnerCourse();
                    }
                    catch (Exception e)
                    {
                        LogHelper.logError($"Enrollment of user to the partner course failed on Partner API.", e,
                            new { moduleId, userId }, dbPointer);
                    }
                    DBModuleEntityHelper.assignMoocModule(dbPointer, moduleId, userId, enrollmentType, accessTokenString, isJourneyMode);
                }
            });

            if (enrollmentType == (int)ModuleEnrollmentTypes.PUSH_ENROLLMENT)
            {
                using (var Db = new Skilltron_ClientConnection(dbPointer))
                {

                    var moduleAudienceIds = (from dbModuleAudience in Db.Module_Audiences
                                             where dbModuleAudience.Module_ID == moduleId
                                             select dbModuleAudience.User_Id).ToList();

                    var module = Db.Modules.Find(moduleId);
                    var moocModule = (from dbMoocModule in Db.MOOC_Course_Catalog
                                      where dbMoocModule.MOOC_Course_ID == module.Module_LessonId
                                      select new
                                      {
                                          posterImage = dbMoocModule.Course_Poster_Image
                                      }).FirstOrDefault();

                    var ioHelper = AppHelpers.getIoHelper();
                    var newLearnerIds = userIds.Where(a => !moduleAudienceIds.Contains(a)).ToList();
                    var hostedModulesHelper = new MOOCPartnerActionsManager(moduleId.ToString(), dbPointer, 0, accessTokenString);
                    var hostedModuleDetails = hostedModulesHelper.getHostedModuleDetails();
                    var isHostedModule = hostedModuleDetails != null && hostedModuleDetails.IsHostedModule;
                    var imageUrl = (!string.IsNullOrEmpty(moocModule.posterImage)) ? moocModule.posterImage : ioHelper.getAbsoluteUrl(module.Skills.Skill_Image_URL, false);

                    await DBEntityHelper.sendEmailNotification(Db, dbPointer, new ModulePublishRequest
                    {
                        moduleId = moduleId,
                        selectedLearnerIds = userIds,
                        moduleEnrollmentType = (int)enrollmentType,
                    }, new { module, skill = module.Skills }, accessTokenString, newLearnerIds, isHostedModule, imageUrl);
                }
            }

            IOCContainer
                .getAll<IModuleEvents>()
                .ToList()
                .ForEach(s => s.onModuleUpdate(dbPointer, moduleId));
            return true;
        }

        public static List<ModuleSearchingResult> getModuleDetails(List<int> moduleIds, string dbPointer, int userId, bool checkForContentPermission = true, bool getOnlyMaxVersionOfModule = true)
        {
            using (var Db = new Skilltron_ClientConnection(dbPointer))
            {
                var ioHelper = AppHelpers.getIoHelper();
                var sqlFileHelper = UnityConfig.GetService<ISqlFileHelper>();
                SqlMapper.AddTypeHandler(new CustomTypeHandler<List<AssociatedSkillInfo>>());
                SqlMapper.AddTypeHandler(new CustomTypeHandler<List<SkillUserDetails>>());
                var modules = sqlFileHelper.ExecuteQuery(sqlFileHelper.GetSqlFile()(SQLFileConstants.GetModuleDetails), queries =>
                {
                    return UnityConfig.GetService<IDapperHelper>().QueryList<ModuleSearchingResult>(queries, new { userId, getOnlyMaxVersionOfModule, moduleIdsJson = JsonConvert.SerializeObject(moduleIds) }, dbPointer);
                });

                var contentProviders = checkForContentPermission ? DBModuleEntityHelper.getProvidersForUser(Db.Database.Connection.ConnectionString, userId, Db.DbPointer) : null;
                if (contentProviders != null && contentProviders.moocPartnerIds.Any())
                {
                    modules = modules.Where(module => contentProviders.moocPartnerIds.Contains(module.moocPartnerId.ToString())).ToList();
                }
                var currUser = DBEntityHelper.getLoggedInUser(userId, Db);

                modules = DBEntityHelper.updateCourseTypeAndMoocDetailsOnModules(modules, Db, currUser);

                modules.ForEach(item =>
                {
                    item.moduleImageUrl = !string.IsNullOrEmpty(item.moduleImageUrl) ? ioHelper.getAbsoluteUrl(item.moduleImageUrl, false) : "";
                });

                return modules;
            }
        }

        /// <summary>
        /// Method to update Classroom Attendance By QR Scan
        /// </summary>
        /// <param name="moduleId"></param>
        /// <param name="batchId"></param>
        /// <param name="scanDetails"></param>
        /// <param name="checkLocation"></param>
        /// <param name="userId"></param>
        /// <param name="dbPointer"></param>
        /// <param name="accessTokenString"></param>
        /// <returns></returns>
        public static dynamic UpdateClassroomAttendanceByQrScan(int moduleId, int batchId, QrScanDetails scanDetails, bool checkLocation, int userId, string dbPointer, string accessTokenString)
        {
            using (var Db = new Skilltron_ClientConnection(dbPointer))
            {
                string jsonDateTimeFormat = "yyyy'-'MM'-'dd'T'HH':'mm':'ss.fff'Z'";
                var jsonSettings = new JsonSerializerSettings
                {
                    DateFormatString = jsonDateTimeFormat
                };
                if (checkLocation)
                {
                    var sqlFileHelper = UnityConfig.GetService<ISqlFileHelper>();
                    bool isStrictAdherenceForLearners = sqlFileHelper.ExecuteQuery(
                        sqlFileHelper.GetSqlFile()(SQLFileConstants.IsStrictAdherenceForLearners),
                        queries => UnityConfig.GetService<IDapperHelper>().Query<bool>(queries, new { batchId, moduleId }, dbPointer));

                    if (isStrictAdherenceForLearners)
                    {
                        string locationaString = sqlFileHelper.ExecuteQuery(sqlFileHelper.GetSqlFile()(SQLFileConstants.GetBatchLocation), queries =>
                        {
                            return UnityConfig.GetService<IDapperHelper>().Query<string>(queries, new { batchId, moduleId }, dbPointer);
                        });
                        QRScanLocation location = JsonConvert.DeserializeObject<QRScanLocation>(locationaString);

                        return new QR_ErrorMessage
                        {
                            errorCode = QRScannerErrorCodes.DZ_QR_001.ToString(),
                            languageCode = "en",
                            message = "Location mismatch",
                            location = location
                        };

                    }
                }

                var moduleAudienceBatch = (from moduleAudience in Db.Module_Audiences
                                           where moduleAudience.Module_ID == moduleId && moduleAudience.User_Id == userId
                                           select moduleAudience).FirstOrDefault();

                if (moduleAudienceBatch != null && !string.IsNullOrEmpty(moduleAudienceBatch.Audience_Metadata))
                {
                    var batchList = JsonConvert.DeserializeObject<ClassroomAudienceMeta>(moduleAudienceBatch.Audience_Metadata);

                    if (batchList.batchId == batchId || batchList.additionalBatches.Where(audience => audience.batchId == batchId).Any())
                    {

                        var moduleBatch = (from modBatch in Db.Module_Batches
                                           where modBatch.Batch_Id == batchId && modBatch.Module_Id == moduleId
                                           select new { modBatch.Batch_Status, modBatch.Batch_Name, modBatch.Batch_Start_Date }).FirstOrDefault();
                        if (moduleBatch.Batch_Status == (int)ModuleStates.COMPLETED)
                        {
                            return new QR_ErrorMessage
                            {
                                errorCode = QRScannerErrorCodes.DZ_QR_004.ToString(),
                                languageCode = "en",
                                message = "Batch not started or completed.",
                                location = null
                            };
                        }
                        if (scanDetails.sessionId > 0)
                        {
                            var isSessionPresent = (from batchSession in Db.Batch_Sessions
                                                    where batchSession.Batch_id == batchId && batchSession.Module_SessionRecord_Id == scanDetails.sessionId
                                                    select batchSession).Any();
                            if (isSessionPresent)
                            {
                                var sessionDetails = (from batchSession in Db.Batch_Sessions
                                                      where batchSession.Batch_id == batchId && batchSession.Module_SessionRecord_Id == scanDetails.sessionId
                                                      select new {
                                                          batchSession.Session_Start_Date,
                                                          batchSession.Session_End_Date,
                                                          batchSession.Session_Name
                                                      }).FirstOrDefault();

                                var moduleMeta = (from module in Db.Modules
                                                  where module.Module_ID == moduleId
                                                  select module.Module_Metadata).FirstOrDefault();
                                QrValiditySetting qrValiditySetting = QrValiditySetting.FromModuleMeta(moduleMeta);
                                bool qrValiditySettingEnabled = qrValiditySetting != null && qrValiditySetting.Enabled;
                                bool isSessionStarted = sessionDetails.Session_Start_Date <= DateTime.UtcNow;
                                bool isSessionQRValid = qrValiditySettingEnabled
                                    ? qrValiditySetting.IsSessionQRValid(sessionDetails.Session_Start_Date, sessionDetails.Session_End_Date)
                                    : isSessionStarted;

                                if (isSessionQRValid)
                                {
                                    ClassRoomParticipationLog participantSessionLog = JsonConvert.DeserializeObject<ClassRoomParticipationLog>(moduleAudienceBatch.Participation_Log);

                                    ClassRoomParticipationLog participantSessionLogPayLoad = new ClassRoomParticipationLog();

                                    if (participantSessionLog.batchId == batchId)
                                    {
                                        var sessionLog = participantSessionLog.sessionParticipationLog;

                                        if (sessionLog.Where(s => s.sessionId == scanDetails.sessionId).Any())
                                        {
                                            var unMarkedSessions = sessionLog.Where(s => s.sessionId == scanDetails.sessionId && s.attendance == (int)Attendance.UNMARKED).ToList();
                                            if (unMarkedSessions.Any())
                                            {
                                                unMarkedSessions.ForEach(f =>
                                                {
                                                    f.attendance = (int)Attendance.PRESENT;
                                                    f.isByQrCode = true;
                                                    f.scannedOn = AppHelpers.getDateInUTCFormatForClient(DateTime.UtcNow);
                                                });
                                            }
                                            else
                                            {
                                                return new QR_ErrorMessage
                                                {
                                                    errorCode = QRScannerErrorCodes.DZ_QR_004.ToString(),
                                                    languageCode = "en",
                                                    message = "Batch not started or completed.",
                                                    location = null
                                                };
                                            }
                                        }
                                        else
                                        {
                                            sessionLog.Add(new ParticipantSessionLog
                                            {
                                                attendance = (int)Attendance.PRESENT,
                                                scannedOn = AppHelpers.getDateInUTCFormatForClient(DateTime.UtcNow),
                                                isByQrCode = true,
                                                comments = "",
                                                sessionId = scanDetails.sessionId
                                            });
                                        }
                                        participantSessionLogPayLoad = new ClassRoomParticipationLog
                                        {
                                            attendance = participantSessionLog.attendance,
                                            comments = participantSessionLog.comments,
                                            sessionParticipationLog = sessionLog,
                                            batchId = batchId
                                        };
                                    }
                                    else
                                    {
                                        var additionalParticipantSessionLog = participantSessionLog.additionalParticipationLogs.Where(s => s.batchId == batchId).FirstOrDefault();

                                        var sessionLog = additionalParticipantSessionLog.sessionParticipationLog;

                                        if (sessionLog.Where(s => s.sessionId == scanDetails.sessionId).Any())
                                        {
                                            var unMarkedSessions = sessionLog.Where(s => s.sessionId == scanDetails.sessionId && s.attendance == (int)Attendance.UNMARKED).ToList();
                                            if (unMarkedSessions.Any())
                                            {
                                                unMarkedSessions.ForEach(f =>
                                                {
                                                    f.attendance = (int)Attendance.PRESENT;
                                                    f.isByQrCode = true;
                                                    f.scannedOn = AppHelpers.getDateInUTCFormatForClient(DateTime.UtcNow);
                                                });
                                            }
                                            else
                                            {
                                                return new QR_ErrorMessage
                                                {
                                                    errorCode = QRScannerErrorCodes.DZ_QR_004.ToString(),
                                                    languageCode = "en",
                                                    message = "Batch not started or completed.",
                                                    location = null
                                                };
                                            }
                                        }
                                        else
                                        {
                                            sessionLog.Add(new ParticipantSessionLog
                                            {
                                                attendance = (int)Attendance.PRESENT,
                                                scannedOn = AppHelpers.getDateInUTCFormatForClient(DateTime.UtcNow),
                                                isByQrCode = true,
                                                comments = "",
                                                sessionId = scanDetails.sessionId
                                            });
                                        }
                                        participantSessionLogPayLoad = new ClassRoomParticipationLog
                                        {
                                            attendance = additionalParticipantSessionLog.attendance,
                                            comments = additionalParticipantSessionLog.comments,
                                            sessionParticipationLog = sessionLog,
                                            batchId = batchId
                                        };
                                    }

                                    var metaInfo = new ClassRoomAudienceDetail
                                    {
                                        participantId = userId,
                                        metaInfo = Convert.ToString(moduleAudienceBatch.Audience_Metadata),
                                        participationLog = JsonConvert.SerializeObject(participantSessionLogPayLoad, jsonSettings),
                                    };
                                    var moduleAudiencePayLoad = new ClassRoomModuleAudience
                                    {
                                        batchId = batchId,
                                        moduleId = moduleId,
                                        sessionId = scanDetails.sessionId,
                                        classRoomAudiences = new List<ClassRoomAudienceDetail> { metaInfo }
                                    };
                                    TaskWithContext.Run(async () => { await UpdateClassroomAttendance(moduleAudiencePayLoad, userId, dbPointer, accessTokenString, isLearner: true); });

                                    return new
                                    {
                                        moduleName = moduleAudienceBatch.Modules.Module_Name,
                                        batchName = moduleBatch.Batch_Name,
                                        sessionName = sessionDetails.Session_Name
                                    };

                                }
                                else
                                {
                                    QRScannerErrorCodes errorCode = isSessionStarted ? QRScannerErrorCodes.DZ_QR_005 : QRScannerErrorCodes.DZ_QR_004;
                                    return new QR_ErrorMessage
                                    {
                                        errorCode = errorCode.ToString(),
                                        languageCode = "en",
                                        message = "Session not started",
                                        location = null
                                    };

                                }
                            }
                            else
                            {
                                return new QR_ErrorMessage
                                {
                                    errorCode = QRScannerErrorCodes.DZ_QR_003.ToString(),
                                    languageCode = "en",
                                    message = "SessionId is not available in the batch.",
                                    location = null
                                };
                            }
                        }
                        else
                        {
                            if (moduleBatch.Batch_Start_Date <= DateTime.UtcNow)
                            {
                                var participantSessionLog = JsonConvert.DeserializeObject<ClassRoomParticipationLog>(moduleAudienceBatch.Participation_Log);
                                ClassRoomParticipationLog participantSessionLogPayLoad = null;

                                if (participantSessionLog.batchId == batchId && participantSessionLog.attendance == (int)Attendance.UNMARKED)
                                {
                                    participantSessionLogPayLoad = new ClassRoomParticipationLog
                                    {
                                        attendance = (int)Attendance.PRESENT,
                                        comments = participantSessionLog.comments,
                                        scannedOn = AppHelpers.getDateInUTCFormatForClient(DateTime.UtcNow),
                                        isByQrCode = true,
                                        batchId = batchId
                                    };
                                }
                                else if (participantSessionLog.additionalParticipationLogs.Where(s => s.batchId == batchId && s.attendance == (int)Attendance.UNMARKED).Any())
                                {
                                    var additionalParticipantSessionLog = participantSessionLog.additionalParticipationLogs.Where(s => s.batchId == batchId && s.attendance == (int)Attendance.UNMARKED).FirstOrDefault();
                                    if (additionalParticipantSessionLog != null)
                                    {
                                        participantSessionLogPayLoad = new ClassRoomParticipationLog
                                        {
                                            attendance = (int)Attendance.PRESENT,
                                            comments = additionalParticipantSessionLog.comments,
                                            scannedOn = AppHelpers.getDateInUTCFormatForClient(DateTime.UtcNow),
                                            isByQrCode = true,
                                            batchId = batchId
                                        };
                                    }
                                }
                                else
                                {
                                    return new QR_ErrorMessage
                                    {
                                        errorCode = QRScannerErrorCodes.DZ_QR_004.ToString(),
                                        languageCode = "en",
                                        message = "Batch not started or completed.",
                                        location = null
                                    };
                                }
                                if (participantSessionLogPayLoad != null)
                                {
                                    var metaInfo = new ClassRoomAudienceDetail
                                    {
                                        participantId = userId,
                                        metaInfo = Convert.ToString(moduleAudienceBatch.Audience_Metadata),
                                        participationLog = JsonConvert.SerializeObject(participantSessionLogPayLoad, jsonSettings)
                                    };
                                    var moduleAudiencePayLoad = new ClassRoomModuleAudience
                                    {
                                        batchId = batchId,
                                        moduleId = moduleId,
                                        sessionId = scanDetails.sessionId,
                                        classRoomAudiences = new List<ClassRoomAudienceDetail> { metaInfo }
                                    };
                                    TaskWithContext.Run(async () => { await UpdateClassroomAttendance(moduleAudiencePayLoad, userId, dbPointer, accessTokenString, isLearner: true); });
                                }
                                return new
                                {
                                    moduleName = moduleAudienceBatch.Modules.Module_Name,
                                    batchName = moduleBatch.Batch_Name
                                };
                            }
                            else
                            {
                                return new QR_ErrorMessage
                                {
                                    errorCode = QRScannerErrorCodes.DZ_QR_004.ToString(),
                                    languageCode = "en",
                                    message = "Batch not started",
                                    location = null
                                };
                            }
                        }
                    }
                    else
                    {
                        return new QR_ErrorMessage
                        {
                            errorCode = QRScannerErrorCodes.DZ_QR_002.ToString(),
                            languageCode = "en",
                            message = "User is not available in the batch.",
                            location = null
                        };

                    }
                }
                else
                {
                    return new QR_ErrorMessage
                    {
                        errorCode = QRScannerErrorCodes.DZ_QR_002.ToString(),
                        languageCode = "en",
                        message = "User is not available in the batch.",
                        location = null
                    };

                }
            }
        }

        public static async Task<CloneModuleResponse> cloneModuleToNewSkill(Skilltron_ClientConnection Db, int toSkillId, int moduleId, int userId, string accessTokenString, bool isVersionCreation = false)
        {

            var newModuleId = 0;
            var assignmentEvaluatorsPresentInModule = false;
            var dbPointer = Db.DbPointer;

            var moduleRecord = GetModuleDetails(Db, moduleId);

            if (moduleRecord != null)
            {
                var skillModule = new SkillModule
                {
                    moduleType = moduleRecord.module.Module_Type,
                    moduleImageUrl = moduleRecord.module.Module_Image_URL
                };
                var cloneModuleImageUrl = skillModule.cloneModuleImages();

                dynamic newModuleDetails = null;
                var activityToBeParsed = new List <int>();

                //TODO :  need to uncomment once we found way to use same connection for both dapper and EF
                //using (var transaction = Db.Database.BeginTransaction())
                //{
                //    try
                //    {
                        newModuleId = await CloneModuleAsync(Db, moduleRecord, moduleId, isVersionCreation, userId, toSkillId);
                        await CloneLeaderBoardPointsOverrideAsync(Db, moduleId, newModuleId, skillModule.getLeaderboardEventNameByType());
                        newModuleDetails = UpdateClonedModuleDetails(Db, newModuleId, moduleRecord, cloneModuleImageUrl);

                        activityToBeParsed = CloneActivitiesAndGetActivityToParse(Db, moduleRecord.Module_Activities_Mapping, newModuleId, userId, dbPointer, ref assignmentEvaluatorsPresentInModule);

                        Db.SaveChanges();
                        var authRepo = new AuthRepository();
                        var currentSessionIdentifier = authRepo.getCurrentSessionIdentifier(HttpContext.Current);
                        checkAndCloneModulePrice(Db, currentSessionIdentifier, moduleId, newModuleId);

                        if (newModuleDetails.newModule.Module_Type == (int)ModuleTypes.SELFPACED ||
                                newModuleDetails.newModule.Module_Type == (int)ModuleTypes.CLASSROOM)
                        {
                            cloneAttachedSurvey(moduleId, newModuleId, dbPointer, accessTokenString);
                            clonePreRequisiteModules(Db, moduleId, newModuleId);
                        }
                //        transaction.Commit();
                //    }
                //    catch (Exception ex)
                //    {
                //        transaction.Rollback();
                //        LogHelper.logError("Failed to clone module to new skill", ex, new { moduleId, toSkillId }, dbPointer);
                //        throw;
                //    }
                //}
                if (newModuleDetails.newModule.Module_Type == (int)ModuleTypes.SELFPACED)
                {
                    await CloneCustomEmailNotification(moduleId, newModuleId, userId, dbPointer);
                }

                var dbSettingHelper = UnityConfig.GetService<IDbSettingsHelper>();
                var isGenAiQuizAuthoringEnabled = dbSettingHelper.GetClientEntitlements().WebEntitlements.QuizV2Config.IsGenAiQuizAuthoringEnabled;
                if (isGenAiQuizAuthoringEnabled && activityToBeParsed.Any())
                {
                    ActivityContentParserHelper.ParseActivityContent(newModuleId, newModuleDetails.newModule.Module_Type, activityToBeParsed, dbPointer, accessTokenString);
                }
            }
            IOCContainer
                    .getAll<IModuleEvents>()
                    .ToList()
                    .ForEach(s => s.onModuleCreate(dbPointer, newModuleId));

            return new CloneModuleResponse
            {
                newModuleId = newModuleId,
                assignmentEvaluatorsPresentInModule = assignmentEvaluatorsPresentInModule
            };
        }

        private static async Task CloneCustomEmailNotification(int sourceModuleId, int destinationModuleId, int userId, string dbPointer)
        {
            if (CheckCustomEmailNotificationExists(sourceModuleId, dbPointer))
            {
                var eventConfig = AppHelpers.getEventConfig();

                var data = new
                {
                    data = new
                    {
                        NewModuleId = destinationModuleId,
                        OldModuleId = sourceModuleId,
                        CreatedById = userId
                    }
                };
                try
                {
                    var disprzMessageBase = new DisprzMessage(
                        null,
                        CustomConfigurationProvider.AppSettings("ApiUrl"), "EVENT", "com.selfpacedapi.customemail.action.clone",
                        null, data,
                        new MessageContext(
                            dbPointer, ConfigurationManager.AppSettings["DeploymentRegion"], null, AgentType.BACKEND_PROCESS
                        )
                    );
                    await DisprzEventServiceProvider.CloudEventHelper.PublishEvent(eventConfig.EventGridEndpoint, eventConfig.EventGridKey, disprzMessageBase);
                }
                catch (Exception e)
                {
                    LogHelper.logError(EventCoreConstants.EventHandlerCode + " - Error while publishing Clone of CustomEmailNotification ", e, data, dbPointer);
                    throw e;
                }
            }
        }

        /// <summary>
        /// Check for custom email notification Exists
        /// </summary>
        /// <param name="moduleId"></param>
        /// <param name="dbPointer"></param>
        /// <returns></returns>
        public static bool CheckCustomEmailNotificationExists(int moduleId, string dbPointer)
        {
            var sqlFileHelper = UnityConfig.GetService<ISqlFileHelper>();
            return sqlFileHelper.ExecuteQuery(sqlFileHelper.GetSqlFile()(SQLFileConstants.CheckForCustomEmailNotification), queries =>
            {
                return UnityConfig.GetService<IDapperHelper>().Query<bool>(queries, new { moduleId }, dbPointer);
            });
        }

        private static void cloneAttachedSurvey(int sourceModuleId, int destinationModuleId, string dbPointer, string accessTokenString)
        {
            try
            {
                string evaluationApiUrl = AppHelpers.getExternalConfigUrl(ExternalConfigs.EVALUATIONSERVICEURL, dbPointer);
                var moduleEvaluationDetail = DBModuleEntityHelper.getEvaluationAndRunDetails(dbPointer, accessTokenString, evaluationApiUrl, new List<int> { sourceModuleId });
                if (moduleEvaluationDetail.Any())
                {
                    var evaluationDetailOfModule = moduleEvaluationDetail.Where(a => a.evaluationEntityId == sourceModuleId).FirstOrDefault();
                    if (evaluationDetailOfModule != null)
                    {
                        evaluationApiUrl = $"{evaluationApiUrl}api/evaluation/CloneSurveyToNewModule?sourceEntityId={sourceModuleId}&destinationEntityId={destinationModuleId}";
                        using (var webclient = new WebClient())
                        {
                            webclient.Headers.Add("Content-Type", "application/json");
                            webclient.Headers.Add("Access-Token", accessTokenString);
                            var response = webclient.DownloadString(evaluationApiUrl);
                        }
                    }
                }
            }
            catch (Exception ex)
            {
                LogHelper.logError($"End-of-module standalone survey cloning failed.", ex, new { sourceModule = sourceModuleId, destinationModule = destinationModuleId }, dbPointer);
            }
        }

        public static async Task<List<ModuleAudienceWithMetaTnfo>> GetClassroomAudiences(int batchId, int moduleId, Skilltron_ClientConnection Db)
        {
            var sqlFileHelper = UnityConfig.GetService<ISqlFileHelper>();
            return await sqlFileHelper.ExecuteQuery(sqlFileHelper.GetSqlFile()(SQLFileConstants.GetClassroomAudiences), queries =>
            {
                return UnityConfig.GetService<IDapperHelper>().QueryListAsync<ModuleAudienceWithMetaTnfo>(queries, new { moduleId, batchId }, Db.DbPointer);
            });
        }

        public static async Task<List<int>> GetSessionRecordIds(int batchId, Skilltron_ClientConnection Db)
        {
            var sqlFileHelper = UnityConfig.GetService<ISqlFileHelper>();
            return await sqlFileHelper.ExecuteQuery(sqlFileHelper.GetSqlFile()(SQLFileConstants.GetSessionRecordIds), queries =>
            {
                return UnityConfig.GetService<IDapperHelper>().QueryListAsync<int>(queries, new { batchId }, Db.DbPointer);
            });
        }
        public static async Task<ModuleBatch> GetClassroomBatchRecord(int batchId, Skilltron_ClientConnection Db)
        {
           var batchRecord = await (from batch in Db.Module_Batches
                                    where batch.Batch_Id == batchId
                                    select new ModuleBatch
                                    {
                                        batchId = batch.Batch_Id,
                                        batchName = batch.Batch_Name,
                                        moduleName = batch.Modules.Module_Name,
                                        batchStartDate = batch.Batch_Start_Date,
                                        batchEndDate = batch.Batch_End_Date,
                                        batchStatus = batch.Batch_Status,
                                        batchMetaData = batch.Batch_MetaData
                                    }).FirstOrDefaultAsync();
           return batchRecord;
        }

        /// <summary>
        /// Method used to update classroom attendance
        /// </summary>
        /// <param name="moduleAudience"></param>
        /// <param name="userId"></param>
        /// <param name="dbPointer"></param>
        /// <param name="accessTokenString"></param>
        /// <param name="isLearner"></param>
        /// <returns></returns>
        public static async Task<bool> UpdateClassroomAttendance(ClassRoomModuleAudience moduleAudience, int userId, string dbPointer, string accessTokenString, bool isLearner = false)
        {
            using (var Db = new Skilltron_ClientConnection(dbPointer))
            {
                if (moduleAudience.attendanceToMarkForAllLearners >= 0)
                {
                    var isUpdated = await markAttendanceForAllLearners(moduleAudience.moduleId, userId, moduleAudience.batchId, moduleAudience.sessionId, moduleAudience.attendanceToMarkForAllLearners, Db);
                    return true;
                }

                if (moduleAudience.toMarkUnmarkedUsersAsAbsent)
                {
                    await markUnmarkedUsersAsAbsent(moduleAudience.moduleId, moduleAudience.batchId, moduleAudience.sessionId, userId, 1, Db);
                    return true;
                }

                List<ModuleAudienceWithMetaTnfo> audiences = await GetClassroomAudiences(moduleAudience.batchId, moduleAudience.moduleId, Db);
                ModuleBatch batchRecord = await GetClassroomBatchRecord(moduleAudience.batchId, Db);
                List<int> batchSessions = await GetSessionRecordIds(moduleAudience.batchId, Db);

                var batchIds = new List<int>();
                var skillId = audiences[0].skillId;
                var moduleMetaString = audiences[0].moduleMeta;
                var moduleMeta = JsonConvert.DeserializeObject<ClassRoomMetaData>(moduleMetaString);

                batchRecord.batchStartDate = AppHelpers.getDateInUTCFormatForClient(batchRecord.batchStartDate);
                batchRecord.batchEndDate = AppHelpers.getDateInUTCFormatForClient(batchRecord.batchEndDate);

                var subscribers = IOCContainer.getAll<IApplicationEvents>();
                var eventConfig = AppHelpers.getEventConfig();

                var currUser = DBEntityHelper.getLoggedInUser(userId, Db);
                var isSurveySubmissionImportant = false;
                var isAllSessionAttendanceImportant = false;
                var moduleConfiguration = AppHelpers.getPlatformModuleConfiguration(Db);
                if (moduleConfiguration != null)
                {
                    isAllSessionAttendanceImportant = moduleConfiguration.ClassroomModuleConfig.ConsiderAllSessionAttendanceForBatchCompletion;
                    isSurveySubmissionImportant = moduleConfiguration.ClassroomModuleConfig.CompletionOnlyOnSurveySubmission;
                }

                var surveyDetails = DBEntityHelper.getSurveyDetailsOfModule(dbPointer, moduleAudience.moduleId, moduleAudience.classRoomAudiences.Select(a => a.participantId).ToList(), accessTokenString, moduleAudience.batchId);
                List<List<ClassRoomAudienceDetail>> participantChunks = AppHelpers.ListPartitionToChunks<ClassRoomAudienceDetail>(moduleAudience.classRoomAudiences, 500);

                // Stores the list of present and absent users for each session.
                // Key: Session ID
                // Value: List of User IDs who are present or absent in that session.
                var presentUsers = new Dictionary<int, List<int>>();
                var absentUsers = new Dictionary<int, List<int>>();
                bool isAttendanceUpdated = false;

                for (int i = 0; i < participantChunks.Count; i++)
                {
                    List<ModuleAudience> lstaudienceToUpdate = new List<ModuleAudience>() { };
                    var audiencesToNotifyPostReads = new List<int>();
                    var attendanceUpdateUserObjects = new List<AttendanceMarkingEventUserObject>();
                    var audienceIds = new List<int>();
                    var absentUsersInBatch = new List<int>();
                    var presentUsersInBatch = new List<int>();
                    var stateChangedAudienceIds = new List<int>();
                    List<int> moduleAudiencesToSetTimeSpent = new List<int>();
                    var audienceToUpdateNotification = new List<int>();
                    var userAttendance = new List<ILTAudienceAttendance>();

                    // Dictionary to store Session - List of Users pair for AuditLog purpose
                    var sessionIdToLog = new Dictionary<int, List<int>>();

                    foreach (var classRoomAudience in participantChunks[i])
                    {
                        var audienceToUpdate = audiences.Where(a => a.userId == classRoomAudience.participantId).FirstOrDefault();
                        var audienceUserName = audienceToUpdate.userName;
                        var isCompleted = audienceToUpdate.isCompleted;
                        
                        var participationLog = (!string.IsNullOrEmpty(audienceToUpdate.participationLog))
                            ? JsonConvert.DeserializeObject<ClassRoomParticipationLog>(audienceToUpdate.participationLog)
                            : new ClassRoomParticipationLog();
                        var existingParticipationLog = new ParticipantLogRequest();

                        var audienceAttendance = !string.IsNullOrEmpty(classRoomAudience.participationLog)
                            ? JsonConvert.DeserializeObject<ParticipantLogRequest>(classRoomAudience.participationLog)
                            : new ParticipantLogRequest();
                        audienceAttendance.sessionParticipationLog = audienceAttendance.sessionParticipationLog.Where(a => batchSessions.Contains(a.sessionId)).ToList();

                        #region Primary Batch Processing
                        if (participationLog.batchId == moduleAudience.batchId)
                        {
                            existingParticipationLog = (!string.IsNullOrEmpty(audienceToUpdate.participationLog)) ? JsonConvert.DeserializeObject<ParticipantLogRequest>(audienceToUpdate.participationLog) : new ParticipantLogRequest();

                            #region Batch with no sessions
                            if (!audienceAttendance.sessionParticipationLog.Any())
                            {
                                if (existingParticipationLog.isByQrCode == false)
                                {
                                    participationLog.attendance = audienceAttendance.attendance;
                                    participationLog.scannedOn = audienceAttendance.scannedOn;
                                    participationLog.isByQrCode = audienceAttendance.scannedOn != null;
                                    participationLog.sessionParticipationLog = audienceAttendance.sessionParticipationLog;
                                    participationLog.userName = audienceAttendance.userName;

                                    //AuditLog for Classroom Attendance Marking - Checking audienceAttence.sessionParticipationLog count to check whether the classroom's batch has session or not,
                                    //if it has session, then we add validation for 1st submission scenario, attendance is not unmarked, then add session to log. If no session, then we use key '0' for no session and check whether the learnedId is present or not and add accordingly.
                                    addInitialLogValueForAudienceAttendanceLog(audienceAttendance.sessionParticipationLog, sessionIdToLog, classRoomAudience.participantId, existingParticipationLog.attendance, audienceAttendance.attendance);
                                }
                                participationLog.comments = audienceAttendance.comments;
                            }
                            #endregion

                            #region Batch with sessions
                            else
                            {
                                var sessionParticipationLogs = !string.IsNullOrEmpty(classRoomAudience.participationLog) ? JsonConvert.DeserializeObject<ClassRoomParticipationLog>(classRoomAudience.participationLog) : new ClassRoomParticipationLog();
                                sessionParticipationLogs.sessionParticipationLog = sessionParticipationLogs.sessionParticipationLog.Where(a => batchSessions.Contains(a.sessionId)).ToList();
                                foreach (var sessionLog in sessionParticipationLogs.sessionParticipationLog.ToList())
                                {
                                    #region Session attendance update (updating already saved records)
                                    var existingSessionLog = existingParticipationLog.sessionParticipationLog.FirstOrDefault(a => a.sessionId == sessionLog.sessionId);
                                    if (existingSessionLog != null)
                                    {
                                        var indexToBeUpdated = existingParticipationLog.sessionParticipationLog.IndexOf(existingSessionLog);
                                        if (existingSessionLog.isByQrCode == false)
                                        {
                                            //Validations for Auditlog - classroom attendance marking - adding (sessionId - List of learnerId) pair, if the attendance marking has changed by trainer
                                            checkAndAddLogValueForAudienceAttendanceLog(sessionIdToLog, classRoomAudience.participantId, sessionLog.sessionId, existingSessionLog.attendance, sessionLog.attendance);
                                            existingParticipationLog.sessionParticipationLog[indexToBeUpdated] = sessionLog;
                                            AddAttendanceIfChanged(sessionLog.sessionId, classRoomAudience.participantId, existingSessionLog.attendance, sessionLog.attendance, presentUsers, absentUsers, out bool updated);
                                            isAttendanceUpdated = isAttendanceUpdated || updated;
                                        }
                                        if(sessionLog?.comments != null && existingParticipationLog?.sessionParticipationLog[indexToBeUpdated] != null)
                                        {
                                            existingParticipationLog.sessionParticipationLog[indexToBeUpdated].comments = sessionLog.comments;
                                        }
                                    }
                                    #endregion

                                    #region Session attendance first save
                                    else
                                    {
                                        //Adding new session and learnerId to sessionIdToLog
                                        addLogValueForAudienceAttendanceLog(sessionIdToLog, classRoomAudience.participantId, sessionLog.sessionId);
                                        existingParticipationLog.sessionParticipationLog.Add(sessionLog);
                                        AddAttendanceIfChanged(sessionLog.sessionId, classRoomAudience.participantId, null, sessionLog.attendance, presentUsers, absentUsers, out bool updated);
                                        isAttendanceUpdated = isAttendanceUpdated || updated;
                                    }
                                    #endregion
                                }
                                participationLog.sessionParticipationLog = existingParticipationLog.sessionParticipationLog;
                            }
                            #endregion
                            audienceToUpdate.participationLog = JsonConvert.SerializeObject(participationLog);
                        }
                        #endregion

                        #region Secondary Batch Processing
                        else
                        {
                            var existingAdditionalParticipationLog = participationLog.additionalParticipationLogs.FirstOrDefault(a => a.batchId == moduleAudience.batchId);
                            // Assigning additional participation log as participation log to check the previous attendance below.
                            existingParticipationLog = existingAdditionalParticipationLog;
                            if (existingAdditionalParticipationLog != null)
                            {
                                #region Batch with no sessions
                                if (!audienceAttendance.sessionParticipationLog.Any())
                                {
                                    var indexToBeUpdated = participationLog.additionalParticipationLogs.IndexOf(existingAdditionalParticipationLog);
                                    if (existingAdditionalParticipationLog.isByQrCode == false)
                                    {
                                        participationLog.additionalParticipationLogs[indexToBeUpdated] = audienceAttendance;
                                    }
                                    if(audienceAttendance?.comments != null && participationLog?.additionalParticipationLogs[indexToBeUpdated] != null)
                                    {
                                        participationLog.additionalParticipationLogs[indexToBeUpdated].comments = audienceAttendance.comments;
                                    }
                                    addInitialLogValueForAudienceAttendanceLog(audienceAttendance.sessionParticipationLog, sessionIdToLog, classRoomAudience.participantId, existingParticipationLog.attendance, audienceAttendance.attendance);
                                }
                                #endregion

                                #region Batch with sessions
                                else
                                {
                                    var sessionParticipationLogs = !string.IsNullOrEmpty(classRoomAudience.participationLog) ? JsonConvert.DeserializeObject<ClassRoomParticipationLog>(classRoomAudience.participationLog) : new ClassRoomParticipationLog();
                                    sessionParticipationLogs.sessionParticipationLog = sessionParticipationLogs.sessionParticipationLog.Where(a => batchSessions.Contains(a.sessionId)).ToList();

                                    foreach (var sessionLog in sessionParticipationLogs.sessionParticipationLog.ToList())
                                    {
                                        #region Session attendance update (updating already saved records)
                                        var existingLog = existingAdditionalParticipationLog.sessionParticipationLog.FirstOrDefault(a => a.sessionId == sessionLog.sessionId);
                                        if (existingLog != null)
                                        {
                                            var indexToBeUpdated = existingAdditionalParticipationLog.sessionParticipationLog.IndexOf(existingLog);
                                            existingAdditionalParticipationLog.sessionParticipationLog[indexToBeUpdated] = sessionLog;
                                            var indexOfParticipationLog = participationLog.additionalParticipationLogs.IndexOf(existingAdditionalParticipationLog);
                                            if (existingLog.isByQrCode == false)
                                            {
                                                participationLog.additionalParticipationLogs[indexOfParticipationLog] = existingAdditionalParticipationLog;
                                                checkAndAddLogValueForAudienceAttendanceLog(sessionIdToLog, classRoomAudience.participantId, sessionLog.sessionId, existingLog.attendance, sessionLog.attendance);
                                                AddAttendanceIfChanged(sessionLog.sessionId, classRoomAudience.participantId, existingLog.attendance, sessionLog.attendance, presentUsers, absentUsers, out bool updated);
                                                isAttendanceUpdated = isAttendanceUpdated || updated;
                                            }
                                            if(existingAdditionalParticipationLog?.comments != null && participationLog?.additionalParticipationLogs[indexOfParticipationLog] != null)
                                            {
                                                participationLog.additionalParticipationLogs[indexOfParticipationLog].comments = existingAdditionalParticipationLog.comments;
                                            }
                                        }
                                        #endregion

                                        #region Session attendance first save
                                        else
                                        {
                                            var indexOfParticipationLog = participationLog.additionalParticipationLogs.IndexOf(existingAdditionalParticipationLog);
                                            existingAdditionalParticipationLog.sessionParticipationLog.Add(sessionLog);
                                            participationLog.additionalParticipationLogs[indexOfParticipationLog] = existingAdditionalParticipationLog;
                                            addLogValueForAudienceAttendanceLog(sessionIdToLog, classRoomAudience.participantId, sessionLog.sessionId);
                                            AddAttendanceIfChanged(sessionLog.sessionId, classRoomAudience.participantId, null, sessionLog.attendance, presentUsers, absentUsers, out bool updated);
                                            isAttendanceUpdated = isAttendanceUpdated || updated;
                                        }
                                        #endregion
                                    }
                                }
                                #endregion
                                audienceToUpdate.participationLog = JsonConvert.SerializeObject(participationLog);
                            }
                        }
                        #endregion

                        if (batchRecord.batchStatus == (int)ModuleStates.COMPLETED)
                        {
                            var isUserMarkedAsPresent = false; var currentAttendance = false;
                            if (existingParticipationLog != null)
                            {
                                if (existingParticipationLog.sessionParticipationLog.Any())
                                {
                                    existingParticipationLog.sessionParticipationLog.ForEach(sessionLog =>
                                    {
                                        if (sessionLog.attendance == (int)Attendance.PRESENT)
                                        {
                                            isUserMarkedAsPresent = true;
                                        }
                                    });
                                }
                                else if (existingParticipationLog.attendance == (int)Attendance.PRESENT)
                                {
                                    isUserMarkedAsPresent = true;
                                }
                            }
                            if (audienceAttendance.sessionParticipationLog.Any())
                            {
                                currentAttendance = audienceAttendance.isLearnerPresentInSessions(audienceAttendance.sessionParticipationLog, isAllSessionAttendanceImportant);
                            }
                            else if (audienceAttendance.attendance == (int)Attendance.PRESENT)
                            {
                                currentAttendance = true;
                            }

                            var currentAudienceMeta = JsonConvert.DeserializeObject<AudienceMetaInfo>(classRoomAudience.metaInfo);
                            var audienceMeta = JsonConvert.DeserializeObject<ClassroomAudienceMeta>(audienceToUpdate.audienceMeta);
                            var isLatestBatch = audienceMeta.batchId == moduleAudience.batchId;

                            var isPresentAndSurveySubmitted = currentAttendance;

                            if (isSurveySubmissionImportant && surveyDetails.isSurveyAvailable)
                            {
                                var surveySubmissionAvailable = surveyDetails.userSubmissionStatus.Where(a => a.userId == classRoomAudience.participantId && isCompleted).Any();
                                isPresentAndSurveySubmitted = currentAttendance && surveySubmissionAvailable;
                            }

                            if (!currentAttendance)
                            {
                                currentAudienceMeta.webhookResponse = "";

                                if (isLatestBatch)
                                {
                                    audienceToUpdate.isCompleted = false;
                                    audienceToUpdate.completionPercentage = 0;
                                    audienceToUpdate.startedOn = null;
                                    audienceToUpdate.completedOn = null;
                                    audienceMeta.enrollmentType = currentAudienceMeta.enrollmentType;
                                    audienceMeta.participantMode = currentAudienceMeta.participantMode;
                                    audienceMeta.webhookResponse = currentAudienceMeta.webhookResponse;
                                    audienceToUpdate.audienceMeta = JsonConvert.SerializeObject(audienceMeta);
                                }
                                else
                                {
                                    var existingMeta = audienceMeta.additionalBatches.FirstOrDefault(a => a.batchId == moduleAudience.batchId);
                                    var index = audienceMeta.additionalBatches.IndexOf(existingMeta);
                                    audienceMeta.additionalBatches[index] = currentAudienceMeta;
                                    audienceToUpdate.audienceMeta = JsonConvert.SerializeObject(audienceMeta);
                                }
                            }
                            else
                            {
                                var surveySubmissionAvailable = surveyDetails.userSubmissionStatus.Where(a => a.userId == classRoomAudience.participantId && isCompleted).Any();
                                if (surveyDetails.isSurveyAvailable && !surveySubmissionAvailable)
                                {
                                    if (currentAttendance)
                                    {
                                        presentUsersInBatch.Add(classRoomAudience.participantId);
                                    }
                                    if (!isUserMarkedAsPresent && currentAttendance)
                                    {
                                        audienceIds.Add(classRoomAudience.participantId);
                                    }
                                }
                            }

                            if (!currentAttendance)
                            {
                                absentUsersInBatch.Add(classRoomAudience.participantId);
                                if (isUserMarkedAsPresent)
                                {
                                    stateChangedAudienceIds.Add(classRoomAudience.participantId);
                                }
                            }
                            else
                            {
                                audienceToUpdateNotification.Add(classRoomAudience.participantId);
                            }
                            if (isLatestBatch && audienceToUpdate.completedOn == null && (audienceToUpdate.isCompleted || isPresentAndSurveySubmitted))
                            {
                                audienceToUpdate.isCompleted = true;
                                audienceToUpdate.completionPercentage = 100;
                                audienceToUpdate.startedOn = batchRecord.batchStartDate;
                                audienceToUpdate.completedOn = batchRecord.batchEndDate;

                                audiencesToNotifyPostReads.Add(classRoomAudience.participantId);
                            }

                            if (isLatestBatch && isPresentAndSurveySubmitted)
                            {
                                audienceToUpdate.isCompleted = true;
                                audienceToUpdate.completionPercentage = 100;
                                audienceToUpdate.startedOn = batchRecord.batchStartDate;
                                audienceToUpdate.completedOn = batchRecord.batchEndDate;
                            }
                            var isAbsent = false;
                            if (isLatestBatch)
                            {
                                isAbsent = !currentAttendance;
                            }
                            attendanceUpdateUserObjects.Add(new AttendanceMarkingEventUserObject
                            {
                                UserId = audienceToUpdate.userId,
                                dbPointer = currUser.dbPointer,
                                UserName = audienceUserName,
                                isAbsent = isAbsent
                            });

                            moduleAudiencesToSetTimeSpent.Add(audienceToUpdate.userId);
                        }

                        audienceToUpdate.audienceMeta.Replace("'", "''");
                        audienceToUpdate.participationLog.Replace("'", "''");

                        lstaudienceToUpdate.Add(audienceToUpdate);

                        var isCompleteUpdated = audienceToUpdate.isCompleted;
                        if (isCompleted != isCompleteUpdated)
                        {
                            userAttendance.Add(new ILTAudienceAttendance { userId = audienceToUpdate.userId, attendance = (int)audienceAttendance.attendance });
                        }
                    }

                    if (lstaudienceToUpdate.Count() > 0)
                    {
                        var sqlFileHelper = UnityConfig.GetService<ISqlFileHelper>();
                        sqlFileHelper.ExecuteQuery(sqlFileHelper.GetSqlFile()(SQLFileConstants.UpdateClassroomModuleAudience), queries =>
                        {
                            return UnityConfig.GetService<IDapperHelper>().Execute(queries, new { updatejson = JsonConvert.SerializeObject(lstaudienceToUpdate) }, dbPointer);
                        });
                        int OFFSET = 0;
                        int LIMIT = 500;
                        while (OFFSET < lstaudienceToUpdate.Count)
                        {
                            var selectedUserLogs = lstaudienceToUpdate.Skip(OFFSET).Take(LIMIT).ToList();
                            LogHelper.logDebug("updated classRoomModuleAudienece before event call", new { selectedUserLogs, moduleAudiencesToSetTimeSpent, moduleAudience.moduleId, batchRecord.batchId, isLearner }, dbPointer);
                            OFFSET += LIMIT;
                        }
                    }
                    if (userAttendance.Any())
                    {
                        await DBEntityHelper.updateILTChangesToJourneyByUsers(moduleAudience.moduleId, dbPointer, userAttendance, accessTokenString);
                    }

                    if (isAttendanceUpdated)
                    {
                        DBEntityHelper.UpdateAttendanceMarkedDetails(moduleAudience.sessionId, userId, dbPointer);
                    }

                    await ProcessUserAttendanceNotifications(presentUsers, moduleAudience.moduleId, userId, NotificationTrigger.OnAttendancePresent, eventConfig, dbPointer);
                    await ProcessUserAttendanceNotifications(absentUsers, moduleAudience.moduleId, userId, NotificationTrigger.OnAttendanceAbsent, eventConfig, dbPointer);

                    //Auditlog for Classroom Attendance Marking
                    addAuditLogForAudienceAttendanceMarking(sessionIdToLog, moduleAudience.moduleId, moduleAudience.batchId, currUser.UserId, Db, dbPointer);

                    var dataToUpdateAudienceAttendance = new
                    {
                        userId,
                        skillId,
                        accessTokenString,
                        currUser,
                        dbPointer = dbPointer?.ToLower() ?? string.Empty,
                        batchId = moduleAudience.batchId,
                        moduleId = moduleAudience.moduleId,
                        participantIds = participantChunks[i].Select(a => a.participantId).ToList(),
                        audiencesToNotifyPostReads,
                        attendanceUpdateUserObjects,
                        audienceIds,
                        surveyDetails.isSurveyAvailable,
                        presentUsersInBatch,
                        absentUsersInBatch,
                        surveyDetails.userSubmissionStatus,
                        stateChangedAudienceIds,
                        moduleAudiencesToSetTimeSpent,
                        audienceToUpdateNotification,
                        task = "update-classroom-audience-attendance",
                    };

                    try
                    {
                        var disprzMessageBase = new DisprzMessage(null, CustomConfigurationProvider.AppSettings("ApiUrl"),"EVENT",
                            "com.skilltronapi.update.classroom.audience-attendance", null, dataToUpdateAudienceAttendance,
                            new MessageContext(dbPointer, ConfigurationManager.AppSettings["DeploymentRegion"], userId, AgentType.WEB_UI)
                        );
                        await DisprzEventServiceProvider.CloudEventHelper.PublishEvent(eventConfig.EventGridEndpoint, eventConfig.EventGridKey, disprzMessageBase);
                    }
                    catch (Exception e)
                    {
                        LogHelper.logError(EventCoreConstants.EventHandlerCode + " - Error while perfoming update classroom audience attendance", e);
                    }
                }
                if (moduleAudience.syncStatus > 0)
                {
                    DBEntityHelper.UpdateSyncStatus(moduleAudience.sessionId, moduleAudience.syncStatus, Db.DbPointer);
                }

            }

            return true;
        }

        /// <summary>
        /// Adds the user to presentUsers or absentUsers dictionary
        /// only if attendance status has changed and the new status is PRESENT or ABSENT.
        /// </summary>
        private static void AddAttendanceIfChanged(
             int sessionId,
             int userId,
             int? oldAttendance,
             int? newAttendance,
             Dictionary<int, List<int>> presentUsers,
             Dictionary<int, List<int>> absentUsers,
             out bool attendanceChanged)
        {
            attendanceChanged = oldAttendance != newAttendance;

            if (!attendanceChanged || newAttendance == (int)Attendance.UNMARKED)
                return;

            var targetDict = newAttendance == (int)Attendance.PRESENT ? presentUsers : absentUsers;

            if (!targetDict.TryGetValue(sessionId, out var userList))
            {
                userList = new List<int>();
                targetDict[sessionId] = userList;
            }

            userList.Add(userId);
        }

        public static async Task<bool> markUnmarkedUsersAsAbsent(int moduleId, int batchId, int sessionId, int userId, int attendance, Skilltron_ClientConnection Db)
        {
            try
            {
                var sqlFileHelper = UnityConfig.GetService<ISqlFileHelper>();
                var audiences = sqlFileHelper.ExecuteQuery(sqlFileHelper.GetSqlFile()(SQLFileConstants.GetUnmarkedUserDetails), queries =>
                {
                    return UnityConfig.GetService<IDapperHelper>().QueryList<ModuleAudienceWithMetaTnfo>(queries, new { moduleId, batchId, sessionId }, Db.DbPointer);
                });

                var eventConfig = AppHelpers.getEventConfig();
                string cacheKeyNameForAttendanceMarking = $"AttendanceMarking~{Db.DbPointer.ToLower()}~{batchId}-{sessionId}";
                RedisHelper.saveItem(cacheKeyNameForAttendanceMarking, ((int)ConversionStatus.IN_PROGRESS).ToString());
               // markAttendanceForLearners(moduleId, batchId, sessionId, 1, audiences, Db.DbPointer, userId);
                var dataToUpdateAudienceAttendance = new
                {
                    moduleId,
                    batchId,
                    sessionId,
                    userId
                };
                try
                {
                    var disprzMessageBase = new DisprzMessage(null, CustomConfigurationProvider.AppSettings("ApiUrl"), "EVENT",
                        "com.skilltronapi.update.classroom.unmarked-audience-attendance-absent", null, dataToUpdateAudienceAttendance,
                        new MessageContext(Db.DbPointer, ConfigurationManager.AppSettings["DeploymentRegion"], userId, AgentType.WEB_UI)
                    );
                    await DisprzEventServiceProvider.CloudEventHelper.PublishEvent(eventConfig.EventGridEndpoint, eventConfig.EventGridKey, disprzMessageBase);
                }
                catch (Exception e)
                {
                    LogHelper.logError(EventCoreConstants.EventHandlerCode + " - Error while perfoming update classroom unmarked audience attendance as absent", e);
                }


                return true;

            }
            catch (Exception ex)
            {
                LogHelper.logError("Error while marking attendance for learners as absent", ex, new
                {
                    moduleId = moduleId,
                    batchId = batchId,
                    sessionId = sessionId
                }, Db.DbPointer);
                return false;

            }
        }
        public static async Task<bool> markAttendanceForAllLearners(int moduleId, int userId, int batchId, int sessionId, int attendance, Skilltron_ClientConnection Db)
        {
            try
            {
                var isSyncTypeUpdated = DBEntityHelper.UpdateSyncType(sessionId, (int)syncTypes.MANUAL, Db.DbPointer);
                var isAttendanceUpdated = DBEntityHelper.UpdateAttendanceMarkedDetails(sessionId, userId, Db.DbPointer);
                List<ModuleAudienceWithMetaTnfo> audiences = await GetClassroomAudiences(batchId, moduleId, Db);
                markAttendanceForLearners(moduleId, batchId, sessionId, attendance, audiences, Db.DbPointer, userId);
                return true;
            }
            catch (Exception ex)
            {
                LogHelper.logError("Error while marking attendance for learners", ex, new
                {
                    moduleId = moduleId,
                    batchId = batchId,
                    sessionId = sessionId
                }, Db.DbPointer);
                return false;
            }

        }

        public static void markAttendanceForLearners(int moduleId, int batchId, int sessionId, int attendance, List<ModuleAudienceWithMetaTnfo> audiences, string dbPointer, int userId)
        {
            try
            {
                List<List<ModuleAudienceWithMetaTnfo>> participantChunks = AppHelpers.ListPartitionToChunks<ModuleAudienceWithMetaTnfo>(audiences, 500);
                for (int i = 0; i < participantChunks.Count; i++)
                {
                    List<ModuleAudience> lstaudienceToUpdate = new List<ModuleAudience>() { };
                    foreach (var classRoomAudience in participantChunks[i])
                    {
                        var participationLog = (!string.IsNullOrEmpty(classRoomAudience.participationLog)) ? JsonConvert.DeserializeObject<ClassRoomParticipationLog>(classRoomAudience.participationLog) : new ClassRoomParticipationLog();
                        var existingParticipationLog = new ParticipantLogRequest();

                        var audienceAttendance = !string.IsNullOrEmpty(classRoomAudience.participationLog) ? JsonConvert.DeserializeObject<ParticipantLogRequest>(classRoomAudience.participationLog) : new ParticipantLogRequest();
                        if (audienceAttendance.batchId == batchId)
                        {
                            existingParticipationLog = (!string.IsNullOrEmpty(classRoomAudience.participationLog)) ? JsonConvert.DeserializeObject<ParticipantLogRequest>(classRoomAudience.participationLog) : new ParticipantLogRequest();


                            var sessionParticipationLogs = !string.IsNullOrEmpty(classRoomAudience.participationLog) ? JsonConvert.DeserializeObject<ClassRoomParticipationLog>(classRoomAudience.participationLog) : new ClassRoomParticipationLog();
                            sessionParticipationLogs.sessionParticipationLog = audienceAttendance.sessionParticipationLog.Where(a => a.sessionId == sessionId).ToList();
                            foreach (var sessionLog in sessionParticipationLogs.sessionParticipationLog.ToList())
                            {
                                var existingSessionLog = existingParticipationLog.sessionParticipationLog.FirstOrDefault(a => a.sessionId == sessionLog.sessionId);
                                if (existingSessionLog != null)
                                {
                                    var indexToBeUpdated = existingParticipationLog.sessionParticipationLog.IndexOf(existingSessionLog);
                                    if (existingSessionLog.isByQrCode == false)
                                    {
                                        sessionLog.attendance = attendance;
                                        existingParticipationLog.sessionParticipationLog[indexToBeUpdated] = sessionLog;
                                    }
                                }
                            }
                            if (!sessionParticipationLogs.sessionParticipationLog.Any())
                            {
                                existingParticipationLog.sessionParticipationLog.Add(new ParticipantSessionLog
                                {
                                    attendance = attendance,
                                    scannedOn = null,
                                    isByQrCode = false,
                                    comments = "",
                                    sessionId = sessionId
                                });
                            }
                            participationLog.sessionParticipationLog = existingParticipationLog.sessionParticipationLog;

                            classRoomAudience.participationLog = JsonConvert.SerializeObject(participationLog);
                        }
                        else
                        {
                            var existingAdditionalParticipationLog = participationLog.additionalParticipationLogs.FirstOrDefault(a => a.batchId == batchId);
                            existingParticipationLog = existingAdditionalParticipationLog;
                            if (existingAdditionalParticipationLog != null)
                            {
                                if (!existingAdditionalParticipationLog.sessionParticipationLog.Any())
                                {
                                    var indexToBeUpdated = participationLog.additionalParticipationLogs.IndexOf(existingAdditionalParticipationLog);
                                    existingAdditionalParticipationLog.sessionParticipationLog.Add(new ParticipantSessionLog
                                    {
                                        attendance = attendance,
                                        scannedOn = null,
                                        isByQrCode = false,
                                        comments = "",
                                        sessionId = sessionId
                                    });
                                    participationLog.additionalParticipationLogs[indexToBeUpdated] = existingAdditionalParticipationLog;
                                }
                                else
                                {
                                    var sessionParticipationLogToBeUpdated = existingAdditionalParticipationLog.sessionParticipationLog.Where(a => a.sessionId == sessionId).ToList();
                                    foreach (var sessionLog in sessionParticipationLogToBeUpdated.ToList())
                                    {
                                        var existingLog = existingAdditionalParticipationLog.sessionParticipationLog.FirstOrDefault(a => a.sessionId == sessionId);
                                        if (existingLog != null)
                                        {
                                            var indexToBeUpdated = existingAdditionalParticipationLog.sessionParticipationLog.IndexOf(existingLog);
                                            sessionLog.attendance = attendance;
                                            existingAdditionalParticipationLog.sessionParticipationLog[indexToBeUpdated] = sessionLog;
                                            var indexOfParticipationLog = participationLog.additionalParticipationLogs.IndexOf(existingAdditionalParticipationLog);
                                            if (existingLog.isByQrCode == false)
                                            {
                                                participationLog.additionalParticipationLogs[indexOfParticipationLog] = existingAdditionalParticipationLog;

                                            }
                                        }
                                        else
                                        {
                                            var indexOfParticipationLog = participationLog.additionalParticipationLogs.IndexOf(existingAdditionalParticipationLog);
                                            existingAdditionalParticipationLog.sessionParticipationLog.Add(sessionLog);
                                            participationLog.additionalParticipationLogs[indexOfParticipationLog] = existingAdditionalParticipationLog;
                                        }
                                    }
                                    if (!sessionParticipationLogToBeUpdated.Any())
                                    {
                                        var indexToBeUpdated = participationLog.additionalParticipationLogs.IndexOf(existingAdditionalParticipationLog);
                                        existingAdditionalParticipationLog.sessionParticipationLog.Add(new ParticipantSessionLog
                                        {
                                            attendance = attendance,
                                            scannedOn = null,
                                            isByQrCode = false,
                                            comments = "",
                                            sessionId = sessionId
                                        });
                                        participationLog.additionalParticipationLogs[indexToBeUpdated] = existingAdditionalParticipationLog;
                                    }
                                }
                                classRoomAudience.participationLog = JsonConvert.SerializeObject(participationLog);
                            }
                        }
                        lstaudienceToUpdate.Add(classRoomAudience);


                    }
                    if (lstaudienceToUpdate.Count() > 0)
                    {
                        var sqlFileHelper = UnityConfig.GetService<ISqlFileHelper>();
                        sqlFileHelper.ExecuteQuery(sqlFileHelper.GetSqlFile()(SQLFileConstants.UpdateParticipationLog), queries =>
                        {
                            return UnityConfig.GetService<IDapperHelper>().Execute(queries, new { updatejson = JsonConvert.SerializeObject(lstaudienceToUpdate) }, dbPointer);
                        });
                    }
                    DBEntityHelper.UpdateAttendanceMarkedDetails(sessionId, userId, dbPointer);
                }
                string cacheKeyNameForAttendanceMarking = $"AttendanceMarking~{dbPointer.ToLower()}~{batchId}-{sessionId}";
                RedisHelper.removeItem(cacheKeyNameForAttendanceMarking);
            }
            catch (Exception ex)
            {
                LogHelper.logError("Error while marking attendance for learners", ex, new
                {
                    moduleId = moduleId,
                    batchId = batchId,
                    sessionId = sessionId
                }, dbPointer);

            }
        }

        private static async Task ProcessUserAttendanceNotifications(Dictionary<int, List<int>> userAttendance, int moduleId, int userId, NotificationTrigger trigger, EventConfig eventConfig, string dbPointer)
        {
            const int batchSize = 500;

            foreach (var kvp in userAttendance)
            {
                int sessionId = kvp.Key;
                List<int> userIds = kvp.Value;

                var userChunks = userIds
                    .Select((curUserId, index) => new { userId = curUserId, index })
                    .GroupBy(x => x.index / batchSize)
                    .Select(g => g.Select(x => x.userId).ToList());

                foreach (var chunk in userChunks)
                {
                    var data = new
                    {
                        data = new
                        {
                            moduleId = moduleId,
                            sessionId = sessionId,
                            trigger = trigger.ToString(),
                            userIds = chunk
                        }
                    };

                    var disprzMessageBase = new DisprzMessage(
                        null,
                        CustomConfigurationProvider.AppSettings("ApiUrl"),
                        "EVENT",
                        "com.selfpacedapi.customemail.action.instant_trigger",
                        null,
                        data,
                        new MessageContext(
                            dbPointer,
                            ConfigurationManager.AppSettings["DeploymentRegion"],
                            userId,
                            AgentType.WEB_UI
                        )
                    );

                    await DisprzEventServiceProvider.CloudEventHelper.PublishEvent(
                        eventConfig.EventGridEndpoint,
                        eventConfig.EventGridKey,
                        disprzMessageBase
                    );
                }
            }
        }

        public static async Task ProcessUpdateClassroomAudienceAttendance(int userId, int skillId, int moduleId, int batchId, string accessTokenString, MinimalisticUser currUser, string dbPointer, List<int> participantIds,
                                                                  List<int> audiencesToNotifyPostReads, List<AttendanceMarkingEventUserObject> attendanceUpdateUserObjects, List<int> audienceIds,
                                                                  bool isSurveyAvailable, List<int> presentUsersInBatch, List<int> absentUsersInBatch, List<EvaluationUserRunStatus> userSubmissionStatus,
                                                                  List<int> stateChangedAudienceIds, List<int> moduleAudiencesToSetTimeSpent, List<int> audienceToUpdateNotification)
        {
            List<ModuleAudienceWithMetaTnfo> audiences = null;
            ModuleBatch batchRecord = null;

            using (var Db = new Skilltron_ClientConnection(dbPointer))
            {
                batchRecord = await GetClassroomBatchRecord(batchId, Db);
                if (batchRecord == null)
                {
                    LogHelper.logInfo($"ClassroomAudienceAttendance event post attendance processing stopped because of batchRecord null for moduleId {moduleId} - batchId - {batchId} skillId - {skillId} and dbPointer = {dbPointer}", null, dbPointer);
                    return;
                }
                audiences = await GetClassroomAudiences(batchId, moduleId, Db);
                if (audiences.Count == 0)
                {
                    LogHelper.logInfo($"ClassroomAudienceAttendance event post attendance processing stopped because of audiences null for moduleId {moduleId} - batchId - {batchId} skillId - {skillId} and dbPointer = {dbPointer}", null, dbPointer);
                    return;
                }

            }
            var moduleMetaString = audiences[0].moduleMeta;
            var moduleMeta = JsonConvert.DeserializeObject<ClassRoomMetaData>(moduleMetaString);

            var subscribers = IOCContainer.getAll<IApplicationEvents>();
            var iLTLogHelper = new ILTLogHelper();

            foreach (var userObject in attendanceUpdateUserObjects)
            {
                var userRecord = new MinimalisticUser
                {
                    UserId = userObject.UserId,
                    dbPointer = currUser.dbPointer,
                    UserName = userObject.UserName
                };
                if (moduleMeta.trainingType == (int)TrainingTypes.EXTERNAL)
                {
                    foreach (var s in subscribers)
                    {
                        s.onExternalILTAttendanceMarked(userRecord, moduleId, batchRecord.batchId, batchRecord.batchStartDate.HasValue ? (DateTime)batchRecord.batchStartDate : DateTime.UtcNow, batchRecord.batchEndDate.HasValue ? (DateTime)batchRecord.batchEndDate : DateTime.UtcNow, userObject.isAbsent);
                    }
                }
                else
                {
                    foreach (var s in subscribers)
                    {
                        await s.onAttendanceMarked(userRecord, moduleId, batchRecord.batchId, batchRecord.batchStartDate.HasValue ? (DateTime)batchRecord.batchStartDate : DateTime.UtcNow, batchRecord.batchEndDate.HasValue ? (DateTime)batchRecord.batchEndDate : DateTime.UtcNow, userObject.isAbsent);
                    }
                }
                iLTLogHelper.AddorUpdateUserLog(userObject.UserId, ILTLoggerType.LEADERBOARD_METHOD_EXEC, true);
            }

            if (audienceIds.Count > 0)
            {
                using (var clientDb = new Skilltron_ClientConnection(dbPointer))
                {
                    DBEntityHelper.updateSkillAnalyticsForUsers(clientDb, skillId, audienceIds, 1);
                }
                sendBatchCompletedNotification(dbPointer, moduleId, audienceIds, isSurveyAvailable, accessTokenString);
            }
            if (presentUsersInBatch.Any())
            {
                var usersNotInEvaluation = presentUsersInBatch.Where(audienceId => !userSubmissionStatus.Any(sub => audienceId == sub.userId)).ToList();
                // Add user to evaluation since he is present now in the batch and no evaluation audience record exists
                var batchMeta = JsonConvert.DeserializeObject<ClassRoomMetaData>(batchRecord.batchMetaData);
                if (!batchMeta.isNominationBatch)
                {
                    addAllConfirmedLearnersToEvaluation(dbPointer, moduleId, batchRecord.moduleName, batchRecord.batchId, batchRecord.batchName, accessTokenString, usersNotInEvaluation);
                }
            }
            if (absentUsersInBatch.Any())
            {
                // Remove evaluation audiences record when a user is marked as absent in a batch
                deleteEvaluationAudienceOfRun(batchRecord.batchId, absentUsersInBatch, moduleId, dbPointer, accessTokenString);
            }

            if (stateChangedAudienceIds.Count > 0)
            {
                using (var clientDb = new Skilltron_ClientConnection(dbPointer))
                {
                    DBEntityHelper.updateSkillAnalyticsForUsers(clientDb, skillId, stateChangedAudienceIds, 2);
                }

            }

            if (audiencesToNotifyPostReads.Any())
            {
                await checkAndSendPostReadEmail(dbPointer, moduleId, audiencesToNotifyPostReads);
            }

            if (moduleAudiencesToSetTimeSpent.Any())
            {
                checkAudienceBatchAndSetTimeSpent(moduleId, moduleAudiencesToSetTimeSpent, dbPointer,iLTLogHelper);
            }

            foreach (var s in subscribers)
            {

                var audiencesToTriggerCompletion = participantIds.Intersect(audiencesToNotifyPostReads).ToList();

                foreach (var classRoomAudience in audiencesToTriggerCompletion)
                {
                    var audienceRecord = audiences.Where(a => a.userId == classRoomAudience).FirstOrDefault();
                    if (audienceRecord.isCompleted)
                    {
                        try
                        {
                            await s.onClassroomModuleCompleted(new MinimalisticUser
                            {
                                UserId = audienceRecord.userId,
                                dbPointer = currUser.dbPointer
                            }, moduleId,batchId);
                            if (s is ModuleCertificateActions)
                            {
                                iLTLogHelper.AddorUpdateUserLog(audienceRecord.userId, ILTLoggerType.CERTIFICATE_ISSUED_METHOD_EXEC, true);
                            }
                        }
                        catch (Exception ex)
                        {
                            LogHelper.logError("updateAudienceAttendance: Certificate Event Calling failed", ex, new
                            {
                                userId = audienceRecord.userId,
                                moduleId = moduleId
                            }, dbPointer);
                        }
                    }

                }
            }

            try
            {
                var existingNotificationsForThisModule = NotificationService.GetNotifications(dbPointer, accessTokenString, moduleId, (int)NotificationEventTypes.CLASSROOM_BATCH_COMPLETED); // We need to update the notifications for present users, so we can't avoid this retrieveal
                if (existingNotificationsForThisModule.Any())
                {
                    var notificationsTobeRemoved = existingNotificationsForThisModule.Where(a => stateChangedAudienceIds.Contains(a.userId)).Select(b => b.id).ToList();
                    if (notificationsTobeRemoved.Any())
                    {
                        await NotificationService.RemoveNotificationByIds(dbPointer, notificationsTobeRemoved, accessTokenString, userId);
                    }
                    var notificationsToBeUpdated = existingNotificationsForThisModule.Where(a => audienceToUpdateNotification.Contains(a.userId)).ToList();
                    if (notificationsToBeUpdated.Any())
                    {
                        notificationsToBeUpdated.ForEach(notification =>
                        {
                            notification.updatedOn = DateTime.UtcNow;
                            NotificationService.UpdateNotifications(dbPointer, accessTokenString, notification);
                        });
                    }
                    iLTLogHelper.isNotificationServiceMethodExec = true;
                }
            }
            catch (Exception ex)
            {
                LogHelper.logError("updateAudienceAttendance: updating Notification Error", ex, new { moduleId, batchId }, dbPointer);
            }
            iLTLogHelper.LoguserLogs(dbPointer, moduleId, batchRecord.batchId);
        }

        public static async void ProcessClassroomBatchCompletion(int moduleId, int batchId, string dbPointer)
        {
            using (var clientDb = new Skilltron_ClientConnection(dbPointer))
            {
                var isSurveySubmissionImportant = DBEntityHelper.isCompletionOnlyOnSurveySubmission(clientDb);
                var sqlFileHelper = UnityConfig.GetService<ISqlFileHelper>();
                var isSurveyEnabledInModule = sqlFileHelper.ExecuteQuery(sqlFileHelper.GetSqlFile()(SQLFileConstants.IsSurveyEnabled), queries =>
                {
                    return UnityConfig.GetService<IDapperHelper>().Query<bool>(queries, new { moduleId = moduleId }, dbPointer);
                });
                var isSurveySubmissionImportantForModule = isSurveySubmissionImportant && isSurveyEnabledInModule;
                var subscribers = IOCContainer.getAll<IApplicationEvents>();
                if (!isSurveySubmissionImportantForModule)
                {
                    var presentUsers = (from classroomUser in clientDb.Classroom_Module_Users
                                        join moduleAudience in clientDb.Module_Audiences
                                        on new
                                        {
                                            moduleId = classroomUser.Module_Id,
                                            userId = classroomUser.User_Id
                                        }
                                        equals new
                                        {
                                            moduleId = moduleAudience.Module_ID,
                                            userId = moduleAudience.User_Id
                                        }
                                        where classroomUser.Module_Id == moduleId
                                        && classroomUser.batch_id == batchId
                                        && moduleAudience.Is_Complete
                                        && moduleAudience.Completed_On != null
                                        && classroomUser.Attendance_status == "present"
                                        select new
                                        {
                                            batchId = classroomUser.batch_id,
                                            isComplete = moduleAudience.Is_Complete,
                                            userId = classroomUser.User_Id
                                        }).ToList();

                    if (presentUsers.Any())
                    {
                        await DBModuleEntityHelper.checkAndSendPostReadEmail(dbPointer, moduleId, presentUsers.Select(a => a.userId).ToList());
                    }

                    foreach (var s in subscribers)
                    {
                        foreach (var audience in presentUsers)
                        {
                            try
                            {
                                await s.onClassroomModuleCompleted(new MinimalisticUser
                                {
                                    UserId = audience.userId,
                                    dbPointer = dbPointer
                                }, moduleId,batchId);
                            }
                            catch (Exception ex)
                            {
                                LogHelper.logError("markBatchAsCompleted: Certificate Event Calling failed", ex, new
                                {
                                    userId = audience.userId,
                                    moduleId = moduleId
                                }, dbPointer);
                            }
                        }
                    }
                }

                IOCContainer
                .getAll<IModuleEvents>()
                .ToList()
                .ForEach(s => s.onModuleUpdate(dbPointer, moduleId));
            }
        }

        //Add log value for initial attendance marking submission, also works for batch with no session
        private static void addInitialLogValueForAudienceAttendanceLog(List<ParticipantSessionLog> sessionParticipationLog, Dictionary<int, List<int>> sessionIdToLog, int learnerId, int? existingLogAttendance, int? newLogAttendance)
        {
            if (sessionParticipationLog.Count > 0)
            {
                foreach (var x in sessionParticipationLog)
                {
                    if (x.attendance != 2)
                    {
                        addLogValueForAudienceAttendanceLog(sessionIdToLog, learnerId, x.sessionId);
                    }
                }
            }
            else
            {
                if (existingLogAttendance != newLogAttendance)
                    addLogValueForAudienceAttendanceLog(sessionIdToLog, learnerId);
            }
        }

        //Check whether the attendace of a particular session changes or not, if changes then add sessionId and LearnerId to log - AuditLog Classroom attendance marking
        private static void checkAndAddLogValueForAudienceAttendanceLog(Dictionary<int, List<int>> sessionIdToLog, int learnerId, int sessionId, int? existingSessionLogAttendance, int? newSessionLogAttendance)
        {
            if (existingSessionLogAttendance != null && newSessionLogAttendance != null && existingSessionLogAttendance != newSessionLogAttendance)
            {
                addLogValueForAudienceAttendanceLog(sessionIdToLog, learnerId, sessionId);
            }
        }

        //Add SessionId and LearnerId for AuditLog
        private static void addLogValueForAudienceAttendanceLog(Dictionary<int, List<int>> sessionIdToLog, int learnerId, int sessionId = 0)
        {
            if (sessionIdToLog.ContainsKey(sessionId))
            {
                if (!sessionIdToLog[sessionId].Contains(learnerId))
                {
                    sessionIdToLog[sessionId].Add(learnerId);
                }
            }
            else
            {
                sessionIdToLog.Add(sessionId, new List<int> { learnerId });
            }
        }

        //Auditlog for classroom attendance marking
        private static void addAuditLogForAudienceAttendanceMarking(Dictionary<int, List<int>> sessionIdToLog, int moduleId, int batchId, int userId, Skilltron_ClientConnection Db, string dbPointer)
        {
            var auditlogEvent = AuditLogEvents.CLASSROOMATTENDANCEMARKING;
            var userInfo = DBEntityHelper.getUserInfo(userId, Db, dbPointer);
            dynamic auditRequest = new System.Dynamic.ExpandoObject();
            auditRequest.performedBy = userId;
            auditRequest.performedByName = userInfo.FirstName + (!string.IsNullOrWhiteSpace(userInfo.LastName) ? $" {userInfo.LastName}" : "");
            auditRequest.performedOn = DateTime.UtcNow;
            auditRequest.dbPointer = dbPointer;
            auditRequest.auditLogInfo = new System.Dynamic.ExpandoObject();
            auditRequest.auditLogInfo.moduleId = moduleId;
            auditRequest.auditLogInfo.batchId = batchId;
            auditRequest.auditLogInfo.actionDetail = $"";
            var terminology = DBEntityHelper.getTerminologyStrings(dbPointer);
            var uniqueIdentifier = Guid.NewGuid();
            auditRequest.uniqueIdentifier = uniqueIdentifier;

            foreach (var session in sessionIdToLog)
            {
                if (session.Key != 0)
                {
                    auditRequest.auditLogInfo.sessionId = session.Key;
                }
                var classRoomDetail = DBEntityHelper.getClassroomModuleDetails(moduleId, batchId, dbPointer, session.Key);
                auditRequest.auditLogInfo.moduleName = Regex.Replace(classRoomDetail.moduleName.ToString().ToLower(), @"\s", "");
                auditRequest.auditLogInfo.batchName = Regex.Replace(classRoomDetail.batchName.ToString().ToLower(), @"\s", "");
                if (!string.IsNullOrWhiteSpace(classRoomDetail.sessionName)) { auditRequest.auditLogInfo.sessionName = Regex.Replace(classRoomDetail.sessionName.ToString().ToLower(), @"\s", ""); }

                auditRequest.auditEvent = auditlogEvent.ToString();
                auditRequest.auditLogInfo.actionDetail = $"Attendance marked for {session.Value.Count} {(session.Value.Count > 1 ? "users" : "user")} {(session.Key != 0 ? $"for Session {classRoomDetail.sessionName}" : "")}  of {terminology.batch} {classRoomDetail.batchName}";
                AppHelpers.pushtoAuditLogAsync(auditRequest, dbPointer);

                List<List<int>> learnerIdChunks = AppHelpers.ListPartitionToChunks<int>(session.Value, 1000);
                foreach (var learnerIdsToLog in learnerIdChunks)
                {
                    var auditDetailedRequest = new
                    {
                        auditEvent = auditlogEvent.ToString() + "_DETAILED",
                        auditLogInfo = new { userId = learnerIdsToLog },
                        dbPointer,
                        uniqueIdentifier
                    };
                    AppHelpers.pushtoAuditLogAsync(auditDetailedRequest, dbPointer);
                }
            }
        }
        private static bool sendBatchCompletedNotification(string dbPointer, int moduleId, List<int> audienceIds, bool isSurveyAvailable, string accessTokenString)
        {
            if (audienceIds.Count > 0)
            {
                var existingNotifications = NotificationService.GetNotifications(dbPointer, accessTokenString, moduleId, (int)NotificationEventTypes.CLASSROOM_BATCH_COMPLETED);
                var existingNotificationUserIds = existingNotifications.Select(obj => obj.userId).ToList();
                var audiencesToNotify = audienceIds.Except(existingNotificationUserIds).ToList();
                if (audiencesToNotify.Count > 0)
                {
                    using (var Db = new Skilltron_ClientConnection(dbPointer))
                    {
                        var moduleRecord = Db.Modules.Find(moduleId);
                        if (moduleRecord != null)
                        {
                            var moduleMeta = JsonConvert.DeserializeObject<ClassRoomMetaData>(moduleRecord.Module_Metadata);
                            if (isSurveyAvailable)
                            {
                                var eventData = new ClassroomBatchCompletedEventData
                                {
                                    moduleId = moduleId,
                                    moduleName = moduleRecord.Module_Name,
                                    skillName = moduleRecord.Skills.Skill_Name,
                                    skillImageUrl = moduleRecord.Skills.Skill_Image_URL,
                                    programId = moduleRecord.Skills.Program_Id
                                };

                                eventData.PrepareAndInsertNotifications<ClassroomBatchCompletedEventData>(audienceIds, moduleId, dbPointer, accessTokenString);
                            }
                        }
                    }
                }
            }
            return true;
        }
        public static async Task checkAndSendPostReadEmail(string dbPointer, int moduleId, List<int> audienceIds)
        {
            using (var Db = new Skilltron_ClientConnection(dbPointer))
            {
                var postReadMaterials = DBModuleEntityHelper.getActivitiesForLearnerModuleEmail(dbPointer, moduleId);
                if (postReadMaterials.Any(a => a.mappingType == (int)ActivityMappingTypes.POST_MODULE || a.mappingType == (int)ActivityMappingTypes.TRAINING_MATERIAL))
                {
                    var emailTypePref = DBEntityHelper.getEmailTypePreference((int)EmailTemplateTypes.CLASSROOM_MODULE_POST_READ_NOTIFICATION, Db);
                    if ((bool)emailTypePref.IsEnabled)
                    {
                        var moduleDetail = (from module in Db.Modules
                                            where module.Module_ID == moduleId
                                            select new
                                            {
                                                module.Module_Name,
                                                module.Module_Description,
                                                module.Skills.Skill_Name,
                                                module.Module_Image_URL
                                            }).FirstOrDefault();
                        if (moduleDetail != null)
                        {
                            var completionEmails = new List<ClassroomEmailNotifications>();
                            var moduleImageUrl = AppHelpers.getIoHelper().getAbsoluteUrl(moduleDetail.Module_Image_URL, false);
                            var moduleUrl = AppHelpers.GetDynamicLinkHelper().GetShareableLinkForModule(moduleId, dbPointer);

                            IEnumerable<int> userIds = audienceIds.AsEnumerable();
                            string emptyString = string.Empty;
                            var audienceDetails = (from user in Db.Users
                                                   join userId in userIds
                                                   on user.User_Id equals userId
                                                   where user.Email != null && user.Email != emptyString
                                                   select new
                                                   {
                                                       user.User_Id,
                                                       user.First_Name,
                                                       user.Last_Name,
                                                       user.Email
                                                   }).ToList();
                            audienceDetails.ForEach(user =>
                            {
                                completionEmails.Add(new ClassroomEmailNotifications
                                {
                                    userId = user.User_Id,
                                    emailId = user.Email,
                                    classroomModuleName = moduleDetail.Module_Name,
                                    skillName = moduleDetail.Skill_Name,
                                    learnerLastName = user.Last_Name,
                                    moduleDescription = moduleDetail.Module_Description,
                                    learnerFirstName = user.First_Name,
                                    skillImageUrl = moduleImageUrl,
                                    moduleUrl = moduleUrl
                                });
                            });
                            if (completionEmails.Any())
                            {
                                await sendClassroomNotifications(completionEmails, (int)EmailTemplateTypes.CLASSROOM_MODULE_POST_READ_NOTIFICATION, dbPointer);
                            }
                        }
                    }
                }
            }
        }
        private static int getBatchIdFromModuleAudience(Module_Audiences moduleAudience)
        {
            var audienceMeta = moduleAudience.Audience_Metadata;
            if (!String.IsNullOrEmpty(audienceMeta))
            {
                var classRoomMeta = JsonConvert.DeserializeObject<AudienceMetaInfo>(moduleAudience.Audience_Metadata);
                return classRoomMeta.batchId;
            }
            return 0;
        }
        public static void checkAudienceBatchAndSetTimeSpent(int moduleId, List<int> userIds, string dbPointer, ILTLogHelper loggerHelper = null)
        {
            using (var Db = new Skilltron_ClientConnection(dbPointer))
            {
                var moduleAudiences = (from moduleAudience in Db.Module_Audiences
                                       where moduleAudience.Module_ID == moduleId &&
                                       userIds.Contains(moduleAudience.User_Id)
                                       select moduleAudience).ToList();
                List<int> moduleIds = moduleAudiences.Select(m => m.Module_ID).ToList();
                HashSet<int> batchIds = new HashSet<int>() { };
                moduleAudiences.ForEach(moduleAudience =>
                {
                    batchIds.Add(getBatchIdFromModuleAudience(moduleAudience));
                });

                var classRoomBatchesList = (from moduleBatch in Db.Module_Batches
                                            where moduleIds.Contains(moduleBatch.Module_Id)
                                            && batchIds.Contains(moduleBatch.Batch_Id)
                                            select new
                                            {
                                                moduleId = moduleBatch.Module_Id,
                                                batchId = moduleBatch.Batch_Id,
                                                batchStartDate = moduleBatch.Batch_Start_Date,
                                                batchEndDate = moduleBatch.Batch_End_Date
                                            }).ToList();

                PlatformModuleConfiguration platformModuleConfig = AppHelpers.getPlatformModuleConfiguration(Db);
                float fullDayHours = platformModuleConfig.ClassroomModuleConfig.FullDayHours;
                var sessionDetailsList = (from session in Db.Batch_Sessions
                                          where batchIds.Contains(session.Batch_id) &&
                                          moduleIds.Contains(session.Module_Id)
                                          select new
                                          {
                                              sessionId = session.Module_SessionRecord_Id,
                                              moduleId = session.Module_Id,
                                              batchId = session.Batch_id,
                                              sessionStartDate = session.Session_Start_Date,
                                              sessionEndDate = session.Session_End_Date
                                          }).ToList();

                foreach (Module_Audiences moduleAudience in moduleAudiences)
                {
                    float totalMinutesSpent = 0;
                    bool isMultiSession = false;
                    int currentBatchId = getBatchIdFromModuleAudience(moduleAudience);
                    var currentAudienceBatch = classRoomBatchesList.Where(m => m.moduleId == moduleAudience.Module_ID && m.batchId == currentBatchId).Select(b => b).FirstOrDefault();
                    var sessionDetails = sessionDetailsList.Where(s => s.moduleId == currentAudienceBatch.moduleId && s.batchId == currentAudienceBatch.batchId).ToList();
                    isMultiSession = sessionDetails.Count > 1;
                    List<int> sessionIdsPresent = new List<int>() { };
                    if (!string.IsNullOrEmpty(moduleAudience.Participation_Log))
                    {
                        var audienceParticipationLog = JsonConvert.DeserializeObject<ClassRoomParticipationLog>(moduleAudience.Participation_Log);
                        var sessionParticipationLog = audienceParticipationLog.sessionParticipationLog;
                        sessionIdsPresent = sessionParticipationLog.Where(s => s.attendance == (int)Attendance.PRESENT).Select(s => s.sessionId).ToList();
                    }

                    if (isMultiSession)
                    {
                        sessionDetails.ForEach(session =>
                        {
                            if (sessionIdsPresent.Contains(session.sessionId))
                            {
                                float timeSpentInMinutes = (int)((session.sessionEndDate - session.sessionStartDate).TotalMinutes);
                                totalMinutesSpent += timeSpentInMinutes;
                            }

                        });
                    }
                    else
                    {
                        string batchAttendanceStatus = (from cmu in Db.Classroom_Module_Users
                                                        where cmu.batch_id == currentBatchId
                                                        && cmu.Module_Id == currentAudienceBatch.moduleId && cmu.User_Id == moduleAudience.User_Id
                                                        select cmu.Attendance_status).FirstOrDefault();
                        bool isUserPresentInBatch = batchAttendanceStatus.Trim() == "present";

                        if (currentAudienceBatch.batchEndDate == null || currentAudienceBatch.batchStartDate == null || !isUserPresentInBatch)
                        {
                            moduleAudience.Cumulative_Time_Spent = 0;
                            if (loggerHelper != null)
                            {
                                loggerHelper.AddorUpdateUserLog(moduleAudience.User_Id, ILTLoggerType.CHECK_TIME_SENT_METHOD_EXEC, true);
                            }
                            continue;
                        };
                        var dateDiff = (DateTime)currentAudienceBatch.batchEndDate - (DateTime)currentAudienceBatch.batchStartDate;
                        float timeSpentInMinutes = 0;
                        if ((int)dateDiff.TotalDays > 1)
                        {
                            timeSpentInMinutes = (float)dateDiff.TotalDays * fullDayHours * 60;
                        }
                        else
                        {
                            timeSpentInMinutes = (float)dateDiff.TotalMinutes;
                        }
                        totalMinutesSpent += timeSpentInMinutes;
                    }
                    moduleAudience.Cumulative_Time_Spent = (int)totalMinutesSpent;
                    if (loggerHelper != null)
                    {
                        loggerHelper.AddorUpdateUserLog(moduleAudience.User_Id, ILTLoggerType.CHECK_TIME_SENT_METHOD_EXEC, true, totalMinutesSpent);
                    }
                }
                Db.SaveChanges();
            }
        }
        public static async Task<bool> assignMandatoryLearningToJourneyUsers(Skilltron_ClientConnection Db, int journeyId, int learnerUserId, string dbPointer,
           MinimalisticUser currUser, string accessTokenString, string logoIdentifier)
        {
            var journeyModuleData = (from journeyModule in Db.Journey_Mandatory_Learning
                                     join mod in Db.Modules on journeyModule.Learning_Item_Id equals mod.Module_ID
                                     where journeyModule.Journey_Id == journeyId && journeyModule.Learning_Item_Type == 1
                                     select new
                                     {
                                         moduleId = mod.Module_ID,
                                         moduleType = mod.Module_Type,
                                         skillId = mod.Skill_ID
                                     }).ToList();

            var artefactIds = (from journeyArtefact in Db.Journey_Mandatory_Learning
                               join artefact in Db.Artifacts on journeyArtefact.Learning_Item_Id equals artefact.Id
                               where journeyArtefact.Journey_Id == journeyId && journeyArtefact.Learning_Item_Type == 2
                               select artefact.Artifact_Id).ToList();
            //Assigning Modules to Journey User
            if (journeyModuleData != null && journeyModuleData.Any())
            {
                var allModuleIds = journeyModuleData.Select(m => m.moduleId).ToList();
                var allModuleSkillIds = journeyModuleData.Select(m => m.skillId).Distinct().ToList();

                var request = new UserSkillsMappingRequest
                {
                    userId = learnerUserId,
                    userContext = (int)UserContexts.LEARNER,
                    moduleIdsToExclude = allModuleIds,
                    skills = allModuleSkillIds.Select(skillId => new SkillMappingRequest
                    {
                        skillId = skillId,
                        competencyLevel = 0
                    }).ToList()
                };
                DBEntityHelper.mapSpecificSkillsToUser(request, Db, dbPointer, accessTokenString); // This call if check and then map only if needed

                var alreadyAssignedModuleIds = (from dbModuleAudience in Db.Module_Audiences
                                                where dbModuleAudience.User_Id == learnerUserId && allModuleIds.Contains(dbModuleAudience.Module_ID)
                                                select dbModuleAudience.Module_ID).ToList();
                var ioHelper = AppHelpers.getIoHelper();

                Parallel.ForEach(journeyModuleData, async journeyModule =>
                {
                    var isUserPresentInModule = alreadyAssignedModuleIds.Any(assignedModuleId => assignedModuleId == journeyModule.moduleId);
                    if (isUserPresentInModule)
                    {
                        return;
                    }
                    switch (journeyModule.moduleType)
                    {
                        case (int)ModuleTypes.SELFPACED:
                            await assignSelfpacedModule(dbPointer, journeyModule.moduleId, learnerUserId, (int)ModuleEnrollmentTypes.PUSH_ENROLLMENT, accessTokenString, true);
                            break;
                        case (int)ModuleTypes.MOOC:
                            assignMoocModule(dbPointer, journeyModule.moduleId, learnerUserId, (int)ModuleEnrollmentTypes.PUSH_ENROLLMENT, accessTokenString, true);
                            break;
                        case (int)ModuleTypes.LIVE:
                            assignLiveClass(dbPointer, journeyModule.moduleId, learnerUserId, (int)ModuleEnrollmentTypes.PUSH_ENROLLMENT, logoIdentifier, accessTokenString, true);
                            break;
                    }
                    try
                    {
                        TaskWithContext.Run(() =>
                        {
                            IOCContainer
                                .getAll<IModuleEvents>()
                                .ToList()
                                .ForEach(s => s.onModuleUpdate(dbPointer, journeyModule.moduleId));
                        });

                    }
                    catch (Exception ex)
                    {
                        LogHelper.logError("assigning mandatory modules in journey: Error when triggering IModuleEvents.onModuleUpdate",
                            ex, new { moduleId = journeyModule.moduleId, journeyId = journeyId }, dbPointer);
                    }
                });
            }

            //Assigning Artifacts to Journey Users
            if (artefactIds != null && artefactIds.Any())
            {

                var journeyArtefactDetails = ArtifactEntityHelper.getArtifactsByIds(Db, artefactIds, true).ToList();

                var alreadyAssignedArtifactIds = (from dbArtifactAudience in Db.Artifact_Audiences
                                                  where dbArtifactAudience.User_Id == learnerUserId && artefactIds.Contains(dbArtifactAudience.Artifact_Id)
                                                  select dbArtifactAudience.Artifact_Id).ToList();
                var rootSource = new
                {
                    viewSource = "Journey"
                };

                journeyArtefactDetails.ForEach(journeyArtefact =>
                {
                    var isUserPresentInArtefact = alreadyAssignedArtifactIds.Any(assignedArtefactId => assignedArtefactId == journeyArtefact.id);
                    if (isUserPresentInArtefact)
                    {
                        return;
                    }
                    var audience = Db.Artifact_Audiences.Create();
                    audience.User_Id = learnerUserId;
                    audience.Artifact_Id = journeyArtefact.id;
                    audience.Associated_Disprz_Skills = journeyArtefact.disprzSkillIds != null ? JsonConvert.SerializeObject(journeyArtefact.disprzSkillIds) : null;
                    audience.Client_Skill_Id = journeyArtefact.clientSkillId;
                    audience.Enrolled_On = DateTime.UtcNow;
                    audience.Updated_On = DateTime.UtcNow;
                    audience.Is_Complete = false;
                    audience.Percentage_Completion = 0;
                    audience.Meta_Data = JsonConvert.SerializeObject(rootSource);
                    Db.Artifact_Audiences.Add(audience);
                });

                Db.SaveChanges();
            }
            return true;
        }

        public static async Task<bool> pushArtifcatsToLearner(ArtifactsPublishToLearners request)
        {
            if (assignArtifacts(request.artifactIds, request.userId, request.dbPointer))
            {
                var user = new MinimalisticUser()
                {
                    UserId = request.userId,
                    dbPointer = request.dbPointer
                };

                request.artifactIds.ForEach(async clientArtId => {
                    await DBModuleEntityHelper.checkAndTriggerJourneyCompletionForUser(user, Convert.ToInt32(clientArtId), (int)LearningItemType.ARTIFACT);
                });

                return true;
            }
            return false;
        }
        public static bool assignArtifacts(List<string> artIds, int learnerUserId, string dbPointer)
        {
            try
            {
                using (var Db = new Skilltron_ClientConnection(dbPointer))
                {
                    var artefactIds = (from art in Db.Artifacts where artIds.Contains(art.Id.ToString()) select art.Artifact_Id).ToList();
                    if (artefactIds != null && artefactIds.Count > 0)
                    {
                        var journeyArtefactDetails = ArtifactEntityHelper.getArtifactsByIds(Db, artefactIds, true);

                        var rootSource = new
                        {
                            viewSource = "journey"
                        };

                        journeyArtefactDetails.ForEach(journeyArtefact =>
                        {
                            var audience = Db.Artifact_Audiences.Create();
                            audience.User_Id = learnerUserId;
                            audience.Artifact_Id = journeyArtefact.id;
                            audience.Associated_Disprz_Skills = journeyArtefact.disprzSkillIds != null ? JsonConvert.SerializeObject(journeyArtefact.disprzSkillIds) : null;
                            audience.Client_Skill_Id = journeyArtefact.clientSkillId;
                            audience.Enrolled_On = DateTime.UtcNow;
                            audience.Updated_On = DateTime.UtcNow;
                            audience.Is_Complete = false;
                            audience.Percentage_Completion = 0;
                            audience.Meta_Data = JsonConvert.SerializeObject(rootSource);
                            Db.Artifact_Audiences.Add(audience);

                        });
                        Db.SaveChanges();

                        return true;
                    }
                }
            }
            catch (Exception e)
            {
                LogHelper.logError($"Failed assigning Artifacts to userId:{learnerUserId}", e, dbPointer);
            }
            return false;
        }
        public static bool updateViewSourceForModule(int moduleId, string dbPointer, int userId, string viewSource, string category = "")
        {
            var sqlFileHelper = UnityConfig.GetService<ISqlFileHelper>();
            sqlFileHelper.ExecuteQuery(sqlFileHelper.GetSqlFile()(SQLFileConstants.UpdateViewSourceForModule), queries =>
            {
                return UnityConfig.GetService<IDapperHelper>().Execute(queries, new { moduleId, userId, viewSource, category }, dbPointer);
            });
            return true;
        }

        public static bool doesUserhasAccesstoReportee(int userId, List<int> reportees, Skilltron_ClientConnection Db)
        {
            //Get all my reportees
            var myReporteesIds = (from user in Db.User_Managers
                                  where user.Manager_Id == userId
                                  select user.User_Id).ToList();
            //add myself
            myReporteesIds.Add(userId);
            //Check whether reportee is part of myself and all my reportees
            return reportees.All(u => myReporteesIds.Contains(u));
        }

        #region Journey-related

        /// <summary>
        /// Method to assign users in journey
        /// </summary>
        /// <param name="request"></param>
        /// <param name="currUser"></param>
        /// <param name="accessTokenString"></param>
        /// <returns></returns>
        public static bool assignJourneyToUsers(JourneyAssignmentRequest request, MinimalisticUser currUser, string accessTokenString)
        {
            try
            {
                var apiUrl = $"{AppHelpers.getExternalConfigUrl(ExternalConfigs.SKILLORIENTEDLEARNINGSERVICE, request.dbPointer)}api/journey/assignLearners";
                Dictionary<string, string> headers = new Dictionary<string, string>
                {
                    { "Access-Token", accessTokenString }
                };
                var payload = new JourneyAssignmentRequestData
                {
                    journeyId = request.journeyId,
                    userIds = request.userIds,
                    enrollmentType = request.enrollmentType,
                    isUserTobeNotified = request.isUserTobeNotified,
                    journeyAssignedBy = currUser,
                    logoIdentifier = request.logoIdentifier
                };
                return ApiHelper.makeAPIPostCall<bool, JourneyAssignmentRequestData>(apiUrl, headers, payload);
            }
            catch (Exception ex)
            {
                LogHelper.logError("Error occurred during journey enrollment", ex, request, request.dbPointer);
                throw ex;
            }
        }
        public static async Task<bool> assignJourneyUsersToModules(Skilltron_ClientConnection Db, int journeyId, int learnerUserId, string dbPointer,
            MinimalisticUser currUser, string accessTokenString, string logoIdentifier)

        {
            //Getting only sequenced non-ILT modules from Journey
            var journeyModuleData = (from journeyModule in Db.Journey_Mandatory_Learning
                                     join module in Db.Modules on
                                     journeyModule.Learning_Item_Id equals module.Module_ID
                                     join authorUser in Db.Users on module.Module_Author
                                     equals authorUser.User_Id
                                     where journeyModule.Journey_Id == journeyId
                                     && module.Module_Type != (int)ModuleTypes.CLASSROOM
                                     && journeyModule.Learning_Item_Type == (int)LearningItemType.MODULE
                                     select new
                                     {
                                         module,
                                         skill = module.Skills,
                                         authorUser = authorUser
                                     }).ToList();

            if (journeyModuleData == null || journeyModuleData.Count == 0)
            {
                return true;
            }

            var allModuleIds = journeyModuleData.Select(m => m.module.Module_ID).ToList();

            //Map the learner to any unmapped skills contains any modules from allModuleId
            var allModuleSkillIds = journeyModuleData.Select(m => m.module.Skill_ID).Distinct().ToList();
            var request = new UserSkillsMappingRequest
            {
                userId = learnerUserId,
                userContext = (int)UserContexts.LEARNER,
                moduleIdsToExclude = allModuleIds,
                skills = allModuleSkillIds.Select(skillId => new SkillMappingRequest
                {
                    skillId = skillId,
                    competencyLevel = 0
                }).ToList()
            };
            DBEntityHelper.mapSpecificSkillsToUser(request, Db, dbPointer, accessTokenString); // This call if check and then map only if needed


            var alreadyAssignedModuleIds = (from dbModuleAudience in Db.Module_Audiences
                                            where dbModuleAudience.User_Id == learnerUserId && allModuleIds.Contains(dbModuleAudience.Module_ID)
                                            select new
                                            {
                                                Module_ID = dbModuleAudience.Module_ID
                                            }).ToList();
            var ioHelper = AppHelpers.getIoHelper();


            journeyModuleData.ForEach(async journeyModule =>
            {
                var moduleAudienceRecord = alreadyAssignedModuleIds
                    .FirstOrDefault(rec => rec.Module_ID == journeyModule.module.Module_ID);

                if (moduleAudienceRecord != null)
                {
                    return;
                }

                switch (journeyModule.module.Module_Type)
                {
                    case (int)ModuleTypes.SELFPACED:
                        await assignSelfpacedModule(dbPointer, journeyModule.module.Module_ID, learnerUserId, (int)ModuleEnrollmentTypes.PUSH_ENROLLMENT, accessTokenString, true);
                        break;
                    case (int)ModuleTypes.MOOC:
                        assignMoocModule(dbPointer, journeyModule.module.Module_ID, learnerUserId, (int)ModuleEnrollmentTypes.PUSH_ENROLLMENT, accessTokenString);
                        break;
                    case (int)ModuleTypes.LIVE:
                        assignLiveClass(dbPointer, journeyModule.module.Module_ID, learnerUserId, (int)ModuleEnrollmentTypes.PUSH_ENROLLMENT, logoIdentifier, accessTokenString);
                        break;
                }

                IOCContainer
                    .getAll<IModuleEvents>()
                    .ToList()
                    .ForEach(s => s.onModuleUpdate(dbPointer, journeyModule.module.Module_ID));
            });

            return true;
        }

        public static async Task<bool> assignUserToModules(Skilltron_ClientConnection Db, int journeyId, int learnerUserId, string dbPointer,
            MinimalisticUser currUser, string accessTokenString)
        {
            var journeyModuleData = (from journeyModule in Db.Journey_Modules
                                     join jums in Db.Journey_User_Module_Sequencing on
                                     journeyModule.Journey_Module_Key equals jums.Journey_Module_Key
                                     join authorUser in Db.Users on journeyModule.Modules.Module_Author
                                     equals authorUser.User_Id
                                     where journeyModule.Journey_Id == journeyId
                                     select new
                                     {
                                         module = journeyModule.Modules,
                                         skill = journeyModule.Modules.Skills,
                                         authorUser = authorUser,
                                         journeySequence = jums
                                     }).ToList();

            var utcNow = DateTime.UtcNow;
            var allLiveModuleModuleIds = new List<int>();
            var allModuleIds = journeyModuleData.Select(m => m.module.Module_ID).ToList();

            // Map the learner to any unmapped skills contains any modules from allModuleIds
            var allModuleSkillIds = journeyModuleData.Select(m => m.module.Skill_ID).Distinct().ToList();
            var request = new UserSkillsMappingRequest
            {
                userId = learnerUserId,
                userContext = (int)UserContexts.LEARNER,
                moduleIdsToExclude = allModuleIds,
                skills = allModuleSkillIds.Select(skillId => new SkillMappingRequest
                {
                    skillId = skillId,
                    competencyLevel = 0
                }).ToList()
            };
            DBEntityHelper.mapSpecificSkillsToUser(request, Db, dbPointer, accessTokenString); // This call if check and then map only if needed

            var existingModuleAudienceRecords = (from dbModuleAudience in Db.Module_Audiences
                                                 where dbModuleAudience.User_Id == learnerUserId && allModuleIds.Contains(dbModuleAudience.Module_ID)
                                                 select dbModuleAudience).ToList();
            var ioHelper = AppHelpers.getIoHelper();

            var liveEmailTypePref = DBEntityHelper.getEmailTypePreference((int)EmailTemplateTypes.LEARNER_LIVE_SESSION_INVITE, Db);
            foreach (var journeyModule in journeyModuleData)
            {
                var moduleAudienceRecord = existingModuleAudienceRecords
                    .FirstOrDefault(rec => rec.Module_ID == journeyModule.module.Module_ID);
                if (moduleAudienceRecord != null)
                {
                    break;
                }
                if (journeyModule.module.Module_Type != (int)ModuleTypes.CLASSROOM)
                {
                    moduleAudienceRecord = Db.Module_Audiences.Create();
                    moduleAudienceRecord.Module_ID = journeyModule.module.Module_ID;
                    moduleAudienceRecord.User_Id = learnerUserId;
                    moduleAudienceRecord.Published_On = utcNow;
                    moduleAudienceRecord.Is_Complete = false;
                    moduleAudienceRecord.Updated_On = utcNow;
                    moduleAudienceRecord.Enrollment_Type = (int)ModuleEnrollmentTypes.PUSH_ENROLLMENT;

                    if (journeyModule.module.Module_Type == (int)ModuleTypes.LIVE)
                    {
                        var metaInfoObject = System.Web.Helpers.Json.Decode(journeyModule.module.Module_Metadata);
                        metaInfoObject.learnerCount = (metaInfoObject.learnerCount ?? 0) + 1;
                        journeyModule.module.Module_Metadata = System.Web.Helpers.Json.Encode(metaInfoObject); //metadata string for live modules, learner count needs to be incremented here.
                    }
                    DBEntityHelper.updateUserWalletBalanceInThread(dbPointer, new List<int> { learnerUserId }, journeyModule.module.Module_ID);
                    Db.Module_Audiences.Add(moduleAudienceRecord);
                }

                switch (journeyModule.module.Module_Type)
                {
                    case (int)ModuleTypes.SELFPACED:
                        moduleAudienceRecord.Published_On = utcNow;
                        moduleAudienceRecord.Completion_Due_Date = journeyModule.journeySequence.Module_End_Date;
                        //utcNow.AddDays(
                        //    ((DateTime)journeyModule.module.Module_Due_Date - (DateTime)journeyModule.module.Module_Publish_Date).TotalDays);
                        break;
                    case (int)ModuleTypes.MOOC:
                        moduleAudienceRecord.Completion_Due_Date = journeyModule.journeySequence.Module_End_Date; // Setting since this cannot be null
                        break;
                    case (int)ModuleTypes.LIVE:
                        moduleAudienceRecord.Completion_Due_Date = journeyModule.journeySequence.Module_End_Date; // Setting since this cannot be null
                        if (journeyModule.module.Module_LessonId > 0)
                        {
                            allLiveModuleModuleIds.Add(journeyModule.module.Module_ID);
                        }
                        if ((bool)liveEmailTypePref.IsEnabled)
                        {
                            var moduleEntity = new SkillModuleRequest
                            {
                                lessonId = journeyModule.module.Module_LessonId,
                                metaInformation = journeyModule.module.Module_Metadata,
                                moduleId = journeyModule.module.Module_ID,
                                description = journeyModule.module.Module_Description,
                                skillId = journeyModule.module.Skill_ID,
                                name = journeyModule.module.Module_Name
                            };
                            DBEntityHelper.sendLiveModuleInvitesInThread(new List<int> { learnerUserId }.ToArray(), moduleEntity, (int)EmailTemplateTypes.LEARNER_LIVE_SESSION_INVITE, dbPointer, new MinimalisticUser { Email = (!string.IsNullOrEmpty(journeyModule.authorUser.Email)) ? journeyModule.authorUser.Email : currUser.Email }, accessTokenString);
                        }
                        // Actual enrollment to LIve Session will done outside the loop, see below
                        break;
                    case (int)ModuleTypes.CLASSROOM:
                        if (!String.IsNullOrEmpty(journeyModule.journeySequence.MetaData))
                        {
                            // The Enrol method below will automatically create a moduleAudienceRecord
                            var journeyModuleMeta = JsonConvert.DeserializeObject<JourneyModuleMeta>(journeyModule.journeySequence.MetaData);
                            if (journeyModuleMeta != null && journeyModuleMeta.batchId > 0) // Just for safety
                            {
                                await DBEntityHelper.enrolltoClassroomModule(Db, journeyModule.module.Module_ID, journeyModuleMeta.batchId, learnerUserId, (int)ModuleEnrollmentTypes.PUSH_ENROLLMENT, currUser, dbPointer, accessTokenString);
                            }
                        }
                        break;
                }
            };

            Db.SaveChanges();

            if (allLiveModuleModuleIds.Any())
            {
                var learnerUser = (from user in Db.Users
                                   where user.User_Id == learnerUserId
                                   select new { user.User_Name, user.First_Name, user.Last_Name, user.User_Id }).First();
                var participant = new LiveSessionParticipant
                {
                    participantUniqueName = learnerUser.User_Name,
                    userId = learnerUser.User_Id,
                    participantDisplayName = $"{learnerUser.First_Name} {learnerUser.Last_Name}"
                };

                LiveMicroServiceHelper.addParticipanttoSessions(participant, allLiveModuleModuleIds, dbPointer, accessTokenString);
            }


            IOCContainer
                .getAll<IModuleEvents>()
                .ToList()
                .ForEach(s => s.onModuleBulkUpdate(dbPointer, allModuleIds));

            return true;
        }

        public static List<LearnerPublishedModuleData> getPreReadModulesForEmail(string dbPointer, int moduleId)
        {
            using (var Db = new Skilltron_ClientConnection(dbPointer))
            {
                var preRequisites = (from preReq in Db.Module_Prerequisites
                                     join module in Db.Modules on preReq.Prerequesite_Module_Id
                                     equals module.Module_ID
                                     where preReq.Module_Id == moduleId
                                     select new LearnerPublishedModuleData
                                     {
                                         moduleId = preReq.Prerequesite_Module_Id,
                                         moduleDescription = module.Module_Description.Length > 150 ? module.Module_Description.Substring(0, 150) + "..." : module.Module_Description,
                                         moduleType = module.Module_Type,
                                         lessonId = module.Module_LessonId,
                                         moduleDescriptionTitle = module.Module_Description,
                                         selfpacedModuleName = module.Module_Name,
                                         moduleImageUrl = module.Module_Image_URL
                                     }).ToList();
                if (preRequisites.Any())
                {
                    var ioHelper = AppHelpers.getIoHelper();
                    var terminologyMaster = DBEntityHelper.initTerminology(Db);
                    var moocCourseIds = preRequisites.Where(a => a.moduleType == (int)ModuleTypes.MOOC).Select(a => a.lessonId).ToList();
                    var moocCourseCatelogs = new List<MOOC_Course_Catalog>();
                    if (moocCourseIds.Any())
                    {
                        moocCourseCatelogs = (from moocCourse in Db.MOOC_Course_Catalog
                                              where moocCourseIds.Contains(moocCourse.MOOC_Course_ID)
                                              select moocCourse).ToList();
                    }
                    var dynamicLinkHelper = AppHelpers.GetDynamicLinkHelper();
                    preRequisites.ForEach(preReq =>
                    {
                        preReq.courseTypeName = DBEntityHelper.getModuleTypeText(terminologyMaster, preReq.moduleType);
                        preReq.moduleUrl = dynamicLinkHelper.GetShareableLinkForModule(preReq.moduleId, dbPointer, forLandingPage: true);
                        if (preReq.moduleType == (int)ModuleTypes.MOOC)
                        {
                            var moocCourseRecord = moocCourseCatelogs.Where(a => a.MOOC_Course_ID == preReq.lessonId).FirstOrDefault();
                            if (moocCourseRecord != null)
                            {
                                preReq.moduleImageUrl = moocCourseRecord.Course_Poster_Image;
                            }
                        }
                        else
                        {
                            preReq.moduleImageUrl = ioHelper.getAbsoluteUrl(preReq.moduleImageUrl, false);
                        }
                    });
                }
                return preRequisites;
            }
        }

        public static List<ActivityEntityDTO> getIltActivitiesUnderSection(string dbPointer, int moduleId, int mappingType)
        {
            using (var Db = new Skilltron_ClientConnection(dbPointer))
            {
                var allLearnerActivities = new List<ActivityEntityDTO>();
                var activitiesUnderSection = (from moduleActivityMap in Db.Module_Activities_Mapping
                                              where moduleActivityMap.Module_ID == moduleId
                                              && moduleActivityMap.Mapping_Type == mappingType
                                              select new
                                              {
                                                  moduleActivityMap.Activities,
                                                  moduleActivityMap.Activity_Order
                                              }).ToList();
                activitiesUnderSection.ForEach(la => allLearnerActivities.Add(new ActivityEntityDTO(la.Activities.Activity_Type_ID, la.Activities.Activity_Volume ?? 0, la.Activities.Estimated_Duration, la.Activities.Activity_Meta_Information)
                {
                    name = la.Activities.Activity_Name,
                    activityId = la.Activities.Activity_ID,
                    activityOrder = la.Activity_Order,
                    metaInformation = la.Activities.Activity_Meta_Information,
                    volume = la.Activities.Activity_Volume ?? 0
                }));
                return allLearnerActivities.OrderBy(a => a.activityOrder).ToList();
            }
        }

        public static List<ClassRoomAudienceDetail> getBatchAuthorEmails(string dbPointer, List<int> batchIds)
        {
            using (var Db = new Skilltron_ClientConnection(dbPointer))
            {
                string emptyString = "";
                var batchAuthorEmails = (from batch in Db.Module_Batches
                                         join user in Db.Users
                                         on batch.Created_By equals user.User_Id
                                         where batchIds.Contains(batch.Batch_Id)
                                         && user.Email != null && user.Email != emptyString
                                         select new ClassRoomAudienceDetail
                                         {
                                             emailId = user.Email,
                                             batchId = batch.Batch_Id
                                         }).ToList();
                return batchAuthorEmails;
            }
        }

        public static string getSharableLink(Skilltron_ClientConnection Db, int moduleId, IDynamicLinkHelper dynamicLinkHelper, string viewSource = "", int? categoryId = null)
        {
            if (viewSource == UserEventLoggerViewSource.EMAIL)
            {
                var clientUrl = Db.Organization_Information.FirstOrDefault().Client_Url;
                string categoryUrl = categoryId != null ? $"&categoryId={categoryId}" : "";
                var sharableUrl = $@"/landingpage/{moduleId}/?viewSource={viewSource}{categoryUrl}";
                return dynamicLinkHelper.GetDeviceNeutralUrl(sharableUrl, clientUrl, Db.DbPointer);
            }
            return dynamicLinkHelper.GetShareableLinkForModule(moduleId, Db.DbPointer, forLandingPage: true);
        }

        #endregion

        #region Module Recommendation Related (AI Driven)

        public static List<int> getUserEnrolledModuleIds(Skilltron_ClientConnection Db, int userId)
        {
            return (
                        from audience in Db.Module_Audiences
                        where audience.User_Id == userId
                        select audience.Module_ID
                    )
                   .ToList();
        }

        public static List<ArrayList> getUserModuleAccessHistoryProfile(Skilltron_ClientConnection Db, int userId)
        {
            const int SCORE_FOR_COMPLETION = 3;
            const int SCORE_FOR_INPROGRESS = 2;
            const int SCORE_FOR_ENROLLMENT = 1;

            var publishedModuleStates = new List<int>
            {
                (int) ModuleStates.PUBLISHED,
                (int) ModuleStates.REPUBLISHED
            };

            var moduleTypesForRecommendations = new List<int>
            {
                (int) ModuleTypes.MOOC,
                (int) ModuleTypes.SELFPACED
            };

            return (
                        from audience in Db.Module_Audiences
                        where audience.User_Id == userId
                            && publishedModuleStates.Contains(audience.Modules.Module_State)
                            && moduleTypesForRecommendations.Contains(audience.Modules.Module_Type)
                        orderby audience.Updated_On descending
                        select new
                        {
                            moduleId = audience.Module_ID,
                            completionPercentage = audience.Completion_Percentage,
                            isComplete = audience.Is_Complete
                        }
                    )
                    .Take(30)
                    .AsEnumerable()
                    .Select(a => new ArrayList {
                        //moduleId has to be passed as string
                        a.moduleId.ToString(),
                        a.isComplete ? SCORE_FOR_COMPLETION : (
                            a.completionPercentage > 0 ? SCORE_FOR_INPROGRESS : SCORE_FOR_ENROLLMENT
                        )
                    })
                    .ToList();
        }

        private static bool isAIDrivenModuleRecommendation(PlatformModuleConfiguration moduleClientCfg)
        {
            return moduleClientCfg != null
                && moduleClientCfg.ModuleRecommendationConfig != null
                && moduleClientCfg.ModuleRecommendationConfig.IsAIDriven == true;
        }

        private static readonly string MODULE_RECO_API_ENDPOINT = CustomConfigurationProvider.AppSettings("ModuleRecoEndPoint");

        public static List<ArrayList> getModuleRecommendationsForUser(Skilltron_ClientConnection Db, int userId, string dbPointer)
        {
            //check if AI based recommendation is enabled for the user or not
            var moduleClientCfg = AppHelpers.getPlatformModuleConfiguration(Db);
            if (!isAIDrivenModuleRecommendation(moduleClientCfg)) { return null; }
            var client = new HttpClient();
            var payload = JsonConvert.SerializeObject(new
            {
                userId,
                clientShortName = dbPointer
            });
            var response = client.PostAsync(MODULE_RECO_API_ENDPOINT, new StringContent(payload, Encoding.UTF8, "application/json")).Result;

            if (response.StatusCode == HttpStatusCode.NoContent)
            {
                return generateModuleRecommendationForUser(Db, userId, dbPointer, moduleClientCfg.ModuleRecommendationConfig);
            }

            if (response.StatusCode == HttpStatusCode.OK)
            {
                return JsonConvert.DeserializeObject<List<ArrayList>>(response.Content.ReadAsStringAsync().Result);
            }

            if (response.StatusCode == HttpStatusCode.BadRequest)
            {
                LogHelper.logError("Module Recommendation", new HttpException(response.Content.ReadAsStringAsync().Result), new
                {
                    userId,
                    dbPointer,
                    response.StatusCode
                });
            }

            return null;
        }

        public static void triggerModuleRecommendationGenerationForUser(int userId, string dbPointer)
        {
            using (var Db = new Skilltron_ClientConnection(dbPointer))
            {
                var moduleClientCfg = AppHelpers.getPlatformModuleConfiguration(Db);
                if (!isAIDrivenModuleRecommendation(moduleClientCfg)) { return; }
                generateModuleRecommendationForUser(Db, userId, dbPointer, moduleClientCfg.ModuleRecommendationConfig);
            }
        }

        public static bool saveDiscoverabilitySettings(Skilltron_ClientConnection Db, DiscoverabilitySettings discoverabilitySettings)
        {

            var moduleRecord = Db.Modules.Find(discoverabilitySettings.moduleId);
            moduleRecord.Allow_Self_Enrollment = discoverabilitySettings.isSelfEnrollmentAllowed;
            moduleRecord.Target_Competency_Level = discoverabilitySettings.competencyLevel;
            moduleRecord.Search_Keywords = discoverabilitySettings.searchKeyWords;
            Db.SaveChanges();
            checkAndSaveModuleTags(Db, discoverabilitySettings);
            saveModuleUdfMapping(Db, discoverabilitySettings);
            saveModuleAttributes(Db, discoverabilitySettings);
            return true;
        }

        private static bool checkAndSaveModuleTags(Skilltron_ClientConnection Db, DiscoverabilitySettings discoverabilitySettings)
        {
            var moduleTagMappings = (from moduleTagMapping in Db.Module_Tag_Mapping where moduleTagMapping.Module_Id == discoverabilitySettings.moduleId select moduleTagMapping).ToList();
            var newTagIds = discoverabilitySettings.moduleTags.Select(a => a.tagId).ToList();
            var existingTagIds = moduleTagMappings.Select(a => a.Tag_Id).ToList();
            var tagIdsToremove = existingTagIds.Except(newTagIds).ToList();
            var tagMappingToRemove = moduleTagMappings.Where(a => tagIdsToremove.Contains(a.Tag_Id)).ToList();
            if (tagMappingToRemove.Count() > 0)
            {
                Db.Module_Tag_Mapping.RemoveRange(tagMappingToRemove);
            }
            foreach (var tag in discoverabilitySettings.moduleTags)
            {
                if (!existingTagIds.Contains(tag.tagId))
                {
                    var newTagMapping = Db.Module_Tag_Mapping.Create();
                    newTagMapping.Tag_Id = tag.tagId;
                    newTagMapping.Module_Id = discoverabilitySettings.moduleId;
                    newTagMapping.Updated_On = DateTime.UtcNow;
                    Db.Module_Tag_Mapping.Add(newTagMapping);
                }
            }
            Db.SaveChanges();

            return true;
        }

        private static bool saveModuleUdfMapping(Skilltron_ClientConnection Db, DiscoverabilitySettings discoverabilitySettings)
        {

            var moduleUdfMappings = (from moduleudfmap in Db.Module_User_Defined_Field_Associations
                                     where moduleudfmap.Module_Id == discoverabilitySettings.moduleId
                                     select moduleudfmap).ToList();
            if (moduleUdfMappings.Any())
            {
                var newUdfIds = discoverabilitySettings.udfValues.Select(a => a.listItemId).ToList();
                var clearedMappings = moduleUdfMappings.Where(a => !newUdfIds.Contains(a.List_Item_Id)).ToList();
                if (clearedMappings.Any())
                {
                    Db.Module_User_Defined_Field_Associations.RemoveRange(clearedMappings);
                }
                foreach (var updateUdfmap in discoverabilitySettings.udfValues)
                {
                    if (updateUdfmap.listItemId == 0)
                    {
                        var mappingsToRemove = moduleUdfMappings.Where(mapping => mapping.Field_Id == updateUdfmap.fieldId).ToList();
                        Db.Module_User_Defined_Field_Associations.RemoveRange(mappingsToRemove);
                    }
                    var valueToUpdate = moduleUdfMappings.FirstOrDefault(a => a.Field_Id == updateUdfmap.fieldId && a.List_Item_Id == updateUdfmap.listItemId);
                    if (valueToUpdate != null)
                    {
                        if (updateUdfmap.listItemId == 0)
                        {
                            Db.Module_User_Defined_Field_Associations.Remove(valueToUpdate);
                        }
                        valueToUpdate.Updated_On = DateTime.UtcNow;
                        valueToUpdate.List_Item_Id = updateUdfmap.listItemId;
                    }
                    else
                    {
                        if (updateUdfmap.listItemId != 0)
                        {
                            var newMapping = Db.Module_User_Defined_Field_Associations.Create();
                            newMapping.Field_Id = updateUdfmap.fieldId;
                            newMapping.Module_Id = discoverabilitySettings.moduleId;
                            newMapping.List_Item_Id = updateUdfmap.listItemId;
                            newMapping.Updated_On = DateTime.UtcNow;
                            Db.Module_User_Defined_Field_Associations.Add(newMapping);
                        }
                    }
                }
            }
            else
            {
                foreach (var updateUdfmap in discoverabilitySettings.udfValues)
                {
                    if (updateUdfmap.listItemId != 0)
                    {
                        var newMapping = Db.Module_User_Defined_Field_Associations.Create();
                        newMapping.Field_Id = updateUdfmap.fieldId;
                        newMapping.Module_Id = discoverabilitySettings.moduleId;
                        newMapping.List_Item_Id = updateUdfmap.listItemId;
                        newMapping.Updated_On = DateTime.UtcNow;
                        Db.Module_User_Defined_Field_Associations.Add(newMapping);
                    }
                }
            }
            Db.SaveChanges();
            return true;
        }

        public static bool saveModuleAttributes(Skilltron_ClientConnection Db, DiscoverabilitySettings discoverabilitySettings)
        {

            var existingAttributes = (from attribute in Db.Module_Attribute_Values
                                      where attribute.Module_Id == discoverabilitySettings.moduleId
                                      select attribute);
            if (existingAttributes.Any())
            {
                Db.Module_Attribute_Values.RemoveRange(existingAttributes);
            }
            if (discoverabilitySettings.moduleAttributeValues.Any())
            {
                discoverabilitySettings.moduleAttributeValues.ForEach(attribute =>
                {
                    var moduleAttribute = Db.Module_Attribute_Values.Create();
                    moduleAttribute.Attribute_Id = attribute.attributeId;
                    moduleAttribute.Attribute_Value = attribute.attributeValue;
                    moduleAttribute.Module_Id = discoverabilitySettings.moduleId;
                    moduleAttribute.Updated_On = DateTime.UtcNow;
                    Db.Module_Attribute_Values.Add(moduleAttribute);
                });
                Db.SaveChanges();
            }
            return true;
        }

        private static List<ArrayList> generateModuleRecommendationForUser(
            Skilltron_ClientConnection Db,
            int userId,
            string dbPointer,
            ModuleRecommendationConfig clientRecoCfg
        )
        {
            try
            {
                //construct payload for recommendation generation
                var payload = new Dictionary<string, dynamic>();

                //Required for requesting for new reco generation.
                //If not passed it will send the old reco or empty if old reco is not available
                payload.Add("generate", true);

                payload.Add("userId", userId);
                payload.Add("clientShortName", dbPointer);
                payload.Add("numRecs", clientRecoCfg.RecoCount);
                payload.Add("excludes", new Dictionary<string, dynamic>());
                payload.Add("includes", new Dictionary<string, dynamic>());
                payload.Add("scoringProfile", new Dictionary<string, dynamic>());
                payload.Add("userHistory", getUserModuleAccessHistoryProfile(Db, userId));

                //get modules user already has enrolled
                //moduleId has to be passed as string
                var enrolledModuleIds = (from audiences in Db.Module_Audiences
                                         where audiences.User_Id == userId
                                         select audiences.Module_ID.ToString())
                                         .ToList();
                if (enrolledModuleIds.Count > 0)
                {
                    payload["excludes"].Add("id", enrolledModuleIds);
                }
                foreach (var filter in clientRecoCfg.AdditionalFilters)
                {
                    payload[filter.FilterMode == "excludes" ? "exludes" : "includes"].Add(filter.FieldName, filter.Values);
                }
                foreach (var profile in clientRecoCfg.ScoringProfiles)
                {
                    payload["scoringProfile"].Add(profile.FieldName, profile.Score);
                }

                var client = new HttpClient();
                var response = client.PostAsync(MODULE_RECO_API_ENDPOINT, new StringContent(JsonConvert.SerializeObject(payload), Encoding.UTF8, "application/json")).Result;
                return JsonConvert.DeserializeObject<List<ArrayList>>(response.Content.ReadAsStringAsync().Result);
            }
            catch (Exception ex)
            {
                LogHelper.logError("Module Recommendation", ex, new
                {
                    userId,
                    dbPointer
                });
                return null;
            }

        }

        public static List<ActivityEntityDTO> getActivitiesForLearnerModuleEmail(string dbPointer, int moduleId)
        {
            using (var Db = new Skilltron_ClientConnection(dbPointer))
            {
                var learnerActivities = (from moduleMapping in Db.Module_Activities_Mapping
                                         where moduleMapping.Module_ID == moduleId
                                         select new
                                         {
                                             moduleMapping.Activities,
                                             moduleMapping.Mapping_Meta_Data,
                                             moduleMapping.Mapping_Type,
                                             moduleMapping.Activity_Order
                                         }).ToList();
                var allLearnerActivities = new List<ActivityEntityDTO>();
                learnerActivities.ForEach(la =>
                {
                    var mappingMetaObject = JsonConvert.DeserializeObject<ModuleActivityMappingMeta>(la.Mapping_Meta_Data);
                    allLearnerActivities.Add(new ActivityEntityDTO(la.Activities.Activity_Type_ID, la.Activities.Activity_Volume ?? 0, la.Activities.Estimated_Duration, la.Activities.Activity_Meta_Information)
                    {
                        name = la.Activities.Activity_Name,
                        mappingType = la.Mapping_Type,
                        activityId = la.Activities.Activity_ID,
                        activityOrder = la.Activity_Order,
                        metaInformation = la.Activities.Activity_Meta_Information,
                        volume = la.Activities.Activity_Volume ?? 0,
                        groupId = mappingMetaObject.groupId
                    });
                });
                allLearnerActivities = allLearnerActivities.DistinctBy(a => a.groupId).ToList();
                var orderedActivitiesList = allLearnerActivities.OrderBy(a => a.activityOrder).ToList();
                return orderedActivitiesList;
            }
        }
        public static ModuleCompletionPoints getHostedModuleCompletionPoints(int moduleId, string dbPointer, int currentUserId)
        {
            var sqlFileHelper = UnityConfig.GetService<ISqlFileHelper>();
            var modulePoints = sqlFileHelper.ExecuteQuery(sqlFileHelper.GetSqlFile()(SQLFileConstants.GetHostedModuleCompletionPoints), queries =>
            {
                return UnityConfig.GetService<IDapperHelper>().Query<decimal>(queries, new { userId = currentUserId, moduleId }, dbPointer);
            });

            return new ModuleCompletionPoints
            {
                modulePoints = modulePoints
            };
        }
        public static ModuleCompletionPoints getModuleCompletionPoints(int moduleId, string dbPointer, int currentUserId)
        {
            var sqlFileHelper = UnityConfig.GetService<ISqlFileHelper>();
            var moduleParams = new
            {
                userId = currentUserId,
                moduleId = moduleId
            };
            var modulePoints = sqlFileHelper.ExecuteQuery(sqlFileHelper.GetSqlFile()(SQLFileConstants.GetSelfpacedModuleCompletionPoints), queries =>
            {
                return UnityConfig.GetService<IDapperHelper>().Query<decimal>(queries, moduleParams, dbPointer);
            });

            var moduleEarlyCompletionPoints = sqlFileHelper.ExecuteQuery(sqlFileHelper.GetSqlFile()(SQLFileConstants.GetSelfpacedModuleEarlyCompletionPoints), queries =>
            {
                return UnityConfig.GetService<IDapperHelper>().Query<decimal>(queries, moduleParams, dbPointer);
            });

            var activityMaxScorePoints = sqlFileHelper.ExecuteQuery(sqlFileHelper.GetSqlFile()(SQLFileConstants.GetActivityMaxScorePoints), queries =>
            {
                return UnityConfig.GetService<IDapperHelper>().Query<decimal>(queries, moduleParams, dbPointer);
            });

            var activityCompletionPoints = sqlFileHelper.ExecuteQuery(sqlFileHelper.GetSqlFile()(SQLFileConstants.GetActivityCompletionPoints), queries =>
            {
                return UnityConfig.GetService<IDapperHelper>().Query<decimal>(queries, moduleParams, dbPointer);
            });

            return new ModuleCompletionPoints
            {
                modulePoints = modulePoints + activityCompletionPoints,
                earlyCompletionPoints = moduleEarlyCompletionPoints,
                assessmentPoints = activityMaxScorePoints
            };
        }

        public static SurveyResponses getSurveyResponse(string surveyId, int moduleId, int batchId, Skilltron_ClientConnection Db, int userId, string dbPointer, bool isModule = true)
        {

            if (!isModule)
            {
                return getJourneySurveyResponsesForJourney(moduleId, surveyId, dbPointer);
            }
            else
            {
                var module = Db.Modules.Find(moduleId);
                if (module != null)
                {
                    var batchResponse = new SurveyResponses();
                    int total_items = 1000;
                    string tokenBefore = string.Empty;
                    string url = string.Format("{0}/{1}/responses?page_size=1000", CustomConfigurationProvider.AppSettings("TypeFormUrl"), surveyId);

                    WebClient webClient = new WebClient
                    {
                        Headers =
                {
                    ["Authorization"] = string.Format("bearer {0}",  CustomConfigurationProvider.AppSettings("TypeFormToken"))
                },
                        Encoding = Encoding.UTF8
                    };
                    var responseModuleId = 0;
                    var userIds = new List<int>();

                    var batchIds = new List<int>();
                    if (module.Module_Type == (int)ModuleTypes.CLASSROOM)
                    {
                        var moduleBatches = DBModuleEntityHelper.getModuleBatchesForUserByPermission(Db, new List<int> { moduleId }, userId);
                        batchIds = moduleBatches.Select(a => a.batchId).ToList();
                    }
                    while (total_items != 0)
                    {
                        if (!string.IsNullOrEmpty(tokenBefore))
                        {
                            url = string.Format("{0}/{1}/responses?page_size=1000&before={2}", CustomConfigurationProvider.AppSettings("TypeFormUrl"), surveyId, tokenBefore);
                        }

                        string response = webClient.DownloadString(url);
                        var surveyResponses = JsonConvert.DeserializeObject<SurveyResponses>(response);
                        total_items = surveyResponses.total_items;
                        if (batchId == 0)
                        {
                            foreach (var surveyResponse in surveyResponses.items)
                            {
                                if (surveyResponse.hidden != null)
                                {
                                    string token = surveyResponse.hidden.token;
                                    if (!string.IsNullOrEmpty(token))
                                    {
                                        var decryptedToken = string.Empty;
                                        try
                                        {
                                            decryptedToken = CryptoHelper.Decrpt(token.Replace(" ", "+"));
                                            if (string.IsNullOrEmpty(decryptedToken))
                                            {
                                                token += "=";
                                                decryptedToken = CryptoHelper.Decrpt(token.Replace(" ", "+"));
                                            }

                                            var webhookparams = JsonConvert.DeserializeObject<WebhookParams>(decryptedToken);
                                            if (webhookparams != null)
                                            {
                                                surveyResponse.webhookParams = webhookparams;
                                                userIds.Add(webhookparams.userId);
                                                responseModuleId = webhookparams.entityId;
                                                if (module.Module_Type == (int)ModuleTypes.CLASSROOM)
                                                {
                                                    if (batchIds.Contains(webhookparams.shareEntityId))
                                                    {
                                                        batchResponse.items.Add(surveyResponse);
                                                    }
                                                }
                                                else
                                                {
                                                    if (!batchResponse.items.Any(x => x.webhookParams.userId == webhookparams.userId))
                                                    {
                                                        batchResponse.items.Add(surveyResponse);
                                                    }
                                                }
                                            }
                                        }
                                        catch (Exception ex)
                                        {
                                            LogHelper.logError("Exception in parsing surveyResponse", ex, new { surveyId, moduleId, token }, dbPointer);
                                        }
                                    }
                                }
                                tokenBefore = surveyResponse.token;
                            }
                        }
                        else
                        {
                            foreach (var surveyResponse in surveyResponses.items)
                            {
                                if (surveyResponse.hidden != null)
                                {
                                    string token = surveyResponse.hidden.token;
                                    if (!string.IsNullOrEmpty(token))
                                    {
                                        var decryptedToken = string.Empty;
                                        try
                                        {
                                            decryptedToken = CryptoHelper.Decrpt(token.Replace(" ", "+"));
                                            if (string.IsNullOrEmpty(decryptedToken))
                                            {
                                                token += "=";
                                                decryptedToken = CryptoHelper.Decrpt(token.Replace(" ", "+"));
                                            }

                                            var webhookparams = JsonConvert.DeserializeObject<WebhookParams>(decryptedToken);
                                            if (webhookparams != null)
                                            {
                                                surveyResponse.webhookParams = webhookparams;
                                                userIds.Add(webhookparams.userId);
                                                responseModuleId = webhookparams.entityId;
                                                if (webhookparams.shareEntityId == batchId)
                                                {
                                                    batchResponse.items.Add(surveyResponse);
                                                }
                                            }
                                        }
                                        catch (Exception ex)
                                        {
                                            LogHelper.logError("Exception in parsing surveyResponse", ex, new { surveyId, moduleId, batchId, token }, dbPointer);
                                        }
                                    }
                                }
                                tokenBefore = surveyResponse.token;
                            }
                        }
                    }

                    var audiences = (from moduleAudience in Db.Module_Audiences
                                     where userIds.Contains(moduleAudience.User_Id) && moduleAudience.Module_ID == responseModuleId
                                     && !string.IsNullOrEmpty(moduleAudience.Audience_Metadata)
                                     select new
                                     {
                                         moduleType = moduleAudience.Modules.Module_Type,
                                         userId = moduleAudience.Users.User_Id,
                                         userName = moduleAudience.Users.User_Name,
                                         firstName = moduleAudience.Users.First_Name,
                                         lastName = moduleAudience.Users.Last_Name,
                                         audienceMeta = moduleAudience.Audience_Metadata,
                                         participationLog = moduleAudience.Participation_Log
                                     }).ToList();

                    if (audiences.Count > 0)
                    {
                        if (audiences[0].moduleType == (int)ModuleTypes.CLASSROOM)
                        {
                            foreach (var audience in audiences)
                            {
                                var metaObject = JsonConvert.DeserializeObject<ClassroomAudienceMeta>(audience.audienceMeta);

                                if ((!metaObject.hasUserAnsweredPrimaryBatchSurvey() &&
                                    !metaObject.hasUserAnsweredAnyAdditionalBatchSurvey()) &&
                                    !isUserPresentInAnyBatch(audience.participationLog, batchId))
                                {
                                    var responseItems = batchResponse.items.Where(a => a.webhookParams.userId == audience.userId).ToList();
                                    if (responseItems.Any())
                                    {
                                        responseItems.ForEach(responseItem =>
                                        {
                                            batchResponse.items.Remove(responseItem);
                                        });
                                    }
                                }
                            }
                        }

                        if (audiences[0].moduleType == (int)ModuleTypes.SELFPACED)
                        {
                            foreach (var audience in audiences)
                            {
                                var metaObject = JsonConvert.DeserializeObject<ClassroomAudienceMeta>(audience.audienceMeta);

                                if (!metaObject.hasUserAnsweredPrimaryBatchSurvey())
                                {
                                    var responseItems = batchResponse.items.Where(a => a.webhookParams.userId == audience.userId).ToList();
                                    if (responseItems.Any())
                                    {
                                        responseItems.ForEach(responseItem =>
                                        {
                                            batchResponse.items.Remove(responseItem);
                                        });
                                    }
                                }
                            }
                        }

                        var removeResponseItems = new List<SurveyResponse>();
                        foreach (var responseItem in batchResponse.items)
                        {
                            var userRecord = audiences.Where(a => a.userId == responseItem.webhookParams.userId).FirstOrDefault();
                            if (userRecord != null)
                            {
                                responseItem.webhookParams.userName = userRecord.userName;
                                responseItem.webhookParams.userFullName = $"{userRecord.firstName} {userRecord.lastName}";
                                responseItem.audienceCompleted = audiences.Count;
                            }
                            else
                            {
                                removeResponseItems.Add(responseItem);
                            }
                        }
                        if (removeResponseItems.Any())
                        {
                            removeResponseItems.ForEach(item =>
                            {
                                batchResponse.items.Remove(item);
                            });
                        }

                        return batchResponse;
                    }
                }
                return new SurveyResponses(); //TODO: Handle this in client side and remove.
            }
        }


        private static SurveyResponses getJourneySurveyResponsesForJourney(int journeyId, string surveyId, string dbPointer)
        {
            int total_items = 1000;
            string tokenBefore = string.Empty;
            string url = string.Format("{0}/{1}/responses?page_size=1000", CustomConfigurationProvider.AppSettings("TypeFormUrl"), surveyId);
            var journeySurveyResponses = new SurveyResponses();
            WebClient webClient = new WebClient
            {
                Headers =
                {
                    ["Authorization"] = string.Format("bearer {0}",  CustomConfigurationProvider.AppSettings("TypeFormToken"))
                },
                Encoding = Encoding.UTF8
            };
            while (total_items != 0)
            {
                if (!string.IsNullOrEmpty(tokenBefore))
                {
                    url = string.Format("{0}/{1}/responses?page_size=1000&before={2}", CustomConfigurationProvider.AppSettings("TypeFormUrl"), surveyId, tokenBefore);
                }

                string response = webClient.DownloadString(url);
                var surveyResponses = JsonConvert.DeserializeObject<SurveyResponses>(response);
                total_items = surveyResponses.total_items;
                foreach (var surveyResponse in surveyResponses.items)
                {
                    if (surveyResponse.hidden != null)
                    {
                        string token = surveyResponse.hidden.token;
                        if (!string.IsNullOrEmpty(token))
                        {
                            var decryptedToken = string.Empty;
                            try
                            {
                                if (!token.EndsWith("==") && token.EndsWith("="))
                                {
                                    token += "=";
                                }
                                else if (!token.EndsWith("=="))
                                {
                                    token += "==";
                                }

                                decryptedToken = CryptoHelper.Decrpt(token.Replace(" ", "+"));

                                var webhookparams = JsonConvert.DeserializeObject<WebhookParams>(decryptedToken);
                                if (webhookparams != null)
                                {
                                    surveyResponse.webhookParams = webhookparams;
                                    journeySurveyResponses.items.Add(surveyResponse);
                                }
                            }
                            catch (Exception ex)
                            {
                                LogHelper.logError("Exception in parsing surveyResponse", ex, new { surveyId, journeyId, token }, dbPointer);
                            }
                        }
                    }
                    tokenBefore = surveyResponse.token;
                }
            }

            using (var Db = new Skilltron_ClientConnection(dbPointer))
            {
                var answeredJourneyUsers = (from journeyUser in Db.Journey_Users
                                            where journeyUser.Journey_Id == journeyId
                                            && !string.IsNullOrEmpty(journeyUser.Journey_User_Meta)
                                            select new
                                            {
                                                userId = journeyUser.Users.User_Id,
                                                userName = journeyUser.Users.User_Name,
                                                firstName = journeyUser.Users.First_Name,
                                                lastName = journeyUser.Users.Last_Name,
                                            }).ToList();

                var journeyUserIds = answeredJourneyUsers.Select(a => a.userId).ToList();

                journeySurveyResponses.items = journeySurveyResponses.items.Where(a => journeyUserIds.Contains(a.webhookParams.userId)).ToList();
                foreach (var responseItem in journeySurveyResponses.items)
                {
                    var userRecord = answeredJourneyUsers.Where(a => a.userId == responseItem.webhookParams.userId).FirstOrDefault();
                    if (userRecord != null)
                    {
                        responseItem.webhookParams.userName = userRecord.userName;
                        responseItem.webhookParams.userFullName = $"{userRecord.firstName} {userRecord.lastName}";
                        responseItem.audienceCompleted = journeyUserIds.Count;
                    }
                }
            }
            return journeySurveyResponses;
        }

        private static bool isUserPresentInAnyBatch(string participantLog, int batchId)
        {
            var isUserMarkedAsPresent = false;
            if (!string.IsNullOrEmpty(participantLog))
            {
                var existingParticipationLog = JsonConvert.DeserializeObject<ClassRoomParticipationLog>(participantLog);
                isUserMarkedAsPresent = existingParticipationLog.isUserPresentInAnyBatch(batchId);
            }
            return isUserMarkedAsPresent;
        }

        public static async Task<ModuleCertificateDTO> getUserModuleCertificateDetails(int userId, int moduleId, Skilltron_ClientConnection db, int moduleType)
        {
            var sqlFileHelper = UnityConfig.GetService<ISqlFileHelper>();
            var isColumnEncryptionEnabled = DBEntityHelper.isColumnEncryptionEnabled(db);
            if (true == isColumnEncryptionEnabled)
            {
                return await sqlFileHelper.ExecuteQuery(sqlFileHelper.GetSqlFile()(SQLFileConstants.GetUserModuleCertificateForEncryptedDb), queries =>
                {
                    return UnityConfig.GetService<IDapperHelper>().QueryAsync<ModuleCertificateDTO>(queries, new { userId = userId, moduleId = moduleId, moduleType = moduleType }, db.DbPointer);
                });

            }
            else
            {
                return await sqlFileHelper.ExecuteQuery(sqlFileHelper.GetSqlFile()(SQLFileConstants.GetUserModuleCertificate), queries =>
                {
                    return UnityConfig.GetService<IDapperHelper>().QueryAsync<ModuleCertificateDTO>(queries, new { userId = userId, moduleId = moduleId, moduleType = moduleType }, db.DbPointer);
                });

            }
        }

        #endregion

        public static List<UserDefinedFieldListItem> getUDFValuesForMoocPartner(string dbPointer, int moocPartnerId)
        {
            var sqlFileHelper = UnityConfig.GetService<ISqlFileHelper>();
            return sqlFileHelper.ExecuteQuery(sqlFileHelper.GetSqlFile()(SQLFileConstants.GetUDFValuesForMOOCPartner), queries =>
            {
                return UnityConfig.GetService<IDapperHelper>().QueryList<UserDefinedFieldListItem>(queries, new { moocPartnerId }, dbPointer);
            });
        }

        public static ContentProviders getProvidersForUser(string connectionString, int userId, string dbPointer)
        {
            var queries = new SqlQueries
            {
                SqlQueryString = "EXEC GetContentProvidersForUser @userId",
                PostgreSqlQueryString = @"CREATE TEMP TABLE cursors AS
                                            SELECT * FROM get_content_providers_for_user(@userId, 'p_refcur', 'p_refcur_2');
                                          FETCH ALL FROM p_refcur;
                                          FETCH ALL FROM p_refcur_2;"
            };
            SqlMapper.AddTypeHandler<List<string>>(new CustomTypeHandler<List<string>>());
            var (isProviderExists, contentProviderLists) = UnityConfig.GetService<IDapperHelper>().QueryMultiple<bool, ContentProviders>(queries, new { userId }, dbPointer);

            if (isProviderExists.FirstOrDefault())
            {
                var moocPartnerIds = new List<string> { "0" };
                var artifactTypes = new List<string>();
                contentProviderLists.ForEach(contentProvider =>
                {
                    moocPartnerIds.AddRange(contentProvider.moocPartnerIds);
                    artifactTypes.AddRange(contentProvider.artifactTypes);
                });
                return new ContentProviders
                {
                    moocPartnerIds = moocPartnerIds.Distinct().ToList(),
                    artifactTypes = artifactTypes.Distinct().ToList()
                };
            }
            return null;
        }

        public static int GetProviderIdForProviderName(string connectionString, string name, string dbPointer)
        {
            var sqlFileHelper = UnityConfig.GetService<ISqlFileHelper>();
            return sqlFileHelper.ExecuteQuery(sqlFileHelper.GetSqlFile()(SQLFileConstants.GetMOOCProviderIdByProviderName), queries =>
            {
                return UnityConfig.GetService<IDapperHelper>().Query<int>(queries, new { name }, dbPointer);
            });
        }

        public static string getGraphAccessToken()
        {
            var graphAccessToken = string.Empty;
            if (HttpContext.Current.Request.Headers.AllKeys.Contains("Graph-Access-Token", StringComparer.InvariantCultureIgnoreCase))
            {
                graphAccessToken = HttpContext.Current.Request.Headers["Graph-Access-Token"];
            }
            return graphAccessToken;
        }

        public static void updateModuleAssessmentScore(string dbPointer, int moduleId)
        {
            var sqlFileHelper = UnityConfig.GetService<ISqlFileHelper>();
            sqlFileHelper.ExecuteQuery(sqlFileHelper.GetSqlFile()(SQLFileConstants.UpdateModuleAssessmentScore), queries =>
            {
                return UnityConfig.GetService<IDapperHelper>().Execute(queries, new { moduleId }, dbPointer);
            });
        }

        public static void updateAssignmentResults(Skilltron_ClientConnection db, int assignmentId)
        {
            var sqlFileHelper = UnityConfig.GetService<ISqlFileHelper>();
            sqlFileHelper.ExecuteQuery(sqlFileHelper.GetSqlFile()(SQLFileConstants.UpdateAssignmentResults), queries =>
            {
                return UnityConfig.GetService<IDapperHelper>().Query<ActivityIdentifierInfo>(queries, new { assignmentId }, db.DbPointer);
            });
        }
        public static List<LearnerModuleCalendarDTO> getLearnerCalendarModules(Skilltron_ClientConnection db, List<int> userIds, DateTime? startDate, DateTime? endDate)
        {

            var isFilter = startDate != null && endDate != null ? true : false;
            SqlMapper.AddTypeHandler<DiscoverabilitySettings>(new CustomTypeHandler<DiscoverabilitySettings>());
            var sqlFileHelper = UnityConfig.GetService<ISqlFileHelper>();
            return sqlFileHelper.ExecuteQuery(sqlFileHelper.GetSqlFile()(SQLFileConstants.GetLearnerCalendarModules), queries =>
            {
                return UnityConfig.GetService<IDapperHelper>().QueryList<LearnerModuleCalendarDTO>(queries, new
                {
                    userIds = JsonConvert.SerializeObject(userIds),
                    startDate = startDate,
                    endDate = endDate,
                    isFilter = isFilter
                }, db.DbPointer);
            });
        }
        public static List<LearnerModuleCalendarDTO> getInstructorILTModules(Skilltron_ClientConnection db, List<int> userIds, DateTime? startDate, DateTime? endDate)
        {
            var isFilter = startDate != null && endDate != null ? true : false;
            SqlMapper.AddTypeHandler<ModuleBatch>(new CustomTypeHandler<ModuleBatch>());
            var sqlFileHelper = UnityConfig.GetService<ISqlFileHelper>();
            return sqlFileHelper.ExecuteQuery(sqlFileHelper.GetSqlFile()(SQLFileConstants.GetInstructorILTModules), queries =>
            {
                return UnityConfig.GetService<IDapperHelper>().QueryList<LearnerModuleCalendarDTO>(queries, new
                {
                    userIds = JsonConvert.SerializeObject(userIds),
                    startDate = startDate,
                    endDate = endDate,
                    isFilter = isFilter
                }, db.DbPointer);
            });
        }
        public static List<LearnerModuleCalendarDTO> getTrainerCalendarModules(Skilltron_ClientConnection db, List<int> moduleIds, DateTime? startDate, DateTime? endDate)
        {
            var isFilter = startDate != null && endDate != null ? true : false;
            SqlMapper.AddTypeHandler<DiscoverabilitySettings>(new CustomTypeHandler<DiscoverabilitySettings>());
            var sqlFileHelper = UnityConfig.GetService<ISqlFileHelper>();
            return sqlFileHelper.ExecuteQuery(sqlFileHelper.GetSqlFile()(SQLFileConstants.GetTrainerCalendarModules), queries =>
            {
                return UnityConfig.GetService<IDapperHelper>().QueryList<LearnerModuleCalendarDTO>(queries, new
                {
                    moduleIds = JsonConvert.SerializeObject(moduleIds),
                    startDate,
                    endDate,
                    isFilter
                }, db.DbPointer);
            });
        }

        /// <summary>
        /// Retrieves the name of the enroller for a user in a specific Module Enrollment Type.
        /// </summary>
        /// <param name="userId">The user's unique identifier.</param>
        /// <param name="enrollmentType">The type of module enrollment (e.g., self-enrolled , push-enrolled, manager-enrolled).</param>
        /// <param name="Db">The database connection to retrieve user information.</param>
        /// <returns>
        /// The name of the enroller if available; "self enrollment" for self-enrolled modules; otherwise, null.
        /// </returns>
        public static string GetModuleEnrollerName(int userId, int enrollmentType, Skilltron_ClientConnection Db)
        {
            string enrollerName;
            switch (enrollmentType)
            {
                case (int)ModuleEnrollmentTypes.SELF_ENROLLED:
                    enrollerName = "self enrollment";
                    break;
                case (int)ModuleEnrollmentTypes.MANAGER_ENROLLED:
                    enrollerName = "manager enrollment";
                    break;
                default:
                    enrollerName = "push enrollment";
                    break;
            }

            if (userId > 0 && enrollmentType != (int)ModuleEnrollmentTypes.SELF_ENROLLED)
            {
                var sqlFileHelper = UnityConfig.GetService<ISqlFileHelper>();
                enrollerName = sqlFileHelper.ExecuteQuery(sqlFileHelper.GetSqlFile()(SQLFileConstants.GetDisplayName), queries =>
                {
                    return UnityConfig.GetService<IDapperHelper>().Query<string>(queries, new { userId }, Db.DbPointer);
                });
            }
            return enrollerName;
        }

        public static ClassroomEmailNotifications getSessionRemoveEmailNotification(Skilltron_ClientConnection Db, string dbPointer, string skillName, Modules module, User userInfo, string organizerEmail, ModuleBatchRequest batchRecordDetail, Batch_Sessions batchSession, List<ILTLiveSessionUserDetail> sessionJoinDetails, List<ActivityEntityDTO> preReads = null)
        {
            var iOHelper = AppHelpers.getIoHelper();
            var timeZoneKey = DBEntityHelper.getClientTimeZoneKey(Db);
            var currentSession = new ILTBatchSession
            {
                moduleId = batchSession.Module_Id,
                moduleSessionRecordId = batchSession.Module_SessionRecord_Id,
                sessionName = batchSession.Session_Name,
                sessionStartDate = batchSession.Session_Start_Date,
                sessionEndDate = batchSession.Session_End_Date,
                batchId = batchSession.Batch_id,
                sessionId = batchSession.Module_SessionRecord_Id,
                iltBatchSessionMeta = batchSession.Session_metadata
            };
            var batchRequestSession = new ModuleBatchRequest
            {
                batchMetaData = batchRecordDetail.batchMetaData,
                batchId = currentSession.batchId,
                moduleId = currentSession.moduleId,
                batchStartDate = batchSession?.Session_Start_Date,
                batchEndDate = batchSession?.Session_End_Date,
                batchName = batchRecordDetail?.batchName,
                iltBatchSessions = new List<ILTBatchSession> { currentSession }
            };
            var sessionJoinDetail = sessionJoinDetails.Where(a => a.sessionId == currentSession.sessionId).FirstOrDefault();
            string additionalNote = string.Empty;
            if (!string.IsNullOrEmpty(currentSession.iltBatchSessionMeta))
            {
                var metaObject = JsonConvert.DeserializeObject<ILTBatchSessionMeta>(batchSession.Session_metadata);
                additionalNote = metaObject.additionalNote;
            }
            var sessionInfo = new ILTBatchSessionRecord
            {
                sessionName = currentSession.sessionName,
                sessionId = currentSession.moduleSessionRecordId,
                sessionStartDate = currentSession.sessionStartDate.ToString("dd MMM,yyyy hh:mm tt"),
                sessionEndDate = currentSession.sessionEndDate.ToString("dd MMM,yyyy hh:mm tt"),
                additionalNote = additionalNote
            };

            var emailNotification = getEmailNotificationsForLearner(
                userInfo,
                isConfirmed: true,
                module.Module_Name,
                module.Module_Description,
                iOHelper.getAbsoluteUrl(module.Module_Image_URL, false),
                string.Empty,
                skillName,
                batchRequestSession,
                new List<ILTBatchSessionRecord> { sessionInfo },
                sessionJoinDetails,
                sessionJoinDetail?.joinUrl,
                null,
                timeZoneKey,
                organizerEmail,
                dbPointer,
                false,
                null,
                preReads,
                "CANCEL"
            ).FirstOrDefault();

            return emailNotification;
        }

        public static void clonePreRequisiteModules(Skilltron_ClientConnection dbContext, int moduleId, int newModuleId)
        {
            var module = dbContext.Modules.Find(moduleId);
            if (module == null)
            {
                throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, "", $"No module exists with Module Id: {moduleId}");
            }
            List<int> existingPreRequisiteModuleIds = module.Module_Prerequisites.Select(a => a.Prerequesite_Module_Id).ToList();


            if (existingPreRequisiteModuleIds.Count > 0)
            {
                foreach (int preReqModuleId in existingPreRequisiteModuleIds)
                {
                    var prerequisiteModule = dbContext.Module_Prerequisites.Create();
                    prerequisiteModule.Module_Id = newModuleId;
                    prerequisiteModule.Prerequesite_Module_Id = preReqModuleId;
                    prerequisiteModule.Updated_On = DateTime.UtcNow;
                    dbContext.Module_Prerequisites.Add(prerequisiteModule);
                }
            }
            dbContext.SaveChanges();
        }


        public static List<Dictionary<string, object>> GetInvalidUserWithReasonByUserDetail(Skilltron_ClientConnection Db, string dbPointer,
            int userId, int moduleId, List<string> userNames, List<string> userEmailIds, List<UserInformation> userdetails, int? batchId = 0)
        {
            var invalidUsersList = new List<Dictionary<string, object>>();
            var isUserNameEncoded = DBEntityHelper.isUserNameEncoded(dbPointer);
            var isColumnEncryptionEnabled = DBEntityHelper.isColumnEncryptionEnabled(Db);
            if (isColumnEncryptionEnabled)
            {
                var invalidUsernames = userNames.Where(u => !userdetails.Any(f => f.userName == u) && !string.IsNullOrEmpty(u)).ToList();
                var invalidUserEmails = userEmailIds.Where(u => !userdetails.Any(f => f.emailId == u) && !string.IsNullOrEmpty(u)).ToList();

                invalidUsernames.ForEach((user) =>
                {
                    var invalidUserWithUserName = new Dictionary<string, object>
                            {
                                { "userName" , EncodingHelper.Encode(user) },
                                { "reasonCode" , InvalidUserReasonTypes.notExists },
                                { "userId" , 0 }
                            };
                    invalidUsersList.Add(invalidUserWithUserName);
                });

                invalidUserEmails.ForEach((email) =>
                {
                    var invalidUserWithEmail = new Dictionary<string, object>
                            {
                                { "email" , email },
                                { "reasonCode" , InvalidUserReasonTypes.notExists },
                                { "userName" , null },
                                { "userId" , 0 }
                            };
                    invalidUsersList.Add(invalidUserWithEmail);
                });
            }
            SqlMapper.AddTypeHandler<List<string>>(new CustomTypeHandler<List<string>>());
            using (var sqlConnection = new SqlConnection(Db.Database.Connection.ConnectionString))
            {
                string sqlQuery = @"GetInvalidUsersWithReasonInILTBatch";
                DynamicParameters queryParameters = new DynamicParameters();
                queryParameters.Add("@userNames", JsonConvert.SerializeObject(userNames));
                queryParameters.Add("@adminUserId", userId);
                queryParameters.Add("@emails", JsonConvert.SerializeObject(userEmailIds));
                queryParameters.Add("@batchId", batchId);
                queryParameters.Add("@moduleId", moduleId);
                queryParameters.Add("@userIds", JsonConvert.SerializeObject(userdetails.Select(u => u.userId).ToList()));

                var result = sqlConnection.Query(sqlQuery, queryParameters, commandTimeout: 600, commandType: CommandType.StoredProcedure).Select(x => (Dictionary<string, object>)AppHelpers.ToDictionaryObj(x)).ToList();

                invalidUsersList.AddRange(result);
            }

            invalidUsersList.ForEach((user) =>
            {
                var UserName = user.TryGetValue("userName", out object userName) ? userName?.ToString()?.ToLower() : null;
                var Email = user.TryGetValue("email", out object email) ? email?.ToString()?.ToLower() : null;
                if (!string.IsNullOrEmpty(UserName))
                {
                    var userInfo = userdetails.Find(u => u?.userName.ToLower() == UserName);
                    user["email"] = !string.IsNullOrEmpty(userInfo?.emailId) ? userInfo?.emailId : null;
                }
                else if (!string.IsNullOrEmpty(Email))
                {
                    var userInfo = userdetails.Find(u => u?.emailId.ToLower() == Email);
                    user["userName"] = !string.IsNullOrEmpty(userInfo?.userName) ? userInfo?.userName : null;
                }
            });
            if (isUserNameEncoded)
            {
                AppHelpers.DecodeEncryptedColumns<Object>(invalidUsersList, new List<string> { "userName" });
            }

            return invalidUsersList;
        }

        /// <summary>
        /// Update Selfpaced Module parentId to null
        /// </summary>
        /// <param name="currModuleId"></param>
        /// <param name="parentModuleId"></param>
        /// <param name="latestVersionId"></param>
        /// <param name="dbPointer"></param>
        /// <returns></returns>
        public static async Task UpdateMaxVersionOfModule(int currModuleId, int parentModuleId, int latestVersionId, string dbPointer)
        {
            var sqlFileHelper = UnityConfig.GetService<ISqlFileHelper>();
            await sqlFileHelper.ExecuteQuery(sqlFileHelper.GetSqlFile()(SQLFileConstants.UpdateMaxVersionOfModule), queries =>
            {
                return UnityConfig.GetService<IDapperHelper>().ExecuteAsync(queries, new { currModuleId, parentModuleId, latestVersionId }, dbPointer);
            });
        }

        public static async void CheckAndUpdatePrerequisiteModules(int moduleId, int previousVersionModuleId, string dbPointer)
        {
            var sqlFileHelper = UnityConfig.GetService<ISqlFileHelper>();
            await sqlFileHelper.ExecuteQuery(sqlFileHelper.GetSqlFile()(SQLFileConstants.UpdatePrerequisitemodule), queries =>
            {
                return UnityConfig.GetService<IDapperHelper>().ExecuteAsync(queries, new { previousVersionModuleId, moduleId }, dbPointer);
            });
        }

        /// <summary>
        /// Get all modules for a user
        /// </summary>
        /// <param name="dbPointer"></param>
        /// <param name="userId"></param>
        /// <param name="skillId"></param>
        /// <param name="moduleSearchRequest"></param>
        /// <returns>The list of modules by search</returns>
        public static async Task<List<ModuleSearchingResult>> getModuleSearchResults(string dbPointer, int userId, int skillId, ModuleSafeSearchRequest moduleSearchRequest)
        {
            using (var db = new Skilltron_ClientConnection(dbPointer))
            {
                string storedProcedureName = "GetModulesBySearch";
                DynamicParameters queryParameters = new DynamicParameters();
                queryParameters.Add("@userId", userId);
                queryParameters.Add("@skillId", skillId);
                queryParameters.Add("@excludeSelfAuthoredModules", moduleSearchRequest.excludeSelfAuthoredModules);
                queryParameters.Add("@isTobeFiltered", moduleSearchRequest.isTobeFiltered);
                queryParameters.Add("@isEmptyStringSearch", moduleSearchRequest.isEmptySearch);
                queryParameters.Add("@searchString", JsonConvert.SerializeObject(moduleSearchRequest.searchString));
                queryParameters.Add("@searchStringsForKeywordComparison", JsonConvert.SerializeObject(moduleSearchRequest.searchStringsForKeyword));
                queryParameters.Add("@skillIds", JsonConvert.SerializeObject(moduleSearchRequest.skillIds));
                queryParameters.Add("@toExcludeEnrolledModules", JsonConvert.SerializeObject(moduleSearchRequest.toExcludeEnrolledModules));

                SqlMapper.AddTypeHandler<DiscoverabilitySettings>(new CustomTypeHandler<DiscoverabilitySettings>());
                SqlMapper.AddTypeHandler<List<ModuleActivity>>(new CustomTypeHandler<List<ModuleActivity>>());

                var modules = db.Database.Connection.Query<ModuleSearchingResult>(storedProcedureName, queryParameters, commandTimeout: 600, commandType: CommandType.StoredProcedure).ToList();
                return modules;
            }
        }

        /// <summary>
        /// Get modules for admin
        /// </summary>
        /// <param name="userId"></param>
        /// <param name="dbPointer"></param>
        /// <param name="searchRequest"></param>
        /// <returns>The list of modules for admin</returns>
        public static async Task<List<ModuleBasicInfo>> getModulesForAdminAsync(int userId, string dbPointer, ModuleAnalyticsSearchRequest searchRequest)
        {
            // Get user preferred language & retrieve the version locale text
            var userPreferredLanguage = DBUserEntityHelper.GetUserPreferredLanguageDetails(new List<int> { userId }, dbPointer).FirstOrDefault();
            var localizeTextMaster = await LocalizeTextHelper.GetLocalizedJsonDataAsync(userPreferredLanguage.userPreferredLanguage, dbPointer);
            string versionLocaleText = localizeTextMaster.GetLocaleText("versioning.common.versionLabel");

            using (var db = new Skilltron_ClientConnection(dbPointer))
            {
                string storedProcedureName = "GetModulesForAdmin";
                DynamicParameters queryParameters = new DynamicParameters();
                queryParameters.Add("@searchText", searchRequest.searchText);
                queryParameters.Add("@offset", searchRequest.skipCount);
                queryParameters.Add("@fetchCount", searchRequest.takeCount);
                queryParameters.Add("@activityType", (int?)searchRequest.activityType);

                if (!string.IsNullOrWhiteSpace(versionLocaleText))
                {
                    queryParameters.Add("@versionLocaleText", versionLocaleText);
                }

                var modules = await db.Database.Connection.QueryAsync<ModuleBasicInfo>(storedProcedureName, queryParameters, commandTimeout: 600, commandType: CommandType.StoredProcedure);
                return modules.ToList();
            }
        }

        private static void sendAssignmentGradedNotificationToLearner(MinimalisticUser currUser, ActivityIdentifierInfo activity, string dbPointer, string accessTokenString, int learnerUserId)
        {
            var versionInfo = DBEntityHelper.getModuleVersionInfoForEmail(dbPointer, activity.versionNumber, activity.moduleMetadata);
            var eventData = new AssignmentGradedData
            {
                activityId = activity.activityId
            };

            var existingNotification = NotificationService.GetNotification(dbPointer, accessTokenString, learnerUserId, activity.activityId, (int)eventData.eventType);

            if (existingNotification == null)
            {
                eventData = new AssignmentGradedData
                {
                    activityId = activity.activityId,
                    skillName = activity.skillName,
                    programId = activity.programId,
                    activityName = activity.activityName,
                    lessonId = activity.moduleId,
                    lessonName = $"{activity.moduleName}{versionInfo}",
                    skillImageUrl = activity.imageUrl,
                    courseId = activity.skillId
                };
                eventData.PrepareAndInsertNotifications<AssignmentGradedData>(new List<int> { learnerUserId }, activity.activityId, dbPointer, accessTokenString);
            }
            else
            {
                NotificationService.UpdateNotifications(dbPointer, accessTokenString, existingNotification);
            }
        }

        private static void sendGradedEmailNotificationToLearner(Skilltron_ClientConnection clientDb, string dbPointer, ActivityIdentifierInfo moduleInfo, UserBaseClass learnerUserInfo, int assignmentId)
        {
            var emailTypePref = DBEntityHelper.getEmailTypePreference((int)EmailTemplateTypes.ASSIGNMENT_GRADED_NOTIFICATION, clientDb, learnerUserInfo.userPreferredLanguage);
            if (!string.IsNullOrEmpty(learnerUserInfo.Email) && emailTypePref.IsEnabled != null && (bool)emailTypePref.IsEnabled)
            {
                var orgInfo = UnityConfig.GetService<IDbSettingsHelper>().GetOrganizationInformation(dbPointer: dbPointer);
                TerminologyMaster terminologyMaster = new TerminologyMaster { terminologyJSON = orgInfo.TerminologyInformation };
                terminologyMaster.init();
                var versionInfo = DBEntityHelper.getModuleVersionInfoForEmail(dbPointer, moduleInfo.versionNumber, moduleInfo.moduleMetadata);
                var learnerEmailData = new AssignmentGradeReceivedData
                {
                    assignmentName = moduleInfo.activityName,
                    courseTypeName = DBEntityHelper.getModuleTypeText(terminologyMaster, moduleInfo.moduleType),
                    selfpacedModuleName = moduleInfo.moduleName,
                    trainersTerminology = terminologyMaster.curateText("{term_skillmaster_n}", learnerUserInfo.userPreferredLanguage),
                    learnerName = learnerUserInfo.DisplayName
                };
                learnerEmailData.moduleUrl = AppHelpers.GetDynamicLinkHelper().GetDeviceNeutralUrl($"/module/{moduleInfo.moduleId}/{assignmentId}", orgInfo.ClientUrl, clientDb.DbPointer);

                EmailHelper emailHelper = new EmailHelper(emailTypePref, orgInfo.EmailTitle, orgInfo.EmailFromAddress);
                emailHelper.sendEmail(new List<EmailRecipients>() { new EmailRecipients()
                {
                    emailAddress = learnerUserInfo.Email,
                    displayName = learnerEmailData.learnerName
                }}, learnerEmailData, dbPointer);
            }
        }

        private static async Task markAssignmentActivityAsComplete(Skilltron_ClientConnection clientDb, ActivityIdentifierInfo moduleInfo, AssignmentGradeRequest request,
                                                                    string dbPointer, string accessTokenString, int managerId, int evaluatorId, MinimalisticUser learnerUser,
                                                                    int userId, List<QuestionUserResponses> userResponseCollection, int totalQuestions, int moduleAuthorId)
        {
            var sqlFileHelper = UnityConfig.GetService<ISqlFileHelper>();
            using (var sqlConnection = new SqlConnection(clientDb.Database.Connection.ConnectionString))
            {
                AssignmentMetaData assignmentMeta = new AssignmentMetaData();
                if (!string.IsNullOrEmpty(moduleInfo.activityMetaInfo))
                {
                    assignmentMeta = JsonConvert.DeserializeObject<AssignmentMetaData>(moduleInfo.activityMetaInfo);
                    bool isCompleted = sqlFileHelper.ExecuteQuery(sqlFileHelper.GetSqlFile()(SQLFileConstants.IsActivityCompleted), queries =>
                    {
                        return UnityConfig.GetService<IDapperHelper>().Query<bool>(queries, new { activityId = request.assignmentId, request.userId }, clientDb.DbPointer);
                    });
                    var gradedReponses = new List<dynamic>();

                    foreach (var userResponse in userResponseCollection)
                    {
                        var userGradeInfo = request.gradeValue.Find(g => g.questionId == userResponse.Question_Id).gradeInfo;
                        AssignmentGradeDetailsObject gradeInfo = JsonConvert.DeserializeObject<AssignmentGradeDetailsObject>(userGradeInfo);
                        List<int> evaluators = new List<int>();
                        if (assignmentMeta.evaluators.Any())
                        {
                            evaluators = assignmentMeta.evaluators;
                            if (!evaluators.Contains(moduleAuthorId))
                            {
                                evaluators.Add(moduleAuthorId);
                            }
                        }
                        var isQuestionGradedByMinEvaluators = gradeInfo.isGradedByMinimumTrainers(evaluators, assignmentMeta.minEvaluatorCount);
                        if (isQuestionGradedByMinEvaluators || managerId == evaluatorId)
                        {
                            gradedReponses.Add(userResponse);
                        }
                    }

                    bool isGraded = (gradedReponses.Count == totalQuestions || request.gradedQuestionCount == totalQuestions);
                    var value = sqlFileHelper.ExecuteQuery(sqlFileHelper.GetSqlFile()(SQLFileConstants.GetAssignmentScoreDetails), queries =>
                    {
                        return UnityConfig.GetService<IDapperHelper>().Query<AssignmentScoreDetail>(queries, new { request.assignmentId, request.userId }, clientDb.DbPointer);
                    });

                    int obtainedPercentage = (value.totalScore > 0 && value.avgScore > 0) ? Convert.ToInt16((value.avgScore / value.totalScore) * 100) : 0;

                    if (isGraded && ((assignmentMeta.isPassNeeded && !isCompleted && obtainedPercentage >= assignmentMeta.passPercentage) || !assignmentMeta.isPassNeeded))
                    {

                        await DBEntityHelper.markActivityAsComplete(moduleInfo.skillId, moduleInfo.moduleId,
                        request.assignmentId, learnerUser, clientDb, accessTokenString);
                        await DBEntityHelper.removeAssignmentNotificationForUser(dbPointer, new List<int> { request.assignmentId }, request.userId, userId, accessTokenString);
                    }
                }
            }
        }

        public static ActivityIdentifierInfo getModuleInfoByActivityId(Skilltron_ClientConnection clientDb, int activityId)
        {
            var sqlFileHelper = UnityConfig.GetService<ISqlFileHelper>();
            return sqlFileHelper.ExecuteQuery(sqlFileHelper.GetSqlFile()(SQLFileConstants.GetModuleInfoByActivityId), queries =>
            {
                return UnityConfig.GetService<IDapperHelper>().Query<ActivityIdentifierInfo>(queries, new { activityId }, clientDb.DbPointer);
            });
        }

        public static async Task ProcessAssignmentGradeToLearner(AssignmentGradeRequest request, string dbPointer, string accessTokenString, int userId, int moduleAuthorId,
                                                                  int managerId, int evaluatorId, MinimalisticUser learnerUser, string currLanguage,
                                                                  List<QuestionUserResponses> userResponseCollection, int totalQuestions)
        {
            try
            {
                using (var clientDb = new Skilltron_ClientConnection(dbPointer))
                {
                    var sqlFileHelper = UnityConfig.GetService<ISqlFileHelper>();
                    var learnerUserInfo = sqlFileHelper.ExecuteQuery(sqlFileHelper.GetSqlFile()(SQLFileConstants.GetUserDetails), queries =>
                    {
                        return UnityConfig.GetService<IDapperHelper>().Query<UserBaseClass>(queries, new { request.userId }, clientDb.DbPointer);
                    });
                    if (learnerUserInfo != null)
                    {
                        var moduleInfo = getModuleInfoByActivityId(clientDb, request.assignmentId);
                        DBEntityHelper.generatePayloadAndAddServiceQueue(new ActivityScoreUpdateMessage
                        {
                            activityId = moduleInfo.activityId,
                            activityType = (int)ActivityTypes.ASSIGNMENT,
                            dbPointer = dbPointer,
                            moduleId = moduleInfo.moduleId,
                            userId = request.userId
                        }, "activitycompletion");

                        //Marking Assignment Completed based on all the criteria
                        await markAssignmentActivityAsComplete(clientDb, moduleInfo, request, dbPointer, accessTokenString, managerId, evaluatorId,
                                                               learnerUser, userId, userResponseCollection, totalQuestions, moduleAuthorId);

                        // Send Email Notification To Leaner
                        sendGradedEmailNotificationToLearner(clientDb, dbPointer, moduleInfo, learnerUserInfo, request.assignmentId);

                        var subscribers = IOCContainer.getAll<IApplicationEvents>();
                        var currentLoggedInUser = DBEntityHelper.getLoggedInUser(userId, clientDb);
                        try
                        {
                            subscribers.ForEach(s => s.onAssessmentGraded(currentLoggedInUser, request.userId, request.assignmentId));
                        }
                        catch (Exception ex)
                        {
                            LogHelper.logError("Error on assessment graded event", ex, new { trainerUserId = userId, learnerUserId = request.userId, request.assignmentId }, dbPointer);
                        }
                        if (totalQuestions == request.gradedQuestionCount || request.gradedQuestionCount == 0)
                        {
                            sendAssignmentGradedNotificationToLearner(currentLoggedInUser, moduleInfo, dbPointer, accessTokenString, learnerUserInfo.UserId);
                        }
                    }
                }
            }
            catch(Exception ex)
            {
                LogHelper.logError($"Error on ProcessAssignmentGradeToLearner for user {request.userId} - {request.assignmentId} in {dbPointer} - accesstoken{accessTokenString}", ex, null, dbPointer);
                throw ex;
            }
        }

        public static void AssignMandatorySkillsToUsersOnCreation(List<UserInfo> usersInfo, string dbPointer, string accessTokenString)
        {
            var context = HttpContext.Current;
            CallContext.HostContext = context;
            DBEntityHelper.assignMandatorySkillsToUsers(usersInfo, dbPointer, accessTokenString);
        }

        public static void AssignCompulsorySkillModulesOnUserCreation(AddLearnerRequest request, string dbPointer, string accessTokenString)
        {
            using (var clientDb = new Skilltron_ClientConnection(dbPointer))
            {
                LogHelper.logInfo($"AssignCompulsorySkillModulesOnUserCreation started: Assigned skill modules to the user = [{String.Join(",", request.learnerIds)}] for the skillId - {request.skillId} and dbPointer = {dbPointer}", new { userIds = request.learnerIds }, dbPointer);
                DBEntityHelper.assignCompulsorySkillModules(request, clientDb, dbPointer, accessTokenString);
                clientDb.SaveChanges();
                LogHelper.logInfo($"AssignCompulsorySkillModulesOnUserCreation ended: Assigned skill modules to the user = [{String.Join(",", request.learnerIds)}] for the skillId - {request.skillId} and dbPointer = {dbPointer}", new { userIds = request.learnerIds }, dbPointer);
            }
        }

        /// <summary>
        /// Get module version detail for module Id
        /// </summary>
        /// <param name="moduleIds"></param>
        /// <param name="dbPointer"></param>
        /// <param name="parentModuleId"></param>
        /// <returns></returns>
        public static List<VersionDetail> GetVersionDetailForModule(List<int> moduleIds, string dbPointer, int parentModuleId = 0)
        {
            var sqlFileHelper = UnityConfig.GetService<ISqlFileHelper>();
            return sqlFileHelper.ExecuteQuery(sqlFileHelper.GetSqlFile()(SQLFileConstants.GetVersionDetailForModule), queries =>
            {
                return UnityConfig.GetService<IDapperHelper>().QueryList<VersionDetail>(queries, new { moduleIds = JsonConvert.SerializeObject(moduleIds), parentModuleId }, dbPointer);
            });
        }
        /// <summary>
        /// Returns Max version ModuleId
        /// </summary>
        /// <param name="parentModuleId"></param>
        /// <param name="dbPointer"></param>
        /// <returns></returns>
        public static async Task<int> GetMaxVersionModuleIdAsync(int parentModuleId, string dbPointer)
        {
            var sqlFileHelper = UnityConfig.GetService<ISqlFileHelper>();
            return await sqlFileHelper.ExecuteQuery(sqlFileHelper.GetSqlFile()(SQLFileConstants.GetMaxVersionModuleId), queries =>
            {
                return UnityConfig.GetService<IDapperHelper>().QueryAsync<int>(queries, new { parentModuleId }, dbPointer);
            });
        }
        /// <summary>
        /// Helper method to enroll my reportees in ILT Module
        /// </summary>
        /// <param name="moduleId"></param>
        /// <param name="batchId"></param>
        /// <param name="enrollingUserId"></param>
        /// <param name="enrollingMode"></param>
        /// <param name="managerId"></param>
        /// <param name="dbPointer"></param>
        /// <param name="accessTokenString"></param>
        /// <returns></returns>
        public static async Task<dynamic> EnrollReporteesToILTModuleAsync(int moduleId, int batchId, int enrollingUserId, int enrollingMode, int managerId, string dbPointer, string accessTokenString, string graphToken = null)
        {
            using (var db = new Skilltron_ClientConnection(dbPointer))
            {
                var currUser = DBEntityHelper.getLoggedInUser(managerId, db);
                var moduleBatchInstructors = DBEntityHelper.getILTBatchInstructors(dbPointer, moduleId);

                if (moduleBatchInstructors.Contains(enrollingUserId))
                    return false;

                var enrollmentResult = await DBEntityHelper.enrolltoClassroomModule(db, moduleId, batchId, enrollingUserId, enrollingMode, currUser, dbPointer, accessTokenString, graphToken);
                DBModuleEntityHelper.checkAndAddLearnersToPreReadModules(dbPointer, accessTokenString, moduleId, new List<int> { enrollingUserId });
                await DBEntityHelper.updateModuleChangesToJourneyByUsers(moduleId, dbPointer, new List<int> { enrollingUserId });
                return enrollmentResult;
            }
        }
        public static string getEncodedMetaForModuleUrl(dynamic metaObject)
        {
            if (metaObject == null)
                return string.Empty;

            var metaString = JsonConvert.SerializeObject(metaObject);
            return AppHelpers.EncodeTo64(HttpUtility.UrlEncode(metaString));
        }
        public static List<InstructorRole> getInstructorPermissions(List<int> instructorIds, int skillId, string dbPointer, Skilltron_ClientConnection Db)
        {
            var instructorRoles = getRolesOfTrainers(skillId, instructorIds, dbPointer, Db);
            var instructorPermissions = new List<InstructorRole>();
            var userContextRoles = DBEntityHelper.getRolesForUserContext(Db, (int)UserContexts.SKILLMASTER);
            instructorIds.ForEach(instructorId =>
            {
                var mySkillUserMapping = instructorRoles.FirstOrDefault(m => instructorId == m.userId && m.userContext == (int)UserContexts.SKILLMASTER);

                if (mySkillUserMapping != null)
                {
                    var instructorRole = userContextRoles.FirstOrDefault(skillRoleInfo => skillRoleInfo.roleName == mySkillUserMapping.userRoleName);
                    instructorPermissions.Add(new InstructorRole
                    {
                        instructorId = instructorId,
                        associatedContextId = instructorRole.associatedContextId,
                        associatedContextName = instructorRole.associatedContextName,
                        permissions = instructorRole.permissions,
                        roleName = instructorRole.roleName,
                        userCount = instructorRole.userCount
                    });
                }
            });
            return instructorPermissions;
        }
        private static List<SkillUserWithRole> getRolesOfTrainers(int skillId, List<int> userIds, string dbPointer, Skilltron_ClientConnection Db)
        {
            var roleDetails = (from skillUserMapping in Db.Skill_Users_Mapping
                               where skillUserMapping.Skill_ID == skillId
                               && userIds.Contains(skillUserMapping.User_Id)
                               && skillUserMapping.User_Context_Id == (int)UserContexts.SKILLMASTER
                               select new SkillUserWithRole
                               {
                                   userRoleName = skillUserMapping.Skill_User_Role_Name,
                                   userContext = skillUserMapping.User_Context_Id,
                                   userId = skillUserMapping.User_Id
                               }).Distinct().ToList();

            return roleDetails;
        }
        private static ModuleBatchRequest CreateBatchRequestForSession(ModuleBatchRequest originalRequest, int sessionId)
        {
            var batchRequestCopy = JsonConvert.DeserializeObject<ModuleBatchRequest>(JsonConvert.SerializeObject(originalRequest));
            var currentSession = batchRequestCopy.iltBatchSessions.Where(a => a.moduleSessionRecordId == sessionId).FirstOrDefault();

            return new ModuleBatchRequest
            {
                batchMetaData = batchRequestCopy.batchMetaData,
                batchName = batchRequestCopy?.batchName,
                batchId = batchRequestCopy.batchId,
                moduleId = batchRequestCopy.moduleId,
                batchStartDate = currentSession?.sessionStartDate,
                batchEndDate = currentSession?.sessionEndDate,
                iltBatchSessions = new List<ILTBatchSession> { currentSession }
            };
        }
        private static async Task<BatchUpdateNotificationsCommonData> PrepareBatchUpdateNotificationsData(string dbPointer, Modules moduleRecord, string skillName, ModuleBatchRequest moduleBatchRequest, string timeZoneKey, Skilltron_ClientConnection Db)
        {
            var batchSessions = new List<ILTBatchSessionRecord>();
            moduleBatchRequest.iltBatchSessions.ForEach(a =>
            {
                var additionalNote = "";
                if (!string.IsNullOrEmpty(a.iltBatchSessionMeta))
                {
                    var metaObject = JsonConvert.DeserializeObject<ILTBatchSessionMeta>(a.iltBatchSessionMeta);
                    additionalNote = metaObject.additionalNote;
                }
                DateTime sessionStart = TimeZoneInfo.ConvertTimeBySystemTimeZoneId(DateTime.SpecifyKind(a.sessionStartDate, DateTimeKind.Utc), timeZoneKey);
                DateTime sessionEnd = TimeZoneInfo.ConvertTimeBySystemTimeZoneId(DateTime.SpecifyKind(a.sessionEndDate, DateTimeKind.Utc), timeZoneKey);

                batchSessions.Add(new ILTBatchSessionRecord
                {
                    sessionName = a.sessionName,
                    sessionId = a.moduleSessionRecordId,
                    sessionStartDate = sessionStart.ToString("dd MMM,yyyy hh:mm tt"),
                    sessionEndDate = sessionEnd.ToString("dd MMM,yyyy hh:mm tt"),
                    additionalNote = additionalNote
                });
            });

            var sessionJoinDetails = new List<ILTLiveSessionUserDetail>();
            if (moduleBatchRequest.iltBatchSessions.Any())
            {
                sessionJoinDetails = getIltUserJoinDetails(dbPointer, moduleBatchRequest.moduleId, moduleBatchRequest.batchId);
            }

            var optimizeEmailsForOutlook = DBEntityHelper.isEmailOptimizationForOutLookRequired(dbPointer);
            var attachmentFileStrings = DBEntityHelper.getILTModuleAndBatchAttachments(moduleBatchRequest.moduleId, new List<int> { moduleBatchRequest.batchId }, dbPointer).Select(a => a.Orginal_File_Url).ToList();

            var orgInfo = DBEntityHelper.getOrganizationalInformation(Db);
            var organizerEmail = orgInfo.emailFromAddress;
            var clientUrl = orgInfo.clientUrl;

            var batchAuthorEmail = getBatchAuthorEmails(dbPointer, new List<int> { moduleBatchRequest.batchId });
            if (batchAuthorEmail.Any())
            {
                organizerEmail = batchAuthorEmail.FirstOrDefault().emailId;
            }

            var ioHelper = AppHelpers.getIoHelper();
            var imageUrl = !string.IsNullOrEmpty(moduleRecord.Module_Image_URL) ? ioHelper.getAbsoluteUrl(moduleRecord.Module_Image_URL, false) :
                ioHelper.getAbsoluteUrl(moduleRecord.Skills.Skill_Image_URL, false);
            var moduleUrl = AppHelpers.GetDynamicLinkHelper().GetShareableLinkForModule(moduleRecord.Module_ID, dbPointer);
            var isSessionLevelInvite = batchSessions.Any() && optimizeEmailsForOutlook;
            var trainingMaterials = getIltActivitiesUnderSection(dbPointer, moduleRecord.Module_ID, (int)ActivityMappingTypes.TRAINING_MATERIAL);

            return new BatchUpdateNotificationsCommonData
            {
                batchSessions = batchSessions,
                sessionJoinDetails = sessionJoinDetails,
                optimizeEmailsForOutlook = optimizeEmailsForOutlook,
                attachmentFileStrings = attachmentFileStrings,
                organizerEmail = organizerEmail,
                clientUrl = clientUrl,
                imageUrl = imageUrl,
                moduleUrl = moduleUrl,
                isSessionLevelInvite = isSessionLevelInvite,
                trainingMaterials = trainingMaterials
            };
        }
        public static async Task sendBatchUpdateEmailsInThread(string dbPointer, string skillName, ModuleBatchRequest moduleBatchRequest, Module_Batches oldbatchRecord, int skillId, string timeZoneKey, bool triggerBatchUpdate = false, string accessTokenString = "")
        {
            using (var Db = new Skilltron_ClientConnection(dbPointer))
            {
                if (moduleBatchRequest.batchStatus == (int)ModuleStates.PUBLISHED || moduleBatchRequest.batchStatus == (int)ModuleStates.COMPLETED && !moduleBatchRequest.isBackDatedBatch())
                {
                    var batchMeta = JsonConvert.DeserializeObject<ClassRoomMetaData>(moduleBatchRequest.batchMetaData);
                    var oldBatchMeta = JsonConvert.DeserializeObject<ClassRoomMetaData>(oldbatchRecord.Batch_MetaData);
                    if (triggerBatchUpdate || moduleBatchRequest.batchStartDate != oldbatchRecord.Batch_Start_Date || moduleBatchRequest.batchEndDate != oldbatchRecord.Batch_End_Date || batchMeta.venue != oldBatchMeta.venue)
                    {
                        var sqlFileHelper = UnityConfig.GetService<ISqlFileHelper>();
                        var dapperHelper = UnityConfig.GetService<IDapperHelper>();
                        string emptyString = string.Empty;

                        var existingModuleBatches = (from module in Db.Modules
                                                     where module.Module_ID == moduleBatchRequest.moduleId
                                                     select new
                                                     {
                                                         module
                                                     }).FirstOrDefault();
                        var moduleRecord = existingModuleBatches.module;

                        var moduleAudiencesList = sqlFileHelper.ExecuteQuery(sqlFileHelper.GetSqlFile()(SQLFileConstants.GetClassRoomModuleUsersDetails), queries =>
                        {
                            return dapperHelper.QueryList<ModuleBatchLearners>(queries, new
                            {
                                moduleId = moduleBatchRequest.moduleId,
                                batchId = moduleBatchRequest.batchId
                            }, dbPointer);
                        });
                        var moduleAudiences = moduleAudiencesList.Where(s => s.Email != null && s.Email != emptyString).ToList();

                        var batchInstructorsList = sqlFileHelper.ExecuteQuery(sqlFileHelper.GetSqlFile()(SQLFileConstants.GetInstructors), queries =>
                        {
                            return dapperHelper.QueryList<ModuleBatchInstructor>(queries, new
                            {
                                moduleId = moduleBatchRequest.moduleId,
                                batchIds = JsonConvert.SerializeObject(new List<int> { moduleBatchRequest.batchId })
                            }, dbPointer);
                        });
                        var batchInstructors = batchInstructorsList.Where(s => s.Email != null && s.Email != emptyString).ToList();
                        var trainerEmailTypePrefs = DBEntityHelper.getEmailTypePreferenceVariants((int)EmailTemplateTypes.CLASSROOM_MODULE_INSTRUCTOR_BATCH_UPDATE, Db);
                        bool isTrainerEmailEnabled = trainerEmailTypePrefs?.FirstOrDefault()?.IsEnabled == true;

                        if (moduleAudiences.Any() || (batchInstructors.Any() && isTrainerEmailEnabled))
                        {
                            var batchUpdateNotificationsData = await PrepareBatchUpdateNotificationsData(dbPointer, moduleRecord, skillName, moduleBatchRequest, timeZoneKey, Db);

                            if (moduleAudiences.Any())
                            {
                                var preReads = getIltActivitiesUnderSection(dbPointer, moduleBatchRequest.moduleId, (int)ActivityMappingTypes.PRE_MODULE);
                                var rescheduleNotifications = new List<ClassroomEmailNotifications>();

                                moduleAudiences.ForEach(audience =>
                                {
                                    var userDetail = new User
                                    {
                                        UserId = audience.UserId,
                                        Email = audience.Email,
                                        LastName = audience.LastName,
                                        FirstName = audience.FirstName
                                    };
                                    var isConfirmed = audience.Batch_user_status == (int)AudienceEnrollmentMode.CONFIRMED;

                                    if (batchUpdateNotificationsData.isSessionLevelInvite)
                                    {
                                        batchUpdateNotificationsData.batchSessions.ForEach(batchSession =>
                                        {
                                            var batchRequestSession = CreateBatchRequestForSession(moduleBatchRequest, batchSession.sessionId);
                                            var sessionJoinDetail = batchUpdateNotificationsData.sessionJoinDetails.Where(a => a.sessionId == batchSession.sessionId).FirstOrDefault();

                                            var emailNotification = getEmailNotificationsForLearner(
                                                userDetail,
                                                isConfirmed,
                                                moduleRecord.Module_Name,
                                                moduleRecord.Module_Description,
                                                batchUpdateNotificationsData.imageUrl,
                                                batchUpdateNotificationsData.moduleUrl,
                                                skillName,
                                                batchRequestSession,
                                                new List<ILTBatchSessionRecord> { batchSession },
                                                batchUpdateNotificationsData.sessionJoinDetails,
                                                sessionJoinDetail?.joinUrl,
                                                batchUpdateNotificationsData.attachmentFileStrings,
                                                timeZoneKey,
                                                batchUpdateNotificationsData.organizerEmail,
                                                dbPointer,
                                                batchUpdateNotificationsData.optimizeEmailsForOutlook,
                                                null,
                                                preReads
                                            );
                                            rescheduleNotifications.AddRange(emailNotification);
                                        });
                                    }
                                    else
                                    {
                                        rescheduleNotifications.AddRange(getEmailNotificationsForLearner(
                                            userDetail,
                                            isConfirmed,
                                            moduleRecord.Module_Name,
                                            moduleRecord.Module_Description,
                                            batchUpdateNotificationsData.imageUrl,
                                            batchUpdateNotificationsData.moduleUrl,
                                            skillName,
                                            moduleBatchRequest,
                                            batchUpdateNotificationsData.batchSessions,
                                            batchUpdateNotificationsData.sessionJoinDetails,
                                            string.Empty,
                                            batchUpdateNotificationsData.attachmentFileStrings,
                                            timeZoneKey,
                                            batchUpdateNotificationsData.organizerEmail,
                                            dbPointer,
                                            batchUpdateNotificationsData.optimizeEmailsForOutlook,
                                            null,
                                            preReads
                                        ));
                                    }
                                });

                                if (rescheduleNotifications.Count() > 0)
                                {
                                    rescheduleNotifications.ForEach(notification =>
                                    {
                                        notification.activities = batchUpdateNotificationsData.trainingMaterials;
                                    });
                                    await sendClassroomNotifications(rescheduleNotifications, (int)EmailTemplateTypes.CLASSROOM_MODULE_BATCH_UPDATED_NOTIFICATION, dbPointer);
                                }
                            }

                            if (batchInstructors.Any() && isTrainerEmailEnabled)
                            {
                                var trainerRescheduleNotifications = new List<ClassroomEmailNotifications>();
                                var instructorPermissions = getInstructorPermissions(batchInstructors.Select(a => a.instructorId).ToList(), skillId, dbPointer, Db);

                                batchInstructors.ForEach(instructor =>
                                {
                                    var instructorDetail = new User
                                    {
                                        UserId = instructor.instructorId,
                                        Email = instructor.Email,
                                        LastName = instructor.LastName,
                                        FirstName = instructor.FirstName
                                    };

                                    var instructorPermission = instructorPermissions.Where(a => a.instructorId == instructor.instructorId).FirstOrDefault();
                                    var permissionIds = new List<int>();

                                    if (instructorPermission != null)
                                    {
                                        permissionIds = instructorPermission.permissions.Select(a => a.permissionId).ToList();
                                    }

                                    var metaObject = new
                                    {
                                        skillId,
                                        skillName,
                                        programId = moduleRecord.Skills.Program_Id,
                                        programName = from program in Db.Programs where program.Program_Id == moduleRecord.Skills.Program_Id select program.Program_Name,
                                        skillPermissions = permissionIds
                                    };
                                    var encodedMetaString = getEncodedMetaForModuleUrl(metaObject);
                                    var trainerModuleUrl = $"{batchUpdateNotificationsData.clientUrl}#!/classroom/create/{skillId}/{moduleRecord.Module_ID}/4/{encodedMetaString}";

                                    if (batchUpdateNotificationsData.isSessionLevelInvite)
                                    {
                                        batchUpdateNotificationsData.batchSessions.ForEach(batchSession =>
                                        {
                                            var batchRequestSession = CreateBatchRequestForSession(moduleBatchRequest, batchSession.sessionId);
                                            var sessionJoinDetail = batchUpdateNotificationsData.sessionJoinDetails.Where(a => a.sessionId == batchSession.sessionId).FirstOrDefault();

                                            var emailNotification = getEmailNotificationsForLearner(
                                                instructorDetail,
                                                true,
                                                moduleRecord.Module_Name,
                                                moduleRecord.Module_Description,
                                                batchUpdateNotificationsData.imageUrl,
                                                trainerModuleUrl,
                                                skillName,
                                                batchRequestSession,
                                                new List<ILTBatchSessionRecord> { batchSession },
                                                batchUpdateNotificationsData.sessionJoinDetails,
                                                sessionJoinDetail?.joinUrl,
                                                null,
                                                timeZoneKey,
                                                batchUpdateNotificationsData.organizerEmail,
                                                dbPointer,
                                                batchUpdateNotificationsData.optimizeEmailsForOutlook
                                            );
                                            trainerRescheduleNotifications.AddRange(emailNotification);
                                        });
                                    }
                                    else
                                    {
                                        trainerRescheduleNotifications.AddRange(getEmailNotificationsForLearner(
                                            instructorDetail,
                                            true,
                                            moduleRecord.Module_Name,
                                            moduleRecord.Module_Description,
                                            batchUpdateNotificationsData.imageUrl,
                                            trainerModuleUrl,
                                            skillName,
                                            moduleBatchRequest,
                                            batchUpdateNotificationsData.batchSessions,
                                            batchUpdateNotificationsData.sessionJoinDetails,
                                            string.Empty,
                                            null,
                                            timeZoneKey,
                                            batchUpdateNotificationsData.organizerEmail,
                                            dbPointer,
                                            batchUpdateNotificationsData.optimizeEmailsForOutlook,
                                            null
                                        ));
                                    }
                                });

                                if (trainerRescheduleNotifications.Count() > 0)
                                {
                                    var instructorBatchDetailChangedData = new ClassroomInstructorBatchDetailChanged
                                    {
                                        moduleId = moduleRecord.Module_ID,
                                        moduleName = moduleRecord.Module_Name,
                                        skillId = moduleRecord.Skill_ID,
                                        programId = moduleRecord.Skills.Program_Id,
                                        programName = (from program in Db.Programs where program.Program_Id == moduleRecord.Skills.Program_Id select program.Program_Name).FirstOrDefault(),
                                        skillName = skillName
                                    };
                                    var userIds = trainerRescheduleNotifications.Select(a => a.userId).ToList();
                                    instructorBatchDetailChangedData.PrepareAndInsertNotifications<ClassroomInstructorBatchDetailChanged>(userIds, moduleRecord.Module_ID, dbPointer, accessTokenString);

                                    trainerRescheduleNotifications.ForEach(notification =>
                                    {
                                        notification.activities = batchUpdateNotificationsData.trainingMaterials;
                                    });

                                    await sendClassroomNotifications(trainerRescheduleNotifications, (int)EmailTemplateTypes.CLASSROOM_MODULE_INSTRUCTOR_BATCH_UPDATE, dbPointer);
                                }
                            }
                        }

                        #region In-app and push notification

                        if (moduleAudiencesList.Any())
                        {
                            var rescheduleNotifications = new List<ClassroomEmailNotifications>();

                            moduleAudiencesList.ForEach(audience =>
                            {
                                var isConfirmed = audience.Batch_user_status == (int)AudienceEnrollmentMode.CONFIRMED;

                                ClassroomEmailNotifications classRoomEmailNotification = new ClassroomEmailNotifications
                                {
                                    userId = audience.UserId,
                                    classroomModuleName = moduleRecord.Module_Name,
                                    status = isConfirmed ? "Confirmed" : "Waitlisted",
                                };
                                rescheduleNotifications.Add(classRoomEmailNotification);
                            });
                            if (rescheduleNotifications.Count() > 0)
                            {
                                prepareRescheduleNotifications(moduleRecord.Module_ID, moduleRecord.Skill_ID, rescheduleNotifications, dbPointer, accessTokenString);
                            }
                        }
                        #endregion
                    }
                }
            }
        }
        
        /// <summary>
        /// Generate Certificate for users event
        /// </summary>
        /// <param name="moduleId"></param>
        /// <param name="userId"></param>
        /// <param name="certificateType"></param>
        /// <param name="accessTokenString"></param>
        /// <param name="dbPointer"></param>
        public static async Task GenerateCertificateForUserEvent(int moduleId, int userId, int certificateType, string dbPointer, string accessTokenString)
        {
            using (var Db = new Skilltron_ClientConnection(dbPointer))
            {
                var results = await DBEntityHelper.generateCertificateForUser(Db, userId, dbPointer, new CertificateRequestObject { courseId = moduleId }, false, certificateType);
                if(results == null)
                {
                    //This log will be helpful to identify why the certificate was not generated for user though the event is processed successfully
                    LogHelper.logInfo($"GenerateCertificateForUser event processing stopped for moduleId {moduleId} - userId - {userId} and dbPointer = {dbPointer}", null, dbPointer);
                    return;
                }
                var userCertificate = await DBModuleEntityHelper.getUserModuleCertificateDetails(userId, moduleId, Db, (int)ModuleTypes.SELFPACED);
                if (userCertificate != null && userCertificate.isCertificateEnabled && !string.IsNullOrEmpty(userCertificate.moduleCompletionDate) && !string.IsNullOrEmpty(userCertificate.email))
                {
                    var terminologyMaster = DBEntityHelper.initTerminology(Db);
                    userCertificate.moduleTerminology = terminologyMaster.curateText("{term_selfpaced_module_1}", userCertificate.userPreferredLanguage);
                    var versionInfo = DBEntityHelper.getModuleVersionInfoForEmail(dbPointer, userCertificate.versionNumber, userCertificate.moduleMetadata);
                    userCertificate.moduleName = $"{userCertificate.moduleName}{versionInfo}";
                    DBModuleEntityHelper.sendModuleCertificateNotification(userCertificate, results.savedFilePath, dbPointer, (int)EmailTemplateTypes.SELFPACED_MODULE_CERTIFICATE_NOTIFICATION);
                }
            }
        }

        public static async Task TriggerActionToRemoveRewardsOnModuleReset(List<int> userIds, int moduleId, string dbPointer)
        {
            var eventConfig = AppHelpers.getEventConfig();

            var learnersToTrigger = AppHelpers.ListPartitionToChunks(userIds, 1000);

            foreach (var learnerIds in learnersToTrigger)
            {
                var resetData = new
                {
                    data = new
                    {
                        moduleId,
                        userJson = JsonConvert.SerializeObject(learnerIds)
                    },
                    task = CloudEventTypes.ONMODULE_ACTIVITY_RESET_REMOVE_REWARDS_TASK
                };

                try
                {
                    var disprzMessageBase = new DisprzMessage(
                        null,
                        CustomConfigurationProvider.AppSettings("ApiUrl"),
                        "EVENT",
                        CloudEventTypes.ONMODULE_ACTIVITY_RESET_REMOVE_REWARDS_TYPE,
                        null,
                        resetData,
                        new MessageContext(
                            dbPointer,
                            ConfigurationManager.AppSettings["DeploymentRegion"],
                            null,
                            AgentType.BACKEND_PROCESS
                        )
                    );

                    await DisprzEventServiceProvider.CloudEventHelper.PublishEvent(
                        eventConfig.EventGridEndpoint,
                        eventConfig.EventGridKey,
                        disprzMessageBase
                    );
                }
                catch (Exception e)
                {
                    LogHelper.logError(
                        EventCoreConstants.EventHandlerCode + " - Error while publishing event to reset rewards on module reset",
                        e,
                        resetData,
                        dbPointer
                    );
                }

            }
        }

        /// <summary>
        /// Get Pre-requisite completion
        /// </summary>
        /// <param name="preRequisiteModuleIds"></param>
        /// <param name="userId"></param>
        /// <param name="dbPointer"></param>
        /// <returns></returns>
        public static List<PreRequisiteModuleDetails> GetPrerequisiteModuleCompletionStatus(List<int> preRequisiteModuleIds, int userId, string dbPointer)
        {
            var sqlFileHelper = UnityConfig.GetService<ISqlFileHelper>();
            return sqlFileHelper.ExecuteQuery(sqlFileHelper.GetSqlFile()(SQLFileConstants.GetPreRequisiteModuleCompletionStatus), queries =>
            {
                return UnityConfig.GetService<IDapperHelper>().QueryList<PreRequisiteModuleDetails>(queries, new { preRequisiteIds = JsonConvert.SerializeObject(preRequisiteModuleIds), userid = userId }, dbPointer);
            });
        }
        #region Private Methods
        /// <summary>
        /// Retrieves module details including metaData, tags, attributes, and activities.
        /// </summary>
        private static dynamic GetModuleDetails(Skilltron_ClientConnection Db, int moduleId)
        {
            return (from module in Db.Modules
                    where module.Module_ID == moduleId
                    select new
                    {
                        module,
                        moduleUdfMapping = module.Module_User_Defined_Field_Associations.Select(moduleudfMap => new UserDefinedFieldListItem
                        {
                            fieldId = moduleudfMap.Field_Id,
                            listItemId = moduleudfMap.List_Item_Id
                        }).ToList(),
                        Module_Activities_Mapping = module.Module_Activities_Mapping.ToList(),
                        moduleTags = module.Module_Tag_Mapping.Select(tag => new ModuleTag
                        {
                            tagId = tag.Module_Tags.Tag_Id,
                            tagName = tag.Module_Tags.Tag_Name,
                            isPrimary = tag.Module_Tags.Is_Primary
                        }).ToList(),
                        moduleAttributeValues = module.Module_Attribute_Values.Select(s => new ModuleAttributeValue
                        {
                            moduleId = s.Module_Id,
                            attributeValue = s.Attribute_Value,
                            attributeId = s.Attribute_Id,
                            attributeName = s.Module_Attribute_Definitions.Attribute_Name,
                        }).ToList(),
                        isNewQuizAvailable = module.Module_Activities_Mapping.Any(activity => activity.Activities.Activity_Type_ID == (int)ActivityTypes.QUIZ_V2)
                    }).FirstOrDefault();
        }

        /// <summary>
        /// Arrange and create new Module with version control
        /// </summary>
        /// <returns></returns>
        private static async Task<int> CloneModuleAsync(Skilltron_ClientConnection Db,dynamic moduleRecord,int moduleId, bool isVersionCreation, int userId, int toSkillId)
        {

            var dbPointer = Db.DbPointer;

            var moduleName = moduleRecord.module.Module_Name;
            string versionName = "1.0";
            int versionNumber = 1;
            int parentModuleId = 0;
            int latestVersionId = moduleRecord.module.Module_ID;// max version is second latest
            if (!isVersionCreation)
            {
                var sqlFileHelper = UnityConfig.GetService<ISqlFileHelper>();
                var userInfo = sqlFileHelper.ExecuteQuery(sqlFileHelper.GetSqlFile()(SQLFileConstants.GetUserPreferredLanguage), queries =>
                {
                    return UnityConfig.GetService<IDapperHelper>().Query<UserBaseClass>(queries, new { userId }, dbPointer);
                });
                var localizeTextMaster = await LocalizeTextHelper.GetLocalizedJsonDataAsync(userInfo?.userPreferredLanguage ?? "en", dbPointer);
                var cloneOfLocalizedText = localizeTextMaster.GetLocaleText("common.clone.cloneOfText");
                if (string.IsNullOrEmpty(cloneOfLocalizedText))
                {
                    cloneOfLocalizedText = "Clone of";
                }
                moduleName = $"{cloneOfLocalizedText} {moduleRecord.module.Module_Name}";
                latestVersionId = 0;
            }
            else
            {
                parentModuleId = await GetParentModuleIdAsync(moduleId, dbPointer);
                if (parentModuleId > 0)
                {
                    int maxVersionOfModule = await GetMaxVersionNumberOfModuleAsync(parentModuleId, dbPointer);
                    versionNumber = maxVersionOfModule + 1;
                }
                versionName = $"{versionNumber}.0";
            }

            var moduleEntity = new SkillModuleRequest
            {
                name = moduleName,
                topicName = moduleName,
                author = moduleRecord.module.Module_Author,
                description = moduleRecord.module.Module_Description,
                discoverabilityData = new DiscoverabilitySettings
                {
                    isSelfEnrollmentAllowed = moduleRecord.module.Allow_Self_Enrollment,
                    competencyLevel = moduleRecord.module.Target_Competency_Level,
                    searchKeyWords = moduleRecord.module.Search_Keywords,
                    moduleTags = moduleRecord.moduleTags,
                    udfValues = moduleRecord.moduleUdfMapping,
                    moduleAttributeValues = moduleRecord.moduleAttributeValues
                },
                isModuleVisibleToNewLearners = moduleRecord.module.Module_Auto_Publish,
                moduleImageUrl = "", // Will be replaced with the cloned image after creation, since creation will expect base64 and to avoid unnecessary conversion
                skillId = toSkillId,
                moduleType = moduleRecord.module.Module_Type,
                versionNumber = versionNumber,
                versionName = versionName,
                parentModuleId = parentModuleId,
                latestVersionId = latestVersionId,
                estimatedTime = moduleRecord.module.Module_Est_Time
            };
            var newModuleId = DBEntityHelper.createModule(moduleEntity, Db, userId);
            moduleEntity.discoverabilityData.moduleId = newModuleId;
            saveDiscoverabilitySettings(Db, moduleEntity.discoverabilityData);

            return newModuleId;
        }

        /// <summary>
        /// Clone LeaderBoardPoints Override to new Module
        /// <returns></returns>
        private static async Task CloneLeaderBoardPointsOverrideAsync(Skilltron_ClientConnection Db,int oldModuleId, int newModuleId, string eventname)
        {
            var completionOverRidePoint = await getLeaderBoardOverRidePoint(Db.DbPointer, oldModuleId, eventname);

            if (completionOverRidePoint >= 0)
            {
                updateModuleCompletionPoint(Db, new LeaderBoardOverrideRequest
                {
                    entityId = newModuleId,
                    points = completionOverRidePoint,
                    eventName = eventname
                });
            }
        }

        /// <summary>
        /// Updates the cloned module details, including metadata, image URL, and activity count.
        /// </summary>
        private static dynamic UpdateClonedModuleDetails(
            Skilltron_ClientConnection Db, int newModuleId, dynamic moduleRecord, string cloneModuleImageUrl)
        {
            var newModuleDetails = (from newModule in Db.Modules
                                    where newModule.Module_ID == newModuleId
                                    select new
                                    {
                                        newModule
                                    }).FirstOrDefault();

            newModuleDetails.newModule.Module_Image_URL = cloneModuleImageUrl;

            newModuleDetails.newModule.Module_Activity_Count = moduleRecord.Module_Activities_Mapping.Count;

            // Below works only when the DBEntityHelper.checkAndSetModuleSurveyId code runs
            // var moduleMeta = (!string.IsNullOrEmpty(newModuleDetails.newModule.Module_Metadata)) ? JsonConvert.DeserializeObject<ClassRoomMetaData>(newModuleDetails.newModule.Module_Metadata) : new ClassRoomMetaData();

            // To be removed when the survey clone is done
            var moduleMeta = (!string.IsNullOrEmpty(moduleRecord.module.Module_Metadata))
                                ? JsonConvert.DeserializeObject<ClassRoomMetaData>(moduleRecord.module.Module_Metadata)
                                : new ClassRoomMetaData();

            moduleMeta.surveyId = string.Empty;
            moduleMeta.previewUrl = string.Empty;
            moduleMeta.isReopened = false; // This should be updated, to avoid issues while cloning the re-opened modules
            moduleMeta.copiedFromModuleId = moduleRecord.module.Module_ID;
            moduleMeta.isOptedPublishLater = false;
            moduleMeta.scheduleJobId = string.Empty;
            moduleMeta.isCreatedByBulkUpload = false;

            newModuleDetails.newModule.Module_Metadata = JsonConvert.SerializeObject(moduleMeta);

            Db.SaveChanges();

            return newModuleDetails;
        }

        /// <summary>
        /// Clones an activity and creates a new module activity mapping.
        /// </summary>
        private static List<int> CloneActivitiesAndGetActivityToParse(
            Skilltron_ClientConnection Db, List<Module_Activities_Mapping> activities,
            int newModuleId, int userId, string dbPointer, ref bool assignmentEvaluatorsPresentInModule)
        {
            List<int> activityToBeParsed = new List<int>();
            foreach (var activity in activities)
            {
                var assignmentEvaluatorsPresent = false;
                var canActivityParsedForGenAi = false;

                var activityId = DBEntityHelper.cloneActivity(
                    Db, activity.Activity_ID, userId, dbPointer,
                    out assignmentEvaluatorsPresent, out canActivityParsedForGenAi);

                assignmentEvaluatorsPresentInModule |= assignmentEvaluatorsPresent;

                string mappingMetaString = null;
                if (!string.IsNullOrEmpty(activity.Mapping_Meta_Data))
                {
                    var mappingMetaObject = JsonConvert.DeserializeObject<ModuleActivityMappingMeta>(activity.Mapping_Meta_Data);
                    var groupIdString = mappingMetaObject.groupId;

                    if (!string.IsNullOrEmpty(groupIdString))
                    {
                        var groupIdSplits = groupIdString.Split('-');
                        mappingMetaString = JsonConvert.SerializeObject(new ModuleActivityMappingMeta
                        {
                            contentLanguage = mappingMetaObject.contentLanguage,
                            groupId = $"{newModuleId}-{groupIdSplits[1]}-{groupIdSplits[2]}"
                        });
                    }
                }

                var moduleActivityMapping = Db.Module_Activities_Mapping.Create();
                moduleActivityMapping.Activity_ID = activityId;
                moduleActivityMapping.Updated_On = DateTime.UtcNow;
                moduleActivityMapping.Mapping_Type = activity?.Mapping_Type ?? 0;
                moduleActivityMapping.Mapping_Meta_Data = mappingMetaString;
                moduleActivityMapping.Module_ID = newModuleId;
                moduleActivityMapping.Activity_Order = activity?.Activity_Order ?? 0;
                Db.Module_Activities_Mapping.Add(moduleActivityMapping);

                if (canActivityParsedForGenAi)
                {
                    activityToBeParsed.Add(activityId);
                }
            }

            return activityToBeParsed;
        }
        #endregion

        /// <summary>
        /// Method to delete meeting records for sessions
        /// </summary>
        /// <param name="Db"></param>
        /// <param name="sessionIds"></param>
        /// <param name="userId"></param>
        /// <returns></returns>
        public static async Task RemoveSessionMeetings(Skilltron_ClientConnection Db, List<int> sessionIds, int userId)
        {
            bool IsTrainerConflictDetectionEnabled = DBEntityHelper.IsSessionTrainerConflictDetectionEnabled(Db);
            if(!IsTrainerConflictDetectionEnabled)
            {
                return;
            }
            var data = new
            {
                data = sessionIds.Select(p => new MeetingUserBase
                {
                    EntityId = p,
                    EntityType = MeetingEntityType.Session.ToString(),
                })
            };

            var disprzMessageBase = new DisprzMessage(
                null,
                CustomConfigurationProvider.AppSettings("ApiUrl"),
                "EVENT",
                "com.classroomapi.calendar.remove-meeting",
                null,
                data,
                new MessageContext(Db.DbPointer, ConfigurationManager.AppSettings["DeploymentRegion"],
                userId,
                AgentType.WEB_UI)
            );

            var eventConfig = AppHelpers.getEventConfig();
            await DisprzEventServiceProvider.CloudEventHelper.PublishEvent(eventConfig.EventGridEndpoint, eventConfig.EventGridKey, disprzMessageBase);
        }

        public static bool CheckNominationNotificationsEnabled(string dbPointer)
        {
            var sqlFileHelper = UnityConfig.GetService<ISqlFileHelper>();
            return sqlFileHelper.ExecuteQuery(sqlFileHelper.GetSqlFile()(SQLFileConstants.CheckNominationNotificationsEnabled), queries =>
            {
                return UnityConfig.GetService<IDapperHelper>().Query<bool>(queries, null, dbPointer);
            });

        }
        
        public static async Task<bool> publishSelfpacedByJobAsync(ModulePublishRequest request,int trainerUserId,string dbPointer)
        {
            using (var Db = new Skilltron_ClientConnection(dbPointer))
            {
                LogHelper.logInfo($"Scheduled publish started for module - {request.moduleId}", new { request.moduleId }, dbPointer);
                var selectedLearners = (from publishMap in Db.Learning_Context_User_Mapping
                                        where publishMap.Context_Id == request.moduleId
                                        && publishMap.Context_Type == (int)LearningContextTypes.SCHEDULED_MODULE_PUBLISH
                                        select publishMap.User_Id).ToList();
                request.selectedLearnerIds = selectedLearners;
                string accessTokenString = "";
                AccessToken accessToken = new AccessToken
                {
                    generatedOn = DateTime.UtcNow,
                    expiry = 5,
                    dbPointer = dbPointer,
                    userId = trainerUserId,
                    region = ConfigurationManager.AppSettings["DeploymentRegion"]
                };
                accessTokenString = CryptoHelper.Encrypt(accessToken);
                try
                {
                    var moduleRecord = (from module in Db.Modules
                                        where module.Module_ID == request.moduleId
                                        select module).FirstOrDefault();
                    if (moduleRecord != null && !string.IsNullOrEmpty(moduleRecord.Module_Metadata))
                    {
                        var moduleMetaObject = JsonConvert.DeserializeObject<ClassRoomMetaData>(moduleRecord.Module_Metadata);
                        DateTime dueDateToAssign = DBModuleEntityHelper.getDueDateForLearner(moduleRecord.Module_Completion_Days, (DateTime)moduleRecord.Module_Due_Date, (DateTime)moduleRecord.Module_Publish_Date, moduleMetaObject.isFixedDueDate);
                        request.moduleDueDate = dueDateToAssign;
                    }
                    var flag = await DBModuleEntityHelper.publishSelfpacedModule(request, dbPointer, accessTokenString, true);

                    if (flag)
                    {
                        var sqlFileHelper = UnityConfig.GetService<ISqlFileHelper>();
                        await sqlFileHelper.ExecuteQuery(sqlFileHelper.GetSqlFile()(SQLFileConstants.UpdateLearningContext), queries =>
                        {
                            return UnityConfig.GetService<IDapperHelper>().ExecuteAsync(queries, new { processedOn = DateTime.UtcNow, moduleId = moduleRecord.Module_ID, contextType = (int)LearningContextTypes.SCHEDULED_MODULE_PUBLISH }, dbPointer);
                        });
                    }
                    return flag;
                }
                catch (Exception ex)
                {
                    LogHelper.logError($"Error in Scheduled publish for moddule - {request.moduleId}", ex, null, dbPointer);
                    throw ex;
                }
            }
        }

        public static List<int> GetModuleRecordsForReclassifiedSkill(int skillId, int userId, string dbPointer)
        {
            var sqlFileHelper = UnityConfig.GetService<ISqlFileHelper>();
            return sqlFileHelper.ExecuteQuery(sqlFileHelper.GetSqlFile()(SQLFileConstants.GetModuleRecordsForReclassifiedSkill), queries =>
            {
                return UnityConfig.GetService<IDapperHelper>().QueryList<int>(queries, new { skillId = skillId, userid = userId }, dbPointer);
            });
        }
        public static async Task<bool> isSelfEnrolledAllowedForAModule(int moduleId, string dbPointer)
        {
            using (var Db = new Skilltron_ClientConnection(dbPointer))
            {
                LogHelper.logInfo($"Checking if module allows self enrollment - {moduleId}", new { moduleId }, dbPointer);
                try
                {
                    var moduleObj = (from module in Db.Modules
                                        where module.Module_ID == moduleId
                                            select new
                                            {
                                                AllowSelfEnrollment = module.Allow_Self_Enrollment
                                            }).FirstOrDefault();
                    if (moduleObj == null)
                    {
                        LogHelper.logInfo($"Module not found for moduleId: {moduleId}", new { moduleId }, dbPointer);
                        return false;
                    }

                    return moduleObj.AllowSelfEnrollment;
                }
                catch (Exception ex)
                {
                    LogHelper.logError($"Error in fetiching isSelfEnrollemnt for a moddule - {moduleId}", ex, null, dbPointer);
                    throw ex;
                }                
            }
        }
    }
}