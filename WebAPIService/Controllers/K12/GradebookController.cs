using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;
using System.Web.Http;
using Microsoft.Ajax.Utilities;
using Newtonsoft.Json;
using WebApiService.AppClasses.Enums;
using WebApiService.AppClasses.Helpers;
using WebApiService.Controllers.Common;
using WebApiService.DbModels;
using WebApiService.DTOs.Corporate;
using WebApiService.DTOs.GradeBook;
using WebApiService.DTOs.K12;
using WebApiService.DTOs.quiz;
using WebApiService.DTOs.Common;
using System.Threading.Tasks;
using System.Net.Mail;
using WebApiService.AppClasses.Notification;
using System.IO;
using Aspose.Pdf;
using Aspose.Pdf.Devices;
using Amazon.SimpleEmail;
using Amazon;
using WebApiService.DTOs.LiveAPI;
using WebApiService.AppClasses.Helpers.LiveHelpers;
using DisprzCommonLibrary.Models.Enums;

namespace WebApiService.Controllers.K12
{
    public class GradebookController : AppApiController
    {
        [HttpGet, Route("api/gradebook/getGradebookListing")]
        public List<GradebookEntity> getGradebookListing()
        {
            int skillId = int.TryParse(Request.GetQueryString("skillId"), out skillId) ? skillId : 0;
            List<GradebookEntity> gradebookCollection = new List<GradebookEntity>();
            gradebookCollection = (from gradeBookItem in Db.GradeBooks
                                   where gradeBookItem.Course_Id == skillId
                                   select new GradebookEntity()
                                   {
                                       name = gradeBookItem.GradeBook_Name,
                                       gradebookId = gradeBookItem.GradeBook_Id,
                                       courseId = skillId,
                                       status = gradeBookItem.Status,
                                       lastRunOn = gradeBookItem.Last_Run_Date,
                                       isCertificatePublished = gradeBookItem.Is_Certificate_Published,
                                       certificatePublishedOn = gradeBookItem.Certificate_Published_On
                                   }).ToList();

            foreach (var gradebook in gradebookCollection)
            {
                gradebook.lastRunOn = AppHelpers.getDateInUTCFormatForClient(gradebook.lastRunOn);
            }

            return gradebookCollection;
        }

        [HttpGet, Route("api/gradebook/deleteGradebook/{gradebookId}")]
        public bool deleteGradebook(int gradebookId)
        {
            var allGradebookData = (from gradebook in Db.GradeBooks
                                    where gradebook.GradeBook_Id == gradebookId
                                    select new
                                    {
                                        gradebook,
                                        gradebook.GradeBook_Components,
                                        gradebook.GradeBook_Batches,
                                        gradebook.GradeBook_Custom_Component_Definitions,
                                        gradebook.GradeBook_Custom_Component_Student_Scores
                                    }).FirstOrDefault();

            if (allGradebookData != null)
            {
                Db.GradeBook_Custom_Component_Student_Scores.RemoveRange(allGradebookData.GradeBook_Custom_Component_Student_Scores);
                Db.GradeBook_Custom_Component_Definitions.RemoveRange(allGradebookData.GradeBook_Custom_Component_Definitions);
                Db.GradeBook_Batches.RemoveRange(allGradebookData.GradeBook_Batches);
                Db.GradeBook_Components.RemoveRange(allGradebookData.GradeBook_Components);
                Db.GradeBooks.Remove(allGradebookData.gradebook);
            }
            Db.SaveChanges();
            return true;
        }

        [HttpGet, Route("api/gradebook/getGradebookListingForStudent")]
        public List<GradebookEntity> getGradebookListingForStudent()
        {
            int skillId = int.TryParse(Request.GetQueryString("skillId"), out skillId) ? skillId : 0;
            var batchFieldId = getFieldIdForBatchUDF(dbPointer);
            var studentBatchIds = (from userMeta in Db.User_Meta_Data
                                   where userMeta.User_Id == userId
                                   && userMeta.Field_Id == batchFieldId
                                   select userMeta.Field_Value).ToList();

            List<GradebookEntity> gradebookCollection = (from gradeBookBatch in Db.GradeBook_Batches
                                                         where studentBatchIds.Contains(gradeBookBatch.Batch_Id.ToString()) &&
                                                         gradeBookBatch.GradeBooks.Course_Id == skillId &&
                                                         gradeBookBatch.GradeBooks.Status == (int)GradebookStatus.PUBLISHED
                                                         select new GradebookEntity()
                                                         {
                                                             name = gradeBookBatch.GradeBooks.GradeBook_Name,
                                                             gradebookId = gradeBookBatch.GradeBooks.GradeBook_Id,
                                                             status = gradeBookBatch.GradeBooks.Status,
                                                             lastRunOn = gradeBookBatch.GradeBooks.Last_Run_Date,
                                                             isCertificatePublished = gradeBookBatch.GradeBooks.Is_Certificate_Published,
                                                             certificatePublishedOn = gradeBookBatch.GradeBooks.Certificate_Published_On
                                                         }).DistinctBy(a => a.gradebookId).ToList();

            foreach (var gradebook in gradebookCollection)
            {
                gradebook.lastRunOn = AppHelpers.getDateInUTCFormatForClient(gradebook.lastRunOn);
            }

            return gradebookCollection;
        }


