using DisprzCommonLibrary.Models.Enums;
using DisprzEventCore.Enums;
using DisprzEventCore.Models;
using DisprzEventCore.Utils;
using DisprzLibrary.NetFramework.CustomConfigurationProvider;
using System;
using System.Collections.Generic;
using System.Configuration;
using System.Diagnostics;
using System.Linq;
using System.Threading.Tasks;
using System.Web;
using WebApiService.AppClasses.Enums;
using WebApiService.AppClasses.Helpers;
using WebApiService.AppClasses.Notification;
using WebApiService.DbModels;
using WebApiService.DTOs.Common;
using WebApiService.DTOs.Corporate;
using WebApiService.Utils;

namespace WebApiService.AppClasses.Observables
{
    public class ModuleCertificateActions : IApplicationEvents
    {
        public void onActivityLaunchedInBatch(MinimalisticUser user, int activityId, int batchId)
        {

        }

        public async Task onArtifactArticleCompleted(MinimalisticUser user, int clientArtifactId, string artifactId)
        {

        }

        public async Task onArtifactVideoCompleted(MinimalisticUser user, int clientArtifactId, string artifactId)
        {

        }

        public async Task onArtifactPodcastCompleted(MinimalisticUser user, int clientArtifactId, string artifactId)
        {

        }

        public void removeModuleCertificate(MinimalisticUser user, int moduleId, bool isAbsent, int certificateType)
        {
            try
            {
                if (isAbsent)
                {
                    using (Skilltron_ClientConnection Db = new Skilltron_ClientConnection(user.dbPointer))
                    {
                        Db.Database.ExecuteSqlCommand($"DELETE FROM User_Certificates WHERE User_Id = {user.UserId} AND Certificate_Entity_Id = {moduleId} AND Certificate_Type = {certificateType}");
                        Db.SaveChanges();
                    }
                }
            }
            catch (Exception ex)
            {
                LogHelper.logError("exception in ModuleCertificateAction.removeModuleCertificate", ex, new { user.UserId, moduleId, certificateType }, dbPointer: user.dbPointer);
            }
        }

        public async Task onAttendanceMarked(MinimalisticUser user, int moduleId, int batchId, DateTime batchStartDate, DateTime batchEndDate, bool isAbsent)
        {
            try
            {
                removeModuleCertificate(user, moduleId, isAbsent, (int)UserCertificateTypes.INTERNAL_MODULE);
            }
            catch (Exception ex)
            {
                LogHelper.logError("exception in ModuleCertificateAction.onAttendanceMarked", ex, new { user.UserId, moduleId, batchId, batchStartDate, batchEndDate , isAbsent }, dbPointer: user.dbPointer);
            }
        }

        public async Task onBuzzPostCommentCreated(MinimalisticUser currUser, int buzzPostId, int buzzPostCommentId)
        {

        }

        public async Task onBuzzPostCreated(MinimalisticUser currUser, int buzzPostId)
        {

        }

        public async Task onClassroomModuleCompleted(MinimalisticUser user, int moduleId, int batchId = 0)
        {
            try
            {
                using (var Db = new Skilltron_ClientConnection(user.dbPointer))
                {
                    var results = await DBEntityHelper.generateCertificateForUser(Db, user.UserId, user.dbPointer, new CertificateRequestObject { courseId = moduleId }, false, (int)UserCertificateTypes.INTERNAL_MODULE);
                    var userCertificate = await DBModuleEntityHelper.getUserModuleCertificateDetails(user.UserId, moduleId, Db, (int)ModuleTypes.CLASSROOM);
                    if (userCertificate != null && userCertificate.isCertificateEnabled && !string.IsNullOrEmpty(userCertificate.moduleCompletionDate) && !string.IsNullOrEmpty(userCertificate.email))
                    {
                        var terminologyMaster = DBEntityHelper.initTerminology(Db);
                        userCertificate.moduleTerminology = terminologyMaster.curateText("{term_classroom_module_1}", userCertificate.userPreferredLanguage);
                        //Send Classroom Module Certificate Notification
                        TaskWithContext.Run(() =>
                        {
                            DBModuleEntityHelper.sendModuleCertificateNotification(userCertificate, results.savedFilePath, user.dbPointer, (int)EmailTemplateTypes.CLASSROOM_MODULE_CERTIFICATE_NOTIFICATION);
                        });
                    }
                }
            }
            catch (Exception ex)
            {
                LogHelper.logError("exception in ModuleCertificateAction.onClassroomModuleCompleted", ex, new { user.UserId, moduleId }, dbPointer: user.dbPointer);
            }
        }

        public async Task onClassroomModuleEnrolled(MinimalisticUser user, int moduleId, int batchId, bool isSelfEnrolled)
        {

        }

        public async Task onClassroomSurveySubmitted(MinimalisticUser user, int moduleId, int batchId, DateTime batchStartDate, DateTime batchEndDate, bool isAbsent)
        {

        }

