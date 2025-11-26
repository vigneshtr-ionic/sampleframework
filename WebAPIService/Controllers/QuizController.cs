using System;
using System.Collections.Generic;
using System.Data;
using System.IO;
using System.IO.Compression;
using System.Web.Http;
using WebApiService.AppClasses.Authentication;
using WebApiService.DTOs;
using System.Linq;
using System.Net;
using System.Net.Http;
using System.Text;
using System.Threading.Tasks;
using System.Web;
using Newtonsoft.Json;
using WebApiService.AppClasses.Helpers;
using WebApiService.Controllers.Common;
using WebApiService.DbModels;
using WebApiService.DTOs.quiz;
using Newtonsoft.Json.Serialization;
using WebApiService.AppClasses.Enums;
using WebApiService.AppClasses.Observables;
using WebApiService.DTOs.Common;
using WebGrease.Css.Extensions;
using WebApiService.DTOs.Corporate;
using WebApiService.AppClasses.Notification;
using System.Data.SqlClient;
using Dapper;
using WebApiService.DTOs.Notification;
using System.Runtime.Remoting.Messaging;
using Amazon.SimpleEmail;
using Amazon;
using WebApiService.AppClasses.Authorization;
using WebApiService.AppClasses.Constants;
using WebApiService.Models;
using WebApiService.AppClasses.Helpers.mooc;
using WebApiService.Errors;
using WebApiService.AppClasses.Extensions;
using Newtonsoft.Json.Linq;
using WebApiService.AppClasses.Authentication.AuthManagers;
using WebApiService.DTOs.Admin.EmailSettings;
using WebApiService.AppClasses.Helpers.DateHelpers;
using EmailTypePreference = DisprzCommonLibrary.Models.EmailTypePreference;
using WebApiService.Utils;
using DisprzCommonLibrary.Models.Enums;
using DisprzCommonLibrary.Dapper.Interface;
using WebApiService.AppClasses;
using WebApiService.DTOs.MyJourney;
using WebApiService.SQLFiles;
using DisprzLibrary.NetFramework.Filters;
using System.Diagnostics;
using WebApiThrottle;

namespace WebApiService.Controllers
{
    [SkilltronAuthFilter]
    public class QuizController : AppApiController
    {

        readonly ISqlFileHelper _sqlFileHelper;
        readonly IDapperHelper _dapperHelper;
        public QuizController(ISqlFileHelper sqlFileHelper, IDapperHelper dapperHelper)
        {
            _sqlFileHelper = sqlFileHelper;
            _dapperHelper = dapperHelper;
        }
        [HttpGet, Route("api/quiz/getQuiz/{quizId}")]
        public Quiz getQuiz(int quizId)
        {
            var quiz = (from quizzes in Db.Quizzes
                        where quizzes.Quiz_ID.Equals(quizId)
                        select new
                        {
                            quizzes,
                            quizzes.Activities.Activity_Meta_Information,
                            quizzes.Activities.Is_Mandatory
                        }).FirstOrDefault();
            //var quiz = Db.Quizzes.Find(quizId);
            if (quiz == null)
            {
                throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, "", $"No quiz exists with quizId: {quizId}");
            }

            var quizData = new Quiz(quiz.quizzes)
            {
                quizMetaData = quiz.Activity_Meta_Information,
                isMandatory = quiz.Is_Mandatory
            };

            var existingQuestionObjects = (from existingQuestion in Db.Quiz_Question_Objects
                                           where existingQuestion.Quiz_Id == quizId
                                           select existingQuestion).ToList();
            existingQuestionObjects.Sort((a, b) => a.Question_No.CompareTo(b.Question_No));
            existingQuestionObjects.ForEach(questionObject => quizData.questions.Add(new QuizQuestionObject(questionObject)));
            quizData.questionCount = quizData.questions.Count;
            quizData.isPersonalized = false;

            return quizData;
        }


        [HttpGet, Route("api/quiz/{quizId}/reset")]
        public bool resetQuiz(int quizId)
        {
            using (var transaction = Db.Database.BeginTransaction())
            {
                try
                {
                    var quizModuleId = (from ma in Db.Module_Activities_Mapping
                                        where ma.Activity_ID == quizId
                                        select ma.Module_ID).FirstOrDefault();
                    removeRewards(quizId, quizModuleId);
                    archiveExistingQuizResponse(quizId);
                    transaction.Commit();
                    return true;
                }
                catch(Exception ex)
                {
                    transaction.Rollback();
                    throw ex;
                }               
            }
        }

        /// <summary>
        /// Temporary Method, need to be removed after Disprz update
        /// </summary>
        /// <param name="quizId"></param>
        /// <returns></returns>
        [HttpGet, Route("api/quiz/getQuizForParticipant/{quizId}")]
        public async Task<ParticipantQuiz> getQuizForParticipant(int quizId)
        {
            return await getQuizForParticipant(quizId, true);
        }

        [HttpGet, Route("api/quiz/getQuizForParticipant")]
        public async Task<ParticipantQuiz> getQuizForParticipant(int quizId, bool isLearner, bool isReattempt = false)
        {
            var moduleId = Request.GetQueryString("moduleId");
            bool isHostedModule = Convert.ToBoolean(Request.GetQueryString("isHostedModule", "false"));
            // Checking for hosted module and deligating the functionality to handle by hosted instance.
            if (isHostedModule)
            {
                var hostedModulesHelper = new MOOCPartnerActionsManager(moduleId, dbPointer, userId, accessTokenString);
                var hostedModuleResponse = hostedModulesHelper.checkAndDelegateRequest<ParticipantQuiz>(HostedModuleConstants.ACTIVITY_API_URL, $"{HttpContext.Current.Request.Path}?quizId={quizId}&isLearner={isLearner}&isReattempt={isReattempt}");
                return hostedModuleResponse;
            }
            var quiz = (from quizzes in Db.Quizzes
                        where quizzes.Quiz_ID.Equals(quizId)
                        select new
                        {
                            quizzes,
                            quizzes.Activities.Activity_Meta_Information
                        }).FirstOrDefault();
            var participantUserId = userId;
            if (quiz == null)
            {
                throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, "", $"No quiz exists with quizId: {quizId}");
            }

            // Set basic ParticipantQuiz details
            var participantQuizData = new ParticipantQuiz
            {
                quizId = quizId,
                participantUserId = participantUserId,
                isRevealed = quiz.quizzes.Is_Revealed,
                quizMetaData = quiz.Activity_Meta_Information
            };

            // Fetch ParticipantQuiz details, in case he/she has started or submitted the quiz
            var existingQuizParticipant = (from quizParticipant in Db.Quiz_Participants
                                           where quizParticipant.Quiz_ID == quizId
                                               && quizParticipant.Participant_User_Id == participantUserId
                                           select quizParticipant).FirstOrDefault();

            participantQuizData.attemptCount = (from quizParticipantPastAttempt in Db.Quiz_Participants_Past_Attempts
                                                where quizParticipantPastAttempt.Quiz_ID == quizId
                                                    && quizParticipantPastAttempt.Participant_User_Id == participantUserId
                                                select quizParticipantPastAttempt).Count();

            if (existingQuizParticipant != null)
            {
                participantQuizData.participantStatus = existingQuizParticipant.Participant_Status;
                participantQuizData.submittedOn = existingQuizParticipant.Updated_On;
                participantQuizData.identityResult = existingQuizParticipant.Identity_Result;
                participantQuizData.modifiedResult = existingQuizParticipant.Modified_Result;
                participantQuizData.metaData = existingQuizParticipant.Meta_Data;
            }

            if (participantQuizData.participantStatus == (int)ParticipantStatus.SUBMITTED && !isReattempt)
            {
                var participantAnswers = (from quizAnswer in Db.Quiz_Participant_Answers
                                          join quizQuestion in Db.Quiz_Question_Objects
                                              on new { quizAnswer.Quiz_Id, quizAnswer.Question_No }
                                              equals new { quizQuestion.Quiz_Id, quizQuestion.Question_No }
                                          where quizAnswer.Participant_User_Id == participantUserId && quizQuestion.Quiz_Id == quizId
                                          select new ParticipantQuestionAnswerObject
                                          {
                                              questionNo = quizQuestion.Question_No,
                                              questionType = quizQuestion.Question_Type,
                                              serializedString = quizQuestion.Question_Ser_String,
                                              difficultyLevel = quizQuestion.Difficulty_Level,
                                              participantAnswerData = quizAnswer.Participant_Answer_Data,
                                              isCorrect = quizAnswer.Is_Correct,
                                              sectionName = quizQuestion.Section_Name,
                                              sectionId = quizQuestion.Section_Id,
                                              questionExplanationText = quizQuestion.Answer_Explanation
                                          }).ToList();
                participantAnswers.Sort((a, b) => a.questionNo.CompareTo(b.questionNo));

                participantQuizData.questionAnswers = participantAnswers;
            }
            else
            {
                // Fetch participant answer information for each question in the quiz
                var participantAnswers = (from existingQuestion in Db.Quiz_Question_Objects
                                          join quizParticipantAnswer in Db.Quiz_Participant_Answers
                                              on new { existingQuestion.Quiz_Id, existingQuestion.Question_No }
                                              equals new { quizParticipantAnswer.Quiz_Id, quizParticipantAnswer.Question_No }
                                              into tempParticipantAnswersSet
                                          from tempParticipantAnswer in tempParticipantAnswersSet.Where(t => t.Participant_User_Id == participantUserId).DefaultIfEmpty()
                                          where existingQuestion.Quiz_Id == quizId
                                          select new ParticipantQuestionAnswerObject
                                          {
                                              questionNo = existingQuestion.Question_No,
                                              questionType = existingQuestion.Question_Type,
                                              serializedString = existingQuestion.Question_Ser_String,
                                              difficultyLevel = existingQuestion.Difficulty_Level,
                                              participantAnswerData = tempParticipantAnswer != null && !isReattempt ? tempParticipantAnswer.Participant_Answer_Data : "",
                                              isCorrect = tempParticipantAnswer != null && tempParticipantAnswer.Is_Correct && !isReattempt,
                                              sectionName = existingQuestion.Section_Name,
                                              sectionId = existingQuestion.Section_Id,
                                              questionExplanationText = existingQuestion.Answer_Explanation
                                          }).ToList();
                participantAnswers.Sort((a, b) => a.questionNo.CompareTo(b.questionNo));
                if (!string.IsNullOrEmpty(quiz.Activity_Meta_Information))
                {

                    QuizSettings quizSettings = JsonConvert.DeserializeObject<QuizSettings>(quiz.Activity_Meta_Information);

                    // if subset option is selected and user hasn't started yet
                    if (!quizSettings.selectAllQuestions && participantQuizData.metaData == null)
                    {
                        var selectedQuestionIds = quizSettings.selectedQuestionCollection;

                        // Handle different question settings for each learner under subset option
                        if (quizSettings.differentQuestionForLearners)
                        {
                            var filterCriteriaCollection = quizSettings.questionBreakdown;
                            var sectionListing = participantAnswers.GroupBy(s => s.sectionId);
                            var difficultyLisiting = participantAnswers.GroupBy(s => s.difficultyLevel);

                            List<int> subSetOfQuestionIds = new List<int>();

                            switch (quizSettings.questionRandomisedBasedOn)
                            {
                                case (int)RandomisedState.SECTIONDIFFICULTYBOTH:

                                    foreach (var filterItem in filterCriteriaCollection)
                                    {
                                        var selectedSection = sectionListing.Where(s => s.Key.ToString() == filterItem.id).FirstOrDefault();
                                        foreach (var sectionDifficultyCriteria in filterItem.valueCollection)
                                        {
                                            var sectionLevelDifficultyListing =
                                                selectedSection.Where(s => s.difficultyLevel == Convert.ToInt32(sectionDifficultyCriteria.id));
                                            List<ParticipantQuestionAnswerObject> sectionQuestions = new List<ParticipantQuestionAnswerObject>();

                                            sectionLevelDifficultyListing.ForEach(s => sectionQuestions.Add(s));
                                            subSetOfQuestionIds =
                                               subSetOfQuestionIds.Concat(getRandomQuestion(sectionQuestions, sectionDifficultyCriteria.value)).ToList();
                                        }
                                    }

                                    break;
                                case (int)RandomisedState.DIFFICULTYONLY:
                                    foreach (var filterItem in filterCriteriaCollection)
                                    {
                                        List<ParticipantQuestionAnswerObject> sectionQuestions = new List<ParticipantQuestionAnswerObject>();
                                        var selectedDifficulty =
                                           difficultyLisiting.Where(s => s.Key == Convert.ToInt32(filterItem.id)).FirstOrDefault();

                                        if (selectedDifficulty != null)
                                        {
                                            selectedDifficulty.ForEach(s => sectionQuestions.Add(s));
                                            subSetOfQuestionIds =
                                                subSetOfQuestionIds.Concat(getRandomQuestion(sectionQuestions, filterItem.value)).ToList();
                                        }

                                    }
                                    break;
                            }

                            participantAnswers = participantAnswers.Where(s => subSetOfQuestionIds.Contains(s.questionNo)).Select(s => s).ToList();
                        }
                        else
                        {
                            if (selectedQuestionIds != null && selectedQuestionIds.Count > 0)
                            {
                                participantAnswers =
                                    participantAnswers.Where(s => selectedQuestionIds.Contains(s.questionNo)).Select(s => s).ToList();
                            }
                        }
                    }
                    var shouldJumble = quizSettings.shouldJumbleQuestion || quizSettings.differentQuestionForLearners;

                    // If user already started quiz then load questionAnswers from saved metadata 
                    if (!String.IsNullOrEmpty(participantQuizData.metaData))
                    {
                        var metaData = JsonConvert.DeserializeObject<QuizResponseMetaData>(participantQuizData.metaData);
                        metaData.responseQuestionList.ForEach(responseQuestion => participantQuizData.questionAnswers.Add(participantAnswers[responseQuestion.questionNumber - 1]));
                    }

                    // If learner have started the quiz do not jumble, jumble at starting the quiz
                    else if (shouldJumble)
                    {
                        // article link
                        // https://stackoverflow.com/questions/5383498/shuffle-rearrange-randomly-a-liststring
                        Random rnd = new Random();
                        participantQuizData.questionAnswers = participantAnswers.OrderBy(x => rnd.Next()).ToList();
                    }
                    // If quiz is not started and need not to jumble then
                    else
                    {
                        participantAnswers.ForEach(participantAnswer => participantQuizData.questionAnswers.Add(participantAnswer));
                    }
                }
            }

            if (isLearner && !isForOfflineUse())
            {
                participantQuizData.analyticsId = await DBEntityHelper.recordActivityView(quizId, userId, Db, dbPointer);
            }

            if (isReattempt)
            {
                participantQuizData.participantStatus = (int)ParticipantStatus.NOT_STARTED;
            }