        [HttpPost, Route("api/gradebook/createGradebook")]
        public int createGradebook(GradebookEntity toSave)
        {
            // creating and updating gradebook's
            var now = DateTime.UtcNow;
            if (toSave.gradebookId != 0)
            {
                var existingGradebook = Db.GradeBooks.Find(toSave.gradebookId);
                if (existingGradebook != null)
                {
                    existingGradebook.GradeBook_Name = toSave.name;
                    existingGradebook.Updated_On = now;
                    existingGradebook.Status = 0;
                    existingGradebook.For_All_Batches = false;

                    var gradebookPreviousBatches = (from batch in Db.GradeBook_Batches
                                                    where batch.GradeBook_Id == toSave.gradebookId
                                                    select batch.Batch_Id).ToList();
                    var toSaveBatchIds = toSave.batches.Select(b => b.batchId).ToList();
                    var toRemoveBatches = gradebookPreviousBatches.Except(toSaveBatchIds);

                    List<GradeBook_Batches> toRemoveBatchCollection = (from batch in Db.GradeBook_Batches
                                                                       where toRemoveBatches.Contains(batch.Batch_Id)
                                                                       select batch).ToList();

                    // TO-DO-REMAINING
                    //remove components having matching bathId and remove score for these components 

                    Db.GradeBook_Batches.RemoveRange(toRemoveBatchCollection);

                    var toAddBatches = toSaveBatchIds.Except(gradebookPreviousBatches);

                    List<GradeBook_Batches> toAddBatchCollection = new List<GradeBook_Batches>();
                    foreach (var batchId in toAddBatches)
                    {
                        var gradeBookBatch = Db.GradeBook_Batches.Create();
                        gradeBookBatch.Batch_Id = batchId;
                        gradeBookBatch.GradeBook_Id = toSave.gradebookId;
                        gradeBookBatch.Updated_On = now;
                        toAddBatchCollection.Add(gradeBookBatch);
                    }
                    Db.GradeBook_Batches.AddRange(toAddBatchCollection);
                    Db.SaveChanges();
                    //to-do updates batches
                    return toSave.gradebookId;
                }
                return toSave.gradebookId;
            }
            else
            {
                var newGradebook = Db.GradeBooks.Create();
                newGradebook.Course_Id = toSave.courseId;
                newGradebook.GradeBook_Name = toSave.name;
                newGradebook.Updated_On = now;
                newGradebook.Status = 0;
                newGradebook.For_All_Batches = false;
                Db.GradeBooks.Add(newGradebook);
                Db.SaveChanges();

                List<GradeBook_Batches> gradeBookBatches = new List<GradeBook_Batches>();
                foreach (var batchData in toSave.batches)
                {
                    var gradeBookBatch = Db.GradeBook_Batches.Create();
                    gradeBookBatch.Batch_Id = batchData.batchId;
                    gradeBookBatch.GradeBook_Id = newGradebook.GradeBook_Id;
                    gradeBookBatch.Updated_On = now;
                    gradeBookBatches.Add(gradeBookBatch);
                }
                Db.GradeBook_Batches.AddRange(gradeBookBatches);
                Db.SaveChanges();

                return newGradebook.GradeBook_Id;
            }
        }

        [HttpGet, Route("api/gradebook/getGradebookDetails/{gradebookId}")]
        public GradebookEntity getGradebookDetails(int gradebookId)
        {

            var gradebookDetails = (from gradebook in Db.GradeBooks
                                    where gradebook.GradeBook_Id == gradebookId
                                    select new
                                    {
                                        gradebook,
                                        gradebookBatches = gradebook.GradeBook_Batches.Select(batches => new BatchInfo()
                                        {
                                            batchId = batches.Batch_Id,
                                            batchName = batches.Batches.Batch_Name
                                        }).ToList(),
                                        gradebookComponents = gradebook.GradeBook_Components.Select(componentItem => new GradebookComponent()
                                        {
                                            componentId = componentItem.Component_Id,
                                            componentKey = componentItem.Component_Key,
                                            name = componentItem.Component_Name,
                                            //metaData = componentItem.Component_MetaData,
                                            componentType = componentItem.Component_Type,
                                            weightage = componentItem.Weightage,
                                            maxPoint = componentItem.Max_Points,
                                            parentComponentId = componentItem.Parent_Component_Id,
                                            batchId = componentItem.Batch_Id
                                        }).ToList()
                                    }).FirstOrDefault();


            var componentIds = gradebookDetails.gradebookComponents.Where(component => component.componentType == (int)GradebookComponentTypes.HOMEACTIVITY || component.componentType == (int)GradebookComponentTypes.CLASSACTIVITY).Select(a => a.componentId).ToList();
            var activitiesInfo = new List<Activities>();
            var assignments = new List<Assignments>();
            if (componentIds.Count > 0)
            {
                activitiesInfo = (from activity in Db.Activities where componentIds.Contains(activity.Activity_ID) select activity).ToList();
                var assignmentIds = activitiesInfo.Where(a => a.Activity_Type_ID == (int)ActivityTypes.ASSIGNMENT).Select(a => a.Activity_ID).ToList();
                if (assignmentIds.Count > 0)
                {
                    assignments = (from assignment in Db.Assignments where assignmentIds.Contains(assignment.Assignment_Id) select assignment).ToList();
                }
            }
            // calculating home /live class max score
            foreach (var component in gradebookDetails.gradebookComponents)
            {
                if (component.componentType == (int)GradebookComponentTypes.HOMEACTIVITY || component.componentType == (int)GradebookComponentTypes.CLASSACTIVITY)
                {
                    var activityInfo = activitiesInfo.Where(a => a.Activity_ID == component.componentId).FirstOrDefault();
                    if (activityInfo != null)
                    {
                        var activityMetaData = "";
                        if (activityInfo.Activity_Type_ID == (int)ActivityTypes.ASSIGNMENT)
                        {
                            var assignmentRecord = assignments.Where(a => a.Assignment_Id == component.componentId).FirstOrDefault();
                            if (assignmentRecord != null)
                            {
                                activityMetaData = assignmentRecord.Grading_Settings;
                            }
                        }
                        else
                        {
                            //quiz 
                            component.maxPoint = (double)getQuizMaxPoint(component.componentId);
                        }
                        component.metaData = activityMetaData;

                        component.componentInfo = new GradebookComponentInfo()
                        {
                            activityId = activityInfo.Activity_ID,
                            activityName = activityInfo.Activity_Name,
                            activityType = activityInfo.Activity_Type_ID
                        };
                    }

                }
                else if (component.componentType == (int)GradebookComponentTypes.LIVECLASSASSESMENT)
                {

                    component.componentInfo = new GradebookComponentInfo()
                    {
                        activityId = component.componentId,
                        activityType = (int)ActivityTypes.QUIZ
                    };
                }
            }

            var batchIds = gradebookDetails.gradebookBatches.Select(a => a.batchId).ToList();
            var batchUdfDetail = getUdfValues(batchIds);
            gradebookDetails.gradebookBatches.ForEach(a =>
            {
                a.batchName = batchUdfDetail.Where(b => b.batchId == a.batchId).FirstOrDefault().batchName;
            });
            GradebookEntity gradebookDataToReturn = new GradebookEntity()
            {
                gradebookId = gradebookDetails.gradebook.GradeBook_Id,
                courseId = gradebookDetails.gradebook.Course_Id,
                batches = gradebookDetails.gradebookBatches,
                componentListing = gradebookDetails.gradebookComponents
            };

            return gradebookDataToReturn;
        }

