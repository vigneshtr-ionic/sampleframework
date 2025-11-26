using Dapper;
using DisprzCommonLibrary.Dapper.Interface;
using DisprzCommonLibrary.Models.Enums;
using DisprzEventCore.Enums;
using DisprzEventCore.Models;
using DisprzEventCore.Utils;
using DisprzLibrary.NetFramework.CustomConfigurationProvider;
using DocumentFormat.OpenXml.Spreadsheet;
using Microsoft.Ajax.Utilities;
using Newtonsoft.Json;
using Newtonsoft.Json.Linq;
using System;
using System.Collections.Generic;
using System.Configuration;
using System.Data;
using System.Data.Entity;
using System.Data.SqlClient;
using System.Linq;
using System.Net;
using System.Text.RegularExpressions;
using System.Threading.Tasks;
using System.Web.Http;
using WebApiService.AppClasses;
using WebApiService.AppClasses.Authorization.User;
using WebApiService.AppClasses.Enums;
using WebApiService.AppClasses.Extensions;
using WebApiService.AppClasses.Helpers;
using WebApiService.AppClasses.Observables;
using WebApiService.Controllers.Common;
using WebApiService.DbModels;
using WebApiService.DTOs.Common;
using WebApiService.DTOs.Corporate;
using WebApiService.DTOs.FileAttachment;
using WebApiService.DTOs.K12;
using WebApiService.Models;
using WebApiService.SQLFiles;
using WebApiService.Utils;
using WebApiService.AppClasses.Extensions;

namespace WebApiService.Controllers
{
    public class AssignmentController : AppApiController
    {
        readonly ISqlFileHelper _sqlFileHelper;
        readonly IDapperHelper _dapperHelper;
        public AssignmentController(ISqlFileHelper sqlFileHelper,IDapperHelper dapperHelper)
        {
            _sqlFileHelper = sqlFileHelper;
            _dapperHelper = dapperHelper;
        }
        [HttpPost, Route("api/assignment/saveAssignmentDefinition")]
        public async Task<bool> saveAssignmentDefinition(AssignmentEntity assignmentData)
        {
            var now = DateTime.UtcNow;

            Assignments assignment = Db.Assignments.Find(assignmentData.assignmentId);
            if (assignment != null)
            {
                var existingQuestionCollection = (from questionItem in Db.Question_Collection
                                                  where questionItem.Question_Context_Id == assignmentData.assignmentId &&
                                                        questionItem.Question_Context_Type == (int)QuestionCollectionContextTypes.ASSIGNMENT
                                                  select questionItem).ToList();

                foreach (var questionRequest in assignmentData.assignmentQuestions)
                {
                    var question =
                        existingQuestionCollection.FirstOrDefault(q => q.Question_Id == questionRequest.questionId);
                    if (question != null)
                    {
                        checkIfValidText(questionRequest.questionObject);

                        question.Question_Definition = questionRequest.questionObject;
                        question.Updated_On = now;
                    }
                }
                await saveAssignmentSetting(assignmentData);
            }
            else
            {
                assignment = Db.Assignments.Create();
                assignment.Assignment_Id = assignmentData.assignmentId;
                assignment.Assignment_Due_Date = now;
                assignment.Created_By = userId;
                Db.Assignments.Add(assignment);

                foreach (var questionRequest in assignmentData.assignmentQuestions)
                {
                    checkIfValidText(questionRequest.questionObject);

                    var newQuestion = Db.Question_Collection.Create();
                    newQuestion.Question_Definition = questionRequest.questionObject;
                    newQuestion.Question_Context_Id = questionRequest.questionContextID;
                    newQuestion.Question_Context_Type = (int)QuestionCollectionContextTypes.ASSIGNMENT;
                    newQuestion.Updated_On = now;
                    Db.Question_Collection.Add(newQuestion);
                }
            }

            assignment.Updated_On = now;

            // Update the Activity table Volume column
            var activity = Db.Activities.Find(assignmentData.assignmentId);
            if (activity != null)
            {
                activity.Activity_Volume = assignmentData.assignmentQuestions.Count;
                activity.Is_Valid = assignmentData.isValid;
                activity.Updated_On = DateTime.UtcNow;
            }

            Db.SaveChanges();
            return true;
        }


        [HttpGet, Route("api/quiz/getAssignmentSettingsAndSave")]
        public async Task<bool> getAssignmentSettingsAndSave()
        {
            int sameGroupAssignmentId = int.TryParse(Request.GetQueryString("sameGroupAssignmentId"), out sameGroupAssignmentId) ? sameGroupAssignmentId : 0;

            int assignmentId = int.TryParse(Request.GetQueryString("assignmentId"), out assignmentId) ? assignmentId : 0;

            var assignmentMeta = await GetActivityMetaStr(sameGroupAssignmentId);
            var assignmentSettings = (from assignment in Db.Assignments
                                      where
                                        assignment.Assignment_Id == sameGroupAssignmentId
                                      select new
                                      {
                                          assignment.Response_Settings,
                                          assignment.Grading_Settings
                                      }).FirstOrDefault();
            var saveRequest = new AssignmentEntity
            {
                assignmentId = assignmentId,
                gradingSettings = assignmentSettings.Grading_Settings,
                responseSettings = assignmentSettings.Response_Settings,
                assignmentMetaData = assignmentMeta
            };
            await saveAssignmentSetting(saveRequest);
            return true;
        }

        [HttpPost, Route("api/assignment/saveAssignmentSetting")]
        public async Task<bool> saveAssignmentSetting(AssignmentEntity assignmentData)
        {
            var now = DateTime.UtcNow;

            var activityData = Db.Activities.Find(assignmentData.assignmentId);
            if (activityData != null)
            {
                activityData.Activity_Meta_Information = assignmentData.assignmentMetaData;

                if (!String.IsNullOrEmpty(assignmentData.assignmentMetaData))
                {
                    AssignmentMetaData assignmentSettings = JsonConvert.DeserializeObject<AssignmentMetaData>(assignmentData.assignmentMetaData);
                    var moduleInfo = (from activity in Db.Module_Activities_Mapping
                                      where activity.Activity_ID == assignmentData.assignmentId
                                      select new ActivityIdentifierInfo
                                      {
                                          activityMetaInfo = activity.Activities.Activity_Meta_Information,
                                          activityId = activity.Activity_ID,
                                          activityName = activity.Activities.Activity_Name,
                                          skillId = activity.Modules.Skill_ID,
                                          moduleId = activity.Module_ID,
                                          moduleType = activity.Modules.Module_Type,
                                          moduleAuthor = activity.Modules.Module_Author,
                                          moduleName = activity.Modules.Module_Name,
                                          skillName = activity.Modules.Skills.Skill_Name
                                      }).FirstOrDefault();
                    if (moduleInfo != null)
                    {
                        assignmentSettings.evaluators.Remove(moduleInfo.moduleAuthor);
                    }
                    if (assignmentSettings.passPercentage == 0)
                    {
                        assignmentSettings.isPassNeeded = false; 
                    }
                    activityData.Activity_Meta_Information = JsonConvert.SerializeObject(assignmentSettings);
                    Db.SaveChanges();
                    activityData.Estimated_Duration = assignmentSettings.approxTimeToComplete * 60;
                    DBModuleEntityHelper.updateAssignmentResults(Db, assignmentData.assignmentId);
                    DBModuleEntityHelper.updateModuleAssessmentScore(dbPointer, activityData.Module_Activities_Mapping.First().Module_ID);
                    if (assignmentSettings.isPassNeeded && assignmentSettings.isPassCriteriaEditable)
                    {
                        var assignmentUsers = (from participants in Db.Assignment_Participants
                                               where participants.Assignment_Id == assignmentData.assignmentId
                                               select participants.Participant_User_Id).ToList();

                        if (assignmentUsers.Any())
                        {
                       
                            foreach (var user in assignmentUsers)
                            {
                                string queryForReattempt = "select Total_Score, Avg_Score from [Assignment_Scores_View] " +
                                "where Activity_Id = @assignmentId and User_Id = @userId";
                                DynamicParameters queryParameters = new DynamicParameters();
                                queryParameters.Add("@assignmentId", assignmentData.assignmentId);
                                queryParameters.Add("@userId", user);

                                var value = Db.Database.Connection.Query(queryForReattempt, queryParameters).FirstOrDefault();

                                if (value != null)
                                {
                                    int obtainedPercentage = Convert.ToInt16((Convert.ToDouble(value.Avg_Score) / Convert.ToDouble(value.Total_Score)) * 100);

                                    if (obtainedPercentage < assignmentSettings.passPercentage)
                                    {
                                        removeRewards(assignmentData.assignmentId, activityData.Module_Activities_Mapping.First().Module_ID, user);
                                        await DBModuleEntityHelper.recomputeSelfPacedModuleProgressWithCompletionForUser(this.dbPointer, activityData.Module_Activities_Mapping.First().Module_ID, user, ModuleTypes.SELFPACED, assignmentData.assignmentId);
                                        var learnerToDelete = (from learner in Db.Learner_Activity_Completion
                                                               where learner.Activity_Id == assignmentData.assignmentId
                                                               && learner.User_Id == user
                                                               select learner).Single();
                                        Db.Learner_Activity_Completion.Remove(learnerToDelete);
                                    }
                                    else
                                    {
                                        bool isCompleted = (from learner in Db.Learner_Activity_Completion
                                                            where learner.Activity_Id == assignmentData.assignmentId
                                                            && learner.User_Id == user
                                                            select learner.Is_Complete).FirstOrDefault();
                                        if (!isCompleted)
                                        {
                                            var learnerUser = new MinimalisticUser
                                            {
                                                UserId = user,
                                                dbPointer = dbPointer
                                            };
                                            if (moduleInfo != null)
                                            {
                                                await DBEntityHelper.markActivityAsComplete(moduleInfo.skillId, moduleInfo.moduleId,
                                                                                            assignmentData.assignmentId, learnerUser, Db, accessTokenString);
                                            }
                                        }
                                        
                                    }
                                }
                            };
                        }
                    }
                }

                Assignments assignment = Db.Assignments.Find(assignmentData.assignmentId);
                if (assignment != null)
                {
                    assignment.Response_Settings = assignmentData.responseSettings;
                    assignment.Grading_Settings = assignmentData.gradingSettings;
                    assignment.Updated_On = now;
                }
                else
                {
                    throw AppHelpers.getHttpException(HttpStatusCode.BadRequest,"",$"Assignment with id = {assignmentData.assignmentId} does not exist");
                }

                Db.SaveChanges();
                DBModuleEntityHelper.updateSelfPacedModuleEstimatedDuration(dbPointer, activityData.Module_Activities_Mapping.Select(a => a.Module_ID).FirstOrDefault());
            }
            return true;
        }


        [HttpGet, Route("api/assignment/getAttachmentPages/{attachmentId}")]
        public List<ConvertedPageInfo> getAttachmentPages(int attachmentId)
        {
            var attachmentPagesInfo = (from page in Db.File_Attachment_Pages
                                       where page.Attachment_Id == attachmentId
                                       select new
                                       {
                                           page.Page_Sequence,
                                           page.Page_Size,
                                           page.Page_Url
                                       }).ToList();

            attachmentPagesInfo = attachmentPagesInfo.OrderBy(attachmentPage => attachmentPage.Page_Sequence).ToList();

            List<ConvertedPageInfo> attachmentPages = new List<ConvertedPageInfo>();
            attachmentPagesInfo.ForEach(page => attachmentPages.Add(
                new ConvertedPageInfo
                {
                    pageSize = JsonConvert.DeserializeObject<PageSize>(page.Page_Size),
                    pageUrl = page.Page_Url
                }));

            foreach (var bpPage in attachmentPages)
            {
                bpPage.pageUrl = AppHelpers.getIoHelper().getSharedAccessUrl(bpPage.pageUrl);
            }
            return attachmentPages;
        }

        [HttpGet, Route("api/assignment/updateAttachmentState/{attachmentId}/{state}")]
        public bool updateAttachmentState(int attachmentId, bool state)
        {
            var attachmentRecord = Db.File_Attachments.FirstOrDefault(s => s.Attachment_Id == attachmentId);
            if (attachmentRecord == null)
            {
                throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, "", $"No activityRecord exists with Activity Id: {attachmentId}");
            }

            attachmentRecord.Is_Downloadable = state;
            attachmentRecord.Updated_On = DateTime.UtcNow;
            Db.SaveChanges();
            return true;
        }

