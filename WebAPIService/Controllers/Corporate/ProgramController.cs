using DisprzCommonLibrary.Extensions;
using DisprzCommonLibrary.Models.Enums;
using DisprzLibrary.NetFramework.CustomConfigurationProvider;
using Microsoft.Ajax.Utilities;
using Newtonsoft.Json;
using Newtonsoft.Json.Serialization;
using System;
using System.Collections.Generic;
using System.Configuration;
using System.Data;
using System.Linq;
using System.Net;
using System.Net.Http;
using System.Text;
using System.Threading.Tasks;
using System.Web.Http;
using WebApiService.AppClasses.Authentication;
using WebApiService.AppClasses.Authorization;
using WebApiService.AppClasses.Authorization.Program;
using WebApiService.AppClasses.Authorization.User;
using WebApiService.AppClasses.Enums;
using WebApiService.AppClasses.Helpers;
using WebApiService.Controllers.Common;
using WebApiService.DbModels;
using WebApiService.DTOs;
using WebApiService.DTOs.Common;
using WebApiService.DTOs.Corporate;
using WebApiService.Errors;
using WebApiService.Models;
using WebApiService.Utils;

namespace WebApiService.Controllers.Corporate
{
    [SkilltronAuthFilter]
    public class ProgramController : AppApiController
    {
        [HttpGet, Route("api/program/getAllPrograms")]
        public List<ProgramEntity> getAllPrograms()
        {
            var programs = (from program in Db.Programs
                            select new ProgramEntity
                            {
                                programId = program.Program_Id,
                                name = program.Program_Name,
                                description = program.Program_Description,
                                deliveryModel = program.Delivery_Model,
                                imageUrl = program.Program_Image_Url
                            }).ToList();
            programs = programs.OrderByDescending(p => p.programId).ToList();
            var ioHelper = AppHelpers.getIoHelper();
            programs.ForEach(program => program.imageUrl = ioHelper.getAbsoluteUrl(program.imageUrl, false));

            return programs;
        }
        [IsUserHasAccessToProgram]
        [HttpGet, Route("api/program/deleteEmptyProgram/{programId}")]
        public bool deleteEmptyProgram(int programId)
        {
            var programRecord = Db.Programs.Find(programId);
            if (programRecord != null)
            {
                Db.Programs.Remove(programRecord);
            }
            Db.SaveChanges();
            return true;
        }

        [HttpGet, Route("api/program/getProgramsForSkillMaster")]
        public List<ProgramEntity> getProgramsForSkillMaster()
        {
            var programs = DBEntityHelper.getProgramsForSkillMaster(Db, userId);
            return programs;
        }

        [HttpGet, Route("api/program/getProgramsForLearner")]
        public List<ProgramEntity> getProgramsForLearner()
        {
            var programs = DBEntityHelper.getProgramsForLearner(Db, userId);
            return programs;
        }

        [HttpGet, Route("api/program/getProgramsForTeacher")]
        public List<ProgramEntity> getProgramsForTeacher()
        {
            var ioHelper = AppHelpers.getIoHelper();


            var coursePrograms = (from courseUser in Db.Course_User_Mapping
                                  where courseUser.User_Id.Equals(userId) &&
                                        courseUser.User_Context_Id.Equals((int)UserContexts.TEACHER)
                                  select new
                                  {
                                      programId = courseUser.Courses.Program_Id,
                                      courseId = courseUser.Course_ID
                                  }).ToList().Distinct().ToList(); // Check this with Jaffer

            var batchCoursePrograms = (from batchesUserMapping in Db.Batches_User_Mapping
                                       where batchesUserMapping.User_Id.Equals(userId) &&
                                             batchesUserMapping.User_Context_Id.Equals((int)UserContexts.TEACHER)
                                       select new
                                       {
                                           programId = batchesUserMapping.Courses.Program_Id,
                                           courseId = batchesUserMapping.Course_ID
                                       }).ToList().Distinct();
            foreach (var program in batchCoursePrograms)
            {
                if (coursePrograms.Any(p => p.courseId == program.courseId && p.programId == program.programId))
                {
                    // continue
                }
                else
                {
                    coursePrograms.Add(program);
                }
            }

            var skillsProgramIds = coursePrograms.Select(s => s.programId).Distinct();

            var programs = Db.Programs.Where(pgm => skillsProgramIds.Contains(pgm.Program_Id) ||
                                                    pgm.Program_Created_By == userId)
                .DistinctBy(s => s.Program_Id)
                .ToList()
                .Select(s => new ProgramEntity()
                {
                    name = s.Program_Name,
                    programId = s.Program_Id,
                    imageUrl = ioHelper.getAbsoluteUrl(s.Program_Image_Url, false),
                    skillCount = coursePrograms.Count(k => k.programId == s.Program_Id),
                    deliveryModel = s.Delivery_Model
                }).ToList();
            programs = programs.OrderBy(p => p.programId).ToList();
            return programs;
        }