        private IQueryable<BatchInfo> getUdfValues(List<int> batchIds)
        {
            var batchFieldId = getFieldIdForBatchUDF(dbPointer);
            var udfValues = (from udfRecord in Db.User_Defined_Fields_List_Master
                             where batchIds.Contains(udfRecord.List_Item_Id)
                             && udfRecord.Field_Id == batchFieldId
                             select new BatchInfo
                             {
                                 batchName = udfRecord.List_Item_Value,
                                 batchId = udfRecord.List_Item_Id
                             });
            return udfValues;
        }

        [HttpGet, Route("api/gradebook/getQuizMaxPoint/{quizId}")]
        public decimal getQuizMaxPoint(int quizId)
        {
            var quizMaxPoint = (from quizScore in Db.QuizScore_View
                                where quizScore.ActivityId == quizId
                                select quizScore.QuestionTotalScore).FirstOrDefault();

            return (quizMaxPoint != null) ? (decimal)quizMaxPoint : 0;
        }

        [HttpGet, Route("api/gradebook/getGradebookScoreForGivenStudent/{gradebookId}/{studentId}")]
        public StudentGradebookRecord getGradebookScoreForGivenStudent(int gradebookId, int studentId)
        {
            var batchFieldId = getFieldIdForBatchUDF(dbPointer);
            var studentBatchId = (from userMeta in Db.User_Meta_Data
                                  where userMeta.User_Id == studentId &&
                                  batchFieldId == userMeta.Field_Id
                                  select userMeta.Field_Value).FirstOrDefault();

            var gradebookComponentCollection = (from gradebookComponent in Db.GradeBook_Components
                                                where gradebookComponent.GradeBook_Id == gradebookId
                                                select new GradebookComponent()
                                                {
                                                    componentId = gradebookComponent.Component_Id,
                                                    name = gradebookComponent.Component_Name,
                                                    componentType = gradebookComponent.Component_Type,
                                                    weightage = gradebookComponent.Weightage,
                                                    batchId = gradebookComponent.Batch_Id,
                                                    parentComponentId = gradebookComponent.Parent_Component_Id,
                                                    maxPoint = gradebookComponent.Max_Points
                                                }).ToList();
            
            var batchUdfDetail = getUdfValues(new List<int> { int.Parse(studentBatchId) });

            var studentGradebookScore = (from user in Db.Users
                                         where user.User_Id == studentId
                                         select new StudentGradebookRecord()
                                         {
                                             studentId = user.User_Id,
                                             studentUserName = user.User_Name,
                                             batchId = batchUdfDetail.Where(a => a.batchId.ToString() == studentBatchId).FirstOrDefault().batchId,
                                             firstName = user.First_Name,
                                             lastName = user.Last_Name,
                                             name = user.Display_Name,
                                         }).FirstOrDefault();


            populateGradeBookScoresForStudents(gradebookId, gradebookComponentCollection, new List<StudentGradebookRecord> { studentGradebookScore });

            return studentGradebookScore;
        }