        [HttpGet, Route("api/assignment/deleteFileAttachment/{attachmentId}")]
        public bool deleteBuzzPostAttachment(int attachmentId)
        {
            var attachment =
                Db.File_Attachments.FirstOrDefault(attach => attach.Attachment_Id == attachmentId);

            if (attachment != null)
            {
                AppHelpers.getIoHelper().moveFilestoDeletedStorage(attachment.Orginal_File_Url, true);
                var attachmentPages = attachment.File_Attachment_Pages.ToList();
                attachmentPages.ForEach(page => AppHelpers.getIoHelper().moveFilestoDeletedStorage(page.Page_Url, true));

                Db.File_Attachment_Pages.RemoveRange(attachmentPages);
                Db.File_Attachments.Remove(attachment);
                Db.SaveChanges();
            }

            return true;
        }

        public AssignmentEntity generateNewAssignment(int assignmentId)
        {
            var activityData = Db.Activities.Find(assignmentId);
            if (activityData == null) return null;
            var assignment = Db.Assignments.Create();
            assignment.Created_By = userId;
            assignment.Assignment_Due_Date = DateTime.UtcNow;
            assignment.Updated_On = DateTime.UtcNow;
            assignment.Assignment_Id = activityData.Activity_ID;
            Db.Assignments.Add(assignment);
            Db.SaveChanges();
            var questionCollection = Db.Question_Collection.Create();
            questionCollection.Question_Context_Id = assignment.Assignment_Id;
            questionCollection.Question_Context_Type = (int)QuestionCollectionContextTypes.ASSIGNMENT;
            questionCollection.Question_Definition = "";
            questionCollection.Updated_On = DateTime.UtcNow;
            Db.Question_Collection.Add(questionCollection);
            Db.SaveChanges();

            var assignmentQuestion = new AssignmentQuestion
            {
                questionContextID = questionCollection.Question_Context_Id,
                questionContextType = questionCollection.Question_Context_Type,
                questionId = questionCollection.Question_Id,
                questionObject = questionCollection.Question_Definition
            };

            var questionCollectionList = new List<AssignmentQuestion>();
            questionCollectionList.Add(assignmentQuestion);
            AssignmentEntity assignmentDetail = new AssignmentEntity
            {
                assignmentId = assignment.Assignment_Id,
                assignmentQuestions = questionCollectionList,
                assignmentStatus = assignment.Assignment_Status,
                gradingSettings = assignment.Grading_Settings
            };

            return assignmentDetail;
        }

        [HttpPost, Route("api/assignment/saveParticipantAssignmentResponse")]
        public async Task<bool> saveParticipantAssignmentResponse(LearnerAssignmentEntity assignmentItemRequest)
        { 
            var now = DateTime.UtcNow;
            var particpantAssignmentRecord = Db.Assignment_Participants.FirstOrDefault(p =>
                p.Assignment_Id == assignmentItemRequest.assignmentId &&
                p.Participant_User_Id == userId);
            bool isSpecificPeople = true;

            var assignmentMetaStr = await GetActivityMetaStr(assignmentItemRequest.assignmentId);

            var moduleAuthor = await GetModuleAuthor(assignmentItemRequest.assignmentId);

            bool isGradedAssessment = await DBEntityHelper.isGradedAssessment(Db, assignmentItemRequest.assignmentId);
            var evaluators = new HashSet<int>();
            if (!string.IsNullOrEmpty(assignmentMetaStr))
            {
                AssignmentMetaData meta = JsonConvert.DeserializeObject<AssignmentMetaData>(assignmentMetaStr);
                if (meta.evaluators.Any() || meta.evaluatorType > 0)
                {
                    if (meta.evaluatorType > 0)
                    {
                        isSpecificPeople = false;                        
                        evaluators = (from manager in Db.User_Managers
                                        where manager.Manager_Type_Id == meta.evaluatorType && manager.User_Id == userId && manager.Manager_Id != moduleAuthor
                                        select manager.Manager_Id).ToHashSet();
                    }
                    else
                    {
                        evaluators = meta.evaluators.ToHashSet();
                    }
                }
                evaluators.Add(moduleAuthor); 
            }
            if (particpantAssignmentRecord != null)
            {
                particpantAssignmentRecord.Participant_Status = assignmentItemRequest.assignmentStatus;
                particpantAssignmentRecord.Submitted_On = now; // Setting this value again here, since it cannot be NULL
                particpantAssignmentRecord.Timespent = particpantAssignmentRecord.Timespent +
                                                       assignmentItemRequest.timeSpent;
                particpantAssignmentRecord.Updated_On = now;

                if (isGradedAssessment)
                {
                    List<AssignmentParticipantMetaData> metaData = evaluators.Select(e => new AssignmentParticipantMetaData
                    {
                        isEvaluated = false,
                        evaluatorId = e
                    }).ToList();
                    var parameters = new
                    {
                        assignmentId = assignmentItemRequest.assignmentId,
                        participantUserId = userId,
                        evaluatorId = JsonConvert.SerializeObject(evaluators.ToList()),
                        updatedOn = now
                    };
                    try
                    {

                        _sqlFileHelper.ExecuteQuery(_sqlFileHelper.GetSqlFile()(SQLFileConstants.AddAssignmentMetaForParticipants), queries =>
                        {
                            return _dapperHelper.Execute(queries, parameters, Db.DbPointer);
                        });
                    }catch(Exception ex) {
                        LogHelper.logError($"Error during Adding assignment meta for user {JsonConvert.SerializeObject(parameters)} ",ex);

                    }
                    
                    particpantAssignmentRecord.Participant_Metadata = null;
                }

                var questionIds = assignmentItemRequest.assignmentQuestions.Select(q => q.questionId).ToList();
                var questionResponseCollection = (from questionResponse in Db.Question_User_Responses
                                                  where questionIds.Contains(questionResponse.Question_Id) &&
                                                        questionResponse.Question_Collection.Question_Context_Type ==
                                                        (int)QuestionCollectionContextTypes.ASSIGNMENT &&
                                                        questionResponse.Question_Collection.Question_Context_Id == assignmentItemRequest.assignmentId
                                                  select questionResponse).ToList();

                var userResponseCollection = questionResponseCollection.Where(a => a.User_Id == userId).ToList();
                var submittedCount = (from participant in Db.Assignment_Participants
                                      where participant.Participant_Status == (int)ParticipantAssignmentQuestionStatus.SUBMITTED &&
                                        participant.Assignment_Id == assignmentItemRequest.assignmentId
                                      select participant).ToList();

                if (submittedCount.Count == 0)
                {
                    DBEntityHelper.pubishAssessments(Db, new List<int> { assignmentItemRequest.assignmentId });
                }

                foreach (var questionResponse in assignmentItemRequest.assignmentQuestions)
                {
                    var existingResponse =
                        userResponseCollection.FirstOrDefault(r => r.Question_Id == questionResponse.questionId);
                    if (existingResponse != null)
                    {
                        checkIfValidText(questionResponse.responseObject);

                        existingResponse.User_Response = questionResponse.responseObject;
                        existingResponse.Updated_On = now;
                        existingResponse.User_Response_MetaData = "";
                    }
                }

                var currUser = DBEntityHelper.getLoggedInUser(userId, Db);
                // trigerring activity completion on assignment submission
                if (assignmentItemRequest.assignmentStatus == (int)ParticipantAssignmentQuestionStatus.SUBMITTED)
                {
                    var moduleMapping = (from activity in Db.Module_Activities_Mapping
                                         join program in Db.Programs
                                            on activity.Modules.Skills.Program_Id equals program.Program_Id
                                         where activity.Activity_ID == assignmentItemRequest.assignmentId
                                         select new ActivityIdentifierInfo
                                         {
                                             activityMetaInfo = activity.Activities.Activity_Meta_Information,
                                             activityId = activity.Activity_ID,
                                             activityName = activity.Activities.Activity_Name,
                                             skillId = activity.Modules.Skill_ID,
                                             moduleId = activity.Module_ID,
                                             moduleType = activity.Modules.Module_Type,
                                             moduleAuthor = activity.Modules.Module_Author,
                                             moduleName = activity.Modules.Module_Name,
                                             imageUrl = !String.IsNullOrEmpty(activity.Modules.Module_Image_URL) ?
                                                 activity.Modules.Module_Image_URL : activity.Modules.Skills.Skill_Image_URL,
                                             programId = activity.Modules.Skills.Program_Id,
                                             programName = program.Program_Name,
                                             skillName = activity.Modules.Skills.Skill_Name,
                                             moduleMetadata = activity.Modules.Module_Metadata,
                                             versionNumber = activity.Modules.Version_Number ?? 1
                                         }).FirstOrDefault();

                    TaskWithContext.Run(async() =>
                    {
                        await DBEntityHelper.sendAssignmentSubmissionRecvdNotificationToTrainer(currUser, moduleMapping, dbPointer, accessTokenString);
                        DBEntityHelper.sendSubmissionRecvdNotificationEmailToEvaluators(currUser, moduleMapping, evaluators.ToList(),isSpecificPeople, dbPointer);
                    });

                }
                Db.SaveChanges();
            }

            return true;
        }