        [HttpGet, Route("api/program/getProgramsForStudent")]
        public List<ProgramEntity> getProgramsForStudent()
        {
            var ioHelper = AppHelpers.getIoHelper();


            var programs = (from batchusermapping in Db.Batches_User_Mapping
                            where batchusermapping.User_Id == userId
                            select new
                            {
                                batchusermapping.Courses.Programs.Program_Id,
                                batchusermapping.Courses.Programs.Program_Name,
                                imageUrl = batchusermapping.Courses.Programs.Program_Image_Url,
                                batchusermapping.Courses.Programs.Delivery_Model,
                                coursesCount = 0
                            }).ToList();

            var distinctPrograms = programs.DistinctBy(p => p.Program_Id);
            return distinctPrograms.Select(program => new ProgramEntity
            {
                programId = program.Program_Id,
                imageUrl = ioHelper.getAbsoluteUrl(program.imageUrl, false),
                skillCount = programs.Count(p => p.Program_Id == program.Program_Id),
                name = program.Program_Name,
                deliveryModel = program.Delivery_Model
            }).ToList();
        }

        [IsUserHasAccessToProgram]
        [HttpGet, Route("api/program/getProgramData/{id}")]
        public ProgramEntity getProgramData(int id)
        {
            var ioHelper = AppHelpers.getIoHelper();
            var program = Db.Programs.Find(id);
            var result = new ProgramEntity()
            {
                name = program.Program_Name,
                description = program.Program_Description,
                programId = program.Program_Id,
                imageUrl = ioHelper.getAbsoluteUrl(program.Program_Image_Url, false),
                programCategoryId = program.Program_Category_Id,
                skillCount = program.Program_Skills_Count,
                deliveryModel = program.Delivery_Model
            };
            return result;
        }


        [HttpPost, Route("api/program/parseProgramsToImport/{userLanguage}")] //Request body contains binary data and URL params are used for business logic.
        public async Task<HttpResponseMessage> parseProgramsToImport(string userLanguage)
        {
            if (!Request.Content.IsMimeMultipartContent())
                throw new System.Web.Http.HttpResponseException(HttpStatusCode.UnsupportedMediaType);
            var provider = new MultipartMemoryStreamProvider();
            await Request.Content.ReadAsMultipartAsync(provider);
            var file = provider.Contents[0]; // Taking the first file
            string fileName = file.Headers.ContentDisposition.FileName.Trim('\"');
            var buffer = await file.ReadAsStreamAsync();
            var response = new List<dynamic>();
            if (buffer == null)
            {
                return Request.CreateErrorResponse(HttpStatusCode.OK, JsonConvert.SerializeObject(response));
                // The file might be corrupt or empty so return empty users list
            }
            AppHelpers.validateMultiExtension(fileName);
            string[] fileDetails = fileName.Split('.');
            var fileType = fileDetails.Last().ToLower();
            if (!AppHelpers.validWithSignature(fileType, buffer, Db, FileUploadTypes.Import))
            {
                throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, "", "Malicious file found");
            }
            var userLang = userLanguage == "ar" ? userLanguage : "en";
            var localizeTextMaster = LocalizeTextHelper.GetLocalizedJsonDataAsync(userLang, dbPointer).Result;
            var programNameLocale = localizeTextMaster.GetLocaleText("admin.liveClassDashboard.dashboardView.programNameColumnHeading").Trim();
            var programCategoryLocale = localizeTextMaster.GetLocaleText("programsView.creation.programCategoryFieldName").Trim();
            var skillNameLocale = localizeTextMaster.GetLocaleText("skillsView.creation.skillNameField").Trim();
            var availableSkillsWithProgramName = (from skill in Db.Skills
                                                  join program in Db.Programs
                                                  on skill.Program_Id equals program.Program_Id
                                                  select new
                                                  {
                                                      programName = program.Program_Name,
                                                      skillName = skill.Skill_Name
                                                  }).ToList();