        private void populateGradeBookScoresForStudents(int gradebookId,
            List<GradebookComponent> gradebookComponentCollection, List<StudentGradebookRecord> studentList)
        {
            var studentIds = studentList.Select(s => s.studentId).ToList();

            // Fetch details on activities to query beforehand
            var activityIds = gradebookComponentCollection.Where(component => component.isActivity()).Select(c => c.componentId).ToList();
            var liveClassQuizIds = gradebookComponentCollection.Where(component => component.isLiveClass()).Select(c => c.componentId).ToList();
            var activityDetailedInfo = new List<ActivityInfo>();
            var assignmentScores = new List<GradeBookAssignmentDataObject>();
            var quizScores = new List<QuizScore_View>();
            var liveClassQuizScores = new List<GradeBookLiveClassQuizDataObject>();
            if (activityIds.Any())
            {
                activityDetailedInfo = (from activity in Db.Activities
                                        where activityIds.Contains(activity.Activity_ID)
                                        select new ActivityInfo
                                        {
                                            activityId = activity.Activity_ID,
                                            activityType = activity.Activity_Type_ID,
                                            metaInformation = activity.Activity_Meta_Information
                                        }).ToList();

                var assignmentIds = activityDetailedInfo.Where(a => a.activityType == (int)ActivityTypes.ASSIGNMENT)
                        .Select(a => a.activityId).ToList();
                if (assignmentIds.Any())
                {
                    assignmentScores = (from responseItem in Db.Question_User_Responses
                                        where assignmentIds.Contains(responseItem.Question_Collection.Question_Context_Id) &&
                                              studentIds.Contains(responseItem.User_Id) &&
                                              responseItem.Question_Collection.Question_Context_Type ==
                                              (int)QuestionCollectionContextTypes.ASSIGNMENT
                                        select new GradeBookAssignmentDataObject
                                        {
                                            User_Id = responseItem.User_Id,
                                            User_Response_MetaData = responseItem.User_Response_MetaData,
                                            Question_Context_Id = responseItem.Question_Collection.Question_Context_Id
                                        }).ToList();
                }

                var quizIds = activityDetailedInfo.Where(a => a.activityType == (int)ActivityTypes.QUIZ)
                        .Select(a => a.activityId).ToList();
                if (quizIds.Any())
                {
                    quizScores = (from quizScore in Db.QuizScore_View
                                  where quizIds.Contains(quizScore.ActivityId)
                                  select quizScore).ToList();
                }
            }
            if (liveClassQuizIds.Any())
            {
                liveClassQuizScores = LiveMicroServiceHelper.getQuizScores(liveClassQuizIds, dbPointer, accessTokenString);
            }

            var customComponentIds = gradebookComponentCollection.Where(component => component.isCustomActivity())
                .Select(c => c.componentId).ToList();
            List<GradeBook_Custom_Component_Student_Scores> studentScoreCollectionForAllStudents =
                new List<GradeBook_Custom_Component_Student_Scores>();
            if (customComponentIds.Any())
            {
                studentScoreCollectionForAllStudents = (from scoreData in Db.GradeBook_Custom_Component_Student_Scores
                                                        where customComponentIds.Contains(scoreData.Custom_Component_Id) &&
                                                              studentIds.Contains(scoreData.Student_User_Id) &&
                                                              scoreData.GradeBook_Id == gradebookId
                                                        select scoreData).ToList();
            }

            foreach (var student in studentList)
            {
                foreach (var component in gradebookComponentCollection)
                {
                    switch (component.componentType)
                    {
                        case (int)GradebookComponentTypes.CUSTOMWITHSUBCOMPONENT:
                        case (int)GradebookComponentTypes.CUSTOMACTIVITY:
                            var customComponentScore = (from scoreData in studentScoreCollectionForAllStudents
                                                        where scoreData.Custom_Component_Id == component.componentId &&
                                                              scoreData.Student_User_Id == student.studentId
                                                        select scoreData).FirstOrDefault();
                            var componentScoreDetails = new StudentGradebookComponentScore()
                            {
                                componentId = component.componentId,
                                name = component.name,
                                componentType = component.componentType,
                                weightage = component.weightage,
                                maxPoint = component.maxPoint,
                                parentComponentId = component.parentComponentId,
                                batchId = component.batchId,
                                score = null
                            };
                            if (customComponentScore != null)
                            {
                                componentScoreDetails.score = customComponentScore.Student_Score;
                                componentScoreDetails.scoreMetaData = customComponentScore.Score_Metadata;
                            }
                            student.studentScores.Add(componentScoreDetails);
                            break;

                        case (int)GradebookComponentTypes.HOMEACTIVITY:
                            var activityInfo =
                                activityDetailedInfo.FirstOrDefault(activity => activity.activityId == component.componentId);
                            if (activityInfo == null)
                            {
                                break;
                            }
                            if (activityInfo.activityType == (int)ActivityTypes.ASSIGNMENT) // check if assignment
                            {
                                var participantResponse = (from scoreData in assignmentScores
                                                           where scoreData.User_Id == student.studentId &&
                                                                 scoreData.Question_Context_Id == component.componentId
                                                           select scoreData.User_Response_MetaData).ToList();
                                student.studentScores.Add(new StudentGradebookComponentScore()
                                {
                                    componentId = component.componentId,
                                    maxPoint = component.maxPoint,
                                    parentComponentId = component.parentComponentId,
                                    name = component.name,
                                    scoreMetaData = JsonConvert.SerializeObject(participantResponse),
                                    componentType = component.componentType,
                                    weightage = component.weightage,
                                    batchId = component.batchId
                                });

                            }
                            else if (activityInfo.activityType == (int)ActivityTypes.QUIZ)
                            {
                                var scoreDetail = (from quizData in quizScores
                                                   where quizData.ActivityId == component.componentId &&
                                                   quizData.UserId == student.studentId
                                                   select quizData).FirstOrDefault();

                                var quizMetaData = activityInfo.metaInformation;
                                student.studentScores.Add(new StudentGradebookComponentScore()
                                {
                                    componentId = component.componentId,
                                    parentComponentId = component.parentComponentId,
                                    name = component.name,
                                    maxPoint = (scoreDetail != null) ? (double)scoreDetail.QuestionTotalScore : 0,
                                    scoreMetaData = null,
                                    activityMetaData = quizMetaData,
                                    componentType = component.componentType,
                                    weightage = component.weightage,
                                    batchId = component.batchId,
                                    score = (scoreDetail != null) ? (double?)scoreDetail.UserScore : null
                                });
                            }
                            break;
                        case (int)GradebookComponentTypes.LIVECLASSASSESMENT:
                            if (liveClassQuizIds.Any())
                            {
                                var participantDetails = (from quizData in liveClassQuizScores
                                                          where quizData.quizParticipant.quizId == component.componentId &&
                                                              quizData.quizParticipantAnswer.quizId == component.componentId &&
                                                               quizData.quizParticipantAnswer.participantUserName == student.studentUserName &&
                                                              quizData.quizParticipant.userName == student.studentUserName
                                                          select new QuizParticipantDetail()
                                                          {
                                                              userId = student.studentId,
                                                              participantStatus = quizData.quizParticipant.status,
                                                              isCorrect = quizData.quizParticipantAnswer.isCorrect,
                                                              questionNo = quizData.quizParticipantAnswer.questionNo,
                                                              participantAnswer = quizData.quizParticipantAnswer.answer,
                                                              timeSpent = quizData.quizParticipant.timeTaken
                                                          }).ToList();

                                student.studentScores.Add(new StudentGradebookComponentScore()
                                {
                                    componentId = component.componentId,
                                    maxPoint = component.maxPoint,
                                    parentComponentId = component.parentComponentId,
                                    name = component.name,
                                    scoreMetaData = JsonConvert.SerializeObject(participantDetails),
                                    componentType = component.componentType,
                                    weightage = component.weightage,
                                    isLiveQuiz = true,
                                    batchId = component.batchId
                                });
                            }
                            break;
                    }
                }
            }
        }

