using System;
using System.Collections.Generic;
using System.Data.SqlClient;
using System.Linq;
using System.Threading.Tasks;
using System.Web;
using WebApiService.AppClasses.Enums;
using WebApiService.AppClasses.Helpers;
using WebApiService.DbModels;
using WebApiService.DTOs.Common;
using WebApiService.AppClasses.Helpers;
using WebApiService.DTOs.Corporate;
using System.Diagnostics;
using WebApiService.Utils;
using DisprzCommonLibrary.Dapper.Interface;
using DisprzCommonLibrary.Models.Enums;
using WebApiService.App_Start;

namespace WebApiService.AppClasses.Observables
{
    public class JourneyActions : IApplicationEvents
    {
        public void onActivityLaunchedInBatch(MinimalisticUser user, int activityId, int batchId)
        {
            
        }

        public async Task onArtifactArticleCompleted(MinimalisticUser user, int clientArtifactId, string artifactId)
        {
            
        }

        public async Task onArtifactPodcastCompleted(MinimalisticUser user, int clientArtifactId, string artifactId)
        {
            
        }

        public async Task onArtifactVideoCompleted(MinimalisticUser user, int clientArtifactId, string artifactId)
        {
            
        }

        public void onAssessmentGraded(MinimalisticUser trainerUser, int userId, int assessmentId)
        {
            
        }

        public async Task onAttendanceMarked(MinimalisticUser user, int moduleId, int batchId, DateTime batchStartDate, DateTime batchEndDate, bool isAbsent)
        {
            
        }

        public async Task onBuzzPostCommentCreated(MinimalisticUser currUser, int buzzPostId, int buzzPostCommentId)
        {
            
        }

        public async Task onBuzzPostCreated(MinimalisticUser currUser, int buzzPostId)
        {
            
        }

        public async Task onClassroomModuleCompleted(MinimalisticUser user, int moduleId, int batchId = 0)
        {
            
        }

        public async Task onClassroomModuleEnrolled(MinimalisticUser user, int moduleId, int batchId, bool isSelfEnrolled)
        {
            
        }

        public async Task onClassroomSurveySubmitted(MinimalisticUser user, int moduleId, int batchId, DateTime batchStartDate, DateTime batchEndDate, bool isAbsent)
        {
            
        }

        public async Task onExternalILTAttendanceMarked(MinimalisticUser user, int moduleId, int batchId, DateTime batchStartDate, DateTime batchEndDate, bool isAbsent)
        {
            
        }

        public async Task onJourneyCompleted(MinimalisticUser user, int journeyId, string journeyName)
        {
            try
            {
                using (var Db = new Skilltron_ClientConnection(user.dbPointer))
                {
                    var userCertificate = DBModuleEntityHelper.getJourneyUserCertificate(journeyId, user.UserId, journeyName, Db);
                    if (userCertificate != null && userCertificate.isCertificateEnable && !string.IsNullOrEmpty(userCertificate.email))
                    {
                        var terminologyMaster = DBEntityHelper.initTerminology(Db);
                        userCertificate.journeyTerminology = terminologyMaster.curateText("{term_journey_1}", userCertificate.userPreferredLanguage);

                        var response = await DBEntityHelper.generateCertificateForUser(Db, user.UserId, user.dbPointer, new CertificateRequestObject { courseId = journeyId }, false, (int)UserCertificateTypes.JOURNEY);
                        //Send Notification Email to journey user
                        TaskWithContext.Run(() =>
                        {
                            DBEntityHelper.SendJourneyCertificateNotification(userCertificate, response.savedFilePath, user.dbPointer);
                        });
                    }
                }
            }
            catch (Exception ex)
            {
                LogHelper.logError("Exception in JourneryAction.onJourneyCompleted", ex,new { user, journeyId , journeyName}, dbPointer: user.dbPointer);
            }
        }

        public async Task onJourneyProgress(string dbPointer, List<int> userIds, int journeyId)
        {
            try
            {
                var usersToUpdate = String.Join(",", userIds);
                var parameters = new
                {
                    journeyId,
                    userIds = usersToUpdate
                };
                var queries = new SqlQueries
                {
                    SqlQueryString = "EXEC UpdateJourneySummaryForUser @userIds,@journeyId",
                    PostgreSqlQueryString = "CALL public.update_journey_summary_for_user(@userIds,@journeyId)"
                };
                UnityConfig.GetService<IDapperHelper>().Execute(queries, parameters, dbPointer);

            }

            catch (Exception ex)
            {
                LogHelper.logError("Exception in JourneryAction.onJourneyProgress", ex, new {journeyId , userIds },dbPointer);
            }
        
        }

        public void onJourneyPushedToLearner(MinimalisticUser trainer, MinimalisticUser currUser, int journeyId)
        {
            
        }

        public async Task onLiveModuleCompleted(MinimalisticUser user, int moduleId, string eventIdentifier)
        {
            try
            {
                await DBModuleEntityHelper.checkAndTriggerJourneyCompletionForUser(user, moduleId, (int)LearningItemType.MODULE);
            }
            catch (Exception ex)
            {
                LogHelper.logError("Exception in JourneryAction.onLiveModuleCompleted", ex, new { moduleId, eventIdentifier }, dbPointer: user.dbPointer);
            }
        }

        public async Task onLiveModuleProgress(MinimalisticUser user, int moduleId)
        {
            try
            {
                await DBModuleEntityHelper.checkAndTriggerJourneyCompletionForUser(user, moduleId, (int)LearningItemType.MODULE);
            }
            catch (Exception ex)
            {
                LogHelper.logError("Exception in JourneyActions.onLiveModuleProgress", ex, new { user.UserId,moduleId },dbPointer: user.dbPointer);
            }
        }

        public async Task onMaxScoreCredit(MinimalisticUser user, int activityId, int activityType)
        {
            
        }

        public async Task onMoocModuleCompleted(MinimalisticUser user, int moduleId)
        {
            
        }

        public async Task onSelfPacedModuleActivityCompleted(MinimalisticUser user, int activityId)
        {
            
        }

        public async Task onSelfPacedModuleCompleted(MinimalisticUser user, int moduleId, bool isEarlyCompletion)
        {
            
        }

        public async Task onSelfPacedModuleSurveySubmitted(MinimalisticUser user, int moduleId)
        {
            
        }

        public async Task onUserAttributeChanged(MinimalisticUser user, List<UserAttributeChange> userAttributeChanges)
        {
            
        }

        public async Task onUserCreated(MinimalisticUser user)
        {
            
        }
        public async Task onUserCreated(List<MinimalisticUser> user, string dbPointer)
        {

        }

        public async Task onUserLogin(MinimalisticUser user, bool isFirstLogin)
        {
            
        }
    }
}