        [HttpGet, Route("api/assignment/getAssignmentDetails/{assignmentId}")]
        public async Task<AssignmentEntity> getAssignmentDetails(int assignmentId)
        {

            var assignmentData = Db.Assignments.Find(assignmentId);
            if (assignmentData == null)
            {
                return generateNewAssignment(assignmentId);
            }

            var assignmentMetaData = await GetActivityMetaStr(assignmentId);
            var assignmentAttachments = (from attachment in Db.File_Attachments
                                         where attachment.Attachment_Context_Id == assignmentId &&
                                         attachment.Attachment_Context_Type == (int)ContextTypes.ASSIGNMENT_ATTACHMENT
                                         select new FileAttachment
                                         {
                                             attachmentContextId = attachment.Attachment_Context_Id,
                                             attachmentContextType = attachment.Attachment_Context_Type,
                                             attachmentId = attachment.Attachment_Id,
                                             fileExtension = attachment.File_Extn,
                                             attachmentMetaData = attachment.Attachment_MetaData,
                                             isDownloadable = attachment.Is_Downloadable,
                                             fileUrl = attachment.Orginal_File_Url
                                         }).ToList();
            List<int> evaluators = await DBEntityHelper.GetAssignmentEvaluatorsAsync(assignmentId, Db); 
            AssignmentEntity assignmentDetails = new AssignmentEntity()
            {
                assignmentId = assignmentId,
                assignmentStatus = assignmentData.Assignment_Status,
                assignmentMetaData = assignmentMetaData,
                responseSettings = assignmentData.Response_Settings,
                gradingSettings = assignmentData.Grading_Settings,
                assignmentAttachments = assignmentAttachments,
                evaluators = evaluators
            };
            if (!String.IsNullOrEmpty(assignmentMetaData))
            {
                AssignmentMetaData meta = JsonConvert.DeserializeObject<AssignmentMetaData>(assignmentMetaData);
                if (meta.evaluators.Any())
                {
                    assignmentDetails.assignmentEvaluatorDetails = (from user in Db.Users
                                                                    join userId in meta.evaluators on user.User_Id equals userId
                                                                    select new UserDetails
                                                                    {
                                                                        email = user.Email,
                                                                        createdOn = user.Created_On,
                                                                        userFirstName = user.First_Name,
                                                                        userLastName = user.Last_Name,
                                                                        userName = user.User_Name,
                                                                        userId = user.User_Id,
                                                                        profilePic = user.Profile_Pic,
                                                                        status = user.User_Status,
                                                                        userContexts = user.User_Contexts
                                                                    }).ToList();
                    assignmentDetails.assignmentEvaluatorDetails.ForEach(evaluator => evaluator.profilePic = AppHelpers.getIoHelper().getAbsoluteUrl(evaluator.profilePic, false));
                }
            }
            var assignmentQuestionsWithAttachments = (from questionItem in Db.Question_Collection
                                                      join attachment in Db.File_Attachments on new
                                                      {
                                                          questionId = questionItem.Question_Id,
                                                          contextType = (int)ContextTypes.ASSIGNMENT_QUESTION
                                                      } equals new
                                                      {
                                                          questionId = attachment.Attachment_Context_Id,
                                                          contextType = (int)ContextTypes.ASSIGNMENT_QUESTION
                                                      }
                                                          into attachments
                                                      from attachmentsInfo in attachments.DefaultIfEmpty()
                                                      where questionItem.Question_Context_Id == assignmentId &&
                                                            questionItem.Question_Context_Type == (int)QuestionCollectionContextTypes.ASSIGNMENT
                                                      select new
                                                      {
                                                          questionContextID = questionItem.Question_Context_Id,
                                                          questionObject = questionItem.Question_Definition,
                                                          questionContextType = questionItem.Question_Context_Type,
                                                          questionId = questionItem.Question_Id,
                                                          attachmentsInfo = attachmentsInfo
                                                      }).ToList();

            // Ordering  assignmentQuestionsWithAttachments by questionId, in the order of creation of questions
            var assignmentQuestionDetail = assignmentQuestionsWithAttachments.OrderBy(s => s.questionId).GroupBy(s => s.questionId);

            assignmentDetails.isPersonalized = false;
            // not consumed on client sides
            // The containing Module is the batch for which I have launched this Assignment as TEacher
            assignmentDetails.launchedBatches = (from moduleActivtyMapping in Db.Module_Activities_Mapping
                                                 where moduleActivtyMapping.Activity_ID == assignmentId
                                                 select new BatchWithCreatedOn
                                                 {
                                                     batchId = moduleActivtyMapping.Modules.Module_ID,
                                                     batchName = moduleActivtyMapping.Modules.Module_Name,
                                                     createdOn = moduleActivtyMapping.Modules.Updated_On
                                                 }).DistinctBy(b => b.batchId).ToList();

            foreach (var batchItem in assignmentDetails.launchedBatches)
            {
                batchItem.createdOn = AppHelpers.getDateInUTCFormatForClient(batchItem.createdOn) ??
                                      batchItem.createdOn;
            }

            foreach (var assignmentQuestion in assignmentQuestionDetail)
            {
                var questionItem = new AssignmentQuestion()
                {
                    questionId = assignmentQuestion.Key
                };

                var question = assignmentQuestion.FirstOrDefault(a => a.questionId == questionItem.questionId);

                questionItem.questionContextID = question.questionId;
                questionItem.questionObject = question.questionObject;
                questionItem.questionContextType = question.questionContextType;
                if (question.attachmentsInfo != null)
                {
                    questionItem.questionAttachments = assignmentQuestion.Where(
                        k => k.attachmentsInfo.Attachment_Context_Type == (int)ContextTypes.ASSIGNMENT_QUESTION)
                        .Select(s => new FileAttachment()
                        {
                            attachmentContextType = s.attachmentsInfo.Attachment_Context_Type,
                            attachmentId = s.attachmentsInfo.Attachment_Id,
                            fileExtension = s.attachmentsInfo.File_Extn,
                            attachmentMetaData = s.attachmentsInfo.Attachment_MetaData,
                            isDownloadable = s.attachmentsInfo.Is_Downloadable,
                            fileUrl = s.attachmentsInfo.Orginal_File_Url,
                            attachmentContextId = s.attachmentsInfo.Attachment_Context_Id
                        }).ToList();
                    questionItem.responseAttachments = assignmentQuestion.Where(
                        k =>
                            k.attachmentsInfo.Attachment_Context_Type == (int)ContextTypes.ASSIGNMENT_QUESTION_RESPONSE)
                        .Select(s => new FileAttachment()
                        {
                            attachmentContextType = s.attachmentsInfo.Attachment_Context_Type,
                            attachmentId = s.attachmentsInfo.Attachment_Id,
                            fileExtension = s.attachmentsInfo.File_Extn,
                            attachmentMetaData = s.attachmentsInfo.Attachment_MetaData,
                            isDownloadable = s.attachmentsInfo.Is_Downloadable,
                            fileUrl = s.attachmentsInfo.Orginal_File_Url,
                            attachmentContextId = s.attachmentsInfo.Attachment_Context_Id
                        }).ToList();
                }
                assignmentDetails.assignmentQuestions.Add(questionItem);
            }
            return assignmentDetails;
        }

        [HttpGet, Route("api/assignment/sendAttachmentMail")]
        public bool sendDownloadableLinkEmailForAllResponseAttachments()
        {
            using (var sqlConnection = new SqlConnection(Db.Database.Connection.ConnectionString))
            {
                int assignmentId = int.TryParse(Request.GetQueryString("assignmentId"), out assignmentId) ? assignmentId : 0;

                var assignmentName = sqlConnection.Query<string>("SELECT top 1 Activity_Name from Activities Where Activity_Id = @activityId", new { activityId = assignmentId }).FirstOrDefault();
                
                if (!String.IsNullOrEmpty(assignmentName))
                {
                    assignmentName = Regex.Replace(assignmentName, @"\s+", "_");
                }

                var serviceBusQueuePayload = new FileZipDownloadRequest
                {
                    dbPointer = dbPointer,
                    adminUserId = userId,
                    downloadEntityId = assignmentId,
                    downloadEntityType = (int)ZipDownloadTypes.ASSIGNMENT,
                    downloadEntityName = assignmentName
                };
                DBEntityHelper.generatePayloadAndAddServiceQueue(serviceBusQueuePayload, "attachmentsdownloadqueue");
                return true;
            }
        }

        [HttpGet, Route("api/assignment/getAssignmentAnalytics/{assignmentId}/{batchId}")]
        public object getAssignmentAnalytics(int assignmentId, int batchId)
        {

            // Get all the Assignment Participants' Submission status
            var allAssignmentParticipants = (from participant in Db.Assignment_Participants
                                             where participant.Assignment_Id == assignmentId
                                             select participant).ToList();
            var inProgressParticipantIds = allAssignmentParticipants
                .Where(
                    participant =>
                        participant.Participant_Status == (int)ParticipantAssignmentQuestionStatus.INPROGRESS)
                .Select(participant => participant.Participant_User_Id)
                .ToList();
            var submittedParticipantIds = allAssignmentParticipants
                .Where(
                    participant => participant.Participant_Status == (int)ParticipantAssignmentQuestionStatus.SUBMITTED)
                .Select(participant => participant.Participant_User_Id)
                .ToList();
            var particpantResponse = new ParticipantResponseEntity()
            {
                inProgressResponseIds = inProgressParticipantIds,
                submittedResponseIds = submittedParticipantIds
            };


            var currentUser = DBEntityHelper.getLoggedInUser(userId, Db);
            var isRestrictedAdmin = currentUser.doesUserhasAdminRights() && DBModuleEntityHelper.hasRestrictedAdmin(userId, Db);
            var users = isRestrictedAdmin ? Db.getAdminRestrictedUsers(userId) : Db.Users.AsQueryable();

            List<AssignmentGradedUser> allStudentsInBatch = new List<AssignmentGradedUser>();
            // Get all learners mapped to Module (for whom assignment has been launched)
            var audienceList = (from moduleAudience in Db.Module_Audiences
                                join user in users on moduleAudience.User_Id equals user.User_Id
                                where moduleAudience.Module_ID == batchId
                                select new
                                {
                                    Users = moduleAudience.Users,
                                    audienceMeta = moduleAudience.Audience_Metadata,
                                    moduleType = moduleAudience.Modules.Module_Type,
                                    RoleName = moduleAudience.Modules.Skills.Skill_Users_Mapping
                                        .FirstOrDefault(sk => sk.User_Id == moduleAudience.Users.User_Id &&
                                                              sk.User_Context_Id == (int)UserContexts.LEARNER)
                                        .Skill_User_Role_Name,
                                }).ToList();

            if (audienceList.Count > 0)
            {

                var moduleType = audienceList.FirstOrDefault().moduleType;
                if (moduleType == (int)ModuleTypes.CLASSROOM)
                {
                    audienceList.ForEach(moduleAudience =>
                    {
                        var audienceMeta = JsonConvert.DeserializeObject<AudienceMetaInfo>(moduleAudience.audienceMeta);
                        if (audienceMeta.participantMode == (int)AudienceEnrollmentMode.CONFIRMED)
                        {
                            allStudentsInBatch.Add(new AssignmentGradedUser
                            {
                                UserId = moduleAudience.Users.User_Id,
                                UserName = moduleAudience.Users.User_Name,
                                FirstName = moduleAudience.Users.First_Name,
                                LastName = moduleAudience.Users.Last_Name,
                                Email = moduleAudience.Users.Email,
                                RoleName = moduleAudience.RoleName,
                                ProfilePic = moduleAudience.Users.Profile_Pic,
                                userProfileLinks = moduleAudience.Users.User_Profile_Links,
                                userMetaDataItems = moduleAudience.Users.User_Meta_Data.ToList()
                            });
                        }
                    });
                }
                else
                {
                    audienceList.ForEach(moduleAudience =>
                    {
                        allStudentsInBatch.Add(new AssignmentGradedUser
                        {
                            UserId = moduleAudience.Users.User_Id,
                            UserName = moduleAudience.Users.User_Name,
                            FirstName = moduleAudience.Users.First_Name,
                            LastName = moduleAudience.Users.Last_Name,
                            Email = moduleAudience.Users.Email,
                            RoleName = moduleAudience.RoleName,
                            ProfilePic = moduleAudience.Users.Profile_Pic,
                            userProfileLinks = moduleAudience.Users.User_Profile_Links,
                            userMetaDataItems = moduleAudience.Users.User_Meta_Data.ToList()
                        });
                    });
                }
            }


            // Filter the userIds - inprogress and submitted status - by batch
            var batchStudentIds = allStudentsInBatch.Select(u => u.UserId).ToList();
            particpantResponse.inProgressResponseIds =
                particpantResponse.inProgressResponseIds.Where(id => batchStudentIds.Contains(id)).ToList();
            particpantResponse.submittedResponseIds =
                particpantResponse.submittedResponseIds.Where(id => batchStudentIds.Contains(id)).ToList();
            var ioHelper = AppHelpers.getIoHelper();
            allStudentsInBatch.ForEach(s =>
            {
                s.ProfilePic = ioHelper.getAbsoluteUrl(s.ProfilePic, false);
            });

            // Augment allStudentsInBatch with the individual participant grading status
            var responses = (from participantResponse in Db.Question_User_Responses
                             join assignmentParticipant in Db.Assignment_Participants
                                 on participantResponse.Question_Collection.Question_Context_Id equals
                                 assignmentParticipant.Assignment_Id
                             where assignmentParticipant.Assignment_Id == assignmentId &&
                                   batchStudentIds.Contains(assignmentParticipant.Participant_User_Id) &&
                                   assignmentParticipant.Participant_Status == (int)ParticipantAssignmentQuestionStatus.SUBMITTED &&
                                   participantResponse.Question_Collection.Question_Context_Type ==
                                   (int)QuestionCollectionContextTypes.ASSIGNMENT
                             select participantResponse).ToList();
            foreach (var student in allStudentsInBatch)
            {
                var response = responses.Where(r => r.User_Id == student.UserId).Distinct().ToList();
                if (response.Count > 0)
                {
                    student.isGradeCommentReceived = (response.FirstOrDefault().User_Response_MetaData.Length > 0);
                    student.assignmentGrade = response.Select(s => new QuestionGradeResponse
                    {
                        questionId = s.Question_Id,
                        gradeInfo = s.User_Response_MetaData
                    }).ToList();
                }

            }

            List<Dictionary<string, string>> usersList = DBEntityHelper.packageAsUserList(dbPointer, allStudentsInBatch, Db);


            return new { users = usersList, particpantResponse };
        }

        [HttpGet, Route("api/assignment/getAssignmentSubmissionsCount")]
        public List<AssignmentParticipantCounts> getAssignmentSubmissionsCount()
        {
            int assignmentId = int.TryParse(Request.GetQueryString("assignmentId"), out assignmentId) ? assignmentId : 0;
            if (assignmentId == 0)
            {
                throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, "", "Invalid assignment Id");
            }
            string sqlQuery = @"GetAssignmentSubmissionsCount";

            List<AssignmentParticipantCounts> assignmentParticipantCounts = new List<AssignmentParticipantCounts>() { };
            using (var sqlConnection = new SqlConnection(Db.Database.Connection.ConnectionString))
            {
                DynamicParameters queryParameters = new DynamicParameters();
                queryParameters.Add("@assignmentId", assignmentId);
                queryParameters.Add("@adminUserId", userId);

                assignmentParticipantCounts = sqlConnection.Query<AssignmentParticipantCounts>(sqlQuery, queryParameters, commandTimeout: 600, commandType: CommandType.StoredProcedure).ToList();
            }