        [HttpPost, Route("api/gradebook/getStudentScoreForGradebook")]
        public List<StudentGradebookRecord> getStudentScoreForGradebook(GradebookEntity gradebook)
        {
            // get gradebookcomponents
            var gradebookComponentCollection = (from gradebookComponent in Db.GradeBook_Components
                                                where gradebookComponent.GradeBook_Id == gradebook.gradebookId
                                                select new GradebookComponent()
                                                {
                                                    componentId = gradebookComponent.Component_Id,
                                                    name = gradebookComponent.Component_Name,
                                                    componentType = gradebookComponent.Component_Type,
                                                    weightage = gradebookComponent.Weightage,
                                                    parentComponentId = gradebookComponent.Parent_Component_Id,
                                                    batchId = gradebookComponent.Batch_Id,
                                                    maxPoint = gradebookComponent.Max_Points
                                                }).ToList();

            //get all learners from batch
            var batchFieldId = getFieldIdForBatchUDF(dbPointer);
            var gradebookBatchIds = gradebook.batches.Select(b => b.batchId.ToString()).ToList();
            var batchUdfDetail = getUdfValues(gradebook.batches.Select(b => b.batchId).ToList());
            var studentList = (from skillUserMapping in Db.Skill_Users_Mapping
                               join userMeta in Db.User_Meta_Data on
                               new { userId = skillUserMapping.User_Id, fieldId = batchFieldId } equals
                               new { userId = userMeta.User_Id, fieldId = userMeta.Field_Id }
                               where skillUserMapping.Skill_ID == gradebook.courseId
                               && gradebookBatchIds.Contains(userMeta.Field_Value)
                               select new StudentGradebookRecord()
                               {
                                   studentId = userMeta.User_Id,
                                   studentUserName = userMeta.Users.User_Name,
                                   batchId = batchUdfDetail.Where(a => a.batchId.ToString() == userMeta.Field_Value).FirstOrDefault().batchId,
                                   firstName = userMeta.Users.First_Name,
                                   lastName = userMeta.Users.Last_Name,
                                   name = userMeta.Users.Display_Name
                               }).ToList();

            populateGradeBookScoresForStudents(gradebook.gradebookId, gradebookComponentCollection, studentList);
            //get scores of learners from activityIds
            return studentList;
        }

        [HttpPost, Route("api/gradebook/saveCustomComponentScoreForGradebook/{gradebookId}")]
        public bool saveCustomComponentScoreForGradebook(int gradebookId, List<StudentGradebookRecord> studentCollection)
        {
            var now = DateTime.UtcNow;
            List<GradeBook_Custom_Component_Student_Scores> studentScore = new List<GradeBook_Custom_Component_Student_Scores>();
            var existingScoreCollection = (from customComponent in Db.GradeBook_Custom_Component_Student_Scores
                                           where customComponent.GradeBook_Id == gradebookId
                                           select customComponent).ToList();

            foreach (var studentData in studentCollection)
            {

                if (studentData.studentScores.Any())
                {
                    foreach (var customComponentData in studentData.studentScores)
                    {
                        var isPresent = existingScoreCollection.Where(f => f.Custom_Component_Id == customComponentData.componentId
                        && f.Student_User_Id == studentData.studentId).FirstOrDefault();
                        if (isPresent == null)
                        {
                            var customComponentScore = Db.GradeBook_Custom_Component_Student_Scores.Create();
                            customComponentScore.GradeBook_Id = gradebookId;
                            customComponentScore.Custom_Component_Id = customComponentData.componentId;
                            customComponentScore.Student_Score = (float)customComponentData.score;
                            customComponentScore.Score_Metadata = customComponentData.scoreMetaData;
                            customComponentScore.Student_User_Id = studentData.studentId;
                            customComponentScore.Updated_On = now;
                            studentScore.Add(customComponentScore);
                        }
                        else
                        {
                            var existingScore = (from scoreInfo in Db.GradeBook_Custom_Component_Student_Scores
                                                 where scoreInfo.Custom_Component_Id == customComponentData.componentId
                                                       && scoreInfo.Student_User_Id == studentData.studentId
                                                 select scoreInfo).FirstOrDefault();

                            existingScore.Score_Metadata = customComponentData.scoreMetaData;
                            existingScore.Student_Score = (float)customComponentData.score;
                            existingScore.Updated_On = now;
                            Db.SaveChanges();
                        }

                    }
                    Db.GradeBook_Custom_Component_Student_Scores.AddRange(studentScore);
                }
                else
                {
                    var studentExistiongScoreCollection = existingScoreCollection.Where(a => a.Custom_Component_Id == studentData.componentId && a.Student_User_Id == studentData.studentId).ToList();
                    Db.GradeBook_Custom_Component_Student_Scores.RemoveRange(studentExistiongScoreCollection);
                }

            }
            Db.GradeBook_Custom_Component_Student_Scores.AddRange(studentScore);
            Db.SaveChanges();

            return true;
        }