        public async Task onExternalILTAttendanceMarked(MinimalisticUser user, int moduleId, int batchId, DateTime batchStartDate, DateTime batchEndDate, bool isAbsent)
        {
            try
            {
                removeModuleCertificate(user, moduleId, isAbsent, (int)UserCertificateTypes.INTERNAL_MODULE);
            }
            catch (Exception ex)
            {
                LogHelper.logError("exception in ModuleCertificateActions.getGamificationPointsSetting", ex, new {user.UserId,batchId,batchStartDate,batchEndDate,isAbsent}, dbPointer: user.dbPointer);
            }
        }

        public async Task onJourneyCompleted(MinimalisticUser user, int journeyId, string journeyName)
        {

        }

        public async Task onJourneyProgress(string dbPointer, List<int> userIds, int journeyId)
        {
        }

        public void onJourneyPushedToLearner(MinimalisticUser trainer, MinimalisticUser currUser, int journeyId)
        {

        }

        public async Task onLiveModuleCompleted(MinimalisticUser user, int moduleId, string eventIdentifier)
        {
            try
            {
                await generateCertificate(user.dbPointer, moduleId, user.UserId);
            }
            catch (Exception ex)
            {
                LogHelper.logError("exception in ModuleCertificateAction.onLiveModuleCompleted", ex, new { user.UserId, moduleId, eventIdentifier }, dbPointer: user.dbPointer);
            }
        }

        public async Task onMaxScoreCredit(MinimalisticUser user, int activityId, int activityType)
        {

        }

        public async Task onMoocModuleCompleted(MinimalisticUser user, int moduleId)
        {
            try
            {
                using (var Db = new Skilltron_ClientConnection(user.dbPointer))
                {
                    var results = await DBEntityHelper.generateCertificateForUser(Db, user.UserId, user.dbPointer, new CertificateRequestObject { courseId = moduleId }, false, (int)UserCertificateTypes.INTERNAL_MODULE); 
                }
            }
            catch (Exception ex)
            {
                LogHelper.logError("exception in ModuleCertificateAction.onMoocModuleCompleted", ex, new { user.UserId, moduleId }, dbPointer: user.dbPointer);
            }

        }

        public async Task onSelfPacedModuleActivityCompleted(MinimalisticUser user, int activityId)
        {

        }

        public async Task onSelfPacedModuleCompleted(MinimalisticUser user, int moduleId, bool isEarlyCompletion)
        {
            try
            {
                var eventConfig = AppHelpers.getEventConfig();
                
                var certificatePayload = new {
                    moduleId,
                    userId = user.UserId,
                    certificateType = (int)UserCertificateTypes.INTERNAL_MODULE
                };

                try
                {
                    var disprzMessageBase = new DisprzMessage(null, CustomConfigurationProvider.AppSettings("ApiUrl"), "EVENT", "com.skilltronapi.module.certificate", null, certificatePayload, new MessageContext(
                            user.dbPointer, ConfigurationManager.AppSettings["DeploymentRegion"], user.UserId, AgentType.WEB_UI
                        )
                    );
                    await DisprzEventServiceProvider.CloudEventHelper.PublishEvent(eventConfig.EventGridEndpoint, eventConfig.EventGridKey, disprzMessageBase);
                }
                catch (Exception e)
                {
                    LogHelper.logError(EventCoreConstants.EventHandlerCode + " - Error while marking activity as complete for certificate", e, certificatePayload, user.dbPointer);
                    throw e;
                }
            }
            catch (Exception ex)
            {
                LogHelper.logError("exception in ModuleCertificateAction.onSelfPacedModuleCompleted", ex, new { user.UserId, moduleId, isEarlyCompletion }, dbPointer: user.dbPointer);
            }
        }

        public async Task onSelfPacedModuleSurveySubmitted(MinimalisticUser user, int moduleId)
        {

        }

        public async Task onUserCreated(MinimalisticUser user)
        {

        }
        public async Task onUserCreated(List<MinimalisticUser> user, string dbPointer)
        {

        }
        public async Task onUserAttributeChanged(MinimalisticUser user, List<UserAttributeChange> userAttributeChanges)
        {

        }
        public async Task onUserLogin(MinimalisticUser user, bool isFirstLogin)
        {

        }

        private async Task generateCertificate(string dbPointer,int moduleId,int userId)
        {
            try
            {
                using (var Db = new Skilltron_ClientConnection(dbPointer))
                {
                    await DBEntityHelper.generateCertificateForUser(Db, userId, dbPointer, new CertificateRequestObject { courseId = moduleId }, false, (int)UserCertificateTypes.INTERNAL_MODULE);
                }
            }
            catch (Exception ex)
            {
                LogHelper.logError("exception in LeaderBoardActions.getGamificationPointsSetting", ex, new { moduleId,userId}, dbPointer: dbPointer);
            }
        }
        

        public void onAssessmentGraded(MinimalisticUser trainerUser, int userId, int assessmentId)
        {
            
        }

        public async Task onLiveModuleProgress(MinimalisticUser user, int moduleId)
        {
            
        }
    }
}