            return participantQuizData;
        }

        public List<int> getRandomQuestion(List<ParticipantQuestionAnswerObject> fromArray, int count)
        {
            var random = new Random();
            List<ParticipantQuestionAnswerObject> randomValues = new List<ParticipantQuestionAnswerObject>();
            int loopingCount = 0;
            while (loopingCount < count)
            {
                var pickedItem = fromArray[random.Next(fromArray.Count)];
                if (!randomValues.Contains(pickedItem))
                {
                    randomValues.Add(pickedItem);
                    loopingCount++;
                }
            }
            return randomValues.Select(s => s.questionNo).ToList();
        }

        [BypassFilter]
        [HtmlSanitizerFilter(bypassFilter:true, new string[] { "img" })]
        [HttpPost, Route("api/quiz/save")]
        public bool save(Quiz quizEntity)
        {
            var isNew = false;

            Quizzes quizToSave = Db.Quizzes.Find(quizEntity.quizId);
            if (quizToSave == null)
            {
                quizToSave = Db.Quizzes.Create();
                quizToSave.Quiz_ID = quizEntity.quizId;
                quizToSave.Quiz_Author = userId;
                quizToSave.Quiz_Created_On = DateTime.UtcNow;
                isNew = true;
            }

            var isQuizHasSubmissions = Db.Quiz_Participants.Any(q => q.Quiz_ID == quizEntity.quizId && q.Participant_Status == (int)ParticipantStatus.SUBMITTED) || Db.Quiz_Participants_Past_Attempts.Any(q1 => q1.Quiz_ID == quizEntity.quizId);

            if (!isQuizHasSubmissions)
            {
                quizToSave.Quiz_Status = quizEntity.status;
                quizToSave.Is_Published = quizEntity.isPublished;
            }
            quizToSave.Quiz_Type = (int)QuizType.OFFLIVE; // This should be changed when we do live quizzes
            quizToSave.Quiz_Time_Limit = quizEntity.quizTime;
            quizToSave.Is_Revealed = quizEntity.isRevealed;
            if (string.IsNullOrEmpty(quizToSave.Quiz_Metadata))
            {
                quizToSave.Quiz_Metadata = quizEntity.quizMetaData;
            }
            quizToSave.Questions_Count = quizEntity.questions.Count;
            quizToSave.Updated_On = DateTime.UtcNow;

            if (isNew)
            {
                Db.Quizzes.Add(quizToSave);
            }

            // Remove existing questions under this quiz
            var existingQuestions = (from existingQuestion in Db.Quiz_Question_Objects
                                     where existingQuestion.Quiz_Id == quizEntity.quizId
                                     select existingQuestion).ToList();
            Db.Quiz_Question_Objects.RemoveRange(existingQuestions);

            // Add new questions under this quiz
            foreach (QuizQuestionObject question in quizEntity.questions)
            {
                var questionObject = new Quiz_Question_Objects
                {
                    Quiz_Id = quizEntity.quizId,
                    Question_No = question.questionNo,
                    Question_Ser_String = question.serializedString,
                    Difficulty_Level = question.difficultyLevel,
                    Question_Type = question.questionType,
                    Section_Name = question.sectionName,
                    Answer_Explanation = question.questionExplanationText,
                    Quiz_Question_Metadata = question.quizQuestionMetadata,
                    Section_Id = question.sectionId,
                    Updated_On = DateTime.UtcNow
                };
                Db.Quiz_Question_Objects.Add(questionObject);
            }
            int estimatedDuration = 0;
            // Update the Activity table Volume column
            if (!String.IsNullOrEmpty(quizEntity.quizMetaData))
            {

                QuizSettings quizSettings = JsonConvert.DeserializeObject<QuizSettings>(quizEntity.quizMetaData);
                if (quizSettings.allowedDuration == -1)
                {
                    estimatedDuration = quizEntity.questions.Count * 60; //Considering each ques as 1 min and converting to secs.
                }
                else
                {
                    estimatedDuration = quizSettings.allowedDuration * 60; //allowed duration is sent in minutes from client
                }
            }

            var activity = Db.Activities.Find(quizEntity.quizId);
            if (activity != null)
            {
                activity.Activity_Volume = quizEntity.questions.Count;
                activity.Is_Mandatory = quizEntity.isMandatory;
                activity.Is_Valid = quizEntity.isValid;
                activity.Activity_Meta_Information = quizEntity.quizMetaData;
                activity.Estimated_Duration = getActivityDuration(quizEntity.quizMetaData, quizEntity.questions.Count);
            }
            Db.SaveChanges();
            DBModuleEntityHelper.updateSelfPacedModuleEstimatedDuration(dbPointer, activity.Module_Activities_Mapping.Select(a => a.Module_ID).FirstOrDefault());
            return true;
        }

        [HttpGet, Route("api/quiz/startParticipantQuiz/{quizId}")]
        public bool startParticipantQuiz(int quizId)
        {
            var moduleId = Request.GetQueryString("moduleId");
            bool isHostedModule = Convert.ToBoolean(Request.GetQueryString("isHostedModule", "false"));
            // Checking for hosted module and deligating the functionality to handle by hosted instance.
            if (isHostedModule)
            {
                var hostedModulesHelper = new MOOCPartnerActionsManager(moduleId, dbPointer, userId, accessTokenString);
                var hostedModuleResponse = hostedModulesHelper.checkAndDelegateRequest<bool>(HostedModuleConstants.ACTIVITY_API_URL, HttpContext.Current.Request.Path);
                return hostedModuleResponse;
            }
            var isQuizAlreadyStarted = DBEntityHelper.checkIfQuizAlreadyStartedOrSubmittedInOtherlanguage(dbPointer, quizId, userId, new List<int>() { (int)ParticipantAssignmentQuestionStatus.INPROGRESS, (int)ParticipantAssignmentQuestionStatus.SUBMITTED }, true);
            if(isQuizAlreadyStarted)
            {
                throw AppHelpers.getHttpException(HttpStatusCode.NotAcceptable, "DIS_Quiz_007", "");
            }

            var existingQuizParticipant = Db.Quiz_Participants.Find(quizId, userId);
            //Checking if its a reattempt
            if (existingQuizParticipant == null)
            {
                using (var sqlConnection = new SqlConnection(Db.Database.Connection.ConnectionString))
                {
                    try
                    {
                        LogHelper.logInfo($"Creating Quiz_Participants Record for Quiz {quizId} for User - {userId}", new { quizId, userId });
                        _sqlFileHelper.ExecuteQuery(_sqlFileHelper.GetSqlFile()(SQLFileConstants.AddQuizParticipants), queries =>
                        {
                            return _dapperHelper.Execute(queries, new { quizId= quizId, userId= userId }, Db.DbPointer);
                        });
                    }
                    catch (Exception ex)
                    {
                        LogHelper.logError($"Error on Quiz_Participants record insert for user {userId} - Quiz {quizId}", ex, dbPointer);                        
                    }
                }
            }
            else if (existingQuizParticipant.Participant_Status == 2 && !isQuizReattemptLeftForUser(Db, quizId, userId))
            {
                throw AppHelpers.getHttpException(HttpStatusCode.NotAcceptable, "DIS_Quiz_008", "");
            }
            return true;
        }

        public bool isQuizReattemptLeftForUser(Skilltron_ClientConnection Db, int quizId, int userId)
        {
            var quizActivityInfo = (from a in Db.Activities
                                    where a.Activity_ID == quizId
                                    select new
                                    {
                                        quizMeta = a.Activity_Meta_Information
                                    }).FirstOrDefault();
            if (!String.IsNullOrEmpty(quizActivityInfo.quizMeta))
            {
                QuizSettings quizSettings = JsonConvert.DeserializeObject<QuizSettings>(quizActivityInfo.quizMeta);
                if (quizSettings.reattemptsAllowed > 0 || quizSettings.reattemptsAllowed == -1)
                {
                    var attemptNumber = DBEntityHelper.fetchNoOfPastAttempts(Db, quizId, userId);
                    return !(((!quizSettings.isReattemptToBeatScore && attemptNumber > quizSettings.reattemptsAllowed) || (quizSettings.isReattemptToBeatScore && attemptNumber >= (quizSettings.reattemptsAllowed + 1))) && quizSettings.reattemptsAllowed != -1);
                }
            }
            return false;
        }

        // Re-used by saveQuizResponsesForParticipant and submitQuizResponsesForParticipant
        private Quiz_Participants validateQuizParticipant(ParticipantQuizRequest participantQuizResponses, bool isSaveQuiz = false)
        {
            if (userId != participantQuizResponses.participantUserId)
            {
                throw AppHelpers.getHttpException(HttpStatusCode.Unauthorized, "", "Unathrorized action.");
            }

            var quizParticipant = Db.Quiz_Participants.Find(participantQuizResponses.quizId, participantQuizResponses.participantUserId);
            if (quizParticipant == null)
            {
                throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, "", $"Participant '{participantQuizResponses.participantUserId} ' has not yet started this quiz (quizId = {participantQuizResponses.quizId}  )");
            }
            // Upon taking reattempt quiz status will change to 1, if not then its an issue with reset api.
            // So removing isQuizReattemptLeftForUser check as it will allow user to submit when there is submission already exists.
            // 2 means participant already submitted the quiz
            if (quizParticipant.Participant_Status == 2)
            {
                if (isSaveQuiz) 
                {
                    throw APIResponseErrors.DIS_Quiz_009.CustomException(HttpStatusCode.Conflict);
                }
                throw APIResponseErrors.DIS_Quiz_010.CustomException(HttpStatusCode.Conflict);                
            }

            return quizParticipant;
        }
        public QuizSettings GetQuizSettingsByQuizId(int quizId)
        {
            var quiz = Db.Quizzes.Find(quizId);
            
            return !string.IsNullOrEmpty(quiz.Quiz_Metadata) ? 
                        JsonConvert.DeserializeObject<QuizSettings>(quiz.Quiz_Metadata) 
                         : new QuizSettings();
        }

        // Re-used by saveQuizResponsesForParticipant and submitQuizResponsesForParticipant
        private void updateParticipantQuestionResponses(ParticipantQuizRequest participantQuizResponses)
        {
            try
            {
                List<SqlParameter> parameterList = new List<SqlParameter>();

                List<QuizParticpantAnswers> participantAnswers = new List<QuizParticpantAnswers>();
                participantQuizResponses.questionAnswers.ForEach(answer =>
                {
                    var currentAnswer = new QuizParticpantAnswers();
                    currentAnswer.questionNo = answer.questionNo;
                    currentAnswer.isCorrect = answer.isCorrect;
                    currentAnswer.participantAnswerData = JsonConvert.DeserializeObject<MultipleChoiceQuestionParticipantAnswerData>(answer.participantAnswerData);
                    participantAnswers.Add(currentAnswer);
                });

                parameterList.Add(new SqlParameter("@userId", userId));
                parameterList.Add(new SqlParameter("@quizId", participantQuizResponses.quizId));
                parameterList.Add(new SqlParameter("@participantQuizResponses", JsonConvert.SerializeObject(participantAnswers)));
                SqlParameter[] parameters = parameterList.ToArray();
                Db.Database.CommandTimeout = 600;
                Db.Database.ExecuteSqlCommand("UpdateParticipantQuestionResponses @participantQuizResponses,@userId,@quizId", parameters);
            }
            catch (Exception ex)
            {
                LogHelper.logError("Error while updating participant question responses", ex, participantQuizResponses, dbPointer);
                throw ex;
            }
        }

        [HttpPost, Route("api/quiz/submitQuizResponsesForParticipant")]
        public dynamic corpSubmitQuizResponsesForParticipant(ParticipantQuizRequest participantQuizResponses)
        {
            var moduleId = Request.GetQueryString("moduleId");
            var isQuizAlreadySubmitted = DBEntityHelper.checkIfQuizAlreadyStartedOrSubmittedInOtherlanguage(dbPointer, participantQuizResponses.quizId, userId, new List<int>() { (int)ParticipantAssignmentQuestionStatus.SUBMITTED });
            if (isQuizAlreadySubmitted)
            {
                return Request.CreateErrorResponse(HttpStatusCode.BadRequest, APIResponseErrors.DIS_Quiz_006.ToJson());
            }
            using (var transaction = Db.Database.BeginTransaction())
            {
                try
                {
                    bool isHostedModule = Convert.ToBoolean(Request.GetQueryString("isHostedModule", "false"));
                    // Checking for hosted module and deligating the functionality to handle by hosted instance.
                    if (isHostedModule)
                    {
                        var hostedModulesHelper = new MOOCPartnerActionsManager(moduleId, dbPointer, userId, accessTokenString);
                        var hostedModuleResponse = hostedModulesHelper.checkAndDelegateRequest<dynamic>(HostedModuleConstants.ACTIVITY_API_URL, HttpContext.Current.Request.Path, RestSharp.Method.Post, participantQuizResponses, (hostedModuleDetails) =>
                        {
                            participantQuizResponses.participantUserId = hostedModuleDetails.HostingUserId;
                        });
                        return hostedModuleResponse;
                    }

                    var quizSettings = GetQuizSettingsByQuizId(participantQuizResponses.quizId);
                    if (quizSettings.allowPartialSubmission == false && quizSettings.allowedDuration == -1)
                    {
                        var isAllQuizAnswersPresent = participantQuizResponses.questionAnswers.All((answer) =>
                        {
                            var participantQuizAnswers = JsonConvert.DeserializeObject<MultipleChoiceQuestionParticipantAnswerData>(answer.participantAnswerData);
                            return participantQuizAnswers.answers.Any();
                        });

                        if (isAllQuizAnswersPresent == false)
                        {
                            return Request.CreateErrorResponse(HttpStatusCode.BadRequest, APIResponseErrors.DIS_Quiz_005.ToJson());
                        }
                    }


                    // Check if there are any participant quiz responses 
                    if (participantQuizResponses.questionAnswers.Any())
                    {
                        DecryptAndSetCorrectnessInfo(participantQuizResponses.questionAnswers);
                    }
                    
                    var quizParticipant = this.validateQuizParticipant(participantQuizResponses);
                    var quizParticipantMeta = new QuizResponseMetaData();
                    if (!string.IsNullOrEmpty(quizParticipant.Meta_Data))
                    { 
                        // Update timespent based on the past attempt's time spent
                        var quizMetaDataForTime = GetQuizSettingsByQuizId(quizParticipant.Quiz_ID);
                        if (quizMetaDataForTime.allowedDuration > 0)
                        {
                            var timeSpentForCurrentAttempt = (int)(quizParticipant.Timespent + participantQuizResponses.timeSpent);
                            var maxAllowedTimeInMilliSeconds = ((quizMetaDataForTime.allowedDuration) * 60) * 1000;
                            participantQuizResponses.timeSpent = Math.Min(timeSpentForCurrentAttempt, maxAllowedTimeInMilliSeconds);
                        }
                        quizParticipantMeta = JsonConvert.DeserializeObject<QuizResponseMetaData>(participantQuizResponses.metaData ?? quizParticipant.Meta_Data);
                        participantQuizResponses.metaData = JsonConvert.SerializeObject(quizParticipantMeta);
                    }
                    else if (quizParticipant.Timespent.HasValue)
                    {
                        participantQuizResponses.timeSpent = (int)(quizParticipant.Timespent + participantQuizResponses.timeSpent);
                    }

                    var results =  submitQuizResponsesForParticipant(participantQuizResponses);
                    transaction.Commit();
                    return results;

                }
                catch(Exception ex)
                {
                    LogHelper.logError(
                        $"Error in submitting quiz {dbPointer} for quizId - {participantQuizResponses.quizId} and userId - {participantQuizResponses.participantUserId}",
                        ex,
                        participantQuizResponses,
                        dbPointer
                    );
                    transaction.Rollback();
                    throw;
                }
            }
        }

        public dynamic submitQuizResponsesForParticipant(ParticipantQuizRequest participantQuizResponses)
        {
            try
            {
                var quizParticipant = this.validateQuizParticipant(participantQuizResponses);

                // Check if any submission has been recvd for this quiz. if not, then proceed to mark it as published immediately
                // as this participant submission has been recvd.
                var submissionsCount = (from participant in Db.Quiz_Participants
                                        where participant.Quiz_ID == participantQuizResponses.quizId &&
                                        participant.Participant_Status == 2
                                        select participant).Count();
                if (submissionsCount == 0)
                {
                    DBEntityHelper.pubishAssessments(Db, new List<int> { participantQuizResponses.quizId });                    
                }

                // Update the participant's record in Quiz_Participants table for this quiz with status 2
                quizParticipant.Participant_Status = 2;
                quizParticipant.Updated_On = DateTime.UtcNow;
                quizParticipant.Timespent = participantQuizResponses.timeSpent;
                quizParticipant.Meta_Data = participantQuizResponses.metaData;
                var currUser = DBEntityHelper.getLoggedInUser(userId, Db);


                this.updateParticipantQuestionResponses(participantQuizResponses);
                LogHelper.logInfo($"quiz submission: updated quiz ans", new { quizId = participantQuizResponses.quizId, userId = userId, dbPointer }, dbPointer);

                var quizActivity = Db.Activities.Find(participantQuizResponses.quizId);
                if (!String.IsNullOrEmpty(quizActivity.Activity_Meta_Information))
                {
                    QuizSettings quizSettings = JsonConvert.DeserializeObject<QuizSettings>(quizActivity.Activity_Meta_Information);
                    if (quizSettings.isReattemptToBeatScore)
                    {
                        checkAndArchiveExistingQuizResponse(participantQuizResponses.quizId, quizSettings);
                        LogHelper.logInfo($"quiz submission: archived quiz", new { quizId = participantQuizResponses.quizId, userId = userId, dbPointer }, dbPointer);
                    }
                }

                var assignedRemedials = new List<BasicModuleInfo>();
                // Proceed to mark this activity as complete

                var skillData = (from moduleactivity in Db.Module_Activities_Mapping
                                 where moduleactivity.Activity_ID.Equals(participantQuizResponses.quizId)
                                 select new
                                 {
                                     Activity_ID = moduleactivity.Activity_ID,
                                     Module_ID = moduleactivity.Modules.Module_ID,
                                     Skill_ID = moduleactivity.Modules.Skill_ID,
                                     remedialModules = moduleactivity.Modules.Module_Remedial_Courses.Select(a => new BasicModuleInfo
                                     {
                                         moduleId = a.Remedial_Module_Id,
                                         skillId = a.Modules1.Skill_ID,
                                         name = a.Modules1.Module_Name,
                                         skillName = a.Modules1.Skills.Skill_Name,
                                         publishDate = a.Modules1.Module_Publish_Date,
                                         moduleDueDate = a.Modules1.Module_Due_Date,
                                         metaInformation = a.Modules1.Module_Metadata,
                                         moduleCompletionDays = a.Modules1.Module_Completion_Days
                                     }).ToList(),
                                     Activity_Meta_Information = moduleactivity.Activities.Activity_Meta_Information
                                 }).FirstOrDefault();

                if (skillData == null) // This error will not occur 99%
                {
                    LogHelper.logInfo($"quiz submission: skilldata is null for quiz", new { quizId = participantQuizResponses.quizId, userId = userId, dbPointer }, dbPointer);
                    throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, "", "Invalid activityId info. No corresponding SkillData found.");
                }

                var inCorrectAnswerCount = participantQuizResponses.questionAnswers.Count(s => !s.isCorrect);
                if (participantQuizResponses.questionAnswers.Count > 0 && inCorrectAnswerCount == 0)
                {
                    TaskWithContext.Run(async () =>
                    {
                        foreach (var s in IOCContainer.getAll<IApplicationEvents>())
                        {
                            await s.onMaxScoreCredit(currUser, skillData.Activity_ID, (int)ActivityTypes.QUIZ);
                        }
                    });
                }

                var canMarkActivityCompleted = true;
                if (!string.IsNullOrEmpty(skillData.Activity_Meta_Information))
                {
                    var activityMetaObject = JsonConvert.DeserializeObject<QuizSettings>(skillData.Activity_Meta_Information);
                    if (activityMetaObject.isPassNeeded)
                    {
                        var quizScoreDetails = (from quizScore in Db.QuizScore_View where quizScore.ActivityId == participantQuizResponses.quizId && quizScore.UserId == userId select quizScore).FirstOrDefault();
                        canMarkActivityCompleted = quizScoreDetails?.Result == "Pass" ? true : false;
                        var quizParticipantAnswers = _sqlFileHelper.ExecuteQuery(_sqlFileHelper.GetSqlFile()(SQLFileConstants.GetQuizParticipantsAnswer), queries =>
                        {
                            return _dapperHelper.QueryList<dynamic>(queries, new { quizId = participantQuizResponses.quizId, participantUserId = participantQuizResponses.participantUserId }, Db.DbPointer);
                        });
                        if (quizParticipantAnswers.Any())
                        {
                            string logText = $"Quiz Activity Submission : Quiz participant answers with quizid -{quizParticipantAnswers[0].quizId} and userId -{quizParticipantAnswers[0].userId} ";
                            LogHelper.logInfo(logText, new { quizParticipantAnswers, quizScoreDetails }, dbPointer);
                        }
                    }
                }
                LogHelper.logInfo($"quiz submission: canMarkActivityCompleted value - {canMarkActivityCompleted}", new { quizId = participantQuizResponses.quizId, userId = userId, dbPointer }, dbPointer);
                if (canMarkActivityCompleted)
                {
                    TaskWithContext.Run(async () =>
                    {
                        LogHelper.logInfo("Executing Quiz Activity Submission", new { quizId = participantQuizResponses.quizId, userId = userId }, dbPointer);
                        using (var clientDb = new Skilltron_ClientConnection(dbPointer))
                        {
                            LogHelper.logInfo("Quiz Activity Submission: calling Mark Activity as complete started", new { quizId = participantQuizResponses.quizId, userId = userId }, dbPointer);
                            await DBEntityHelper.markActivityAsComplete(skillData.Skill_ID, skillData.Module_ID, skillData.Activity_ID,
                                currUser, clientDb, accessTokenString);
                            LogHelper.logInfo("Quiz Activity Submission: calling Mark Activity as complete done", new { quizId = participantQuizResponses.quizId, userId = userId }, dbPointer);

                            DBEntityHelper.generatePayloadAndAddServiceQueue(new ActivityScoreUpdateMessage
                            {
                                activityId = skillData.Activity_ID,
                                activityType = (int)ActivityTypes.QUIZ,
                                dbPointer = dbPointer,
                                moduleId = skillData.Module_ID,
                                userId = userId
                            }, "activitycompletion");
                        }
                    });
                }
                else if (participantQuizResponses.isLastAttempt && skillData.remedialModules.Any())
                {
                    assignedRemedials = skillData.remedialModules;
                    assignRemedialModules(assignedRemedials);
                }
                Db.SaveChanges();
                // This should take care of all submissions saving intermediate causing data issue in production when huge consumption there if
                //failure happens it will rollback everything
                TaskWithContext.Run(async () =>
                {
                    await DBEntityHelper.OnQuizSubmissionEventAsync(currUser, participantQuizResponses.quizId, skillData.Module_ID);
                    LogHelper.logInfo("Quiz Submission Event complete", new { quizId = participantQuizResponses.quizId, userId = userId }, dbPointer);
                });

                return new
                {
                    status = true,
                    assignedRemedials = assignedRemedials
                };
            }
            catch (Exception ex)
            {
                LogHelper.logError("Error while submitting quiz responses for participant", ex, participantQuizResponses, dbPointer);
                throw ex;
            }
        }

        public bool archiveExistingQuizResponse(int quizId , bool isSwapForBeatScore = false, bool isQuizSubmission = false)
        {
            var existingQuizParticipant = Db.Quiz_Participants.Find(quizId, userId);

            // If participant is trying to start a quiz and an entry exists in Quiz_Participants
            if (existingQuizParticipant != null)
            {
                if (existingQuizParticipant.Participant_Status == 2) // Already submitted a response
                {
                    // Check if re-attempts are allowed
                    var quizActivityInfo = (from ma in Db.Module_Activities_Mapping
                                            where ma.Activity_ID == quizId
                                            select new
                                            {
                                                quizMeta = ma.Activities.Activity_Meta_Information,
                                                moduleId = ma.Module_ID,
                                                moduleType = ma.Modules.Module_Type
                                            }).FirstOrDefault();

                    if (!String.IsNullOrEmpty(quizActivityInfo.quizMeta))
                    {
                        QuizSettings quizSettings = JsonConvert.DeserializeObject<QuizSettings>(quizActivityInfo.quizMeta);
                        if (quizSettings.reattemptsAllowed > 0 || quizSettings.reattemptsAllowed == -1)
                        {
                            // Below logic will move existing attempt records into Past_Attempts tables
                            var pastAttempts = (from quizParticipantPastAttempt in Db.Quiz_Participant_Answers_Past_Attempts
                                                where quizParticipantPastAttempt.Participant_User_Id == userId &&
                                                quizParticipantPastAttempt.Quiz_Id == quizId
                                                select quizParticipantPastAttempt.Attempt_Number).Distinct().ToList();
                            var attemptNumberToUpdate = 1;
                            if (pastAttempts.Any())
                            {
                                attemptNumberToUpdate = DBEntityHelper.getAttemptNumberForArchiving(pastAttempts);
                            }
                            var attemptNumber = DBEntityHelper.fetchNoOfPastAttempts(Db, quizId, userId);
                            if (((!quizSettings.isReattemptToBeatScore && attemptNumber > quizSettings.reattemptsAllowed) || (quizSettings.isReattemptToBeatScore && !isSwapForBeatScore && attemptNumber >= (quizSettings.reattemptsAllowed + 1))) && quizSettings.reattemptsAllowed != -1) // Means participant is attempting more than allowed
                            {
                                // Do not allow
                                throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, "", $"Participant '{userId}' has exceeded allowed re-attempts for this quiz (quizId = {quizId})");
                            }

                            var quizParticipantAttempt = Db.Quiz_Participants_Past_Attempts.Create();
                            quizParticipantAttempt.Quiz_ID = quizId;
                            quizParticipantAttempt.Participant_User_Id = userId;
                            quizParticipantAttempt.Participant_Status = existingQuizParticipant.Participant_Status; // 2
                            quizParticipantAttempt.Attempt_Number = attemptNumberToUpdate;
                            quizParticipantAttempt.Updated_On = existingQuizParticipant.Updated_On;
                            quizParticipantAttempt.Timespent = existingQuizParticipant.Timespent;
                            quizParticipantAttempt.Identity_Result_Score = existingQuizParticipant.Identity_Result_Score;
                            quizParticipantAttempt.Identity_Result = existingQuizParticipant.Identity_Result;
                            quizParticipantAttempt.Identity_Updated_By = existingQuizParticipant.Identity_Updated_By;
                            quizParticipantAttempt.Identity_Updated_On = existingQuizParticipant.Identity_Updated_On;
                            quizParticipantAttempt.Modified_Result = existingQuizParticipant.Modified_Result;
                            Db.Quiz_Participants_Past_Attempts.Add(quizParticipantAttempt);

                            var existingQuestionAnswers = (from participantAnswer in Db.Quiz_Participant_Answers
                                                           where participantAnswer.Quiz_Id == quizId &&
                                                           participantAnswer.Participant_User_Id == userId
                                                           select participantAnswer).ToList();
                            foreach (var existingQuestionAnswer in existingQuestionAnswers)
                            {
                                Db.Quiz_Participant_Answers_Past_Attempts.Add(new Quiz_Participant_Answers_Past_Attempts
                                {
                                    Quiz_Id = quizId,
                                    Participant_User_Id = userId,
                                    Question_No = existingQuestionAnswer.Question_No,
                                    Participant_Answer_Data = existingQuestionAnswer.Participant_Answer_Data,
                                    Is_Correct = existingQuestionAnswer.Is_Correct,
                                    Updated_On = DateTime.UtcNow,
                                    Attempt_Number = attemptNumberToUpdate
                                });
                            }

                            var completionRecord = (from completion in Db.Learner_Activity_Completion
                                                    where completion.Activity_Id.Equals(quizId) &&
                                                        completion.User_Id.Equals(userId)
                                                    select completion).FirstOrDefault();
                            if (completionRecord != null)
                            {
                                Db.Learner_Activity_Completion.Remove(completionRecord);
                            }

                            Db.Quiz_Participant_Answers.RemoveRange(existingQuestionAnswers);
                            Db.Quiz_Participants.Remove(existingQuizParticipant);
                            Db.SaveChanges();

                            int moduleId = quizActivityInfo.moduleId;

                            if (quizActivityInfo.moduleType == (int)ModuleTypes.SELFPACED && !isQuizSubmission)
                            {
                                //Below method is to recompute module progress.
                                TaskWithContext.Run(async () =>
                                {
                                    await DBModuleEntityHelper.recomputeSelfPacedModuleProgressWithCompletionForUser(dbPointer, moduleId, userId, (ModuleTypes)quizActivityInfo.moduleType, quizId);
                                });
                            }
                        }
                        else
                        {
                            // Do not allow
                            throw AppHelpers.getHttpException(HttpStatusCode.NotAcceptable, "NO_REATTEMPT_ALLOWED", "");
                        }
                    }
                    else
                    {
                        // This case would not be possible, as quiz always has some settings saved
                        return false;
                    }
                }
            }
            return true;
        }

        private bool removeRewards(int quizId, int moduleId)
        {
            var isCompletedModule = (from moduleAudience in Db.Module_Audiences
                                     where moduleAudience.Module_ID == moduleId
                                     && moduleAudience.User_Id == userId
                                     select moduleAudience.Is_Complete).FirstOrDefault();
            if (isCompletedModule)
            {
                var userCertificate = (from certificate in Db.User_Certificates
                                       where certificate.User_Id == userId
                                       && certificate.Certificate_Type == (int)UserCertificateTypes.INTERNAL_MODULE
                                       && certificate.Certificate_Entity_Id == moduleId
                                       select certificate).FirstOrDefault();
                if (userCertificate != null)
                {
                    Db.User_Certificates.Remove(userCertificate);
                    Db.SaveChanges();
                }
            }

            _sqlFileHelper.ExecuteQuery(_sqlFileHelper.GetSqlFile()(SQLFileConstants.RemoveRewardForQuiz), queries =>
            {
                return _dapperHelper.Execute(queries, new { userId = userId, quizId = quizId, moduleId = moduleId }, Db.DbPointer);
            });
            return true;
        }

        private bool assignRemedialModules(List<BasicModuleInfo> moduleList)
        {
            TaskWithContext.Run(() =>
            {
                using (var Db = new Skilltron_ClientConnection(dbPointer))
                {
                    var moduleIds = moduleList.Select(a => a.moduleId).ToList();
                    var assignedModuleIds = (from moduleAudience in Db.Module_Audiences where moduleIds.Contains(moduleAudience.Module_ID) && moduleAudience.User_Id == userId select moduleAudience.Module_ID).ToList();
                    if (assignedModuleIds.Count > 0)
                    {
                        foreach (var moduleId in assignedModuleIds)
                        {
                            var moduleChangeRequest = new ModuleChangeRequest { moduleId = moduleId, userIds = new List<int> { userId } };
                            var moduleAutorId = (from module in Db.Modules
                                                 where module.Module_ID == moduleChangeRequest.moduleId
                                                 select module.Module_Author).FirstOrDefault();
                            var currUser = DBEntityHelper.getLoggedInUser(moduleAutorId, Db);
                            DBModuleEntityHelper.resetLearnerModuleProgress(dbPointer, moduleChangeRequest.moduleId, moduleChangeRequest.userIds, accessTokenString, currUser);

                            DBEntityHelper.sendModuleChangesNotification(Db, dbPointer, moduleChangeRequest, (int)NotificationEventTypes.MODULE_PROGRESS_RESET, (int)EmailTemplateTypes.MODULE_PROGRESS_RESET, accessTokenString);
                        }
                    }

                    var unassignedModules = moduleList.Where(a => !assignedModuleIds.Contains(a.moduleId)).ToList();
                    if (unassignedModules.Any())
                    {
                        var skillIds = unassignedModules.Select(a => a.skillId).ToList();
                        var skillRecords = (from skill in Db.Skills where skillIds.Contains(skill.Skill_ID) select skill).ToList();

                        foreach (var module in unassignedModules)
                        {
                            try
                            {
                                var moduleMetaData = (!string.IsNullOrEmpty(module.metaInformation)) ? JsonConvert.DeserializeObject<ClassRoomMetaData>(module.metaInformation) : new ClassRoomMetaData();
                                if (moduleMetaData.isFixedDueDate && module.moduleDueDate < DateTime.UtcNow)
                                {
                                    continue;
                                }

                                DateTime dueDateToAssign = DBModuleEntityHelper.getDueDateForLearner(module.moduleCompletionDays, (DateTime)module.moduleDueDate, (DateTime)module.publishDate, moduleMetaData.isFixedDueDate);

                                var modulePublishRequest = new ModulePublishRequest
                                {
                                    selectedLearnerIds = new List<int> { userId },
                                    moduleId = module.moduleId,
                                    moduleDueDate = dueDateToAssign
                                };

                                DBEntityHelper.addUsersToSelfpacedModule(dbPointer, modulePublishRequest, accessTokenString);
                            }
                            catch (Exception e)
                            {
                                LogHelper.logError("Error on Assigning Remedial Module ", e, module, Db.DbPointer);
                            }
                        }
                    }
                }
            });
            return true;
        }

        [HttpPost, Route("api/quiz/saveQuizResponsesForParticipant")]
        public bool saveQuizResponsesForParticipant(ParticipantQuizRequest participantQuizResponses)
        {
            using (var transaction = Db.Database.BeginTransaction())
            {
                try
                {
                    var moduleId = Request.GetQueryString("moduleId");
                    bool isHostedModule = Convert.ToBoolean(Request.GetQueryString("isHostedModule", "false"));
                    // Checking for hosted module and deligating the functionality to handle by hosted instance.
                    if (isHostedModule)
                    {
                        var hostedModulesHelper = new MOOCPartnerActionsManager(moduleId, dbPointer, userId, accessTokenString);
                        var hostedModuleResponse = hostedModulesHelper.checkAndDelegateRequest<dynamic>(HostedModuleConstants.ACTIVITY_API_URL, HttpContext.Current.Request.Path, RestSharp.Method.Post, participantQuizResponses, (hostedModuleDetails) =>
                        {
                            participantQuizResponses.participantUserId = hostedModuleDetails.HostingUserId;
                        });
                        return hostedModuleResponse;
                    }
                    var systemConfig = DBEntityHelper.getSystemConfiguration(Db);
                    var disableSaveQuiz = systemConfig?.ClientDefaults?.DisableSaveQuizApi;
                    if (disableSaveQuiz != null && disableSaveQuiz.Value)
                    {
                        return true;
                    }

                    // Check if there are any participant quiz responses 
                    if (participantQuizResponses.questionAnswers.Any())
                    {
                        DecryptAndSetCorrectnessInfo(participantQuizResponses.questionAnswers);
                    }

                    var quizParticipant = this.validateQuizParticipant(participantQuizResponses, true);
                    var timeSpent = quizParticipant.Timespent.HasValue ? quizParticipant.Timespent + participantQuizResponses.timeSpent : participantQuizResponses.timeSpent;
                    string metaData = null;
                    if (participantQuizResponses.metaData != null)
                    {
                        var participantMetaData = JsonConvert.DeserializeObject<QuizResponseMetaData>(participantQuizResponses.metaData);
                        metaData = JsonConvert.SerializeObject(participantMetaData);
                    }

                    _sqlFileHelper.ExecuteQuery(_sqlFileHelper.GetSqlFile()(SQLFileConstants.UpdateQuizParticipants), queries =>
                    {
                        return _dapperHelper.Execute(queries, new
                        {
                            metaData = metaData,
                            timeSpent = timeSpent,
                            quizId = participantQuizResponses.quizId,
                            participantUserId = participantQuizResponses.participantUserId
                        }, Db.DbPointer);
                    });
                    this.updateParticipantQuestionResponses(participantQuizResponses);
                    Db.SaveChanges();
                    transaction.Commit();
                    return true;
                }
                catch(Exception ex)
                {
                    LogHelper.logError(
                        $"Error in saving quiz {dbPointer} for quizId - {participantQuizResponses.quizId} and userId - {participantQuizResponses.participantUserId}",
                        ex,
                        participantQuizResponses,
                        dbPointer
                    );

                    transaction.Rollback();                    
                    throw ex;
                }
            }
        }


        #region Quiz Import From Template

        //[HttpPost, Route("api/quiz/importQuiz")]
        //public async Task<HttpResponseMessage> importQuiz()
        //{
        //    if (!Request.Content.IsMimeMultipartContent())
        //        throw new HttpResponseException(HttpStatusCode.UnsupportedMediaType);
        //    var provider = new MultipartMemoryStreamProvider();
        //    await Request.Content.ReadAsMultipartAsync(provider);
        //    foreach (var file in provider.Contents)
        //    {
        //        string fileName = file.Headers.ContentDisposition.FileName.Trim('\"');
        //        fileName = fileName.Replace(" ", "");
        //        var buffer = await file.ReadAsStreamAsync();
        //        if (buffer == null)
        //        {
        //            return Request.CreateErrorResponse(HttpStatusCode.OK, "");
        //        }
        //        string fileExtn = Path.GetExtension(fileName);
        //        IExcelDataReader excelReader;
        //        switch (fileExtn.ToLower())
        //        {
        //            case ".xls":
        //                excelReader = ExcelReaderFactory.CreateBinaryReader(buffer);
        //                break;
        //            case ".xlsx":
        //                excelReader = ExcelReaderFactory.CreateOpenXmlReader(buffer);
        //                break;
        //            default:
        //                throw new Exception($"Usupported excel file extension : {fileExtn} !!");
        //        }

        //        excelReader.IsFirstRowAsColumnNames = false;
        //        var dataset = excelReader.AsDataSet();
        //        dataset.ClearBoundaries();

        //        if (dataset.Tables.Count == 0)
        //        {
        //            throw new Exception("No spreadsheet found in the uploaded excel !!!");
        //        }

        //        try
        //        {
        //            var parsedQuestions = parseQuestionsDataset(
        //                dataset.Tables.Cast<DataTable>()
        //                    .FirstOrDefault(
        //                        dt => dt.TableName.IndexOf("mcq", StringComparison.InvariantCultureIgnoreCase) > -1) ??
        //                dataset.Tables[0]);

        //            return Request.CreateResponse(HttpStatusCode.OK, JsonConvert.SerializeObject(parsedQuestions));
        //        }
        //        catch (Exception ex)
        //        {
        //            throw new Exception("Invalid format !!!", ex);
        //        }
        //    }
        //    return Request.CreateResponse(HttpStatusCode.OK, "");
        //}

        //private List<SimpleMcqTemplate> parseQuestionsDataset(DataTable dt)
        //{
        //    const string _cAnsRegExp = "correct|answer|right";
        //    const string _difficultyRegExp = "difficulty|mark|score";

        //    //Assuptions: First row is always the header
        //    ////1. First column represents the index
        //    ////2. Second column represents question itself
        //    ////3. Options are there till correct answer column is found
        //    ////4. Marks represent the difficulty level. get the closest match to enum else set as medium by default

        //    //lookup for header index
        //    var sNoIndex = 0;
        //    var questionIndex = 1;
        //    var optionStartIndex = 2;
        //    var optionEndIndex = 3;
        //    var correctOptionIndex = 4;
        //    var difficultyIndex = 5;

        //    //First row is always the header. Correct the index for each and every variable
        //    var indexedHeader = dt.Rows[0]
        //        .ItemArray
        //        .Select((colName, index) => new { colName, index })
        //        .ToList();

        //    sNoIndex = indexedHeader.First(t => !String.IsNullOrWhiteSpace(t.colName.ToString())).index;
        //    questionIndex = sNoIndex + 1;
        //    optionStartIndex = questionIndex + 1;
        //    correctOptionIndex = indexedHeader.First(t => Regex.IsMatch(t.colName.ToString(), _cAnsRegExp, RegexOptions.IgnoreCase)).index;
        //    optionEndIndex = correctOptionIndex - 1;
        //    difficultyIndex = indexedHeader.First(t => Regex.IsMatch(t.colName.ToString(), _difficultyRegExp, RegexOptions.IgnoreCase)).index;

        //    var optionIndexMap = new Dictionary<string, int>();
        //    var columnsInHeaderRow = dt.Rows[0].ItemArray;
        //    for (var i = optionStartIndex; i <= optionEndIndex; i++)
        //    {
        //        var optionColumnText = columnsInHeaderRow[i].ToString().ToLower();
        //        optionIndexMap.Add(optionColumnText, i);
        //    }

        //    var listMcqs = new List<SimpleMcqTemplate>();
        //    int ansIndex;

        //    // Loopthrough each row and popuplate the mcq
        //    for (var i = 1; i < dt.Rows.Count; i++)
        //    {
        //        try
        //        {
        //            var columnsInDataRow = dt.Rows[i].ItemArray;

        //            // Skip if no question is present
        //            var questionText = columnsInDataRow[questionIndex].ToString();
        //            if (String.IsNullOrWhiteSpace(questionText))
        //            {
        //                continue;
        //            }

        //            int sNo;
        //            int.TryParse(questionText, out sNo);
        //            var correctAnswer = columnsInDataRow[correctOptionIndex].ToString().ToLower();
        //            ansIndex = optionIndexMap.ContainsKey(correctAnswer) ? optionIndexMap[correctAnswer] : optionStartIndex;

        //            Difficulty difficulty;
        //            Enum.TryParse(columnsInDataRow[difficultyIndex].ToString(), true, out difficulty);

        //            listMcqs.Add(new SimpleMcqTemplate
        //            {
        //                index = sNo == 0 ? i : sNo,
        //                questionText = questionText.Trim(),
        //                options = columnsInDataRow
        //                    .Where((optionText, optionIndex) =>
        //                            optionIndex >= optionStartIndex && optionIndex <= optionEndIndex &&
        //                            !String.IsNullOrWhiteSpace(optionText.ToString()))
        //                    .Select((optionText, optionIndex) => new QuestionOption
        //                    {
        //                        IsCorrect = (optionStartIndex + optionIndex) == ansIndex,
        //                        optionText = optionText.ToString()
        //                    }).ToList(),
        //                difficultyLevel = Enum.IsDefined(typeof(Difficulty), difficulty) ? difficulty : Difficulty.Medium,
        //                correctAnswer = ansIndex - optionStartIndex + 1
        //            });
        //        }
        //        catch
        //        {
        //            //continue parsing other questions
        //        }
        //    }
        //    return listMcqs;
        //}

        [HttpPost, Route("api/quiz/importQuizFromExcel")]
        public async Task<HttpResponseMessage> importQuizFromExcel()
        {
            if (!Request.Content.IsMimeMultipartContent())
                throw new HttpResponseException(HttpStatusCode.UnsupportedMediaType);
            var provider = new MultipartMemoryStreamProvider();
            await Request.Content.ReadAsMultipartAsync(provider);
            var file = provider.Contents[0]; // Taking the first file
            string fileName = file.Headers.ContentDisposition.FileName.Trim('\"');
            var buffer = await file.ReadAsStreamAsync();
            var isQuizMultiSelectEnabled = DBEntityHelper.isQuizMultiSelectEnabled(Db);

            var response = new List<QuizExcelImportModel>();
            if (buffer == null)
            {
                return Request.CreateErrorResponse(HttpStatusCode.OK, JsonConvert.SerializeObject(response)); // The file might be corrupt or empty so return empty users list
            }
            AppHelpers.validateMultiExtension(fileName);
            string[] fileDetails = fileName.Split('.');
            var fileType = fileDetails.Last().ToLower();
            if (!AppHelpers.validWithSignature(fileType, buffer, Db, FileUploadTypes.Import))
            {
                throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, "", "Malicious file found");
            }
            var dataset = AppHelpers.readExcel(buffer);
            dataset.ClearBoundaries();
            if (dataset.Tables.Count == 0 || dataset.Tables[0].Rows.Count == 0)
            {
                return Request.CreateErrorResponse(HttpStatusCode.OK, JsonConvert.SerializeObject(response)); // The file might be corrupt or empty so return empty users list
            }

            try
            {
                //default answer options
                var optionColumns =
                    new Dictionary<string, int> { { "A", 1 }, { "B", 2 }, { "C", 3 }, { "D", 4 }, { "E", 5 }, { "F", 6 } };

                foreach (DataRow dr in dataset.Tables[0].Rows)
                {
                   int.TryParse(dr["Difficulty"].ToString(), out int result);
                   if (dr["Difficulty"] != DBNull.Value && (result >3 || result <1 ))
                    {
                        return Request.CreateErrorResponse(HttpStatusCode.ExpectationFailed, APIResponseErrors.DIS_Quiz_004.ToJson());
                    }
                    var quizQuestionInfo = new QuizExcelImportModel()
                    {
                        questionText = Convert.ToString(dr["Question Text"]),
                        difficultyLevel = dr["Difficulty"] == DBNull.Value ? 1 : Convert.ToInt32(dr["Difficulty"]),
                        sectionName = dr["Section"] == DBNull.Value ? "Section 1" : Convert.ToString(dr["Section"]),
                        questionExplanation = dr["Answer Explanation"] == DBNull.Value ? "" : Convert.ToString(dr["Answer Explanation"])

                    };
                    var correctAnswerOption = Convert.ToString(dr["Correct Answer"]).ToUpper();

                    if (correctAnswerOption.Trim() == "")
                    {
                        return Request.CreateErrorResponse(HttpStatusCode.ExpectationFailed, APIResponseErrors.DIS_Quiz_002.ToJson());
                    }

                    var correctAnswerOptions = correctAnswerOption.Split(',');

                    if(correctAnswerOptions.Length>1 && !isQuizMultiSelectEnabled) //Remove this check when quizmultiselect setting is removed from Application Setting = 33
                    {
                        return Request.CreateErrorResponse(HttpStatusCode.ExpectationFailed, APIResponseErrors.DIS_Quiz_003.ToJson());
                    }

                    List<int> correctAnswers = new List<int>();

                    foreach (var optionColumn in optionColumns)
                    {
                        quizQuestionInfo.answerOptions.Add(Convert.ToString(dr[optionColumn.Key]));

                        // interperting alphabet correct answer to numeric one.
                        if (correctAnswerOption == optionColumn.Key)
                        {
                            quizQuestionInfo.correctAnswer = optionColumn.Value;
                        }
                    }

                    foreach (var answer in correctAnswerOptions)
                    {
                        var isValidCorrectAnswer = false;
                        foreach (var optionColumn in optionColumns)
                        {
                            if (Convert.ToString(dr[optionColumn.Key]).Trim() == "")
                            {
                                break;
                            }
                            if (answer == optionColumn.Key)
                            {
                                correctAnswers.Add(optionColumn.Value);
                                isValidCorrectAnswer = true;
                                break;
                            }
                        }
                        if (!isValidCorrectAnswer)
                        {
                            return Request.CreateErrorResponse(HttpStatusCode.ExpectationFailed, APIResponseErrors.DIS_Quiz_002.ToJson());
                        }
                    }

                    quizQuestionInfo.z_correctAnswers = correctAnswers;

                    response.Add(quizQuestionInfo);
                }
            }
            catch (Exception ex)
            {
                return Request.CreateErrorResponse(HttpStatusCode.InternalServerError, JsonConvert.SerializeObject(ex));
            }

            if (provider.Contents.Count > 1)
            {
                var files = await parseAssetFiles(provider);

                foreach (var currentFile in files)
                {
                    response = response.Select(s =>
                    {
                        s.questionText = s.questionText.Replace(currentFile.Key, currentFile.Value);
                        s.answerOptions =
                            s.answerOptions.Select(k => k.Replace(currentFile.Key, currentFile.Value)).ToList();
                        s.questionExplanation = s.questionExplanation.Replace(currentFile.Key, currentFile.Value);
                        return s;
                    }).ToList();
                }
            }

            return Request.CreateResponse(HttpStatusCode.OK, JsonConvert.SerializeObject(response, new JsonSerializerSettings
            {
                ContractResolver = new CamelCasePropertyNamesContractResolver()
            }));

        }

        private async Task<Dictionary<string, string>> parseAssetFiles(MultipartMemoryStreamProvider provider)
        {
            //uploading images. 
            var assets = provider.Contents[1]; // Taking the second file
            var assertsBuffer = await assets.ReadAsStreamAsync();

            var fileStream = new ZipArchive(assertsBuffer);

            string tempFolderPath = Path.Combine(AppDomain.CurrentDomain.BaseDirectory, "quizUpload",
                Guid.NewGuid().ToString());
            if (!Directory.Exists(tempFolderPath))
            {
                Directory.CreateDirectory(tempFolderPath);
            }

            fileStream.ExtractToDirectory(tempFolderPath);
            var files = Directory.GetFiles(tempFolderPath, "*.*", SearchOption.AllDirectories);
            var result = new Dictionary<string, string>();

            var ioHelper = AppHelpers.getIoHelper();


            foreach (var fileToUpload in files)
            {
                var relativeOriginalUrl = fileToUpload.Replace($@"{tempFolderPath}\", "").Replace(@"\", "/");
                var fileName = Path.GetFileName(fileToUpload);
                //var uploadFolderPath = relativeOriginalUrl.Replace($@"\{fileName}", "");
                if (!result.ContainsKey(relativeOriginalUrl))
                {
                    string[] contentPaths = ioHelper.getContentFolderPath("", true, dbPointer,
                  false);

                    var folderPath = contentPaths[0];
                    using (FileStream fileUploadStream = File.OpenRead(fileToUpload))
                    {

                        var uploadedPath = ioHelper.saveFile($"{folderPath}/{relativeOriginalUrl}", fileUploadStream,
                            MimeMapping.GetMimeMapping(fileName), true);
                        result.Add(relativeOriginalUrl, uploadedPath);
                    }
                }
            }
            Directory.Delete(tempFolderPath, true);
            return result;
        }

        #endregion

        [HttpGet, Route("api/quiz/getQuizParticipantCountDetailsById/{quizId}")]
        public QuizParticipantCountMetrics getQuizParticipantCountDetailsById(int quizId)
        {
            var quizIds = new List<int> { quizId };
            if (DBEntityHelper.isMultiLanguageContentEnabled(Db))
            {
                quizIds.AddRange(DBEntityHelper.getSameGroupActivityIds(dbPointer, quizId));
            }

            var currentUser = DBEntityHelper.getLoggedInUser(userId, Db);
            var isRestrictedAdmin = currentUser.doesUserhasAdminRights() && DBModuleEntityHelper.hasRestrictedAdmin(userId, Db);
            var users = isRestrictedAdmin ? Db.getAdminRestrictedUsers(userId) : Db.Users.AsQueryable();

            var completedParticipantCount = (from quizParticipant in Db.Quiz_Participants
                                             join user in users on quizParticipant.Participant_User_Id
                                             equals user.User_Id
                                             where quizIds.Contains(quizParticipant.Quiz_ID)
                                             && quizParticipant.Participant_Status == 2
                                             select new
                                             {
                                                 quizParticipant.Participant_User_Id
                                             }).Distinct().ToList();
            int totalParticipantCount = 0;
            var participants = (from activityMapping in Db.Module_Activities_Mapping
                                join moduleAudiences in Db.Module_Audiences
                                    on activityMapping.Module_ID equals moduleAudiences.Module_ID
                                join user in users on moduleAudiences.User_Id
                                         equals user.User_Id
                                where activityMapping.Activity_ID == quizId
                                select new
                                {
                                    audienceMeta = moduleAudiences.Audience_Metadata,
                                    moduleType = moduleAudiences.Modules.Module_Type
                                }).ToList();

            if (participants.Any())
            {
                var moduleType = participants[0].moduleType;
                if (moduleType == (int)ModuleTypes.CLASSROOM)
                {
                    foreach (var audience in participants)
                    {
                        var audienceMeta = JsonConvert.DeserializeObject<AudienceMetaInfo>(audience.audienceMeta);
                        if (audienceMeta.participantMode == (int)AudienceEnrollmentMode.CONFIRMED)
                        {
                            totalParticipantCount += 1;
                        }
                    }
                }
                else
                {
                    totalParticipantCount = participants.Count;
                }
            }

            return new QuizParticipantCountMetrics()
            {
                completedParticipantCount = completedParticipantCount.Count,
                totalParticipantCount = totalParticipantCount
            };
        }
        [HttpGet, Route("api/quiz/getQuizSectionAttemptsById/{quizId}")]
        public QuizParticipantDetails getQuizSectionAttemptsById(int quizId)
        {
            var participantDetails = (from quizParticipants in Db.Quiz_Participants
                                      join quizParticipantsAnswer in Db.Quiz_Participant_Answers
                                          on quizParticipants.Participant_User_Id equals quizParticipantsAnswer.Participant_User_Id
                                      join quizQuestionObject in Db.Quiz_Question_Objects
                                          on quizParticipantsAnswer.Question_No equals quizQuestionObject.Question_No
                                      where quizParticipants.Quiz_ID == quizId && quizParticipantsAnswer.Quiz_Id == quizId &&
                                      quizQuestionObject.Quiz_Id == quizId && quizParticipants.Participant_Status == 2
                                      select new QuizParticipantDetail()
                                      {
                                          userId = quizParticipants.Participant_User_Id,
                                          participantStatus = quizParticipants.Participant_Status,
                                          isCorrect = quizParticipantsAnswer.Is_Correct,
                                          questionNo = quizParticipantsAnswer.Question_No,
                                          sectionName = quizQuestionObject.Section_Name,
                                          participantAnswerData = quizParticipantsAnswer.Participant_Answer_Data,
                                          difficultyLevel = quizQuestionObject.Difficulty_Level,
                                          timeSpent = quizParticipants.Timespent ?? 0,
                                          completionDate = quizParticipants.Updated_On
                                      }).ToList();
            var quiz = Db.Quizzes.Find(quizId);

            var result = new QuizParticipantDetails
            {
                participantDetails = participantDetails,
                quizMetaData = quiz.Activities.Activity_Meta_Information,
                totalQuestionCount = quiz != null ? quiz.Questions_Count : 0
            };
            return result;
        }

        [HttpGet, Route("api/quiz/getNewQuizSectionAttemptsById/{quizId}")]
        public List<QuizSectionAnalytics> getNewQuizSectionAttemptsById(int quizId)
        {
            var quizIds = new List<int> { quizId };
            if (DBEntityHelper.isMultiLanguageContentEnabled(Db))
            {
                quizIds.AddRange(DBEntityHelper.getSameGroupActivityIds(dbPointer, quizId));
            }
            var quizIdString = string.Join(",", quizIds);
            List<QuizSectionAnalytics> result = new List<QuizSectionAnalytics>() { };

            return _sqlFileHelper.ExecuteQuery(_sqlFileHelper.GetSqlFile()(SQLFileConstants.GetQuizSectionAttemptsById), queries =>
            {
                return _dapperHelper.QueryList<QuizSectionAnalytics>(queries, new { quizIdString , quizId }, Db.DbPointer);
            });
        }

        [HttpGet, Route("api/quiz/getUdfListAndFirstQuizAnlayticsData/{quizId}")]
        public QuizAnalyticsUDFData getUdfListAndFirstQuizAnlayticsData(int quizId)
        {
            var response = new QuizAnalyticsUDFData();
            var userDefinedFields = Db.Organisation_Meta_Data_Definitions
                .Select(obj => new OrganizationMetaField { fieldId = obj.Field_ID, fieldName = obj.Field_Name })
                .OrderBy(obj => obj.fieldName).ToList();
            QuizAnalyticsByUDFSummary quizAnalyticsData = getQuizAnalyticsByUdf(userDefinedFields.First().fieldId, quizId);
            response.organizationMetaFields = userDefinedFields;
            response.quizAnalyticsByUDF = quizAnalyticsData;
            return response;
        }

        [HttpGet, Route("api/quiz/getQuizAnalyticsByUdf/{metaDataId}/{quizId}")]
        public QuizAnalyticsByUDFSummary getQuizAnalyticsByUdf(int metaDataId, int quizId)
        {
            var quizIds = new List<int> { quizId };
            if (DBEntityHelper.isMultiLanguageContentEnabled(Db))
            {
                quizIds.AddRange(DBEntityHelper.getSameGroupActivityIds(dbPointer, quizId));
            }
            var metDataType = Db.Organisation_Meta_Data_Definitions.Where(obj => obj.Field_ID == metaDataId).Select(obj => obj.Field_Type).FirstOrDefault();
            IQueryable<QuizAnalyticsByUDF> query = null;

            var currentUser = DBEntityHelper.getLoggedInUser(userId, Db);
            var isRestrictedAdmin = currentUser.doesUserhasAdminRights() && DBModuleEntityHelper.hasRestrictedAdmin(userId, Db);
            var users = isRestrictedAdmin ? Db.getAdminRestrictedUsers(userId) : Db.Users.AsQueryable();

            if (metDataType.ToLower() == "string")
            {
                query = (from quizParticipantAnswers in Db.Quiz_Participant_Answers
                         join quizParticipant in Db.Quiz_Participants
                         on new
                         {
                             userId = quizParticipantAnswers.Participant_User_Id,
                             quizId = quizParticipantAnswers.Quiz_Id
                         }
                         equals new
                         {
                             userId = quizParticipant.Participant_User_Id,
                             quizId = quizParticipant.Quiz_ID
                         }
                         join user in users on quizParticipant.Participant_User_Id equals user.User_Id
                         join quizQuestionObject in Db.Quiz_Question_Objects
                         on
                         new
                         {
                             questionId = quizParticipantAnswers.Question_No,
                             quizId = quizParticipantAnswers.Quiz_Id
                         } equals
                         new
                         {
                             questionId = quizQuestionObject.Question_No,
                             quizId = quizQuestionObject.Quiz_Id
                         }
                         join userMetaData in Db.User_Meta_Data on quizParticipantAnswers.Participant_User_Id equals userMetaData.User_Id
                         where userMetaData.Field_Id == metaDataId && quizParticipant.Participant_Status == 2
                         && quizIds.Contains(quizParticipantAnswers.Quiz_Id)
                         select new
                         {
                             UDFName = userMetaData.Field_Value,
                             UDFId = userMetaData.Field_Id,
                             userId = quizParticipantAnswers.Participant_User_Id,
                             questionNo = quizParticipantAnswers.Question_No,
                             timeSpent = quizParticipant.Timespent,
                             participantAnswerData = quizParticipantAnswers.Participant_Answer_Data,
                             isCorrect = quizParticipantAnswers.Is_Correct,
                             difficultyLevel = quizQuestionObject.Difficulty_Level
                         } into records
                         group records by new { records.UDFId, records.UDFName } into grp
                         select new QuizAnalyticsByUDF
                         {
                             udfName = grp.Key.UDFName,
                             udfId = grp.Key.UDFId.ToString(),
                             participantDetails = grp.Select(a => new QuizParticipantDetail
                             {
                                 difficultyLevel = a.difficultyLevel,
                                 isCorrect = a.isCorrect,
                                 userId = a.userId,
                                 questionNo = a.questionNo,
                                 participantAnswerData = a.participantAnswerData,
                                 timeSpent = a.timeSpent ?? 0
                             }).ToList()
                         });
            }
            else
            {
                query = (from quizParticipantAnswers in Db.Quiz_Participant_Answers
                         join quizParticipant in Db.Quiz_Participants
                         on new
                         {
                             userId = quizParticipantAnswers.Participant_User_Id,
                             quizId = quizParticipantAnswers.Quiz_Id
                         }
                         equals new
                         {
                             userId = quizParticipant.Participant_User_Id,
                             quizId = quizParticipant.Quiz_ID
                         }
                         join user in users on quizParticipant.Participant_User_Id equals user.User_Id
                         join quizQuestionObject in Db.Quiz_Question_Objects
                         on
                         new
                         {
                             questionId = quizParticipantAnswers.Question_No,
                             quizId = quizParticipantAnswers.Quiz_Id
                         } equals
                         new
                         {
                             questionId = quizQuestionObject.Question_No,
                             quizId = quizQuestionObject.Quiz_Id
                         }
                         join userMetaData in Db.User_Meta_Data on quizParticipantAnswers.Participant_User_Id equals userMetaData.User_Id
                         join udfListMaster in Db.User_Defined_Fields_List_Master on new { fieldValue = userMetaData.Field_Value, fieldId = userMetaData.Field_Id } equals new { fieldValue = udfListMaster.List_Item_Id.ToString(), fieldId = udfListMaster.Field_Id } into udfListMapping
                         from udfList in udfListMapping.DefaultIfEmpty()
                         where userMetaData.Field_Id == metaDataId && quizParticipant.Participant_Status == 2
                         && quizIds.Contains(quizParticipantAnswers.Quiz_Id)
                         select new
                         {
                             UDFName = udfList.List_Item_Value,
                             UDFId = userMetaData.Field_Value,
                             UDFMetaId = userMetaData.Field_Id,
                             userId = quizParticipantAnswers.Participant_User_Id,
                             questionNo = quizParticipantAnswers.Question_No,
                             timeSpent = quizParticipant.Timespent,
                             participantAnswerData = quizParticipantAnswers.Participant_Answer_Data,
                             isCorrect = quizParticipantAnswers.Is_Correct,
                             difficultyLevel = quizQuestionObject.Difficulty_Level
                         } into records
                         group records by new { records.UDFId, records.UDFName } into grp
                         select new QuizAnalyticsByUDF
                         {
                             udfName = grp.Key.UDFName,
                             udfId = grp.Key.UDFId,
                             participantDetails = grp.Select(a => new QuizParticipantDetail
                             {
                                 difficultyLevel = a.difficultyLevel,
                                 isCorrect = a.isCorrect,
                                 userId = a.userId,
                                 questionNo = a.questionNo,
                                 participantAnswerData = a.participantAnswerData,
                                 timeSpent = a.timeSpent ?? 0
                             }).ToList()
                         });

            }
            var quiz = Db.Quizzes.Find(quizId);

            var result = new QuizAnalyticsByUDFSummary
            {
                quizMetaData = quiz.Activities.Activity_Meta_Information,
                totalQuestionCount = quiz != null ? quiz.Questions_Count : 0
            };
            if (!String.IsNullOrEmpty(result.quizMetaData))
            {
                QuizSettings quizSettings = JsonConvert.DeserializeObject<QuizSettings>(result.quizMetaData);
                if (!quizSettings.selectAllQuestions)
                {
                    result.totalQuestionCount = quizSettings.getLaunchedQuestionSubsetCount();
                }
            }
            List<QuizAnalyticsByUDF> analyticsData = query.ToList();
            result.analyticsData = analyticsData;
            return result;
        }

        [HttpGet, Route("api/quiz/getQuizAnalyticsByQuestion/{quizId}")]
        public List<QuizAnalyticsByQuestions> getQuizAnalyticsByQuestion(int quizId)
        {

            var currentUser = DBEntityHelper.getLoggedInUser(userId, Db);
            var isRestrictedAdmin = currentUser.doesUserhasAdminRights() && DBModuleEntityHelper.hasRestrictedAdmin(userId, Db);
            var users = isRestrictedAdmin ? Db.getAdminRestrictedUsers(userId) : Db.Users.AsQueryable();

            var moduleAudienceForQuiz = (from moduleActivityMapping in Db.Module_Activities_Mapping
                                         where moduleActivityMapping.Activity_ID == quizId
                                         select new
                                         {
                                             mappingMeta = moduleActivityMapping.Mapping_Meta_Data
                                         }).First();

            var quizIds = new List<int> { quizId };
            if (DBEntityHelper.isMultiLanguageContentEnabled(Db) && !string.IsNullOrEmpty(moduleAudienceForQuiz.mappingMeta))
            {
                var mappingMetaObject = JsonConvert.DeserializeObject<ModuleActivityMappingMeta>(moduleAudienceForQuiz.mappingMeta);
                if (!string.IsNullOrEmpty(mappingMetaObject.groupId))
                {
                    var sameGroupActivities = Db.Database.SqlQuery<int>($"Select Activity_Id from Module_Activities_Mapping where JSON_VALUE(Mapping_Meta_Data,'$.groupId') = '{mappingMetaObject.groupId}'  AND Activity_Id != {quizId}").ToList();
                    quizIds.AddRange(sameGroupActivities);
                }
            }


            List<QuizAnalyticsByQuestions> analyticsByQuestion = new List<QuizAnalyticsByQuestions>();
            var participantDetails = (from quizQuestion in Db.Quiz_Question_Objects
                                      join quizParticipantAnswer in Db.Quiz_Participant_Answers
                                      on quizQuestion.Question_No equals quizParticipantAnswer.Question_No
                                      join user in users on quizParticipantAnswer.Participant_User_Id equals user.User_Id
                                      where quizIds.Contains(quizQuestion.Quiz_Id) && quizIds.Contains(quizParticipantAnswer.Quiz_Id)
                                      select new
                                      {
                                          quizQuestion.Quiz_Id,
                                          quizParticipantAnswer.Question_No,
                                          quizQuestion.Difficulty_Level,
                                          quizQuestion.Question_Ser_String,
                                          quizQuestion.Section_Name,
                                          quizParticipantAnswer.Participant_User_Id,
                                          quizParticipantAnswer.Participant_Answer_Data,
                                          quizParticipantAnswer.Is_Correct
                                      }).ToList().GroupBy(x => x.Question_No);

            participantDetails.ForEach(question =>
            {
                var currentQuestion = question.FirstOrDefault();
                var correctlyAnsweredParticipants = question.Where(a => a.Is_Correct == true).Select(a => a.Participant_User_Id).Distinct().ToList().Count();
                var attemptedUsers = question
                                        .Where(x => !string.IsNullOrEmpty(x.Participant_Answer_Data))
                                        .Where(x => JObject.Parse(x.Participant_Answer_Data)["answers"] is JArray answersArray && answersArray.Any())
                                        .Select(a => a.Participant_User_Id)
                                        .Distinct()
                                        .Count();
                var userCount = question.Select(a => a.Participant_User_Id).Distinct().Count();


                analyticsByQuestion.Add(new QuizAnalyticsByQuestions
                {
                    question = currentQuestion.Question_Ser_String,
                    questionNumber = currentQuestion.Question_No,
                    sectionName = currentQuestion.Section_Name,
                    deliveredToUsers = userCount,
                    difficultyLevel = currentQuestion.Difficulty_Level,
                    usersAnsweredCorrectly = correctlyAnsweredParticipants,
                    attemptedUsers = attemptedUsers,
                    usersDidNotAttempt = userCount - attemptedUsers
                });
            });
            return analyticsByQuestion;
        }

        public QuizParticipantDetails getQuizParticipantDetails(int quizId)
        {
            var participantDetails = (from quizParticipants in Db.Quiz_Participants
                                      join quizParticipantsAnswer in Db.Quiz_Participant_Answers
                                          on quizParticipants.Participant_User_Id equals quizParticipantsAnswer.Participant_User_Id
                                      join quizQuestionObject in Db.Quiz_Question_Objects
                                          on quizParticipantsAnswer.Question_No equals quizQuestionObject.Question_No
                                      join users in Db.Users
                                          on quizParticipants.Participant_User_Id equals users.User_Id
                                      where quizParticipants.Quiz_ID == quizId && quizParticipantsAnswer.Quiz_Id == quizId &&
                                      quizQuestionObject.Quiz_Id == quizId && quizParticipants.Participant_Status == 2
                                      select new QuizParticipantDetail()
                                      {
                                          userId = quizParticipants.Participant_User_Id,
                                          participantStatus = quizParticipants.Participant_Status,
                                          isCorrect = quizParticipantsAnswer.Is_Correct,
                                          questionNo = quizParticipantsAnswer.Question_No,
                                          sectionName = quizQuestionObject.Section_Name,
                                          questionSerializedString = quizQuestionObject.Question_Ser_String,
                                          participantAnswerData = quizParticipantsAnswer.Participant_Answer_Data,
                                          difficultyLevel = quizQuestionObject.Difficulty_Level,
                                          timeSpent = quizParticipants.Timespent ?? 0,
                                          firstName = users.First_Name,
                                          userName = users.User_Name,
                                          lastName = users.Last_Name,

                                          completionDate = quizParticipants.Updated_On
                                      }).ToList();

            foreach (var participantItem in participantDetails)
            {
                participantItem.completionDate =
                    AppHelpers.getDateInUTCFormatForClient(participantItem.completionDate) ??
                    participantItem.completionDate;
            }
            var quiz = Db.Quizzes.Find(quizId);

            var result = new QuizParticipantDetails
            {
                participantDetails = participantDetails,
                quizMetaData = quiz.Activities.Activity_Meta_Information,
                totalQuestionCount = quiz != null ? quiz.Questions_Count : 0
            };
            return result;
        }

        [HttpGet, Route("api/quiz/getQuizAnalyticsById/{quizId}")]
        public QuizParticipantDetails getQuizAnalyticsById(int quizId)
        {
            var result = getQuizParticipantDetails(quizId);
            if (!String.IsNullOrEmpty(result.quizMetaData))
            {
                QuizSettings quizSettings = JsonConvert.DeserializeObject<QuizSettings>(result.quizMetaData);
                if (!quizSettings.selectAllQuestions)
                {
                    result.totalQuestionCount = quizSettings.getLaunchedQuestionSubsetCount();
                }
            }


            var moduleAudienceForQuiz = (from moduleActivityMapping in Db.Module_Activities_Mapping
                                         where moduleActivityMapping.Activity_ID == quizId
                                         select new
                                         {
                                             moduleId = moduleActivityMapping.Modules.Module_ID,
                                             moduleType = moduleActivityMapping.Modules.Module_Type,
                                             audiences = moduleActivityMapping.Modules.Module_Audiences,
                                             moduleAudienceUsers = moduleActivityMapping.Modules.Module_Audiences.Select(a => a.Users),
                                         }).First();

            var moduleType = moduleAudienceForQuiz.moduleType;
            moduleAudienceForQuiz.moduleAudienceUsers.ForEach(userRecord =>
            {
                var isConfirmed = true;
                if (moduleType == (int)ModuleTypes.CLASSROOM)
                {
                    var audienceRecord = moduleAudienceForQuiz.audiences.Where(a => a.User_Id == userRecord.User_Id).FirstOrDefault();
                    var audienceMeta = JsonConvert.DeserializeObject<AudienceMetaInfo>(audienceRecord.Audience_Metadata);
                    isConfirmed = (audienceMeta.participantMode == (int)AudienceEnrollmentMode.CONFIRMED);
                }
                if (isConfirmed)
                {
                    result.moduleAudiences.Add(new User
                    {
                        UserId = userRecord.User_Id,
                        Email = userRecord.Email,
                        FirstName = userRecord.First_Name,
                        LastName = userRecord.Last_Name,
                        UserName = userRecord.User_Name,
                        RoleName = userRecord.Role_Name,
                        contexts = userRecord.User_Contexts
                    });
                }
            });

            return result;
        }

        [HttpGet, Route("api/quiz/getScoreAnalyticsById")]
        public QuizParticipantScoreDistribution getScoreAnalyticsById(int quizId)
        {
            var quizIds = new List<int> { quizId };
            if (DBEntityHelper.isMultiLanguageContentEnabled(Db))
            {
                quizIds.AddRange(DBEntityHelper.getSameGroupActivityIds(dbPointer, quizId));
            }
            var quizIdsString = string.Join(",", quizIds);
            QuizParticipantScoreDistribution participantScoreDistribution = new QuizParticipantScoreDistribution() { };


            participantScoreDistribution = _sqlFileHelper.ExecuteQuery(_sqlFileHelper.GetSqlFile()(SQLFileConstants.GetScoreAnalyticsById), queries =>
            {
                return _dapperHelper.Query<QuizParticipantScoreDistribution>(queries, new { quizIdsString }, Db.DbPointer);
            });

            var participantCount = (from activityMapping in Db.Module_Activities_Mapping
                                    where activityMapping.Activity_ID == quizId
                                    select new
                                    {
                                        count = activityMapping.Modules.Module_Type == (int)ModuleTypes.CLASSROOM ?
                                           Db.Classroom_Module_Users.Where(cm => cm.Module_Id == activityMapping.Module_ID && cm.Batch_user_status == (int)AudienceEnrollmentMode.CONFIRMED).Select(a => a.User_Id).Distinct().Count() :
                                           activityMapping.Modules.Module_Audiences.Count()
                                    }).FirstOrDefault();

            participantScoreDistribution.notAttempted = participantCount.count - participantScoreDistribution.totalCount;


            return participantScoreDistribution;
        }

        [HttpPost, Route("api/quiz/getQuizActivitySettingsAndSave")]
        public bool getQuizActivitySettingsAndSave(QuizSettingsRequest saveRequest)
        {
            int sameGroupQuizId = int.TryParse(Request.GetQueryString("sameGroupQuizId"), out sameGroupQuizId) ? sameGroupQuizId : 0;
            var quizSetting = (from quiz in Db.Quizzes
                               where quiz.Quiz_ID == sameGroupQuizId
                               select new
                               {
                                   quiz.Is_Revealed,
                                   quiz.Quiz_Metadata
                               }).FirstOrDefault();
            saveRequest.isRevealed = quizSetting.Is_Revealed;
            saveRequest.quizMetaData = string.IsNullOrEmpty(quizSetting.Quiz_Metadata) ? saveRequest.quizMetaData : quizSetting.Quiz_Metadata;
            saveQuizSettings(saveRequest);
            return saveRequest.isRevealed;
        }

        [HttpPost, Route("api/quiz/saveQuizSettings")]
        public bool saveQuizSettings(QuizSettingsRequest saveRequest)
        {
            var quizActivityRecord = (from quiz in Db.Quizzes
                                      where quiz.Quiz_ID == saveRequest.quizId
                                      select new { 
                                          quiz, 
                                          quiz.Activities,
                                          quiz.Activities.Is_Mandatory,
                                          quiz.Activities.Module_Activities_Mapping.FirstOrDefault().Module_ID,
                                          quiz.Activities.Module_Activities_Mapping.FirstOrDefault().Modules.Module_State,
                                          quiz.Activities.Module_Activities_Mapping.FirstOrDefault().Modules.Module_Type
                                      }).FirstOrDefault();

            if (quizActivityRecord != null)
            {
                QuizSettings quizSettings = JsonConvert.DeserializeObject<QuizSettings>(saveRequest.quizMetaData);
                var quizScoresBeforeUpdate = new List<QuizScore_View>();
                var isQuizHasSubmissions = false;
                var activityGroupId = "";
                var moduleActivityMapping = quizActivityRecord.Activities.Module_Activities_Mapping.FirstOrDefault();
                var quizIds = new List<int>();
                if (!string.IsNullOrEmpty(moduleActivityMapping.Mapping_Meta_Data))
                {
                    var mappingMetaObject = JsonConvert.DeserializeObject<ModuleActivityMappingMeta>(moduleActivityMapping.Mapping_Meta_Data);
                    if (!string.IsNullOrEmpty(mappingMetaObject.groupId))
                    {
                        if (quizActivityRecord.Is_Mandatory && !saveRequest.isMandatory && quizActivityRecord.Module_Type == (int)ModuleTypes.SELFPACED && quizActivityRecord.Module_State != (int)ModuleStates.DRAFT && !DBEntityHelper.isAnyActivityMandatoryInModule(quizActivityRecord.Module_ID, mappingMetaObject.groupId, Db))
                        {
                            throw AppHelpers.getHttpException(HttpStatusCode.NotAcceptable, "NON_MANDATORY_UPDATE_NOT_ALLOWED", "");
                        }
                        
                        activityGroupId = mappingMetaObject.groupId;                        
                        var sameGroupActivities = _sqlFileHelper.ExecuteQuery(_sqlFileHelper.GetSqlFile()(SQLFileConstants.GetActivityIdsByGroupId), queries =>
                        {
                            return _dapperHelper.QueryList<int>(queries, new { groupId = mappingMetaObject.groupId }, Db.DbPointer);
                        });
                        quizIds.AddRange(sameGroupActivities);
                    }
                }
                if (quizSettings.canEditPassCriteria)
                {
                    if(quizIds.Any())
                    {
                        quizIds.ForEach(quizId =>
                        {
                        if (!isQuizHasSubmissions)
                        {
                            isQuizHasSubmissions = Db.Quiz_Participants.Any(q => q.Quiz_ID == quizId) || Db.Quiz_Participants_Past_Attempts.Any(q1 => q1.Quiz_ID == quizId);
                        }
                            var oldQuizScore = (from quizScore in Db.QuizScore_View where quizScore.ActivityId == quizId select quizScore).ToList();
                            quizScoresBeforeUpdate.AddRange(oldQuizScore);
                        });
                    }                    
                }
                var now = DateTime.UtcNow;
                var activityRecord = quizActivityRecord.Activities;
                activityRecord.Activity_Meta_Information = saveRequest.quizMetaData;
                activityRecord.Is_Mandatory = saveRequest.isMandatory;
                activityRecord.Updated_On = now;
                var activityDuration = getActivityDuration(saveRequest.quizMetaData, quizActivityRecord.quiz.Questions_Count);
                var quizRecord = quizActivityRecord.quiz;
                quizRecord.Is_Revealed = saveRequest.isRevealed;
                activityRecord.Updated_On = now;
                activityRecord.Estimated_Duration = activityDuration;
                Db.SaveChanges();
                if(!string.IsNullOrEmpty(activityGroupId))
                {
                    updateQuizSettingForSameGroupActivities(activityGroupId, activityDuration, (int)ActivityTypes.QUIZ, saveRequest);
                }

                if (isQuizHasSubmissions)
                {
                    TaskWithContext.Run(async () =>
                    {
                        using (var clientDb = new Skilltron_ClientConnection(dbPointer))
                        {
                            foreach(var quizId in quizIds)
                            {
                                var quizScoresAfterUpdate = (from quizScore in clientDb.QuizScore_View where quizScore.ActivityId == quizId select quizScore).ToList();
                                var userNotifications = new List<QuizScoreUpdatedNotification>();
                                quizScoresAfterUpdate.ForEach(updatedQuizScore =>
                                {
                                    var oldQuizScore = quizScoresBeforeUpdate.Where(a => a.UserId == updatedQuizScore.UserId).FirstOrDefault();
                                    if (oldQuizScore.Result != updatedQuizScore.Result)
                                    {
                                        var reAttemptsAllowed = ((quizSettings.reattemptsAllowed > 0 && isQuizReattemptLeftForUser(clientDb, updatedQuizScore.ActivityId, updatedQuizScore.UserId)) || quizSettings.reattemptsAllowed == -1);
                                        userNotifications.Add(new QuizScoreUpdatedNotification
                                        {
                                            userId = updatedQuizScore.UserId,
                                            isReattemptAllowed = reAttemptsAllowed,
                                            oldResult = oldQuizScore.Result,
                                            newResult = updatedQuizScore.Result,
                                            newActivityScore = updatedQuizScore.UserScorePercentage
                                        });
                                    }
                                });
                                if (userNotifications.Any())
                                {
                                    updateLearnerQuizActivityResult(dbPointer, quizId, userNotifications);
                                    await updateQuizLeaderBoardPoints(dbPointer, quizId, moduleActivityMapping.Module_ID, userNotifications);
                                    if(!quizSettings.canHideResults)
                                    {                                   
                                        sendQuizScoreUpdateNotifications(dbPointer, quizId, moduleActivityMapping.Module_ID, userNotifications, accessTokenString);
                                    }                                    
                                }
                            }
                            DBModuleEntityHelper.updateModuleAssessmentScore(dbPointer, moduleActivityMapping.Module_ID);
                        }
                    });
                }

                DBModuleEntityHelper.updateSelfPacedModuleEstimatedDuration(dbPointer, moduleActivityMapping.Module_ID);
                return true;
            }
            return false;
        }

        private void updateLearnerQuizActivityResult(string dbPointer, int quizId, List<QuizScoreUpdatedNotification> userNotifications)
        {
            using (var Db = new Skilltron_ClientConnection(dbPointer))
            {
                var activityCompletedLearners = (from user in Db.Learner_Activity_Completion
                                              where user.Activity_Id == quizId
                                              select user).ToList();
                if (activityCompletedLearners.Any())
                {
                    var eachLearner = new Learner_Activity_Completion();
                    userNotifications.ForEach(quizResult =>
                    {
                        eachLearner = activityCompletedLearners.Where(u => u.User_Id == quizResult.userId).FirstOrDefault();
                        if (eachLearner != null && eachLearner.Activity_Result == quizResult.oldResult)
                        {
                            eachLearner.Activity_Result = quizResult.newResult;
                            eachLearner.Activity_Score = quizResult.newActivityScore;
                        }
                    });
                    Db.SaveChanges();
                }
            }
        }

        private async Task updateQuizLeaderBoardPoints(string dbPointer, int quizId, int moduleId, List<QuizScoreUpdatedNotification> userNotifications)
        {
            using (var Db = new Skilltron_ClientConnection(dbPointer))
            {
                var subscribers = IOCContainer.getAll<IApplicationEvents>();
                try
                {
                    _sqlFileHelper.ExecuteQuery(_sqlFileHelper.GetSqlFile()(SQLFileConstants.UpdateQuizLeaderBoardPoints), queries =>
                    {
                        return _dapperHelper.Execute(queries, new
                        {
                            userDetailsJson = JsonConvert.SerializeObject(userNotifications),
                            eventEntityId = quizId
                        }, Db.DbPointer);
                    });
                    foreach (var notification in userNotifications)
                    {
                        var userObject = new MinimalisticUser
                        {
                            UserId = notification.userId,
                            dbPointer = dbPointer
                        };
                        foreach (var s in subscribers)
                        {
                            await s.onSelfPacedModuleActivityCompleted(userObject, quizId);
                        }
                    }
                }
                catch (Exception ex)
                {
                    LogHelper.logError("Error on Quiz Leaderboard points update for Pass criteria change", ex, new { quizId, moduleId }, dbPointer);
                }
            }
        }

        private void sendQuizScoreUpdateNotifications(string dbPointer, int quizId, int moduleId, List<QuizScoreUpdatedNotification> userNotifications, string accessTokenString)
        {
            var context = HttpContext.Current;
            TaskWithContext.Run(() =>
            {
                using (var Db = new Skilltron_ClientConnection(dbPointer))
                {
                    var orgInfo = (from dbOrgInfo in Db.Organization_Information
                                   select new
                                   {
                                       dbOrgInfo.Email_Title,
                                       dbOrgInfo.Email_From_Address
                                   }).First();
                    var terminologyMaster = DBEntityHelper.initTerminology(Db);
                    var timeZoneKey = DBEntityHelper.getClientTimeZoneKey(Db);
                    var moduleDetail = (from module in Db.Modules
                                        where module.Module_ID == moduleId
                                        select new
                                        {
                                            module.Module_Name,
                                            module.Skills.Skill_Name,
                                            module.Module_Image_URL,
                                            module.Skill_ID,
                                            module.Version_Number,
                                            module.Module_Metadata
                                        }).FirstOrDefault();
                    var ioHelper = AppHelpers.getIoHelper();
                    var moduleUrl = AppHelpers.GetDynamicLinkHelper().GetShareableLinkForModule(moduleId, dbPointer);
                    var userIds = userNotifications.Select(a => a.userId).ToList();


                    //version-notification-info
                    var versionInfo = DBEntityHelper.getModuleVersionInfoForEmail(dbPointer, moduleDetail.Version_Number, moduleDetail.Module_Metadata);

                    var notifications = new List<Notifications>();
                    var quizUpdateNotification = new QuizResultUpdatedEvantData
                    {
                        moduleName = $"{moduleDetail.Module_Name}{versionInfo}",
                        skillImageUrl = ioHelper.getAbsoluteUrl(moduleDetail.Module_Image_URL, false)
                    };
                    quizUpdateNotification.PrepareAndInsertNotifications<QuizResultUpdatedEvantData>(userIds, moduleId, dbPointer, accessTokenString);
                    var emailTypePrefs = DBEntityHelper.getEmailTypePreferenceVariants((int)EmailTemplateTypes.QUIZ_SCORE_CHANGED_NOTIFICATION, Db);
                    var emailTypePrefForStatus = emailTypePrefs.FirstOrDefault();
                    if ((bool)emailTypePrefForStatus.IsEnabled)
                    {
                        List<QuizScoreUpdatedNotification> notificationsToSend = new List<QuizScoreUpdatedNotification>();
                        var learnersWithEmailIds =  _sqlFileHelper.ExecuteQuery(_sqlFileHelper.GetSqlFile()(SQLFileConstants.GetModuleCompletedUsersByUserIds), queries =>
                        {
                            return _dapperHelper.QueryList<ModuleAudience>(queries, new { userIdsJson = JsonConvert.SerializeObject(userIds), moduleId = moduleId }, Db.DbPointer);
                        });

                        if (learnersWithEmailIds.Any())
                        {
                            learnersWithEmailIds.ForEach(learner =>
                            {
                                var userNotification = userNotifications.Where(a => a.userId == learner.userId).FirstOrDefault();

                                string completedOnDateString = "-";
                                if(learner.completedOn.HasValue)
                                {
                                    completedOnDateString = DateFormatHelpers.FormatDateForEmailBodyBasedOnUserLanguage(learner.completedOn.Value, learner.preferredLanguage, true, false, timeZoneKey, "MMMM dd, yyyy");
                                }

                                if (userNotification != null)
                                {
                                    userNotification.moduleName = $"{moduleDetail.Module_Name}{versionInfo}";
                                    userNotification.skillName = moduleDetail.Skill_Name;
                                    userNotification.email = learner.email;
                                    userNotification.completedOn = completedOnDateString;
                                    userNotification.userFullName = learner.userFullName;
                                    userNotification.moduleUrl = moduleUrl;
                                    userNotification.skillTerminology = terminologyMaster.curateText("{term_skill_short_1}", learner.preferredLanguage);
                                    userNotification.moduleTerminology = terminologyMaster.curateText("{term_module_1}", learner.preferredLanguage);
                                    userNotification.trainerTerminology = terminologyMaster.curateText("{term_skillmaster_1}", learner.preferredLanguage);
                                    userNotification.isFailed = userNotification.newResult.ToLower() == "fail";
                                    userNotification.preferredLanguage = learner.preferredLanguage;
                                    notificationsToSend.Add(userNotification);
                                }
                            });
                            
                            CallContext.HostContext = context;
                            using (var awsEmailClient = new AmazonSimpleEmailServiceClient(RegionEndpoint.USWest2))
                            {
                                Parallel.ForEach(notificationsToSend, notification =>
                                {
                                    var emailTypePref = JsonConvert.DeserializeObject<EmailTypePreference>(JsonConvert.SerializeObject(emailTypePrefs.FirstOrDefault()));
                                    var userLangVariant = emailTypePrefs.Where(a => a.LanguageCode == notification.preferredLanguage).FirstOrDefault();

                                    if (userLangVariant != null)
                                    {
                                        emailTypePref.TemplateFilePath = userLangVariant.TemplateFilePath;
                                        emailTypePref.EmailHeaderText = userLangVariant.EmailHeaderText;
                                        emailTypePref.EmailSubject = userLangVariant.EmailSubject;
                                        emailTypePref.EmailFooterText = userLangVariant.EmailFooterText;
                                    }
                                    EmailHelper emailHelper = new EmailHelper(emailTypePref, orgInfo.Email_Title, orgInfo.Email_From_Address);
                                    emailHelper.sendEmail(new List<EmailRecipients>()
                                    {
                                    new EmailRecipients
                                    {
                                        displayName = notification.userFullName,
                                        emailAddress = notification.email
                                    }
                                    }, notification, dbPointer, null);
                                });
                            }
                        }
                    }
                }
            });
        }

        private void updateQuizSettingForSameGroupActivities(string groupId, int activityDuration, int activityType, QuizSettingsRequest settingsRequest)
        {
            string sqlQuery = @"UpdateSameGroupActivitySettings @groupId,@isMandatory,@estimatedDuration,@activityType,@isDownloadable,@activityMeta,@isRevealed";
            SqlParameter groupIdParam = new SqlParameter("@groupId", groupId);
            SqlParameter isMandatory = new SqlParameter("@isMandatory", settingsRequest.isMandatory);
            SqlParameter estimatedDuration = new SqlParameter("@estimatedDuration", activityDuration);
            SqlParameter activityMeta = new SqlParameter("@activityMeta", settingsRequest.quizMetaData);
            SqlParameter isRevealed = new SqlParameter("@isRevealed", settingsRequest.isRevealed);
            SqlParameter isDownloadable = new SqlParameter("@isDownloadable", false);
            SqlParameter activityTypeParam = new SqlParameter("@activityType", activityType);
            SqlParameter[] queryParameters = new SqlParameter[]
            {
                        groupIdParam,
                        isMandatory,
                        estimatedDuration,
                        activityMeta,
                        isDownloadable,
                        isRevealed,
                        activityTypeParam
            };
            Db.Database.ExecuteSqlCommand(sqlQuery, queryParameters);
        }

        [HttpGet, Route("api/quiz/getQuizOverallParticipantAnalyitics/{quizId}")]
        public QuizParticipantAnalytics getQuizOverallParticipantAnalyitics(int quizId)
        {
            QuizParticipantAnalytics analytics = new QuizParticipantAnalytics();

            var participantDetails = (from quizParticipants in Db.Quiz_Participants
                                      join quizParticipantsAnswer in Db.Quiz_Participant_Answers
                                          on quizParticipants.Participant_User_Id equals quizParticipantsAnswer.Participant_User_Id
                                      join quizQuestionObject in Db.Quiz_Question_Objects
                                          on quizParticipantsAnswer.Question_No equals quizQuestionObject.Question_No
                                      join users in Db.Users
                                          on quizParticipants.Participant_User_Id equals users.User_Id
                                      where quizParticipants.Quiz_ID == quizId && quizParticipantsAnswer.Quiz_Id == quizId &&
                                      quizQuestionObject.Quiz_Id == quizId && quizParticipants.Participant_Status == 2
                                      select new QuizParticipantAnswerDetail
                                      {
                                          userId = quizParticipants.Participant_User_Id,
                                          participantStatus = quizParticipants.Participant_Status,
                                          isCorrect = quizParticipantsAnswer.Is_Correct,
                                          questionNo = quizParticipantsAnswer.Question_No,
                                          difficultyLevel = quizQuestionObject.Difficulty_Level,
                                          timeSpent = quizParticipants.Timespent ?? 0,
                                          firstName = users.First_Name,
                                          //participantAnswer = quizParticipantsAnswer.Participant_Answer,
                                          userImage = users.Profile_Pic,
                                          lastName = users.Last_Name
                                      }).ToList();
            var participantDetailsByUser = participantDetails.GroupBy(participant => participant.userId,
                                             (key, groupedParticipantDetails) => new
                                             {
                                                 UserId = key,
                                                 ParticipantDetails = groupedParticipantDetails.ToList()
                                             }).ToList();

            var quiz = (from quizzes in Db.Quizzes
                        where quizzes.Quiz_ID.Equals(quizId)
                        select new
                        {
                            quizzes,
                            quizzes.Activities.Activity_Meta_Information
                        }).FirstOrDefault();

            QuizSettings quizSettings = System.Web.Helpers.Json.Decode<QuizSettings>(quiz.Activity_Meta_Information);

            List<QuizParticipantAnswerSummary> allParticipantAnswerSummary = new List<QuizParticipantAnswerSummary>();
            QuizParticipantAnswerSummary participantAnswerSummary = new QuizParticipantAnswerSummary(userId);
            foreach (var participantGroup in participantDetailsByUser)
            {
                if (participantGroup.UserId == userId)
                {
                    participantAnswerSummary.setParticipantAnswerSummary(participantGroup.ParticipantDetails, quizSettings);
                    allParticipantAnswerSummary.Add(participantAnswerSummary);

                }
                else
                {
                    QuizParticipantAnswerSummary answerSummary = new QuizParticipantAnswerSummary(participantGroup.UserId);
                    answerSummary.setParticipantAnswerSummary(participantGroup.ParticipantDetails, quizSettings);
                    allParticipantAnswerSummary.Add(answerSummary);
                }
            }
            double topperScore = allParticipantAnswerSummary.Max(summary => summary.participantScore);

            var overallParticipantRankList = allParticipantAnswerSummary
                                            .OrderByDescending(summary => summary.participantScore)
                                            .GroupBy(summary => summary.participantScore)
                                            .SelectMany((participant, index) => participant
                                            .Select(rankList => new
                                            {
                                                score = rankList.participantScore,
                                                rank = index + 1,
                                                rankList.userId,
                                                rankList.firstName,
                                                rankList.lastName,
                                                participantDetail = rankList,
                                                rankList.rightCount,
                                                totalQuestions = rankList.totalCount,
                                                userImage = AppHelpers.getIoHelper().getAbsoluteUrl(rankList.userImage, false),
                                                attemptedQuestions = rankList.participantAttemptedQuestions,
                                                unattemptedQuestions = rankList.totalCount - rankList.participantAttemptedQuestions,
                                                rankList.accuracy
                                            })).ToList();

            List<ParticipantQuizScore> toppersRankDetails = overallParticipantRankList.Where(rankList => rankList.score == topperScore)
                                        .Select(topperDetail => new ParticipantQuizScore
                                        {
                                            firstName = topperDetail.participantDetail.firstName,
                                            lastName = topperDetail.participantDetail.lastName,
                                            score = topperDetail.score,
                                            rank = topperDetail.rank,
                                            accuracy = topperDetail.accuracy,
                                            userImage = topperDetail.userImage,
                                            attemptedQuestions = topperDetail.attemptedQuestions,
                                            unattemptedQuestions = topperDetail.unattemptedQuestions

                                        }).ToList();

            ParticipantQuizScore participantRankDetail = overallParticipantRankList.Where(rankList => rankList.userId == userId)
                                            .Select(participantDetail => new ParticipantQuizScore
                                            {
                                                firstName = participantDetail.participantDetail.firstName,
                                                lastName = participantDetail.participantDetail.lastName,
                                                userImage = participantDetail.userImage,
                                                score = participantDetail.score,
                                                rank = participantDetail.rank,
                                                accuracy = participantDetail.accuracy,
                                                attemptedQuestions = participantDetail.attemptedQuestions,
                                                unattemptedQuestions = participantDetail.unattemptedQuestions

                                            }).FirstOrDefault();

            analytics.numberofParticipants = participantDetailsByUser.Count();
            analytics.participantRank = participantRankDetail.rank;
            analytics.topperList = toppersRankDetails;
            analytics.totalScore = participantAnswerSummary.totalScore;
            analytics.totalQuestions = participantAnswerSummary.totalCount;
            analytics.participantDetail = participantRankDetail;
            analytics.lastRank = overallParticipantRankList.Max(rankList => rankList.rank);

            QuizParticipantOverallMetric scoreMetric = new QuizParticipantOverallMetric
            {
                averageMetric = Math.Round(overallParticipantRankList.Average(rankList => rankList.score), 2),
                participantMetric = participantRankDetail.score,
                topperMetric = topperScore
            };

            QuizParticipantOverallMetric accuracyMetric = new QuizParticipantOverallMetric
            {
                averageMetric = Math.Round(overallParticipantRankList.Average(rankList => rankList.accuracy), 2),
                participantMetric = Math.Round(participantRankDetail.accuracy, 2),
                topperMetric = Math.Round(toppersRankDetails.Max(detail => detail.accuracy), 2)
            };

            QuizParticipantOverallMetric attemptedMetric = new QuizParticipantOverallMetric
            {
                averageMetric =
                    Math.Round(overallParticipantRankList.Average(rankList => rankList.attemptedQuestions), 2),
                participantMetric = participantRankDetail.attemptedQuestions,
                topperMetric = toppersRankDetails.Max(detail => detail.attemptedQuestions)
            };


            QuizParticipantOverallMetric unattemptedMetric = new QuizParticipantOverallMetric
            {
                averageMetric =
                    Math.Round(overallParticipantRankList.Average(rankList => rankList.unattemptedQuestions), 2),
                participantMetric = participantRankDetail.unattemptedQuestions,
                topperMetric = toppersRankDetails.Max(detail => detail.unattemptedQuestions)
            };


            analytics.score = scoreMetric;
            analytics.accuracy = accuracyMetric;
            analytics.attemptedQuestions = attemptedMetric;
            analytics.unattemptedQuestions = unattemptedMetric;
            return analytics;
        }

        [HttpGet, Route("api/quiz/reopenParticipantSubmission/{quizId}/{learnerUserId}/{dbPointer}")]
        public bool reopenParticipantSubmission(int quizId, int learnerUserId, string dbPointer)
        {

            using (var Db1 = new Skilltron_ClientConnection(dbPointer))
            {
                var quizParticipantRecord = (from quizParticipant in Db1.Quiz_Participants
                                             where quizParticipant.Quiz_ID == quizId &&
                                                   quizParticipant.Participant_User_Id == learnerUserId
                                             select quizParticipant).FirstOrDefault();
                if (quizParticipantRecord != null)
                {
                    quizParticipantRecord.Participant_Status = 1;
                    quizParticipantRecord.Updated_On = DateTime.UtcNow;
                }

                var isK12Segment = Db1.Organization_Information.First().Client_Segment.ToLower().Equals("k12");
                if (isK12Segment)
                {
                    DBEntityHelper.removeActivityCompletionForK12(quizId, learnerUserId, Db1);
                }
                else
                {
                    DBEntityHelper.removeActivityCompletionForCorporate(quizId, learnerUserId, Db1);
                }
                Db1.SaveChanges();
            }
            return true;
        }

        [HttpPost, Route("api/quiz/deleteSection")]
        public bool deleteSectcion(QuizSection toDelete)
        {
            List<Quiz_Question_Objects> exisitingQuestions = (from questionItem in Db.Quiz_Question_Objects
                                                              where questionItem.Quiz_Id == toDelete.quizId && questionItem.Section_Name == toDelete.sectionName
                                                              select questionItem).ToList();
            Db.Quiz_Question_Objects.RemoveRange(exisitingQuestions);
            Db.SaveChanges();
            return true;
        }

        [HttpGet, Route("api/quiz/getQuizAnalyticsByUser")]
        public dynamic getQuizAnalyticsByUser(int quizId, int offSet, int rowCount, int timezoneOffsetInMins, bool isUDFFilterToBeApplied, int? metaDataId, string fieldName, string fieldId, bool isSearchInputAvailable, string searchText)
        {
            string udfFilterJson = null;
            string fieldValue = null;
            string searchString = null;
            var quizIds = new List<int> { quizId };
            if (DBEntityHelper.isMultiLanguageContentEnabled(Db))
            {
                quizIds.AddRange(DBEntityHelper.getSameGroupActivityIds(dbPointer, quizId));
            }
            if (isUDFFilterToBeApplied && metaDataId != null)
            {
                var metDataType = Db.Organisation_Meta_Data_Definitions.Where(obj => obj.Field_ID == metaDataId).Select(obj => obj.Field_Type).FirstOrDefault();

                if (metDataType.ToLower() == "string")
                {
                    fieldValue = fieldName;
                }
                else
                {
                    fieldValue = fieldId;
                }
                List<dynamic> udfList = new List<dynamic>();
                udfList.Add(new
                {
                    fieldId = metaDataId,
                    fieldValue = !String.IsNullOrEmpty(fieldValue) ? fieldValue : null
                });
                udfFilterJson = JsonConvert.SerializeObject(udfList);
            }

            string sqlQuery = @"GetQuizAnalyticsByUser";
            using (var sqlConnection = new SqlConnection(Db.Database.Connection.ConnectionString))
            {
                List<OrganizationMetaField> orgmeta = DBEntityHelper.getOrganizationalMetaFields(Db, false);
                DynamicParameters queryParameters = new DynamicParameters();
                var quizIdString = string.Join(",", quizIds);
                queryParameters.Add("@quizIds", quizIdString);
                queryParameters.Add("@fetchParticipantAnswers", false);
                queryParameters.Add("@isPaginated", rowCount != 0);
                queryParameters.Add("@offset", offSet);
                queryParameters.Add("@rowCount", rowCount);
                queryParameters.Add("@adminUserId", userId);
                queryParameters.Add("@isUDFFilterToBeApplied", isUDFFilterToBeApplied);
                queryParameters.Add("@udfFilterJson", udfFilterJson);
                if (true == DBEntityHelper.isColumnEncryptionEnabled(Db))
                {
                    queryParameters.Add("@searchText", null, dbType: DbType.String, size: 150);
                    queryParameters.Add("@searchStringForEncryption", string.IsNullOrEmpty(searchText) ? null : EncodingHelper.Encode(searchText.ToLower()), dbType: DbType.String, size: 150);
                }
                else
                {
                    queryParameters.Add("@searchText", string.IsNullOrEmpty(searchText) ? null : searchText.ToLower());
                }
                queryParameters.Add("@totalUserCount", dbType: DbType.Int32, direction: ParameterDirection.Output);
                var quizAnalytics = sqlConnection.Query(sqlQuery, queryParameters, commandTimeout: 600, commandType: CommandType.StoredProcedure).Select(x => (Dictionary<string, object>)AppHelpers.ToDictionaryObj(x)).ToList();

                var formatTimeToLocalTimeZone = AppHelpers.formatDateTimeForExport(timezoneOffsetInMins);
                if (DBEntityHelper.isUserNameEncoded(dbPointer))
                {
                    AppHelpers.DecodeEncryptedColumns<object>(quizAnalytics, new List<string> { "userName" });
                }
                foreach (var analytics in quizAnalytics)
                {
                    analytics["completionDate"] = formatTimeToLocalTimeZone(analytics["completionDate"]);
                    foreach (var udf in orgmeta)
                    {
                        string[] field = udf.fieldName.ToLower().Split(' ');
                        var clientFieldName = String.Join("_", field);
                        analytics[clientFieldName] = analytics[udf.fieldName];
                    }
                }
                var completedParticipantCount = queryParameters.Get<int>("@totalUserCount");
                return new
                {
                    quizAnalytics,
                    completedParticipantCount

                };
            }
        }

        [HttpGet, Route("api/quiz/getParticipantAnswerForQuizWithPastAttempts")]
        public dynamic getParticipantAnswerForQuizWithPastAttempts(int quizId, int userId)
        {
            var participantAnswersPastAttempts = (from quizAnswer in Db.Quiz_Participant_Answers_Past_Attempts
                                                  join quizQuestion in Db.Quiz_Question_Objects
                                                      on new { quizAnswer.Quiz_Id, quizAnswer.Question_No }
                                                      equals new { quizQuestion.Quiz_Id, quizQuestion.Question_No }
                                                  where quizAnswer.Participant_User_Id == userId
                                                  && quizQuestion.Quiz_Id == quizId
                                                  select new ParticipantQuestionAnswerPastAttemptObject
                                                  {
                                                      userId = quizAnswer.Participant_User_Id,
                                                      questionNo = quizQuestion.Question_No,
                                                      questionType = quizQuestion.Question_Type,
                                                      serializedString = quizQuestion.Question_Ser_String,
                                                      difficultyLevel = quizQuestion.Difficulty_Level,
                                                      participantAnswerData = quizAnswer.Participant_Answer_Data,
                                                      isCorrect = quizAnswer.Is_Correct,
                                                      sectionName = quizQuestion.Section_Name,
                                                      attemptCount = quizAnswer.Attempt_Number,
                                                      questionExplanationText = quizQuestion.Answer_Explanation
                                                  }).ToList();


            var participantAnswers = (from quizAnswer in Db.Quiz_Participant_Answers
                                      join quizQuestion in Db.Quiz_Question_Objects
                                          on new { quizAnswer.Quiz_Id, quizAnswer.Question_No }
                                          equals new { quizQuestion.Quiz_Id, quizQuestion.Question_No }
                                      where quizAnswer.Participant_User_Id == userId && quizQuestion.Quiz_Id == quizId
                                      select new ParticipantQuestionAnswerPastAttemptObject
                                      {
                                          userId = quizAnswer.Participant_User_Id,
                                          questionNo = quizQuestion.Question_No,
                                          questionType = quizQuestion.Question_Type,
                                          serializedString = quizQuestion.Question_Ser_String,
                                          difficultyLevel = quizQuestion.Difficulty_Level,
                                          participantAnswerData = quizAnswer.Participant_Answer_Data,
                                          isCorrect = quizAnswer.Is_Correct,
                                          sectionName = quizQuestion.Section_Name,
                                          questionExplanationText = quizQuestion.Answer_Explanation
                                      }).ToList();
            var attemptNo = 1;
            if (participantAnswersPastAttempts.Where(x => x.userId == userId).Count() > 0)
            {
                List<int> attemptNos = participantAnswersPastAttempts.Where(x => x.userId == userId).Select(a => a.attemptCount).Distinct().ToList();
                attemptNo = DBEntityHelper.getAttemptNumberForArchiving(attemptNos);
            }
            participantAnswers.ForEach(answer =>
            {

                answer.attemptCount = attemptNo;
            });
            return new
            {
                latestAttempt = participantAnswers,
                pastAttempts = participantAnswersPastAttempts
            };

        }

        [HttpGet, Route("api/quiz/getExistingQuizForImportCheck")]
        public List<QuizQuestionObject> getExistingQuizForImportCheck(int quizId)
        {
            var activityIds = new List<int> { quizId };
            var quizQuestionObjects = new List<QuizQuestionObject>();
            if (DBEntityHelper.isMultiLanguageContentEnabled(Db))
            {
                activityIds.AddRange(DBEntityHelper.getSameGroupActivityIds(dbPointer, quizId));

                var activityIdsWithQuestions = (from existingQuestion in Db.Quiz_Question_Objects
                                                where activityIds.Contains(existingQuestion.Quiz_Id)
                                                select existingQuestion.Quiz_Id).Distinct().ToList();
                if (activityIdsWithQuestions.Any())
                {
                    int existingQuestionId = activityIdsWithQuestions[0];
                    quizQuestionObjects = (from existingQuestion in Db.Quiz_Question_Objects
                                           where existingQuestion.Quiz_Id == existingQuestionId
                                           select new QuizQuestionObject
                                           {
                                               questionNo = existingQuestion.Question_No,
                                               difficultyLevel = existingQuestion.Difficulty_Level,
                                               questionType = existingQuestion.Question_Type,
                                               serializedString = existingQuestion.Question_Ser_String,
                                               sectionName = existingQuestion.Section_Name,
                                               questionExplanationText = existingQuestion.Answer_Explanation
                                           }).ToList();
                    quizQuestionObjects.Sort((a, b) => a.questionNo.CompareTo(b.questionNo));
                }
            }

            return quizQuestionObjects;
        }

        private int getActivityDuration(string questionMeta, int questionCount)
        {
            int estimatedTime = 0;
            if (!string.IsNullOrEmpty(questionMeta))
            {
                QuizSettings quizSettings = JsonConvert.DeserializeObject<QuizSettings>(questionMeta);
                if (quizSettings.allowedDuration == -1) // //Considering each ques as 1 min and converting to secs.
                {
                    if (quizSettings.selectAllQuestions)
                    {
                        estimatedTime = questionCount * 60;
                    }
                    else
                    {
                        // Subset count
                        estimatedTime = quizSettings.selectedQuestionCollection.Count * 60;
                    }
                }
                else
                {
                    estimatedTime = quizSettings.allowedDuration * 60;
                }
            }
            return estimatedTime;
        }

        private bool checkAndArchiveExistingQuizResponse(int quizId, QuizSettings quizSettings)
        {
            var userAttempts = getParticipantAnswerForQuizWithPastAttempts(quizId, userId);

            if (userAttempts.pastAttempts.Count == 0)
            {
                return true;
            }

            var quizQuestions = (from quizQuestion in Db.Quiz_Question_Objects
                                 where quizQuestion.Quiz_Id == quizId
                                 select new QuizQuestionObject
                                 {
                                     questionNo = quizQuestion.Question_No,
                                     difficultyLevel = quizQuestion.Difficulty_Level
                                 }).ToList();

            var pastAttempt = getBestPartcipantPastAttempt(userAttempts.pastAttempts, quizSettings, quizQuestions);
            int attemptNo = pastAttempt.attemptNo;

            var latestScore = getQuizParticipantScoreForAttempt(userAttempts.latestAttempt, quizSettings, quizQuestions);

            if (latestScore >= pastAttempt.score)
            {
                return true;
            }

            archiveExistingQuizResponse(quizId, isSwapForBeatScore:true, isQuizSubmission:true);
            var pastAttempts = (List<ParticipantQuestionAnswerPastAttemptObject>)userAttempts.pastAttempts;
            var attemptToBeUpdated = pastAttempts.Where(a => a.attemptCount == pastAttempt.attemptNo).ToList();
            List<ParticipantQuestionAnswerObject> attempt = new List<ParticipantQuestionAnswerObject>();
            foreach (var answer in attemptToBeUpdated)
            {
                ParticipantQuestionAnswerObject currAns = new ParticipantQuestionAnswerObject();
                currAns = (ParticipantQuestionAnswerObject)answer;
                attempt.Add(currAns);
            }

            var quizParticipantToBeUpdated = (from quizParticipantPastAttempt in Db.Quiz_Participants_Past_Attempts
                                              where quizParticipantPastAttempt.Quiz_ID == quizId && quizParticipantPastAttempt.Attempt_Number == attemptNo && quizParticipantPastAttempt.Participant_User_Id == userId
                                              select quizParticipantPastAttempt).FirstOrDefault();



            var quizParticipant = Db.Quiz_Participants.Create();
            quizParticipant.Quiz_ID = quizId;
            quizParticipant.Participant_User_Id = userId;
            quizParticipant.Participant_Status = quizParticipantToBeUpdated.Participant_Status; // 2
            quizParticipant.Updated_On = quizParticipantToBeUpdated.Updated_On;
            quizParticipant.Timespent = quizParticipantToBeUpdated.Timespent;

            Db.Quiz_Participants.Add(quizParticipant);

            var existingQuestionAnswers = (from participantAnswer in Db.Quiz_Participant_Answers
                                           where participantAnswer.Quiz_Id == quizId &&
                                           participantAnswer.Participant_User_Id == userId
                                           select participantAnswer).ToList();

            foreach (var questionAnswer in attempt)
            {
                var existingQuestionAnswer = existingQuestionAnswers.FirstOrDefault(participantAnswer => participantAnswer.Question_No == questionAnswer.questionNo);
                if (existingQuestionAnswer == null)
                {
                    Db.Quiz_Participant_Answers.Add(new Quiz_Participant_Answers
                    {
                        Quiz_Id = quizId,
                        Participant_User_Id = userId,
                        Question_No = questionAnswer.questionNo,
                        Participant_Answer_Data = questionAnswer.participantAnswerData,
                        Is_Correct = questionAnswer.isCorrect,
                        Updated_On = DateTime.UtcNow
                    });
                }
                else
                {
                    existingQuestionAnswer.Participant_Answer_Data = questionAnswer.participantAnswerData;
                    existingQuestionAnswer.Is_Correct = questionAnswer.isCorrect;
                    existingQuestionAnswer.Updated_On = DateTime.UtcNow;
                }
            }

            var pastAttemptAnswerWithHighestScore = (from participantAnswer in Db.Quiz_Participant_Answers_Past_Attempts
                                                     where participantAnswer.Quiz_Id == quizId &&
                                                     participantAnswer.Participant_User_Id == userId &&
                                                     participantAnswer.Attempt_Number == attemptNo
                                                     select participantAnswer).ToList();
            Db.Quiz_Participant_Answers_Past_Attempts.RemoveRange(pastAttemptAnswerWithHighestScore);
            Db.Quiz_Participants_Past_Attempts.Remove(quizParticipantToBeUpdated);

            Db.SaveChanges();
            return true;
        }

        private dynamic getBestPartcipantPastAttempt(List<ParticipantQuestionAnswerPastAttemptObject> pastAttempts, QuizSettings quizSettings, List<QuizQuestionObject> quizQuestions)
        {
            double score = 0;
            var attemptNo = 0;
            var groupedAttempts = pastAttempts.GroupBy(participantAnswer => participantAnswer.attemptCount,
                                             (key, groupedparticipantAnswer) => new
                                             {
                                                 attemptNo = key,
                                                 participantAAnswer = groupedparticipantAnswer.ToList()
                                             }).ToList();

            return groupedAttempts.Select(currAttempt => new
            {
                score = getQuizParticipantScoreForAttempt(currAttempt.participantAAnswer, quizSettings, quizQuestions),
                attemptNo = currAttempt.attemptNo
            }).Aggregate((attempt1, attempt2) => attempt1.score > attempt2.score ? attempt1 : attempt2);

        }

        private double getQuizParticipantScoreForAttempt(List<ParticipantQuestionAnswerPastAttemptObject> participantAnswers, QuizSettings quizSettings, List<QuizQuestionObject> quizQuestions)
        {
            double score = 0;
            foreach (var answer in participantAnswers)
            {
                var question = quizQuestions.Where(a => a.questionNo == answer.questionNo).FirstOrDefault();
                int difficultyIndex = question.difficultyLevel - 1;
                DifficultyLevelName difficultyId = (DifficultyLevelName)difficultyIndex + 1;
                var markingScheme = quizSettings.markingScheme;
                if (markingScheme.Count == 0)
                {
                    markingScheme = QuizSettings.getDefaultMarkingScheme();
                }
                DifficultyLevel quizMarkingScheme = markingScheme.Find(ms => ms.difficultyLevelId == difficultyId);
                var correctScore = answer.isCorrect ? quizMarkingScheme.positivePoints : quizMarkingScheme.negativePoints;
                score += correctScore;
            }
            return score;
        }

        public void DecryptAndSetCorrectnessInfo(List<ParticipantQuestionAnswerObject> questionAnswers)
        {
            var passwordEncryptedAuthManager = new PasswordEncryptedAuthManager();

            /* 
                Iterate through each question-answer pair in the participant's responses
                and Decrypt the encrypted correctness information and convert it to a boolean value
            */
            questionAnswers.ForEach(questionAnswer =>
            {
                //Ignore decryption if string is empty (since in Mobile we need to take isCorrect property only)
                if (!string.IsNullOrEmpty(questionAnswer.quizResponse))
                {
                    questionAnswer.isCorrect = bool.Parse(
                        passwordEncryptedAuthManager.GetDecryptText(questionAnswer.quizResponse).Split('+')[0]);
                }
            });
        }

    }
}