        [HttpGet, Route("api/gradebook/deleteGradebookComponent/{gradebookId}/{componentId}")]
        public bool deleteGradebookComponent(int gradebookId, int componentId)
        {

            var componentsToDelete = (from componentItem in Db.GradeBook_Components
                                      where componentItem.GradeBook_Id == gradebookId && (
                                          componentItem.Component_Id == componentId ||
                                          componentItem.Parent_Component_Id == componentId)
                                      select componentItem).ToList();

            var componentIds = componentsToDelete.Select(s => s.Component_Id).ToList();
            var componentScoresToDelete = (from componentStudentScore in Db.GradeBook_Custom_Component_Student_Scores
                                           where componentIds.Contains(componentStudentScore.Custom_Component_Id) &&
                                               componentStudentScore.GradeBook_Id == gradebookId
                                           select componentStudentScore).ToList();

            Db.GradeBook_Custom_Component_Student_Scores.RemoveRange(componentScoresToDelete);
            Db.GradeBook_Components.RemoveRange(componentsToDelete);

            Db.SaveChanges();
            return true;
        }

        [HttpGet, Route("api/gradebook/deleteGradebook/{gradebookId}")]
        public bool deleteGradebook(int gradebookId, int componentId)
        {
            var gradebookDataToDelete = (from gradebook in Db.GradeBooks
                                         select new
                                         {
                                             gradebook,
                                             gradebook.GradeBook_Batches,
                                             gradebook.GradeBook_Components,
                                             gradebook.GradeBook_Custom_Component_Student_Scores
                                         }).FirstOrDefault();

            var toSave = false;
            if (gradebookDataToDelete != null)
            {
                Db.GradeBook_Custom_Component_Student_Scores.RemoveRange(gradebookDataToDelete.GradeBook_Custom_Component_Student_Scores);
                Db.GradeBook_Components.RemoveRange(gradebookDataToDelete.GradeBook_Components);
                Db.GradeBook_Batches.RemoveRange(gradebookDataToDelete.GradeBook_Batches);
                Db.GradeBooks.Remove(gradebookDataToDelete.gradebook);
                toSave = true;
            }

            if (toSave)
            {
                Db.SaveChanges();
            }
            return true;
        }

        [HttpPost, Route("api/gradebook/addGradebookComponent")]
        public object addGradebookComponent(GradebookComponent toSave)
        {
            var now = DateTime.UtcNow;

            // Check for existing component
            var existingComponent = (from component in Db.GradeBook_Components
                                     where component.GradeBook_Id == toSave.gradebookId &&
                                     component.Component_Key == toSave.componentKey
                                     select component).FirstOrDefault();

            if (existingComponent == null)
            {
                // adding new component 
                existingComponent = Db.GradeBook_Components.Create();
                existingComponent.GradeBook_Id = toSave.gradebookId;
                if (toSave.componentType == (int)GradebookComponentTypes.CUSTOMACTIVITY ||
                    toSave.componentType == (int)GradebookComponentTypes.CUSTOMWITHSUBCOMPONENT)
                {
                    var customComponentIds = (from components in Db.GradeBook_Components
                                              where (components.Component_Type == (int)GradebookComponentTypes.CUSTOMACTIVITY ||
                                                     components.Component_Type == (int)GradebookComponentTypes.CUSTOMWITHSUBCOMPONENT)
                                              select components.Component_Id).ToList();
                    var lastCustomComponentId = customComponentIds.Any() ? customComponentIds.Max() : 20000; // FIX ME
                    existingComponent.Component_Id = lastCustomComponentId + 1;
                }
                else
                {
                    if (toSave.componentId == 0)
                    {
                        return 0;
                    }
                    existingComponent.Component_Id = toSave.componentId;
                }
                Db.GradeBook_Components.Add(existingComponent);
            }
            else
            {
                existingComponent.Component_Id = toSave.componentId;
            }

            existingComponent.Weightage = (float)toSave.weightage;
            existingComponent.Component_Key = toSave.componentKey;
            existingComponent.Component_Type = toSave.componentType;
            existingComponent.Component_Name = toSave.name;
            existingComponent.Component_MetaData = toSave.metaData;
            existingComponent.Parent_Component_Id = toSave.parentComponentId;
            existingComponent.Batch_Id = toSave.batchId;
            existingComponent.Max_Points = (float)toSave.maxPoint;
            existingComponent.Updated_On = now;
            Db.SaveChanges();
            return new { componentId = existingComponent.Component_Id, componentKey = existingComponent.Component_Key };
        }

        [HttpGet, Route("api/gradebook/getLaunchedActivitiesUnderSkill")]
        public List<GradebookComponentInfo> getLaunchedActivitiesUnderBatches()
        {
            int skillId = int.TryParse(Request.GetQueryString("skillId"), out skillId) ? skillId : 0;

            var assessmentTypes = new List<int> { (int)ActivityTypes.ASSIGNMENT, (int)ActivityTypes.QUIZ };
            var launchedActivities = (from module in Db.Modules
                                      join moduleActivity in Db.Module_Activities_Mapping on
                                      module.Module_ID equals moduleActivity.Module_ID
                                      join activity in Db.Activities on moduleActivity.Activity_ID equals activity.Activity_ID
                                      where assessmentTypes.Contains(activity.Activity_Type_ID) && module.Skill_ID == skillId
                                      && (module.Module_Type == (int)ModuleTypes.SELFPACED && (module.Module_State == (int)ModuleStates.PUBLISHED || module.Module_State == (int)ModuleStates.REPUBLISHED || module.Module_State == (int)ModuleStates.COMPLETED))
                                      select new GradebookComponentInfo()
                                      {
                                          activityId = moduleActivity.Activity_ID,
                                          activityType = activity.Activity_Type_ID,
                                          activityName = activity.Activity_Name,
                                          metaData = activity.Assignments.Grading_Settings,
                                          lessonId = moduleActivity.Module_ID,
                                          lessonName = moduleActivity.Modules.Module_Name
                                      }).ToList().DistinctBy(obj => obj.activityId).ToList();
            return launchedActivities;
        }