            return assignmentParticipantCounts;
        }

        [HttpGet, Route("api/assignment/getAssignmentParticipants")]
        public object getAssignmentParticipants()
        {
            CommonResultSetParameters parameters = getCommonResultSetParameters();
            int offset = parameters.offset;
            int limit = parameters.limit;
            int assignmentId = int.TryParse(Request.GetQueryString("assignmentId"), out assignmentId) ? assignmentId : 0;
            if (assignmentId == 0)
            {
                throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, "", "Invalid assignment Id");
            }
            int batchId = int.TryParse(Request.GetQueryString("batchId"), out batchId) ? batchId : 0;
            string participantStatus = Request.GetQueryString("participantStatus", "");
            int participantStatusToQuery = 0;
            string query = "";
            List<int> allParticipantIds = new List<int>() { };

            switch (participantStatus.Trim().ToLower())
            {
                case "in_progress":
                    participantStatusToQuery = (int)ParticipantAssignmentQuestionStatus.INPROGRESS;
                    break;
                case "not_started":
                    participantStatusToQuery = (int)ParticipantAssignmentQuestionStatus.NOTSTARTED;
                    break;
                case "submitted_and_graded":
                    participantStatusToQuery = (int)ParticipantAssignmentQuestionStatus.SUBMITTED_AND_GRADED;
                    break;
                case "submitted_and_not_graded":
                    participantStatusToQuery = (int)ParticipantAssignmentQuestionStatus.SUBMITTED_AND_NOT_GRADED;
                    break;
                case "submitted_and_not_viewed":
                    participantStatusToQuery = (int)ParticipantAssignmentQuestionStatus.SUBMITTED_AND_NOT_VIEWED;
                    break;
                case "submitted_and_viewed":
                    participantStatusToQuery = (int)ParticipantAssignmentQuestionStatus.SUBMITTED_AND_VIEWED;
                    break;


            }

            if (limit > 0)
            {
                //Fetching the assigment participants along with their status considering the offset and limit.
                query = "GetAssignmentParticipantIdsForStatus";
                DynamicParameters queryParameters = new DynamicParameters();
                queryParameters.Add("@assignmentId", assignmentId);
                queryParameters.Add("@participantStatus", participantStatusToQuery);
                queryParameters.Add("@offset", offset);
                queryParameters.Add("@fetchCount", limit);
                queryParameters.Add("@adminUserId", userId);
                using (var sqlConnection = new SqlConnection(Db.Database.Connection.ConnectionString))
                {
                    allParticipantIds = sqlConnection.Query<int>(query, queryParameters, commandTimeout: 600, commandType: CommandType.StoredProcedure).ToList();
                }
            }




            List<AssignmentGradedUser> allStudentsInBatch = new List<AssignmentGradedUser>();

            // Get all learners mapped to Module (for whom assignment has been launched)
            var audienceListQuery = (from moduleAudience in Db.Module_Audiences
                                     where moduleAudience.Module_ID == batchId
                                     && allParticipantIds.Contains(moduleAudience.User_Id)
                                     select new
                                     {
                                         Users = moduleAudience.Users,
                                         audienceMeta = moduleAudience.Audience_Metadata,
                                         moduleType = moduleAudience.Modules.Module_Type,
                                         //RoleName = moduleAudience.Modules.Skills.Skill_Users_Mapping
                                         //	.FirstOrDefault(sk => sk.User_Id == moduleAudience.Users.User_Id &&
                                         //						  sk.User_Context_Id == (int)UserContexts.LEARNER)
                                         //	.Skill_User_Role_Name,
                                     }).ToList();


            if (audienceListQuery.Count() > 0)
            {
                var moduleType = audienceListQuery.FirstOrDefault().moduleType;
                if (moduleType == (int)ModuleTypes.CLASSROOM)
                {
                    audienceListQuery.ForEach(moduleAudience =>
                    {
                        var audienceMeta = JsonConvert.DeserializeObject<AudienceMetaInfo>(moduleAudience.audienceMeta);
                        if (audienceMeta.participantMode == (int)AudienceEnrollmentMode.CONFIRMED)
                        {
                            allStudentsInBatch.Add(new AssignmentGradedUser
                            {
                                UserId = moduleAudience.Users.User_Id,
                                UserName = moduleAudience.Users.User_Name,
                                FirstName = moduleAudience.Users.First_Name,
                                LastName = moduleAudience.Users.Last_Name,
                                userStatus = moduleAudience.Users.User_Status,
                                Email = moduleAudience.Users.Email,
                                //RoleName = moduleAudience.RoleName,
                                ProfilePic = moduleAudience.Users.Profile_Pic,
                                userProfileLinks = moduleAudience.Users.User_Profile_Links,
                                userMetaDataItems = moduleAudience.Users.User_Meta_Data.ToList()
                            });
                        }
                    });
                }
                else
                {
                    audienceListQuery.ForEach(moduleAudience =>
                    {
                        allStudentsInBatch.Add(new AssignmentGradedUser
                        {
                            UserId = moduleAudience.Users.User_Id,
                            UserName = moduleAudience.Users.User_Name,
                            FirstName = moduleAudience.Users.First_Name,
                            LastName = moduleAudience.Users.Last_Name,
                            Email = moduleAudience.Users.Email,
                            userStatus = moduleAudience.Users.User_Status,
                            //RoleName = moduleAudience.RoleName,
                            ProfilePic = moduleAudience.Users.Profile_Pic,
                            userProfileLinks = moduleAudience.Users.User_Profile_Links,
                            userMetaDataItems = moduleAudience.Users.User_Meta_Data.ToList()
                        });
                    });
                }
            }

            var ioHelper = AppHelpers.getIoHelper();
            allStudentsInBatch.ForEach(s =>
            {
                s.ProfilePic = ioHelper.getAbsoluteUrl(s.ProfilePic, false);
            });
            if (participantStatusToQuery == (int)ParticipantAssignmentQuestionStatus.SUBMITTED_AND_GRADED
                || participantStatusToQuery == (int)ParticipantAssignmentQuestionStatus.SUBMITTED_AND_NOT_GRADED
                || participantStatusToQuery == (int)ParticipantAssignmentQuestionStatus.SUBMITTED_AND_NOT_VIEWED
                || participantStatusToQuery == (int)ParticipantAssignmentQuestionStatus.SUBMITTED_AND_VIEWED)
            {

                // Augment allStudentsInBatch with the individual participant grading status
                var responses = (from participantResponse in Db.Question_User_Responses
                                 join assignmentParticipant in Db.Assignment_Participants
                                     on new { activityId = participantResponse.Question_Collection.Question_Context_Id, userId = participantResponse.User_Id } equals
                                     new { activityId = assignmentParticipant.Assignment_Id, userId = assignmentParticipant.Participant_User_Id }
                                 where assignmentParticipant.Assignment_Id == assignmentId &&
                                       allParticipantIds.Contains(assignmentParticipant.Participant_User_Id) &&
                                       (assignmentParticipant.Participant_Status == (int)ParticipantAssignmentQuestionStatus.SUBMITTED ||
                                       assignmentParticipant.Participant_Status == (int)ParticipantAssignmentQuestionStatus.SUBMITTED_AND_GRADED ||
                                       assignmentParticipant.Participant_Status == (int)ParticipantAssignmentQuestionStatus.SUBMITTED_AND_GRADED_BY_MANAGER) &&
                                       participantResponse.Question_Collection.Question_Context_Type ==
                                       (int)QuestionCollectionContextTypes.ASSIGNMENT
                                 select participantResponse).ToList();

                var assignmentMeta = (from activity in Db.Activities
                                      where activity.Activity_ID == assignmentId
                                      select activity.Activity_Meta_Information).FirstOrDefault();

                foreach (var student in allStudentsInBatch)
                {
                    var response = responses.Where(r => r.User_Id == student.UserId).Distinct().ToList();
                    var userManagerId = DBEntityHelper.getManagerId(assignmentId, assignmentMeta, student.UserId, Db);
                    if (response.Count > 0)
                    {
                        student.userManagerId = userManagerId;
                        student.isGradeCommentReceived = (response.FirstOrDefault().User_Response_MetaData.Length > 0);
                        student.assignmentGrade = response.Select(s => new QuestionGradeResponse
                        {
                            questionId = s.Question_Id,
                            gradeInfo = s.User_Response_MetaData
                        }).ToList();
                    }

                }
            }
            List<Dictionary<string, string>> usersList = DBEntityHelper.packageAsUserList(dbPointer, allStudentsInBatch, Db);
            return usersList;
        }

        [HttpGet, Route("api/assignment/getStudentAssignmentForGrading/{assignmentId}/{userToGradeUserId}")]
        public async Task<LearnerAssignmentEntity> getStudentAssignmentForGrading(int assignmentId, int userToGradeUserId)
        {
            var assignmentEntity = await getStudentAssignment(assignmentId, false, userToGradeUserId, false);
            assignmentEntity.moduleAuthor = await GetModuleAuthor(assignmentId);
            return assignmentEntity;
        }

        /// <summary>
        /// Temporary method, need to be removed after Disprz update
        /// </summary>
        /// <param name="assignmentId"></param>
        /// <param name="forceActivityTracking"></param>
        /// <param name="studentUserId"></param>
        /// <returns></returns>
        [HttpGet, Route("api/assignment/getStudentAssignment/{assignmentId}/{forceActivityTracking}/{studentUserId}")]
        public async Task<LearnerAssignmentEntity> getStudentAssignment(int assignmentId, bool forceActivityTracking,
            int studentUserId)
        {
            return await getStudentAssignment(assignmentId, forceActivityTracking, studentUserId, true);
        }

        [HttpGet, Route("api/assignment/getStudentAssignment/{assignmentId}/{forceActivityTracking}/{studentUserId}/{isLearner}")]
        public async Task<LearnerAssignmentEntity> getStudentAssignment(int assignmentId, bool forceActivityTracking, int studentUserId, bool isLearner)
        {
            try
            {
                var assignmentData = Db.Assignments.Find(assignmentId);
                if (assignmentData == null)
                {
                    return null;
                }

                var assignmentAttachments = (from attachment in Db.File_Attachments
                                             where attachment.Attachment_Context_Id == assignmentId &&
                                             attachment.Attachment_Context_Type == (int)ContextTypes.ASSIGNMENT_ATTACHMENT
                                             select new FileAttachment
                                             {
                                                 attachmentContextId = attachment.Attachment_Context_Id,
                                                 attachmentContextType = attachment.Attachment_Context_Type,
                                                 attachmentId = attachment.Attachment_Id,
                                                 fileExtension = attachment.File_Extn,
                                                 attachmentMetaData = attachment.Attachment_MetaData,
                                                 isDownloadable = attachment.Is_Downloadable,
                                                 fileUrl = attachment.Orginal_File_Url
                                             }).ToList();
                LearnerAssignmentEntity assignmentDetails = new LearnerAssignmentEntity()
                {
                    assignmentId = assignmentId,
                    gradingSettings = assignmentData.Grading_Settings,
                    responseSettings = assignmentData.Response_Settings,
                    assignmentAttachments = assignmentAttachments
                };

                var userSubmittedResponse =
                    Db.Assignment_Participants.FirstOrDefault(
                        p => p.Assignment_Id == assignmentId && p.Participant_User_Id == studentUserId);
                if (userSubmittedResponse != null)
                {
                    var assignmentQuestions = (from questionItem in Db.Question_Collection
                                               join responseItem in Db.Question_User_Responses
                                                   on questionItem.Question_Id equals responseItem.Question_Id
                                               join attachment in Db.File_Attachments
                                                   on questionItem.Question_Id equals attachment.Attachment_Context_Id into attachments
                                               from attachmentsInfo in attachments.DefaultIfEmpty()
                                               where questionItem.Question_Context_Id == assignmentId &&
                                                     responseItem.User_Id == studentUserId &&
                                                     questionItem.Question_Context_Type == (int)QuestionCollectionContextTypes.ASSIGNMENT
                                               select new
                                               {
                                                   questionContextID = questionItem.Question_Context_Id,
                                                   questionObject = questionItem.Question_Definition,
                                                   questionContextType = questionItem.Question_Context_Type,
                                                   questionId = questionItem.Question_Id,
                                                   responseObject = responseItem.User_Response,
                                                   attachmentsInfo,
                                                   gradeCommentValue = responseItem.User_Response_MetaData
                                               }).ToList();

                    // Ordering  assignmentQuestionsWithAttachments by questionId, in the order of creation of questions
                    var responseDetail = assignmentQuestions.OrderBy(s => s.questionId).GroupBy(s => s.questionId);
                    foreach (var assignmentQuestion in responseDetail)
                    {
                        var questionItem = new AssignmentQuestionResponse
                        {
                            questionId = assignmentQuestion.Key
                        };

                        var question = assignmentQuestion.FirstOrDefault(a => a.questionId == questionItem.questionId);
                        questionItem.questionContextID = question.questionId;
                        questionItem.questionObject = question.questionObject;
                        questionItem.questionContextType = question.questionContextType;
                        questionItem.responseObject = question.responseObject;
                        questionItem.questionContextType = question.questionContextType;
                        questionItem.gradeReceived = question.gradeCommentValue;
                        if (question.attachmentsInfo != null)
                        {
                            questionItem.questionAttachments = assignmentQuestion.Where(
                                q => q.attachmentsInfo.Attachment_Context_Type == (int)ContextTypes.ASSIGNMENT_QUESTION)
                                .Select(s => new FileAttachment()
                                {
                                    attachmentContextType = s.attachmentsInfo.Attachment_Context_Type,
                                    attachmentId = s.attachmentsInfo.Attachment_Id,
                                    fileExtension = s.attachmentsInfo.File_Extn,
                                    attachmentMetaData = s.attachmentsInfo.Attachment_MetaData,
                                    isDownloadable = s.attachmentsInfo.Is_Downloadable,
                                    fileUrl = s.attachmentsInfo.Orginal_File_Url,
                                    attachmentContextId = s.attachmentsInfo.Attachment_Context_Id
                                }).ToList();

                            questionItem.feedbackAttachments = assignmentQuestion.Where(
                                q => q.attachmentsInfo.Uploaded_For == studentUserId &&
                                     q.attachmentsInfo.Attachment_Context_Type ==
                                     (int)ContextTypes.ASSIGNMENT_RESPONSE_FEEDBACK
                                     && (
                                        isLearner
                                        || q.attachmentsInfo.Uploaded_By == userId
                                     )
                                )
                                .Select(s => new FileAttachment()
                                {
                                    attachmentContextType = s.attachmentsInfo.Attachment_Context_Type,
                                    attachmentId = s.attachmentsInfo.Attachment_Id,
                                    fileExtension = s.attachmentsInfo.File_Extn,
                                    attachmentMetaData = s.attachmentsInfo.Attachment_MetaData,
                                    isDownloadable = s.attachmentsInfo.Is_Downloadable,
                                    fileUrl = s.attachmentsInfo.Orginal_File_Url,
                                    attachmentContextId = s.attachmentsInfo.Attachment_Context_Id,
                                    uploadedBy = s.attachmentsInfo.Uploaded_By
                                }).ToList();

                            questionItem.responseAttachments = assignmentQuestion.Where(
                                q => q.attachmentsInfo.Uploaded_By == studentUserId &&
                                     q.attachmentsInfo.Attachment_Context_Type ==
                                     (int)ContextTypes.ASSIGNMENT_QUESTION_RESPONSE)
                                .Select(s => new FileAttachment()
                                {
                                    attachmentContextType = s.attachmentsInfo.Attachment_Context_Type,
                                    attachmentId = s.attachmentsInfo.Attachment_Id,
                                    fileExtension = s.attachmentsInfo.File_Extn,
                                    attachmentMetaData = s.attachmentsInfo.Attachment_MetaData,
                                    isDownloadable = s.attachmentsInfo.Is_Downloadable,
                                    fileUrl = s.attachmentsInfo.Orginal_File_Url,
                                    attachmentContextId = s.attachmentsInfo.Attachment_Context_Id
                                }).ToList();
                        }
                        assignmentDetails.assignmentQuestions.Add(questionItem);
                    }
                    assignmentDetails.assignmentStatus = userSubmittedResponse.Participant_Status;
                }
                else
                {
                    assignmentDetails.assignmentQuestions = (from questionItem in Db.Question_Collection
                                                             where questionItem.Question_Context_Id == assignmentId &&
                                                                   questionItem.Question_Context_Type == (int)QuestionCollectionContextTypes.ASSIGNMENT
                                                             select new AssignmentQuestionResponse()
                                                             {
                                                                 questionContextID = questionItem.Question_Context_Id,
                                                                 questionObject = questionItem.Question_Definition,
                                                                 questionId = questionItem.Question_Id,
                                                                 questionContextType = questionItem.Question_Context_Type
                                                             }).ToList();
                    // marking user inProgress when user opens assignment for first times
                    assignmentDetails.assignmentStatus = (int)ParticipantAssignmentQuestionStatus.INPROGRESS;

                    // Creating a new(empty) response for the first time the student opens the Assignment
                    var newAssignmentResponse = Db.Assignment_Participants.Create();
                    newAssignmentResponse.Assignment_Id = assignmentDetails.assignmentId;
                    newAssignmentResponse.Participant_Status = assignmentDetails.assignmentStatus;
                    newAssignmentResponse.Participant_User_Id = studentUserId;
                    newAssignmentResponse.Timespent = 0;
                    newAssignmentResponse.Submitted_On = DateTime.UtcNow; // Setting this, since it cannot accept NULL
                    newAssignmentResponse.Updated_On = DateTime.UtcNow;
                    Db.Assignment_Participants.Add(newAssignmentResponse);

                    // Get all attachments pertaining to this Assignment's questions
                    var questionIds = assignmentDetails.assignmentQuestions.Select(q => q.questionId).ToList();
                    var assignmentQuestionAttachments = (from attachment in Db.File_Attachments
                                                         where attachment.Attachment_Context_Type == (int)ContextTypes.ASSIGNMENT_QUESTION &&
                                                               questionIds.Contains(attachment.Attachment_Context_Id)
                                                         select new
                                                         {
                                                             questionId = attachment.Attachment_Context_Id,
                                                             attachment
                                                         }).ToList();

                    foreach (var assignmentQuestion in assignmentDetails.assignmentQuestions)
                    {
                        // Assign current assignmentQuestion's questionAttachments
                        assignmentQuestion.questionAttachments = assignmentQuestionAttachments.Where(
                            questionAttachment => questionAttachment.questionId == assignmentQuestion.questionId)
                            .Select(questionAttachment => new FileAttachment()
                            {
                                attachmentContextType = questionAttachment.attachment.Attachment_Context_Type,
                                attachmentId = questionAttachment.attachment.Attachment_Id,
                                fileExtension = questionAttachment.attachment.File_Extn,
                                attachmentMetaData = questionAttachment.attachment.Attachment_MetaData,
                                isDownloadable = questionAttachment.attachment.Is_Downloadable,
                                fileUrl = questionAttachment.attachment.Orginal_File_Url,
                                attachmentContextId = questionAttachment.attachment.Attachment_Context_Id
                            }).ToList();

                        var newResponse = Db.Question_User_Responses.Create();
                        newResponse.Question_Id = assignmentQuestion.questionId;
                        newResponse.User_Id = studentUserId;
                        newResponse.User_Response = "";
                        newResponse.User_Response_MetaData = "";
                        newResponse.Updated_On = DateTime.UtcNow;
                        Db.Question_User_Responses.Add(newResponse);
                    }

                    Db.SaveChanges();
                }

                if (forceActivityTracking || (isLearner && !this.isForOfflineUse()))
                {
                    assignmentDetails.analyticsId = await DBEntityHelper.recordActivityView(assignmentId, studentUserId, Db, dbPointer);
                }
                if (isLearner)
                {
                    var cumulativeTimeSpent = Db.Learner_Activity_Analytics
                        .Where(x => x.Activity_Id == assignmentId && x.User_Id == studentUserId)
                        .Select(x => x.Time_Spent)
                        .DefaultIfEmpty(0)
                    .Sum() ?? 0;

                    assignmentDetails.cumulativeTimeSpent = Math.Round((decimal)cumulativeTimeSpent, 2);
                }
                var assignment = Db.Activities.Find(assignmentId);

                if (assignment != null)
                {
                    assignmentDetails.assignmentMetaData = assignment.Activity_Meta_Information;
                }
                var reattemptAllowed = JsonConvert.DeserializeObject<AssignmentMetaData>(assignmentDetails.assignmentMetaData).reattemptsAllowed;
                if (reattemptAllowed != -1)
                {
                    var attempts = _sqlFileHelper.ExecuteQuery(_sqlFileHelper.GetSqlFile()(SQLFileConstants.GetAttemptNumber), queries =>
                    {
                        return _dapperHelper.QueryList<int>(queries, new { userId = studentUserId, assignmentId = assignmentId }, Db.DbPointer);
                    });
                   assignmentDetails.remainingAttempts = reattemptAllowed - attempts.Count();
                }
                else
                    assignmentDetails.remainingAttempts = 1;
                return assignmentDetails;
            }
            catch (Exception e)
            {
                throw e;
            }
        }

        [DoesUserHasTrainerContext]
        [HttpPost, Route("api/assignment/getAssignmentAnalytics")]
        public dynamic getAssignmentAnalytics(AssignmentUserAnalyticsRequest request)
        {
            string udfFilterJson = null;
            if (request.fieldId != null && request.fieldId.Length > 0)
            {
                udfFilterJson = DBEntityHelper.getUdfFilterJson(request.fieldId, request.fieldValue);
            }
            var activityIds = new List<int> { (int)request.assignmentId };
            if (DBEntityHelper.isMultiLanguageContentEnabled(Db))
            {
                activityIds.AddRange(DBEntityHelper.getSameGroupActivityIds(dbPointer, (int)request.assignmentId));
            }
            string sqlQuery = @"GetAssignmentAnalytics";
            var activityIdString = string.Join(",", activityIds);
            using (var sqlConnection = new SqlConnection(Db.Database.Connection.ConnectionString))
            {
                var isUserNameEncoded = DBEntityHelper.isUserNameEncoded(dbPointer);
                List<OrganizationMetaField> orgmeta = DBEntityHelper.getOrganizationalMetaFields(Db, false);
                DynamicParameters queryParameters = new DynamicParameters();
                queryParameters.Add("@assignmentIds", activityIdString);
                queryParameters.Add("@isPaginated", request.rowCount != 0);
                queryParameters.Add("@offset", request.offset);
                queryParameters.Add("@rowCount", request.rowCount);
                queryParameters.Add("@adminUserId", userId);
                queryParameters.Add("@udfFilterJson", udfFilterJson);
                queryParameters.Add("@totalUserCount", dbType: DbType.Int32, direction: ParameterDirection.Output);
                queryParameters.Add("@participantStatus", request.participantStatus);
                queryParameters.Add("@firstName", !string.IsNullOrEmpty(request.firstName) ? (object)request.firstName : null);
                queryParameters.Add("@lastName", !string.IsNullOrEmpty(request.lastName) ? (object)request.lastName : null);
                queryParameters.Add("@userName", !string.IsNullOrEmpty(request.userName) ? (object)request.userName : null);
                queryParameters.Add("@email", !string.IsNullOrEmpty(request.email) ? (object)request.email : null);
                if (true == DBEntityHelper.isColumnEncryptionEnabled(Db))
                {
                    request.userName = request.userName !=null ? request.userName.ToLower() : null;
                    request.searchText = request.searchText !=null? request.searchText.ToLower() : null;
                    if (isUserNameEncoded)
                    {
                        request.userName = request.userName != null ? EncodingHelper.Encode(request.userName) : null;
                        request.searchText = request.searchText != null ? EncodingHelper.Encode(request.searchText) : null;
                    }
                    queryParameters.Add("@searchText", null, dbType: DbType.String, size: 150);
                    queryParameters.Add("@userName", null, dbType: DbType.String, size: 150);
                    queryParameters.Add("@email", null, dbType: DbType.String, size: 150);
                    queryParameters.Add("@searchStringForEncryption", !string.IsNullOrEmpty(request.searchText) ? (object)request.searchText : null, dbType: DbType.String, size: 150);
                    queryParameters.Add("@userNameForEncryption", !string.IsNullOrEmpty(request.userName) ? (object)request.userName : null, dbType: DbType.String, size: 150);
                    queryParameters.Add("@emailForEncryption", !string.IsNullOrEmpty(request.email) ? (object)request.email.ToLower() : null, dbType: DbType.String, size: 150);
                }
                else
                {
                    queryParameters.Add("@searchText", !string.IsNullOrEmpty(request.searchText) ? (object)request.searchText : null);
                    queryParameters.Add("@userName", !string.IsNullOrEmpty(request.userName) ? (object)request.userName : null);
                    queryParameters.Add("@email", !string.IsNullOrEmpty(request.email) ? (object)request.email : null);
                }

                var assignmentAnalytics = sqlConnection.Query(sqlQuery, queryParameters, commandTimeout: 600, commandType: CommandType.StoredProcedure).Select(x => (Dictionary<string, object>)AppHelpers.ToDictionaryObj(x)).ToList();
                if (isUserNameEncoded)
                {
                    AppHelpers.DecodeEncryptedColumns<object>(assignmentAnalytics, new List<string> { "User Name" });
                }

                var formatTimeToLocalTimeZone = AppHelpers.formatDateTimeForExport(request.timezoneOffsetInMins);
                foreach (var analytics in assignmentAnalytics)
                {
                    analytics["Completed On"] = formatTimeToLocalTimeZone(analytics["Completed On"]);
                    analytics["Enrolled On"] = formatTimeToLocalTimeZone(analytics["Enrolled On"]);
                    analytics["Started On"] = formatTimeToLocalTimeZone(analytics["Started On"]);
                    foreach (var udf in orgmeta)
                    {
                        string[] field = udf.fieldName.ToLower().Split(' ');
                        var clientFieldName = String.Join("_", field);
                        analytics[clientFieldName] = analytics[udf.fieldName];
                    }
                }
                var totalUserCount = queryParameters.Get<int>("@totalUserCount");
                return new
                {
                    assignmentAnalytics,
                    totalUserCount

                };
            }
        }

        [DoesUserHasTrainerContext]
        [HttpGet, Route("api/assignment/getAssignmentUserAnalytics")]
        public dynamic getAssignmentUserAnalytics(int assignmentId, int learnerUserId)
        {
            string sqlQuery = @"GetAssignmentAnalyticsByUser";
            using (var sqlConnection = new SqlConnection(Db.Database.Connection.ConnectionString))
            {
                DynamicParameters queryParameters = new DynamicParameters();
                queryParameters.Add("@assignmentId", assignmentId);
                queryParameters.Add("@adminUserId", userId);
                queryParameters.Add("@isUserSpecificDetails", true);
                queryParameters.Add("@learnerUserId", learnerUserId);
                var assignmentUserAnalytics = sqlConnection.Query(sqlQuery, queryParameters, commandTimeout: 600, commandType: CommandType.StoredProcedure).Select(x => (Dictionary<string, object>)AppHelpers.ToDictionaryObj(x)).ToList();
                return assignmentUserAnalytics;
            }
        }

        [DoesUserHasTrainerContext]
        [HttpGet, Route("api/assignment/getAssignmentQuestionAnalytics")]
        public dynamic getAssignmentQuestionAnalytics(int assignmentId)
        {
            string sqlQuery = @"GetAssignmentAnalyticsByUser";
            using (var sqlConnection = new SqlConnection(Db.Database.Connection.ConnectionString))
            {
                DynamicParameters queryParameters = new DynamicParameters();
                queryParameters.Add("@assignmentId", assignmentId);
                queryParameters.Add("@adminUserId", userId);
                queryParameters.Add("@isUserSpecificDetails", false);
                queryParameters.Add("@isQuestionView", true);
                var assignmentUserAnalytics = sqlConnection.Query(sqlQuery, queryParameters, commandTimeout: 600, commandType: CommandType.StoredProcedure).Select(x => (Dictionary<string, object>)AppHelpers.ToDictionaryObj(x)).ToList();
                return assignmentUserAnalytics;
            }
        }

        [HttpPost, Route("api/assignment/saveAssignmentGrade")]
        public async Task<bool> saveAssignmentGrade(AssignmentGradeRequest request)
        {
            var assessmentParticipant = Db.Assignment_Participants
                                           .FirstOrDefault(p => p.Participant_User_Id == request.userId
                                                            && p.Assignment_Id == request.assignmentId);
            var totalQuestions = Db.Question_Collection
                                    .Count(q => q.Question_Context_Id == request.assignmentId);

            bool isAllQuestionsGraded = request.gradeValue.Count == totalQuestions || request.gradedQuestionCount == totalQuestions;
            var userResponseCollection = await GetUserResponse(request);
            bool isGradedAssessment = await DBEntityHelper.isGradedAssessment(Db, request.assignmentId);
            int moduleAuthorId = await GetModuleAuthor(request.assignmentId);
            string assignmentMetaStr = await GetActivityMetaStr(request.assignmentId);
            int evaluatorId = userId;
            int managerId = 0;

            if (!isGradedAssessment)
            {
                assessmentParticipant.Participant_Status = (int)ParticipantAssignmentQuestionStatus.SUBMITTED_AND_GRADED;
            }

            if (!string.IsNullOrEmpty(assignmentMetaStr) && isGradedAssessment)
            {
                AssignmentMetaData assignmentMeta = JsonConvert.DeserializeObject<AssignmentMetaData>(assignmentMetaStr);
                if (assignmentMeta.evaluatorType > 0 && userId != moduleAuthorId)
                {
                    managerId = Db.User_Managers
                                 .Where(manager => manager.User_Id == request.userId
                                                   && manager.Manager_Id == userId
                                                   && manager.Manager_Type_Id == assignmentMeta.evaluatorType)
                                 .Select(manager => manager.Manager_Id)
                                 .FirstOrDefault();
                    var parameters = new
                    {
                        assignmentId = request.assignmentId,
                        participantUserId = request.userId,
                        evaluatorId = userId
                    };

                    // Check Assignment_Participants_Metadata instead of Participant_Metadata
                    var evaluatorRecord = _sqlFileHelper.ExecuteQuery(_sqlFileHelper.GetSqlFile()(SQLFileConstants.GetAssignmentMetaDataForEvaluator), queries =>
                    {
                        return _dapperHelper.Query<AssignmentUserMetaData>(queries, parameters, Db.DbPointer);
                    });

                    if (evaluatorRecord != null && !evaluatorRecord.IsEvaluated && managerId != evaluatorId)
                    {
                        managerId = userId;
                        evaluatorId = userId;
                    }

                    if (managerId == evaluatorId)
                    {
                        if (isAllQuestionsGraded)
                        {
                            assessmentParticipant.Participant_Status = (int)ParticipantAssignmentQuestionStatus.SUBMITTED_AND_GRADED_BY_MANAGER;
                            await DBEntityHelper.removeAssignmentNotificationForUser(dbPointer, new List<int> { request.assignmentId }, request.userId, evaluatorId, accessTokenString);
                        }
                    }
                    else
                    {
                        throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, "", "Seems there is an issue with the manager type hence evaluation is not possible.");
                    }
                }
                else
                {
                    // Check how many evaluators have evaluated this assignment

                    var participantMetadataList =_sqlFileHelper.ExecuteQuery(_sqlFileHelper.GetSqlFile()(SQLFileConstants.GetAssignmentMetaDataForUser), queries =>
                    {
                        return _dapperHelper.QueryList<AssignmentUserMetaData>(queries, new { assignmentId = request.assignmentId, participantUserId = request.userId }, Db.DbPointer);
                    });

                    if (participantMetadataList.Any())
                    {
                        int totalEvaluations = participantMetadataList.Count();
                        int evaluatedCount = isAllQuestionsGraded ? 1 : 0; //+1 for current evaluation

                        foreach (var metadataRecord in participantMetadataList)
                        {
                            if (metadataRecord.IsEvaluated)
                            {
                                evaluatedCount++;
                            }

                            if (evaluatedCount == assignmentMeta.minEvaluatorCount || evaluatedCount == totalEvaluations)
                            {
                                assessmentParticipant.Participant_Status = (int)ParticipantAssignmentQuestionStatus.SUBMITTED_AND_GRADED;
                                break;
                            }
                        }
                    }
                }
            }
            Db.SaveChanges();

            if (isAllQuestionsGraded && isGradedAssessment)
            {
                DBEntityHelper.updateAssignmentParticipantMeta(Db, userId, request.assignmentId, request.userId);
            }
           

            var learnerUser = new MinimalisticUser
            {
                UserId = request.userId,
                dbPointer = dbPointer
            };
            if (request.isTotalAchieved)
            {
                try
                {
                    foreach(var s in IOCContainer.getAll<IApplicationEvents>())
                    {
                        await s.onMaxScoreCredit(learnerUser, request.assignmentId, (int)ActivityTypes.ASSIGNMENT);
                    }                        
                }
                catch (Exception ex)
                {
                    LogHelper.logError(
                        "saveAssignmentGrade: Error on triggering onMaxScoreCredit on new assignment grading",
                        ex, new { request.userId, activityId = request.assignmentId }, dbPointer);
                }
            }

            var dataToGradeLearner = new
            {
                assignmentGradeRequest = request,
                dbPointer = dbPointer?.ToLower() ?? string.Empty,
                accessTokenString,
                task = "assignment-grade-learner",
                userId,
                userResponseCollection = userResponseCollection.Select(v => new QuestionUserResponses
                {
                    Question_Id = v.Question_Id,
                    User_Response = v.User_Response,
                    User_Response_MetaData = v.User_Response_MetaData,
                    Updated_On = v.Updated_On
                }).ToList(),
                moduleAuthorId,
                managerId,
                evaluatorId,
                totalQuestions,
                learnerUser,
                currLanguage
            };

            try
            {
                var eventConfig = AppHelpers.getEventConfig();
                var disprzMessageBase = new DisprzMessage(null, CustomConfigurationProvider.AppSettings("ApiUrl"), "EVENT", "com.skilltronapi.assignment.grade-learner", null, dataToGradeLearner, new MessageContext(
                        dbPointer, ConfigurationManager.AppSettings["DeploymentRegion"], userId, AgentType.WEB_UI
                    )
                );
                await DisprzEventServiceProvider.CloudEventHelper.PublishEvent(eventConfig.EventGridEndpoint, eventConfig.EventGridKey, disprzMessageBase);
            }
            catch (Exception e)
            {
                LogHelper.logError(EventCoreConstants.EventHandlerCode + " - Error while grading learner on assignment", e);
            }

            return true;
        }

        [HttpPost, Route("api/assignment/{assignmentId}/reset")]
        public bool resetAssignment(int assignmentId)
        {
            var activityData = Db.Activities.Find(assignmentId);
            if (activityData != null)
            {
                AssignmentMetaData assignmentSettings = JsonConvert.DeserializeObject<AssignmentMetaData>(activityData.Activity_Meta_Information);
                bool isAssignmentArchived = DBEntityHelper.archiveExistingAssignmentResponse(assignmentSettings, assignmentId, userId, Db);
                if (isAssignmentArchived)
                {
                    removeRewards(assignmentId, activityData.Module_Activities_Mapping.First().Module_ID, userId);
                    TaskWithContext.Run(async() =>
                    {
                        using (var clientDb = new Skilltron_ClientConnection(dbPointer))
                        {
                            var moduleInfo = (from activity in clientDb.Module_Activities_Mapping
                                              where activity.Activity_ID == assignmentId
                                              select new ActivityIdentifierInfo
                                              {
                                                  activityId = activity.Activity_ID,
                                                  activityName = activity.Activities.Activity_Name,
                                                  skillId = activity.Modules.Skill_ID,
                                                  moduleId = activity.Module_ID,
                                                  moduleType = activity.Modules.Module_Type,
                                                  moduleAuthor = activity.Modules.Module_Author,
                                                  moduleName = activity.Modules.Module_Name,
                                                  skillName = activity.Modules.Skills.Skill_Name,
                                                  versionNumber = activity.Modules.Version_Number ?? 1,
                                                  moduleMetadata = activity.Modules.Module_Metadata
                                              }).FirstOrDefault();

                            await DBModuleEntityHelper.recomputeSelfPacedModuleProgressWithCompletionForUser(dbPointer,
                                moduleInfo.moduleId, userId, (ModuleTypes)moduleInfo.moduleType, assignmentId);

                            await DBEntityHelper.removeAssignmentNotificationForUser(dbPointer, new List<int> { assignmentId },
                                userId, moduleInfo.moduleAuthor, accessTokenString);

                            var currUser = DBEntityHelper.getLoggedInUser(userId, clientDb);
                            DBEntityHelper.sendAssignmentReopenedNotificationToLearner(currUser, moduleInfo, dbPointer, accessTokenString, userId);
                        }
                    });
                    return true;
                }
                return false;
            }
            else
            {
                throw AppHelpers.getHttpException(HttpStatusCode.NoContent, "NO_ACTIVITY_FOUND", "");
            }
        }

        [HttpGet, Route("api/assignment/addNewQuestion/{assignmentId}")]
        public AssignmentQuestion addNewQuestion(int assignmentId)
        {
            var activityData = Db.Activities.Find(assignmentId);
            if (activityData == null) return null;

            var questionCollection = Db.Question_Collection.Create();
            questionCollection.Question_Context_Id = assignmentId;
            questionCollection.Question_Context_Type = (int)QuestionCollectionContextTypes.ASSIGNMENT;
            questionCollection.Question_Definition = "";
            questionCollection.Updated_On = DateTime.UtcNow;
            Db.Question_Collection.Add(questionCollection);
            Db.SaveChanges();
            var assignmentQuestion = new AssignmentQuestion
            {
                questionContextID = questionCollection.Question_Context_Id,
                questionContextType = questionCollection.Question_Context_Type,
                questionId = questionCollection.Question_Id,
                questionObject = questionCollection.Question_Definition
            };
            return assignmentQuestion;
        }

        [DoesUserHasTrainerContext]
        [HttpGet, Route("api/assignment/deleteQuestion/{assignmentId}/{questionId}")]
        public bool deleteQuestion(int assignmentId, int questionId)
        {
            var activityData = Db.Activities.Find(assignmentId);
            if (activityData == null) return false;


            var questionData = Db.Question_Collection.Find(questionId);
            if (questionData == null) return false;

            Db.Question_Collection.Remove(questionData);

            // Removing assignment questions rubrics
            var existingQuestionRubrics = (from questionRubric in Db.Assignment_Rubrics
                                           where questionRubric.Question_Id == questionId
                                           select questionRubric).ToList();

            if (existingQuestionRubrics.Any())
            {
                Db.Assignment_Rubrics.RemoveRange(existingQuestionRubrics);
            }

            Db.SaveChanges();
            return true;
        }

        [HttpGet, Route("api/assignment/revertLearnerStatus")]
        public async Task<bool> revertLearnerStatus(int assignmentId, int learnerUserId)
        {
            var now = DateTime.UtcNow;
            var eventConfig = AppHelpers.getEventConfig();
            var particpantAssignmentRecord = (from p in Db.Assignment_Participants
                                              where p.Assignment_Id == assignmentId &&
                                                p.Participant_User_Id == learnerUserId
                                              select p).FirstOrDefault();
            particpantAssignmentRecord.Participant_Status = (int)ParticipantAssignmentQuestionStatus.INPROGRESS;
            particpantAssignmentRecord.Participant_Metadata = null;
            particpantAssignmentRecord.Updated_On = now;
            var responseCollection = (from userResponse in Db.Question_User_Responses
                                      where userResponse.Question_Collection.Question_Context_Id == assignmentId &&
                                      userResponse.User_Id == learnerUserId &&
                                      userResponse.Question_Collection.Question_Context_Type == (int)QuestionCollectionContextTypes.ASSIGNMENT
                                      select userResponse).ToList();
            foreach (var userResponse in responseCollection)
            {
                userResponse.User_Response_MetaData = "";
                userResponse.Updated_On = now;
            }

            // Reseting activity and module progress
            var completionRecord = (from completion in Db.Learner_Activity_Completion
                                    where completion.Activity_Id.Equals(assignmentId) &&
                                        completion.User_Id.Equals(learnerUserId)
                                    select completion).FirstOrDefault();
            if (completionRecord != null)
            {
                Db.Learner_Activity_Completion.Remove(completionRecord);
            }
            DBEntityHelper.DeleteAssignmentMetaForUserId(assignmentId, learnerUserId, Db.DbPointer);
            Db.SaveChanges();

            var dataToRevertStatus = new
            {
                assignmentId,
                learnerUserId,
                userId,
                dbPointer = dbPointer.ToLower(),
                accessTokenString,
                task = "assignment-revert-learner-status",
            };

            try
            {
                var disprzMessageBase = new DisprzMessage(null, CustomConfigurationProvider.AppSettings("ApiUrl"), "EVENT",  "com.skilltronapi.assignment.revert-learner-status", null, dataToRevertStatus, new MessageContext(
                        dbPointer, ConfigurationManager.AppSettings["DeploymentRegion"], userId, AgentType.WEB_UI
                    )
                );
                await DisprzEventServiceProvider.CloudEventHelper.PublishEvent(eventConfig.EventGridEndpoint, eventConfig.EventGridKey, disprzMessageBase);
            }
            catch (Exception e)
            {
                LogHelper.logError(EventCoreConstants.EventHandlerCode + " - Error while perfoming revert learner status action ", e);
            }

            return true;
        }

        [DoesUserHasTrainerContext]
        [HttpPost, Route("api/assignment/saveAssignmentQuestionRubrics")]
        public List<AssignmentQuestionRubric> saveAssignmentQuestionRubrics(AssignmentQuestionRubricsRequest rubricsData)
        {
            var existingQuestionRubrics = (from questionRubric in Db.Assignment_Rubrics
                                           where questionRubric.Question_Id == rubricsData.questionId
                                           select questionRubric).ToList();

            var existingRubricIds = existingQuestionRubrics.Select(a => a.Rubric_Id).ToList();

            var toRemoveRubricIds = existingRubricIds.Except(rubricsData.questionRubrics.Select(s => s.rubricId));

            var toRemoveRubrics = (from rubricItem in existingQuestionRubrics
                                   where toRemoveRubricIds.Contains(rubricItem.Rubric_Id)
                                   select rubricItem).ToList();
            if (toRemoveRubrics.Any())
            {
                Db.Assignment_Rubrics.RemoveRange(toRemoveRubrics);
            }

            var newQuestionRubrics = new List<Assignment_Rubrics>();

            foreach (var rubric in rubricsData.questionRubrics)
            {
                AppHelpers.ValidateRequestforFormulaInjection(rubric);
                if (rubric.rubricId > 0)
                {
                    var currentRubric = existingQuestionRubrics.Where(a => a.Rubric_Id == rubric.rubricId).FirstOrDefault();
                    currentRubric.Rubric_Definition = rubric.rubricDefinition;
                    currentRubric.Target_Score = rubric.targetScore;
                    currentRubric.Weightage = rubric.weightage;
                    currentRubric.Updated_On = DateTime.UtcNow;
                    newQuestionRubrics.Add(currentRubric);

                }
                else
                {
                    var newRubric = Db.Assignment_Rubrics.Create();
                    newRubric.Question_Id = rubricsData.questionId;
                    newRubric.Rubric_Definition = rubric.rubricDefinition;
                    newRubric.Target_Score = rubric.targetScore;
                    newRubric.Weightage = rubric.weightage;
                    newRubric.Updated_On = DateTime.UtcNow;
                    newRubric.Created_By = userId;
                    Db.Assignment_Rubrics.Add(newRubric);
                    newQuestionRubrics.Add(newRubric);
                }

            }
            Db.SaveChanges();

            return newQuestionRubrics.Select(a => new AssignmentQuestionRubric
            {
                rubricId = a.Rubric_Id,
                rubricDefinition = a.Rubric_Definition,
                questionId = a.Question_Id,
                targetScore = a.Target_Score,
                weightage = a.Weightage
            }).ToList();
        }


        [HttpGet, Route("api/assignment/getAssignmentQuestionRubrics")]
        public List<AssignmentQuestionRubric> getAssignmentQuestionRubrics(int questionId)
        {
            var existingQuestionRubrics = (from questionRubric in Db.Assignment_Rubrics
                                           where questionRubric.Question_Id == questionId
                                           select new AssignmentQuestionRubric
                                           {
                                               rubricId = questionRubric.Rubric_Id,
                                               rubricDefinition = questionRubric.Rubric_Definition,
                                               questionId = questionRubric.Question_Id,
                                               targetScore = questionRubric.Target_Score,
                                               weightage = questionRubric.Weightage
                                           }).ToList();
            return existingQuestionRubrics;
        }

        [DoesUserHasTrainerContext]
        [HttpGet, Route("api/assignment/clearAssignmentQuestionRubrics")]
        public bool clearAssignmentQuestionRubrics(int questionId)
        {
            var existingQuestionRubrics = (from questionRubric in Db.Assignment_Rubrics
                                           where questionRubric.Question_Id == questionId
                                           select questionRubric).ToList();
            Db.Assignment_Rubrics.RemoveRange(existingQuestionRubrics);
            Db.SaveChanges();
            return true;
        }

        public bool saveEvaluators(SaveEvaluatorsRequest request)
        {
            // Get existing evaluators from DB
            var assignment = Db.Activities.Find(request.assignmentId);
            if (assignment != null)
            {
                var assignmentMeta = assignment.Activity_Meta_Information;
                if (!String.IsNullOrEmpty(assignmentMeta))
                {
                    AssignmentMetaData meta = JsonConvert.DeserializeObject<AssignmentMetaData>(assignmentMeta);
                    var existingEvaluators = new List<int>();
                    if (meta.evaluators.Any())
                    {
                        existingEvaluators = meta.evaluators;
                    }
                    var toSaveEvaluators = new List<int>();
                    if (request.evaluators.Any())
                        toSaveEvaluators = request.evaluators;
                    // Save evaluators to DB
                    meta.evaluators = request.evaluators;
                    assignment.Activity_Meta_Information = JsonConvert.SerializeObject(meta);
                    Db.SaveChanges();
                    var newEvaluators = toSaveEvaluators.Except(existingEvaluators);
                    TaskWithContext.Run(() =>
                    {
                        using (var clientDb = new Skilltron_ClientConnection(dbPointer))
                        {
                            if (newEvaluators.Any())
                            {
                                var moduleRecord = (from module in clientDb.Module_Activities_Mapping
                                                    where module.Activity_ID == request.assignmentId
                                                    select new SkillModule
                                                    {
                                                        moduleType = module.Modules.Module_Type,
                                                        name = module.Modules.Module_Name,
                                                        description = module.Modules.Module_Description,
                                                        imageUrl = module.Modules.Module_Image_URL,
                                                        state = module.Modules.Module_State,
                                                        moduleId = module.Module_ID,
                                                        metaInformation = module.Modules.Module_Metadata,
                                                        versionNumber = module.Modules.Version_Number ?? 1
                                                    }).FirstOrDefault();
                                if (moduleRecord.state != (int)ModuleStates.DRAFT)
                                {
                                    var activities = DBModuleEntityHelper.getActivitiesForLearnerModuleEmail(dbPointer, moduleRecord.moduleId);
                                    DBModuleEntityHelper.sendEvaluatorInvites(dbPointer, newEvaluators.ToList(), request.trainerModuleUrl, assignment.Activity_Name, moduleRecord, activities, false);

                                    //update the assignment evaluators for each participant based on the min evaluators evaluated
                                    DBEntityHelper.updateAssignmentEvaluatorsAsync(request.assignmentId, newEvaluators.ToList(), clientDb);
                                }
                            }
                        }
                    });
                }
            }
            return true;
        }

        #region ManagerBuddy
        //This api is only used for now in Mobile tile call. New Api is written in Modular api  'api/assignment/feedbacks/pending/checkexistence'
        [HttpGet, Route("api/assignment/pendingFeedbacks")]
        public int pendingFeedbacks()
        {
            int feedbacks = 0;
            using (var sqlConnection = new SqlConnection(Db.Database.Connection.ConnectionString))
            {
                try
                {
                    feedbacks = sqlConnection.QueryFirstOrDefault<int>("GetAssessmentPendingFeedbackCount", new { EvaluatorId = userId }, commandType: CommandType.StoredProcedure);
                }
                catch (Exception ex)
                {
                    LogHelper.logError($"Error on Fetching Feedbacks for Manager", ex, dbPointer);
                }
            }
            return feedbacks;
        }


        [HttpGet, Route("api/assignment/getAssignmentFeedback")]
        public async Task<dynamic> getAssignmentFeedback(bool isHistoryData, string orderBy = "assessmentid", string orderByType = "asc",
            int offset = 0, int fetchCount = 20, bool fetchTotal = true, string searchText = "")
        {
            var feedback = new List<AssessmentFeedback>();
            var history = new List<FeedbackHistory>();
            int feedBackCount = 0;
            int historyCount = 0;
            string storedProcedureName = "GetAssignmentFeedbackList";
            orderBy = orderBy ?? "assessmentid";
            orderByType = orderByType ?? "asc";

            using (var sqlConnection = new SqlConnection(Db.Database.Connection.ConnectionString))
            {
                try
                {
                    DynamicParameters queryParameters = new DynamicParameters();
                    queryParameters.Add("@EvaluatorId", userId);
                    queryParameters.Add("@searchText", searchText);
                    queryParameters.Add("@orderBy", orderBy);
                    queryParameters.Add("@orderByType", orderByType);
                    queryParameters.Add("@offset", offset);
                    queryParameters.Add("@fetchCount", fetchCount);
                    queryParameters.Add("@isHistory", isHistoryData);

                    var result = await sqlConnection.QueryMultipleAsync(storedProcedureName, queryParameters, commandType: CommandType.StoredProcedure);
                    if (isHistoryData)
                    {
                        historyCount = result.Read<int>().FirstOrDefault();
                        history = result.Read<FeedbackHistory>().ToList();
                    }
                    else
                    {
                        feedBackCount = result.Read<int>().FirstOrDefault();
                        feedback = result.Read<AssessmentFeedback>().ToList();
                    }

                    if (fetchTotal)
                    {
                        if (!isHistoryData)
                        {
                            var feedbackWithCount = new AssessmentFeedbackWithCount();
                            feedbackWithCount.assessmentFeedback = feedback;
                            feedbackWithCount.totalCount = feedBackCount;
                            return feedbackWithCount;
                        }
                        else
                        {
                            var historyWithCount = new FeebackHistoryWithCount();
                            historyWithCount.feedbackHistory = history;
                            historyWithCount.totalCount = historyCount;
                            return historyWithCount;
                        }
                    }
                    else
                    {
                        if (!isHistoryData)
                        {
                            return feedback;
                        }
                        else
                        {
                            return history;
                        }
                    }

                }
                catch (Exception ex)
                {
                    LogHelper.logError($"Error on Fetching Feedbacks for Manager", ex, dbPointer);
                }
            }
            return feedback;
        }

        [HttpGet, Route("api/assignment/getDetailedFeedback")]
        public dynamic getDetailedFeedback(int assignmentId, bool byUser, string orderBy, string orderByType = "asc",
            int offset = 0, int fetchCount = 20, bool fetchTotal = true, string searchText = "")
        {
            var feedbackByUser = new List<ByUserEvaluation>();
            int feebackByUserCount = 0;
            var feedbackByQuestion = new List<ByQuestionEvaluation>();
            int feedbackByQuestionCount = 0;
            bool isColumnEncryptionEnabled = DBEntityHelper.isColumnEncryptionEnabled(Db);

            using (var sqlConnection = new SqlConnection(Db.Database.Connection.ConnectionString))
            {
                try
                {
                    orderByType = orderByType == null ? "asc" : orderByType;

                    if (byUser)
                    {
                        orderBy = orderBy == null ? "userName" : orderBy;
                        if (isColumnEncryptionEnabled)
                        {
                            orderBy = "userid";
                        }
                        else if (!(orderBy.ToLower() == "userid" || orderBy.ToLower() == "username" || orderBy.ToLower() == "reattempted" ||
                        orderBy.ToLower() == "enrolledon" || orderBy.ToLower() == "completionstatus"))
                        {
                            orderBy = "userName";
                        }
                    }
                    else
                    {
                        orderBy = orderBy == null ? "questionid" : orderBy;

                        if (!(orderBy.ToLower() == "questionid" || orderBy.ToLower() == "questionname" || orderBy.ToLower() == "learnerattempted" ||
                                orderBy.ToLower() == "reporteesevaluated"))
                        {
                            orderBy = "questionid";
                        }
                    }

                    DynamicParameters queryParameters = new DynamicParameters();

                    if (isColumnEncryptionEnabled)
                    {
                        var searchTextEncrypted = !string.IsNullOrEmpty(searchText) ? searchText.ToLower().Encode() : searchText;
                        queryParameters.Add("@searchTextEncrypted", !string.IsNullOrEmpty(searchTextEncrypted) ? (object)searchTextEncrypted : null, dbType: DbType.String, size: 150);
                    }
                    else
                    {
                        queryParameters.Add("@searchTextEncrypted", searchText);
                    }

                    queryParameters.Add("@EvaluatorId", userId);
                    queryParameters.Add("@AssignmentId", assignmentId);
                    queryParameters.Add("@byUser", byUser );
                    queryParameters.Add("@searchText", searchText);
                    queryParameters.Add("@offset", offset);
                    queryParameters.Add("@limit", fetchCount);
                    queryParameters.Add("@orderBy", orderBy) ;
                    queryParameters.Add("@orderByType", orderByType);

                    var feedback = sqlConnection.QueryMultiple("GetDetailedFeedback", queryParameters, commandType: CommandType.StoredProcedure);

                    if (byUser)
                    {
                        feebackByUserCount = feedback.ReadSingle<int>();
                        feedbackByUser = feedback.Read<ByUserEvaluation>().ToList();
                        feedbackByUser.ForEach(user => user.profilePic = AppHelpers.getIoHelper().getAbsoluteUrl(user.profilePic, false));
                        if (fetchTotal)
                        {
                            var feedbackRet = new ByUserEvaluationWithCount();
                            feedbackRet.userEvaluations = feedbackByUser;
                            feedbackRet.totalCount = feebackByUserCount;
                            return feedbackRet;
                        }
                        return feedbackByUser;
                    }
                    else
                    {
                        feedbackByQuestionCount = feedback.ReadSingle<int>();
                        feedbackByQuestion = feedback.Read<ByQuestionEvaluation>().ToList();
                        if (fetchTotal)
                        {
                            var feedbackRet = new ByQuestionEvaluationWithCount();
                            feedbackRet.questionEvaluations = feedbackByQuestion;
                            feedbackRet.totalCount = feedbackByQuestionCount;
                            return feedbackRet;
                        }
                        return feedbackByQuestion;
                    }
                }
                catch (Exception ex)
                {
                    LogHelper.logError($"Error on Fetching Feedbacks for Manager", ex, dbPointer);
                }
            }
            return feedbackByUser;
        }

        [HttpGet, Route("api/assignment/getScoreSheet")]
        public dynamic getScoreSheet(int assignmentId, string orderBy, string orderByType = "asc",
            int offset = 0, int fetchCount = 20, bool fetchTotal = true, string searchText = "")  
        {

            int managerUserId = userId;
            var questionResponse = new List<QuestionResponse>(); 
            using (var sqlConnection = new SqlConnection(Db.Database.Connection.ConnectionString))
            {
                try
                {
                    questionResponse = _sqlFileHelper.ExecuteQuery(_sqlFileHelper.GetSqlFile()(SQLFileConstants.GetUserResponseForTheAssignment), queries =>
                    {
                        return _dapperHelper.QueryList<QuestionResponse>(queries, new { EvaluatorId = managerUserId, AssignmentId = assignmentId }, Db.DbPointer);
                    });
                }
                catch (Exception ex)
                {
                    LogHelper.logError($"Error on Fetching Feedbacks for Manager", ex, dbPointer);
                }
            }

            var scoreSheets = new List<ScoreSheet>();
            var userScoreList = new List<UserScores>();
            var questionsorting = new Dictionary<int, int>();
            foreach (var item in questionResponse)
            {
                var userScores = new UserScores();
                userScores.userName = item.userName;
                userScores.userId = item.userId;
                userScores.questionId = item.questionId;

                var questionCol = (from question in Db.Question_Collection
                                   where question.Question_Id == item.questionId
                                   select question.Question_Definition).FirstOrDefault();

                dynamic questionColObject = JObject.Parse(questionCol);
                userScores.questionName = ((string)questionColObject.blocks[0].text);

                var response = JsonConvert.DeserializeObject<AssignmentGradeDetailsObject>(item.userResponseMeta);
                if (response != null)
                {
                    var additional = response.additionalEvaluations.Where(a => a.gradedByUserId == managerUserId).FirstOrDefault();
                    if (additional != null)
                    {
                        userScores.score = additional.gradedByUserId == 0 ? null : additional.grade;
                    }
                    else
                    {
                        userScores.score = response.gradedByUserId == userId ? response.grade : null;
                    }
                }
                else
                {
                    userScores.score = null;
                }
                userScoreList.Add(userScores);
            }
            userScoreList = userScoreList.OrderBy(x => x.questionId).ToList();
            scoreSheets = userScoreList.GroupBy(x => new
            { x.userId, x.userName })
                .Select(y => new ScoreSheet()
                {
                    userId = y.Key.userId,
                    userName = y.Key.userName,
                    questions = y.Select(x => new QuestionScore(x.questionId, x.questionName, x.score)).ToList(),
                }).ToList();

            if (!orderBy.IsNullOrWhiteSpace())
            {
                int sortByQuestion = 0;
                //Sorting by username
                if (orderBy.ToLower() == "username")
                {
                    if (orderByType.ToLower() == "desc")
                        scoreSheets = scoreSheets.OrderByDescending(x => x.userName).ToList();
                    else
                        scoreSheets = scoreSheets.OrderBy(x => x.userName).ToList();
                }
                //Sorting by Particular Question's score
                else if (int.TryParse(orderBy,out sortByQuestion))
                {
                    var sortedList = new List<UserScores>();
                    if (orderByType.ToLower() == "desc")
                        sortedList = userScoreList.Where(y => y.questionId == sortByQuestion).OrderByDescending(x => x.score).ToList();
                    else
                        sortedList = userScoreList.Where(y => y.questionId == sortByQuestion).OrderBy(x => x.score).ToList();

                    var sortedScoreSheet = new List<ScoreSheet>();
                    foreach (var item in sortedList)
                    {
                        sortedScoreSheet.Add(scoreSheets.Where(x => x.userId == item.userId).First());
                    }
                    scoreSheets = sortedScoreSheet;
                }
            }
            if (!searchText.IsNullOrWhiteSpace())
            {
                scoreSheets = scoreSheets.Where(a => a.userName.ToLower().Contains(searchText.ToLower())).ToList();
            }
            int countRecords = scoreSheets.Count();
            scoreSheets = scoreSheets.Skip(offset).Take(fetchCount).ToList();

            if (fetchTotal)
            {
                var scoreSheetWithCount = new ScoreSheetWithCount();
                scoreSheetWithCount.totalCount = countRecords;
                scoreSheetWithCount.scoreSheets = scoreSheets;
                return scoreSheetWithCount;
            }
            return scoreSheets;
        }

        #endregion

        #region private methods
        private bool removeRewards(int assignmentId, int moduleId, int userId)
        {

            _sqlFileHelper.ExecuteQuery(_sqlFileHelper.GetSqlFile()(SQLFileConstants.RemoveLeaderboardRewards), queries =>
            {
                return _dapperHelper.Execute(queries, new { userId = userId, assignmentId = assignmentId, moduleId = moduleId }, Db.DbPointer);
            });
            return true;
        }
        private void checkIfValidText(string textObject)
        {
            if (!string.IsNullOrEmpty(textObject))
            {
                AssignmentTextObject assignmentTextObject = JsonConvert.DeserializeObject<AssignmentTextObject>(textObject);
                if (assignmentTextObject.blocks.Any())
                {
                    AppHelpers.ValidateRequestforFormulaInjection(assignmentTextObject.blocks[0]);
                }
            }
        }

        private async Task<int> GetModuleAuthor(int activityId)
        {
            return await Db.Module_Activities_Mapping
                          .Where(moduleMapping => moduleMapping.Activity_ID == activityId)
                          .Select(moduleMapping => moduleMapping.Modules.Module_Author)
                          .FirstOrDefaultAsync();

        }

        private async Task<List<Question_User_Responses>> GetUserResponse(AssignmentGradeRequest request)
        {
            var now = DateTime.UtcNow;
            var questionIds = request.gradeValue.Select(s => s.questionId).ToList();
            var userResponseCollection = await Db.Question_User_Responses
                                            .Where(ur => questionIds.Contains(ur.Question_Id) && ur.User_Id == request.userId)
                                            .ToListAsync();

            foreach (var userResponse in userResponseCollection)
            {

                var userGradeInfo = request.gradeValue.Find(g => g.questionId == userResponse.Question_Id).gradeInfo;

                AssignmentGradeDetail gradeInfo = JsonConvert.DeserializeObject<AssignmentGradeDetail>(userGradeInfo);
                AppHelpers.ValidateRequestforFormulaInjection(gradeInfo);

                userResponse.User_Response_MetaData = userGradeInfo;
                userResponse.Updated_On = now;
            }

            return userResponseCollection;
        }

        private async Task<string> GetActivityMetaStr(int activityId)
        {
            return await Db.Activities
                            .Where(a => a.Activity_ID == activityId)
                            .Select(a => a.Activity_Meta_Information)
                            .FirstOrDefaultAsync();
        }
        #endregion


    }
}