            var programCategories = DBEntityHelper.getAvailableProgramCategories(Db);
            var dataset = AppHelpers.readExcel(buffer);
            if (dataset.Tables.Count == 0 || dataset.Tables[0].Rows.Count == 0)
            {
                throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, "EMPTY_EXCEL", "Input file did not contain any data to import from.");
                // The file might be corrupt or empty so return empty users list
            }
            try
            {
                int i = 0;
                foreach (DataRow dr in dataset.Tables[0].Rows)
                {
                    var currentRowProgramName = dr[programNameLocale].ToString().Trim() ;
                    var currentRowCategoryName = dr[programCategoryLocale].ToString().Trim();
                    var currentRowSkillName = dr[skillNameLocale].ToString().Trim();
                    bool isDuplicate = false;     //defaulting to unique skill

                    var skillRecordMatches = availableSkillsWithProgramName.Where(
                                                        a => a.programName != null && a.programName.ToLower() == currentRowProgramName.ToLower() &&
                                                             a.skillName != null && a.skillName.ToLower() == currentRowSkillName.ToLower()).FirstOrDefault();
                    var isSystemGeneratedCategory = programCategories.Any(pc => pc.isSystemGenerated && !string.IsNullOrEmpty(currentRowCategoryName) && pc.categoryName.ToLower() == currentRowCategoryName.ToLower());

                    if (skillRecordMatches != null)
                    {
                        isDuplicate = true;      // duplicate skill
                    }
                    if(currentRowProgramName != ""){
                      response.Add(new
                      {
                        rowId = i++,
                        programName = currentRowProgramName,
                        categoryName = currentRowCategoryName,
                        skillName = currentRowSkillName,
                        isDuplicateSkill = isDuplicate,
                        isSystemGeneratedCategory = isSystemGeneratedCategory
                       });
                    }
                }
            }
            catch (Exception ex)
            {
                return Request.CreateErrorResponse(HttpStatusCode.InternalServerError, JsonConvert.SerializeObject(ex));
            }