        [HttpGet, Route("api/gradebook/getLaunchedLiveClassesUnderSkill")]
        public List<GradebookLiveClassComponentInfo> getLaunchedLiveClassesUnderSkill()
        {
            int skillId = int.TryParse(Request.GetQueryString("skillId"), out skillId) ? skillId : 0;
            var gradeBookLiveClassComponentList = new List<GradebookLiveClassComponentInfo>();
            var launchedLiveClassUnderBatches = (from module in Db.Modules
                                                 where module.Module_Type == (int)ModuleTypes.LIVE
                                                 && module.Skill_ID == skillId
                                                 select new GradebookLiveClassComponentInfo()
                                                 {
                                                     liveClassId = (int)module.Module_LessonId,
                                                     className = module.Module_Name,
                                                     metaData = module.Module_Metadata,
                                                     lessonId = module.Module_ID,
                                                     lessonName = module.Module_Name
                                                 }).ToList();
            var liveClassIds = launchedLiveClassUnderBatches.Select(activities => activities.liveClassId).Distinct().ToList();
            var quizDetailsFromAPI = LiveMicroServiceHelper.getLiveSessionLaunchedQuizzes(liveClassIds, dbPointer, accessTokenString);
            if (quizDetailsFromAPI.Count > 0)
            {
                launchedLiveClassUnderBatches.ForEach(liveClass =>
                {
                    var quizDetail = quizDetailsFromAPI.Where(quiz => quiz.liveSessionId == liveClass.liveClassId).Select(quiz => quiz.quizDetails).FirstOrDefault();
                    if (quizDetail != null)
                    {
                        foreach (var currentQuiz in quizDetail)
                        {
                            LiveClassQuizMaxScore scoreData = new LiveClassQuizMaxScore();
                            scoreData.maxPoints = currentQuiz.score;
                            var gradeBookLiveClassComponent = new GradebookLiveClassComponentInfo();
                            gradeBookLiveClassComponent.liveClassId = liveClass.liveClassId;
                            gradeBookLiveClassComponent.activityId = currentQuiz.quizId;
                            gradeBookLiveClassComponent.activityName = currentQuiz.quizTitle;
                            gradeBookLiveClassComponent.className = liveClass.className;
                            gradeBookLiveClassComponent.lessonId = liveClass.lessonId;
                            gradeBookLiveClassComponent.metaData = JsonConvert.SerializeObject(scoreData);
                            gradeBookLiveClassComponent.lessonName = liveClass.lessonName;
                            gradeBookLiveClassComponentList.Add(gradeBookLiveClassComponent);
                        }
                    }

                });
            }

            return gradeBookLiveClassComponentList;
        }


        [HttpGet, Route("api/gradebook/publishGradebook/{gradebookId}")]
        public bool publishGradebook(int gradebookId)
        {
            var existingGradebook = Db.GradeBooks.Find(gradebookId);
            if (existingGradebook != null)
            {
                var now = DateTime.UtcNow;
                existingGradebook.Last_Run_Date = now;
                existingGradebook.Updated_On = now;
                existingGradebook.Status = (int)GradebookStatus.PUBLISHED;

                Db.SaveChanges();
            }
            return true;
        }



        [HttpPost, Route("api/gradebook/publishCertificateForGradebook")]
        public bool publishCertificateForGradebook(CertificatePublishRequest certificatePublishRequest)
        {
            var existingGradebook = Db.GradeBooks.Find(certificatePublishRequest.gradeBookId);
            if (existingGradebook != null)
            {
                var now = DateTime.UtcNow;
                existingGradebook.Updated_On = now;
                existingGradebook.Is_Certificate_Published = true;
                existingGradebook.Certificate_Published_On = now;
                Db.SaveChanges();
            }
            return true;
        }

        [HttpGet, Route("api/gradebook/getBatches")]
        public List<BatchInfo> getBatches()
        {
            var batchFieldId = getFieldIdForBatchUDF(dbPointer);
            var batches = (from udf in Db.User_Defined_Fields_List_Master
                           where udf.Field_Id == batchFieldId
                           select new BatchInfo
                           {
                               batchId = udf.List_Item_Id,
                               batchName = udf.List_Item_Value
                           }).ToList();
            return batches;
        }