            return Request.CreateResponse(HttpStatusCode.OK,
                JsonConvert.SerializeObject(response, new JsonSerializerSettings
                {
                    ContractResolver = new CamelCasePropertyNamesContractResolver()
                }));
        }



        [HttpPost, Route("api/program/importProgramsSkills")]
        public bool importProgramsSkills(ProgramImportRequest programsList)
        {
            var availablePrograms = (from program in Db.Programs select program).ToList();
            var availableSkills = (from skill in Db.Skills select skill).ToList();
            var availableProgramCategory = DBEntityHelper.getAvailableProgramCategories(Db);
            var userRoles = DBEntityHelper.getRolesForUserContext(Db, (int)UserContexts.SKILLMASTER);
            foreach (var row in programsList.programImports)
            {
                var programRecord = availablePrograms.Where(a => a.Program_Name.ToLower() == row.programName.ToLower()).FirstOrDefault();
                var skillRecordMatches = availableSkills.Where(a => a.Skill_Name.ToLower() == row.skillName.ToLower()).ToList();
                var category = availableProgramCategory.Where(a => a.categoryName.ToLower() == row.categoryName.ToLower()).FirstOrDefault();
                if (programRecord == null)
                {
                    var newprogram = Db.Programs.Create();
                    newprogram.Program_Category_Id = (category != null) ? category.categoryId : 0;
                    newprogram.Program_Name = row.programName?.Trim();
                    newprogram.Program_Description = ""; // Setting desc as ""
                    newprogram.Program_Image_Url = "";
                    newprogram.Program_Created_By = userId;
                    newprogram.Updated_On = DateTime.UtcNow;
                    newprogram.Program_Metadata = "";
                    newprogram.Program_Type = (int)ProgramTypes.WORKSPACE;
                    Db.Programs.Add(newprogram);
                    Db.SaveChanges();
                    availablePrograms.Add(newprogram);
                    if (!string.IsNullOrWhiteSpace(row.skillName))
                    {
                        createNewSkill(newprogram.Program_Id, (int)UserContexts.SKILLMASTER, userRoles.First().roleName, row);
                    }
                }
                else
                {
                    if(!string.IsNullOrWhiteSpace(row.skillName))
                    {
                        createNewSkill(programRecord.Program_Id, (int)UserContexts.SKILLMASTER, userRoles.First().roleName, row);
                    }
                }
            }
            return true;
        }

        private void createNewSkill(int programId, int userContext, string roleName, ProgramImport programImport)
        {
            var newSkill = Db.Skills.Create();
            newSkill.Skill_Name = programImport.skillName?.Trim();
            newSkill.Skill_Description = "";
            newSkill.Skill_Image_URL = "";
            newSkill.Skill_Created_By = userId;
            newSkill.Skill_CourseId = 0;
            newSkill.Program_Id = programId;
            newSkill.Updated_On = DateTime.UtcNow;
            Db.Skills.Add(newSkill);
            Db.SaveChanges();

            var createdSkillId = newSkill.Skill_ID;
            var skillCreatorMapping = Db.Skill_Users_Mapping.Create();
            skillCreatorMapping.Skill_ID = createdSkillId;
            skillCreatorMapping.User_Id = userId;
            skillCreatorMapping.User_Context_Id = userContext;
            skillCreatorMapping.Skill_User_Role_Name = roleName;
            skillCreatorMapping.Current_Competency_Level = 0; // Setting default value
            skillCreatorMapping.Updated_On = DateTime.UtcNow;
            Db.Skill_Users_Mapping.Add(skillCreatorMapping);
            Db.SaveChanges();

            TaskWithContext.Run(() =>
            {
                DBEntityHelper.addSuperAdminsToSkill(dbPointer, userId, newSkill.Skill_ID, currLanguage);
            });
        }

        [HttpPost, Route("api/program/saveProgram")]
        public int saveProgram(ProgramEntity programEntity)
        {
            if (!AccessHelper.canUserCreatePrograms())
            {
                throw AppHelpers.getHttpException(HttpStatusCode.Unauthorized, "", "Unauthorized action");
            }
            if (programEntity.imageUrl.IsValidUrl())
            {
                throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, APIResponseErrors.DIS_Common_010.ErrorCode, APIResponseErrors.DIS_Common_010.Message);
            }
            AppHelpers.ValidateRequestforFormulaInjection(programEntity);
            Programs programData;
            if (programEntity.programId == 0)
            {
                programData = Db.Programs.Create();
                programData.Program_Created_By = userId;
                programData.Program_Metadata = ""; // This field will be empty for now
                programData.Program_Type = programEntity.programType;
                Db.Programs.Add(programData);
            }
            else
            {
                programData = Db.Programs.Find(programEntity.programId);
                if (!String.IsNullOrEmpty(programData.Program_Image_Url))
                {
                    // TODO: Perform delete of all poster/th variations of programData.Program_Image_Url

                    AppHelpers.getIoHelper().deleteFilesFromBlobPath(programData.Program_Image_Url, false, false);
                    if (programData.Program_Image_Url.EndsWith(".png"))
                    {

                        AppHelpers.getIoHelper().deleteFilesFromBlobPath(programData.Program_Image_Url.Replace(".png", "_Poster.png"), false, false);
                        AppHelpers.getIoHelper().deleteFilesFromBlobPath(programData.Program_Image_Url.Replace(".png", "_Poster_Mobile.png"), false, false);
                        AppHelpers.getIoHelper().deleteFilesFromBlobPath(programData.Program_Image_Url.Replace(".png", "_th.png"), false, false);
                    }
                    else
                    {
                        AppHelpers.getIoHelper().deleteFilesFromBlobPath(programData.Program_Image_Url.Replace(".jpg", "_Poster.jpg"), false, false);
                        AppHelpers.getIoHelper().deleteFilesFromBlobPath(programData.Program_Image_Url.Replace(".jpg", "_Poster_Mobile.jpg"), false, false);
                        AppHelpers.getIoHelper().deleteFilesFromBlobPath(programData.Program_Image_Url.Replace(".jpg", "_th.jpg"), false, false);

                    }
                    programData.Program_Image_Url = "";
                }
            }
            programData.Program_Name = programEntity.name?.Trim();
            programData.Program_Description = programEntity.description ?? "";
            programData.Delivery_Model = programEntity.deliveryModel;
            programData.Program_Category_Id = programEntity.programCategoryId;
            programData.Updated_On = DateTime.UtcNow;

            //Saving skill image to Blob
            if (!String.IsNullOrEmpty(programEntity.imageUrl))
            {
                programData.Program_Image_Url = programEntity.imageUrl;
            }

            Db.SaveChanges();

            return programData.Program_Id;
        }

        // TODO: OUTER JOIN IN Query can be removed
        [HttpGet, Route("api/program/getAllUsersUnderProgram/{id}")]
        public List<Dictionary<string, string>> getAllUsersUnderProgram(int id)
        {
            var ioHelper = AppHelpers.getIoHelper();
            var users = (from user in Db.Users
                         join skillUserMapping in Db.Skill_Users_Mapping on user.User_Id equals skillUserMapping.User_Id into
                             skillUserMappings
                         from skUserMapping in skillUserMappings.DefaultIfEmpty()
                         join skill in Db.Skills on skUserMapping.Skill_ID equals skill.Skill_ID
                         where skill.Program_Id == id
                         select new UserWithMetaData
                         {
                             UserId = user.User_Id,
                             userMetaDataItems = user.User_Meta_Data.ToList(),
                             UserName = user.User_Name,
                             FirstName = user.First_Name,
                             LastName = user.Last_Name,
                             Email = user.Email,
                             RoleName = skUserMapping.Skill_User_Role_Name,
                             ProfilePic = user.Profile_Pic,
                             userProfileLinks = user.User_Profile_Links,
                         }).DistinctBy(s => new { userId = s.UserId, roleName = s.RoleName }).ToList();
            users.ForEach(s =>
            {
                s.ProfilePic = ioHelper.getAbsoluteUrl(s.ProfilePic, false);
            });

            List<Dictionary<string, string>> usersList = DBEntityHelper.packageAsUserList(dbPointer, users, Db);
            return usersList;
        }

        //[DoesUserHasTrainerContext]
        //This API is needed for learner flow in personalised skills widget
        [HttpGet, Route("api/program/getAvailableProgramCategories")]
        public List<ProgramCategory> getAvailableProgramCategories()
        {
            return DBEntityHelper.getAvailableProgramCategories(Db);
        }

        [HttpGet, Route("api/program/getbatchLevelSurveyTemplate/{programId}")]
        public List<SurveyTemplate> getbatchLevelSurveyTemplate(int programId)
        {
            var launchedLessonsUnderProgram = (from lessons in Db.Lessons
                                               join lessonExecution in Db.Lesson_Execution
                                               on lessons.Lesson_Id equals lessonExecution.Lesson_Plans.Lesson_Id
                                               where lessons.Courses.Program_Id == programId && lessonExecution.Is_Launched == true
                                               select new
                                               {
                                                   lessons.Lesson_Name,
                                                   lessons.Courses.Course_Name,
                                                   lessons.Lesson_Id
                                               }).ToList().Distinct();

            var launchedLessonIdsUnderProgram = launchedLessonsUnderProgram.Select(a => a.Lesson_Id);

            var template = (from surveyTemplate in Db.Feedback_Collection
                            where launchedLessonIdsUnderProgram.Contains(surveyTemplate.Feedback_Context_Id) && surveyTemplate.Feedback_Context_Type == (int)FeedbackContextTypes.LESSON
                            select new SurveyTemplate
                            {
                                contextId = surveyTemplate.Feedback_Context_Id,
                                contextType = surveyTemplate.Feedback_Context_Type,
                                feedbackId = surveyTemplate.Feedback_Id,
                                feedbackName = surveyTemplate.Feedback_Name,
                                surveyId = surveyTemplate.Survey_Id,
                                surveyMetaData = surveyTemplate.Survey_MetaData,
                                feedbackShared = (from feedbackShare in surveyTemplate.Feedback_Sharing
                                                  where feedbackShare.Share_Type == (int)FeedbackSharingTypes.BATCH
                                                  select new LessonFeedbackSharing
                                                  {
                                                      shareEntityId = feedbackShare.Share_Entity_Id,
                                                      shareType = feedbackShare.Share_Type,
                                                      launchedDate = feedbackShare.Feedback_Launch_Date,
                                                      responseCount = feedbackShare.Responses_Count
                                                  }).ToList()
                            }).ToList();


            var batchIds = new List<int>();
            if (template != null)
            {
                string timeZoneKey = DBEntityHelper.getClientTimeZoneKey(Db);
                template.ForEach(feedback =>
                {
                    batchIds.AddRange(feedback.feedbackShared.Select(a => a.shareEntityId));
                    feedback.feedbackShared.ForEach(share =>
                    {
                        share.launchedDate = TimeZoneInfo.ConvertTimeBySystemTimeZoneId(DateTime.SpecifyKind(share.launchedDate, DateTimeKind.Utc), timeZoneKey);
                    });
                });
                if (batchIds.Count > 0)
                {
                    var batchCollection = (from batches in Db.Batches
                                           where batchIds.Contains(batches.Batch_ID)
                                           select new
                                           {
                                               batches.Batch_ID,
                                               batches.Batch_Name
                                           }).ToList();

                    template.ForEach(feedback =>
                    {
                        var lesson = launchedLessonsUnderProgram.FirstOrDefault(a => a.Lesson_Id == feedback.contextId);
                        if (lesson != null)
                        {
                            feedback.lessonName = lesson.Lesson_Name;
                            feedback.courseName = lesson.Course_Name;
                        }
                        feedback.feedbackShared.ForEach(share =>
                        {
                            share.batchName = batchCollection.FirstOrDefault(a => a.Batch_ID == share.shareEntityId).Batch_Name;
                        });
                    });

                }
            }
            return template;
        }

        [HttpGet, Route("api/program/getProgramSurveyTemplate/{programId}")]
        public SurveyTemplate getProgramSurveyTemplate(int programId)
        {
            var template = (from surveyTemplate in Db.Feedback_Collection
                            where surveyTemplate.Feedback_Context_Id == programId && surveyTemplate.Feedback_Context_Type == (int)FeedbackContextTypes.PROGRAM
                            select new SurveyTemplate
                            {
                                contextId = surveyTemplate.Feedback_Context_Id,
                                contextType = surveyTemplate.Feedback_Context_Type,
                                feedbackId = surveyTemplate.Feedback_Id,
                                feedbackName = surveyTemplate.Feedback_Name,
                                surveyId = surveyTemplate.Survey_Id,
                                surveyMetaData = surveyTemplate.Survey_MetaData,
                                feedbackShared = (from feedbackShare in surveyTemplate.Feedback_Sharing
                                                  where feedbackShare.Share_Type == (int)FeedbackSharingTypes.PROGRAM
                                                  select new LessonFeedbackSharing
                                                  {
                                                      shareEntityId = feedbackShare.Share_Entity_Id,
                                                      shareType = feedbackShare.Share_Type,
                                                      launchedDate = feedbackShare.Feedback_Launch_Date,
                                                      responseCount = feedbackShare.Responses_Count
                                                  }).ToList()
                            }).FirstOrDefault();
            if (template != null)
            {
                string timeZoneKey = DBEntityHelper.getClientTimeZoneKey(Db);
                template.feedbackShared.ForEach(share =>
                {
                    share.launchedDate = TimeZoneInfo.ConvertTimeBySystemTimeZoneId(DateTime.SpecifyKind(share.launchedDate, DateTimeKind.Utc), timeZoneKey);
                });
            }
            return template;
        }

        [HttpGet, Route("api/program/checkCourseLevelPermission/{programId}/{userContext}")]
        public dynamic checkCourseLevelPermission(int programId, int userContext)
        {
            var allCourses = (from course in Db.Courses
                              where course.Program_Id == programId &&
                                course.Programs.Delivery_Model == (int)ProgramDeliveryModels.ONLINE_EDU
                              select course).ToList();
            var allCourseIds = allCourses.Select(a => a.Course_Id).ToList();
            var myCoursesCount = (from courseMap in Db.Course_User_Mapping
                                  where allCourseIds.Contains(courseMap.Course_ID) &&
                                    courseMap.User_Context_Id != (int)UserContexts.STUDENT &&
                                    courseMap.Courses.Programs.Delivery_Model == (int)ProgramDeliveryModels.ONLINE_EDU &&
                                    courseMap.User_Id == userId
                                  select courseMap).Count();
            return new
            {
                isCourseLevelUser = allCourses.Count == myCoursesCount,
                programName = allCourses[0].Programs.Program_Name,
                roleInfo = DBEntityHelper.getUserSkillInfo(programId, userContext, 0, userId, Db)
            };
        }

        [HttpGet, Route("api/program/launchFeedbackNow/{programId}")]
        public LessonFeedbackSharing launchFeedbackNow(int programId)
        {
            var template = (from surveyTemplate in Db.Feedback_Collection
                            where surveyTemplate.Feedback_Context_Id == programId && surveyTemplate.Feedback_Context_Type == (int)FeedbackContextTypes.PROGRAM
                            select surveyTemplate).FirstOrDefault();
            string timeZoneKey = DBEntityHelper.getClientTimeZoneKey(Db);
            if (template != null)
            {
                var feedbackLaunch = Db.Feedback_Sharing.Create();
                feedbackLaunch.Feedback_Id = template.Feedback_Id;
                feedbackLaunch.Feedback_Launch_Date = DateTime.UtcNow;
                feedbackLaunch.Share_Entity_Id = template.Feedback_Context_Id;
                feedbackLaunch.Share_Type = (int)FeedbackSharingTypes.PROGRAM;
                feedbackLaunch.Updated_On = DateTime.UtcNow;
                feedbackLaunch.Is_Survey_Locked = false; // Defualt value is false
                Db.Feedback_Sharing.Add(feedbackLaunch);
                Db.SaveChanges();
                return new LessonFeedbackSharing
                {
                    shareEntityId = feedbackLaunch.Share_Entity_Id,
                    launchedDate = TimeZoneInfo.ConvertTimeBySystemTimeZoneId(DateTime.SpecifyKind(feedbackLaunch.Feedback_Launch_Date, DateTimeKind.Utc), timeZoneKey),
                    responseCount = feedbackLaunch.Responses_Count,
                    shareType = feedbackLaunch.Share_Type
                };
            }
            return null;
        }


        [HttpGet, Route("api/program/getProgramSurveyResponses/{requestString}")]
        public SurveyResponses getProgramSurveyResponses(string requestString)
        {
            var requestObject = JsonConvert.DeserializeObject<ProgramFeedbackResponseRequest>(AppHelpers.DecodeFrom64(requestString));
            string url = string.Format("{0}/{1}/responses?page_size=1000", CustomConfigurationProvider.AppSettings("TypeFormUrl"), requestObject.surveyId);
            WebClient webClient = new WebClient
            {
                Headers =
                {
                    ["Authorization"] = string.Format("bearer {0}",  CustomConfigurationProvider.AppSettings("TypeFormToken"))
                },
                Encoding = Encoding.UTF8
            };

            string response = webClient.DownloadString(url);
            var surveyResponses = JsonConvert.DeserializeObject<SurveyResponses>(response);
            var programSurveyResponse = new SurveyResponses();
            var userIds = new List<int>();
            foreach (var surveyResponse in surveyResponses.items)
            {
                if (surveyResponse.hidden != null)
                {
                    string token = surveyResponse.hidden.token;
                    if (!string.IsNullOrEmpty(token))
                    {
                        string timeZoneKey = DBEntityHelper.getClientTimeZoneKey(Db);
                        var decryptedToken = CryptoHelper.Decrpt(token.Replace(' ', '+'));
                        var webhookparams = JsonConvert.DeserializeObject<WebhookParams>(decryptedToken);
                        surveyResponse.webhookParams = webhookparams;
                        userIds.Add(webhookparams.userId);
                        var responseLaunchDate = TimeZoneInfo.ConvertTimeBySystemTimeZoneId(DateTime.SpecifyKind(webhookparams.launchedDate, DateTimeKind.Utc), timeZoneKey);
                        if (responseLaunchDate == requestObject.launchedDate)
                        {
                            programSurveyResponse.items.Add(surveyResponse);
                        }
                    }
                }
            }
            var users = (from user in Db.Users where userIds.Contains(user.User_Id) select user).ToList();
            var userBatches = (from batch in Db.Batches_User_Mapping.Include("Batches") where userIds.Contains(batch.User_Id) select batch).ToList();
            foreach (var responseItem in programSurveyResponse.items)
            {
                var userRecord = users.Where(a => a.User_Id == responseItem.webhookParams.userId).FirstOrDefault();
                var batchRecord = userBatches.Where(a => a.User_Id == responseItem.webhookParams.userId && a.Courses.Program_Id == responseItem.webhookParams.shareEntityId).FirstOrDefault();
                if (userRecord != null)
                {
                    responseItem.webhookParams.userName = userRecord.User_Name;
                    responseItem.webhookParams.userFullName = $"{userRecord.First_Name} {userRecord.Last_Name}";
                    responseItem.webhookParams.batchName = (batchRecord != null) ? batchRecord.Batches.Batch_Name : "";
                }
                else
                {
                    responseItem.webhookParams.userName = "-";
                    responseItem.webhookParams.userFullName = "-";
                    responseItem.webhookParams.batchName = "-";
                }
            }
            return programSurveyResponse;
        }

        [DoesUserHasTrainerContext]
        [HttpPost, Route("api/program/getTrainerSearchResultCount")]
        public dynamic getTrainerSearchResultCount(TrainerContentSearchRequest request)
        {
            AzureSearchSettings nlpSettings = AzureSearchHelper.getNLPSetting(Db);
            var searchString = request.stringParameter.ToLower();

            // Module Search Result Count
            var moduleSearchCount = 0;
            if (nlpSettings != null)
            {
                List<FilterFacet> filters = new List<FilterFacet>();
                List<int> moduleIdsToExclude = new List<int>();
                var searchResultDetail = AzureSearchHelper.getAzureSearchResultDetail(Db, userId, 0, new List<string> { searchString }, 0, 0, filters, true, nlpSettings, new List<int>());
                moduleSearchCount = searchResultDetail.totalRecordsCount;
            }
            else
            {
                ModuleSearchRequest trequest = new ModuleSearchRequest();
                trequest.stringParameter = request.stringParameter;
                var trainerModuleSearchQuery = DBEntityHelper.getTrainerModulesSearchQuery(trequest, Db, userId);
                moduleSearchCount = trainerModuleSearchQuery.Count();
            }

            // Module With Activity Name Search Result Count
            ModuleSearchRequest moduleWithActivityRequest = new ModuleSearchRequest();
            moduleWithActivityRequest.stringParameter = request.stringParameter;
            moduleWithActivityRequest.isActivitySearch = true;
            var moduleWithActivitySearchQuery = DBEntityHelper.getTrainerModulesSearchQuery(moduleWithActivityRequest, Db, userId);
            var moduleWithActivitySearchCount = moduleWithActivitySearchQuery.Count();

            CommonResultSetParameters queryParams = getCommonResultSetParameters();
            queryParams.searchText = searchString;
            queryParams.includeFiltersInResponse = true;
            queryParams.createdBy = "all";

            // Skill Search Result Count
            var skillsList = DBEntityHelper.getSkillsListForTrainer(queryParams, userId, Db, true, 0, "");            
            var skillSearchCount = skillsList.searchCount;

            // Program Search Result Count
            var programList = DBEntityHelper.getprogramsListForTrainer(queryParams, userId, Db, true, "");
            var programSearchCount = programList.searchCount;

            return new
            {
                moduleSearchCount,
                moduleWithActivitySearchCount,
                skillSearchCount,
                programSearchCount
            };
        }

        private IQueryable<ProgramEntity> getProgramsSearchQuery(List<string> searchWords, float searchScore)
        {
            return (from program in Db.Programs
                    where (searchWords.Any(s => program.Program_Name.ToLower().Contains(s.ToLower())))
                    select new ProgramEntity
                    {
                        programId = program.Program_Id,
                        searchScore = searchScore
                    });
        }

        private IQueryable<SkillEntity> getSkillsSearchQuery(List<string> searchWords, float searchScore, List<int> programIds, bool isProgramFilter)
        {
            var skillSearchQuery = (from skill in Db.Skills
                                    join program in Db.Programs on skill.Program_Id equals program.Program_Id
                                    where (searchWords.Any(s => skill.Skill_Name.ToLower().Contains(s.ToLower())))
                                    select new SkillEntity
                                    {
                                        skillId = skill.Skill_ID,
                                        name = skill.Skill_Name,
                                        programId = program.Program_Id,
                                        searchScore = searchScore
                                    });
            if (programIds.Count > 0 && !isProgramFilter)
            {
                return skillSearchQuery.Where(skill => programIds.Contains(skill.programId));
            }
            else
            {
                return skillSearchQuery;
            }

        }


        //        private List<Dictionary<string, string>> packageAsUserList(List<UserWithMetaData> usersWithMetaData)
        //        {
        //            List<Dictionary<string, string>> usersList = new List<Dictionary<string, string>>();
        //            if (!usersWithMetaData.Any())
        //            {
        //                return usersList;
        //            }
        //            var orgMetaDatas = (from orgMeta in Db.Organisation_Meta_Data_Definitions
        //                                select new OrganizationMetaField
        //                                {
        //                                    fieldId = orgMeta.Field_ID,
        //                                    fieldName = orgMeta.Field_Name
        //                                }).ToList();
        //
        //            foreach (var learner in usersWithMetaData)
        //            {
        //                var profileDocumentLink = "";
        //                if (!String.IsNullOrEmpty(learner.userProfileLinks))
        //                {
        //                    var userProfileLink = new UserProfileUrlInfo(learner.userProfileLinks);
        //                    profileDocumentLink = userProfileLink.profileDocumentLink.consumableUrl;
        //                }
        //                var userInfo = new Dictionary<string, string>
        //                {
        //                    {"userId", learner.UserId.ToString()},
        //                    {"userName", learner.UserName},
        //                    {"userFullName", learner.FirstName + " " + learner.LastName},
        //                    {"userEmail", learner.Email},
        //                    {"roleName", learner.RoleName },
        //                    {"profilePic", learner.ProfilePic },
        //                    {"profileDocumentLink", profileDocumentLink }
        //                };
        //                foreach (var metaData in learner.userMetaDataItems)
        //                {
        //                    userInfo.Add(getMetaFieldName(orgMetaDatas, metaData.Field_Id), metaData.Field_Value);
        //                }
        //                // Additionally taking top 2 items as setting with "metadata_" keys, as this is needed by UI
        //                // TODO: Change this approach
        //                var metaItems = learner.userMetaDataItems.ToList().Take(2);
        //                int i = 0;
        //                foreach (var metaData in metaItems)
        //                {
        //                    userInfo.Add(string.Format("metadata_{0}", i), metaData.Field_Value);
        //                    i++;
        //                }
        //
        //                usersList.Add(userInfo);
        //            }
        //            return usersList;
        //        }
        //
        //        private string getMetaFieldName(List<OrganizationMetaField> metaDetails, int fieldId)
        //        {
        //            foreach (var meta in metaDetails)
        //            {
        //                if (meta.fieldId == fieldId)
        //                    return meta.fieldName.Replace(" ", "_");
        //            }
        //            return "";
        //        }

    }
}