        /*private void sendCertificatesToStudents(int courseId, CertificatePublishRequest certificatePublishRequest)
        {
            var emailTypePref = DBEntityHelper.getEmailTypePreference((int)EmailTemplateTypes.CERTIFICATE_PUBLISHED, Db);
            if ((bool)emailTypePref.isEnabled)
            {
                var studentIds = certificatePublishRequest.studentGradeList.Select(a => a.studentId).ToList();

                var studentDetails = (from user in Db.Users
                                      where studentIds.Contains(user.User_Id) && !string.IsNullOrEmpty(user.Email)
                                      select new User
                                      {
                                          UserId = user.User_Id,
                                          UserName = user.User_Name,
                                          Email = user.Email,
                                          FirstName = user.First_Name,
                                          LastName = user.Last_Name
                                      }).ToList();

                if (studentDetails.Any())
                {
                    var certificatesAvailable = (from certificateDesign in Db.Certificate_Designs
                                                 select new CertificateDesign
                                                 {
                                                     templateId = certificateDesign.Template_Id,
                                                     name = certificateDesign.Template_Name,
                                                     templateUrl = certificateDesign.Template_Url,
                                                     thumbnailImageUrl = certificateDesign.Thumbnail_Image_Url,
                                                     designConfiguration = certificateDesign.Design_Configuration
                                                 }).ToList();



                    if (certificatesAvailable.Any())
                    {
                        var courseCertificates = new List<CertificateDesign>();
                        certificatesAvailable.ForEach(certificate =>
                        {
                            var designConfigObject = JsonConvert.DeserializeObject<CertificateDesignConfiguration>(certificate.designConfiguration);
                            if (designConfigObject.courseId == courseId)
                            {
                                courseCertificates.Add(certificate);
                            }
                        });
                        if (courseCertificates.Any())
                        {
                            var orgInfo = (from dbOrgInfo in Db.Organization_Information
                                           select new
                                           {
                                               dbOrgInfo.Email_Title,
                                               dbOrgInfo.Email_From_Address
                                           }).First();

                            var gradeBookRecord = (from gradebook in Db.GradeBooks where gradebook.GradeBook_Id == certificatePublishRequest.gradeBookId select gradebook).FirstOrDefault();

                            DateTime issuedDate = (gradeBookRecord != null) ? (DateTime)gradeBookRecord.Certificate_Published_On : DateTime.Now;

                            EmailHelper emailHelper = new EmailHelper(emailTypePref, orgInfo.Email_Title, orgInfo.Email_From_Address);
                            var courseDetail = Db.Skills.Find(courseId);

                            Task.Run(() =>
                            {
                                using (var awsEmailClient = new AmazonSimpleEmailServiceClient(RegionEndpoint.USWest2))
                                {
                                    Parallel.ForEach(certificatePublishRequest.studentGradeList, studentGrade =>
                                    {
                                        courseCertificates.ForEach(certificate =>
                                        {
                                            var designConfigObject = JsonConvert.DeserializeObject<CertificateDesignConfiguration>(certificate.designConfiguration);
                                            var studentDetail = studentDetails.Where(a => a.UserId == studentGrade.studentId).FirstOrDefault();
                                            if (designConfigObject.grades.Contains(studentGrade.gradeValue) && studentDetail != null)
                                            {
                                                var certificateObject = new CertificatePublishedNotificationData
                                                {
                                                    courseName = courseDetail.Skill_Name,
                                                    learnerFirstName = studentDetail.FirstName,
                                                    learnerLastName = studentDetail.LastName,
                                                    emailId = studentDetail.Email,
                                                    userId = studentDetail.UserId
                                                };
                                                var bodyText = designConfigObject.body;
                                                bodyText = bodyText.Replace("{userName}", $"{certificateObject.learnerFirstName} {certificateObject.learnerLastName}").Replace("{courseName}", certificateObject.courseName).Replace("{issuedDate}", issuedDate.ToString("dd MMM,yyyy"));
                                                designConfigObject.body = bodyText;
                                                designConfigObject.uniqueId = $"{studentDetail.UserId}-{gradeBookRecord.GradeBook_Id}-{issuedDate.ToString("yyyy-MM-dd")}";
                                                var responseStream = DBEntityHelper.getCertificate(designConfigObject, certificate);
                                                var certificateName = $"{certificateObject.courseName}-{designConfigObject.heading}{certificateObject.learnerFirstName}{certificateObject.learnerLastName}";
                                                var attachment = new Attachment(responseStream, $"{certificateName}.pdf");
                                                var imageStreamObject = convertPdfToImageStream(responseStream, certificateName.Replace(" ", ""));
                                                string temporaryFilePath = imageStreamObject.temporaryFilePath;
                                                var imageAttachment = new Attachment(imageStreamObject.imageStream, temporaryFilePath);
                                                imageAttachment.ContentDisposition.Inline = true;
                                                imageStreamObject.imageStream.Close();
                                                emailHelper.sendEmail(new List<EmailRecipients>()
                                                {
                                                new EmailRecipients
                                                {
                                                    displayName = $"{certificateObject.learnerFirstName} {certificateObject.learnerLastName}",
                                                    emailAddress = certificateObject.emailId
                                                }
                                                }, certificateObject, new List<Attachment> { attachment, imageAttachment });

                                                if (!string.IsNullOrEmpty(temporaryFilePath))
                                                {
                                                    AppHelpers.deleteTemporaryFileInThread(temporaryFilePath);
                                                }
                                            }
                                        });
                                    });
                                }

                                using (var Db = new Skilltron_ClientConnection(dbPointer))
                                {
                                    var existingCretificates = (from userCertificate in Db.User_Certificates
                                                                where userCertificate.Certificate_Entity_Id
                                                                == gradeBookRecord.GradeBook_Id
                                                                select userCertificate).ToList();

                                    certificatePublishRequest.studentGradeList.ForEach(grade =>
                                    {
                                        var existingRecord = existingCretificates.Where(a => a.User_Id == grade.studentId).FirstOrDefault();
                                        if (existingRecord == null)
                                        {
                                            DBEntityHelper.generateCertificateForUser(Db, grade.studentId, dbPointer,
                                                new CertificateRequestObject
                                                {
                                                    courseId = gradeBookRecord.Course_Id,
                                                    grade = grade.gradeValue,
                                                    gradeBookId = gradeBookRecord.GradeBook_Id
                                                },
                                                false);
                                        }
                                    });
                                }
                            });
                        }
                    }
                }
            }
        }*/


        private int getFieldIdForBatchUDF(string dbPointer)
        {
            var udfBatchFieldId = 0;
            var settingValue = DBEntityHelper.getApplicationSetting((int)ApplicationSettingTypes.GRADEBOOK_CONFIG, Db);
            if (settingValue != null)
            {
                if (!string.IsNullOrEmpty(settingValue.Setting_Value))
                {
                    var configObject = JsonConvert.DeserializeObject<GradebookConfig>(settingValue.Setting_Value);
                    udfBatchFieldId = configObject.fieldIdForBatch;
                }
            }
            return udfBatchFieldId;
        }
        
    }
}