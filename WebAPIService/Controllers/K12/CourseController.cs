using Newtonsoft.Json;
using System;
using System.Collections.Generic;
using System.Drawing;
using System.Linq;
using System.Web.Http;
using WebApiService.AppClasses.Enums;
using WebApiService.AppClasses.Helpers;
using WebApiService.Controllers.Common;
using WebApiService.DTOs.Common;
using WebApiService.DTOs.Corporate;
using WebApiService.DTOs.K12;
using Microsoft.Ajax.Utilities;
using WebApiService.AppClasses.Authorization.Admin;
using WebApiService.DbModels;
using WebApiService.DTOs;
using WebApiService.DTOs.LiveAPI;
using WebApiService.AppClasses.Helpers.LiveHelpers;
using System.Web.Http.Description;
using DisprzCommonLibrary.Models.Enums;

namespace WebApiService.Controllers.K12
{
    [ApiExplorerSettings(IgnoreApi = true)]
    public class CourseController : AppApiController
    {
        [HttpGet, Route("api/course/getCoursesForTeacher/{programId}")]
        public List<CourseDetail> getCoursesForTeacher(int programId)
        {
            var ioHelper = AppHelpers.getIoHelper();

            // fetching courses based on course user mapping details
            var fromCourseMapping = (from userCourse in Db.Course_User_Mapping
                                     where userCourse.Courses.Program_Id == programId &&
                                     userCourse.User_Id == userId &&
                                     userCourse.User_Context_Id == (int)UserContexts.TEACHER
                                     select new
                                     {
                                         courseInfo = userCourse.Courses,
                                         batchCount = userCourse.Courses.Batches.Count,
                                         canEnrolUsers = Db.User_Roles.Where(r => r.User_Role_Name == userCourse.User_Role_Name)
                                                                      .Select(r => r.User_Role_Permission_Id)
                                                                      .Any(permission => permission == (int)CourseLevelPermissionTypes.ENROLL_USERS)
                                     }).ToList();
            var fromCourseMappingCourseIds = fromCourseMapping.Select(s => s.courseInfo.Course_Id);

            // fetching courses based on batch user mapping details
            var fromBatchMapping = (from userCourse in Db.Batches_User_Mapping
                                    where userCourse.Courses.Program_Id == programId &&
                                   userCourse.User_Id == userId &&
                                   userCourse.User_Context_Id == (int)UserContexts.TEACHER &&
                                   !fromCourseMappingCourseIds.Contains(userCourse.Course_ID) // if same context is available in both places then take from course user mapping.
                                    select new
                                    {
                                        courseInfo = userCourse.Courses,
                                        batchId = userCourse.Batch_Id,
                                        canEnrolUsers = Db.User_Roles.Where(r => r.User_Role_Name == userCourse.User_Role_Name)
                                                                      .Select(r => r.User_Role_Permission_Id)
                                                                      .Any(permission => permission == (int)CourseLevelPermissionTypes.ENROLL_USERS)
                                    }).ToList();
            var fromBatchMappingBatchIds = fromBatchMapping.Select(s => s.batchId);

            // getting lesson details for batch user mapping alone. 
            var lessonCountInfo = (from lessonSharingDetails in Db.Lesson_Sharing
                                   where fromBatchMappingBatchIds.Contains(lessonSharingDetails.Batch_Id)
                                   select new
                                   {
                                       lessonId = lessonSharingDetails.Lesson_Id,
                                       courseId = lessonSharingDetails.Batches.Course_Id
                                   }).ToList();


            var batchMappingCountInfo = (from batchUserMapping in Db.Batches_User_Mapping
                                         where (fromBatchMappingBatchIds.Contains(batchUserMapping.Batch_Id)
                                         || fromCourseMappingCourseIds.Contains(batchUserMapping.Course_ID))
                                         && batchUserMapping.User_Context_Id == (int)UserContexts.STUDENT
                                         select new
                                         {
                                             courseId = batchUserMapping.Course_ID,
                                             batchId = batchUserMapping.Batch_Id,
                                             userId = batchUserMapping.User_Id
                                         }).ToList();

            var coursesToReturn = new List<CourseDetail>();
            foreach (var fromCourse in fromCourseMapping)
            {
                var isAlreadyAdded = coursesToReturn.FirstOrDefault(s => s.courseId == fromCourse.courseInfo.Course_Id);
                if (isAlreadyAdded == null)
                {
                    var courseInfo = new CourseDetail
                    {
                        courseId = fromCourse.courseInfo.Course_Id,
                        name = fromCourse.courseInfo.Course_Name,
                        imageUrl = ioHelper.getAbsoluteUrl(fromCourse.courseInfo.Course_Image_URL, false),
                        batchesCount = fromCourse.batchCount,
                        programId = fromCourse.courseInfo.Program_Id,
                        programName = fromCourse.courseInfo.Programs.Program_Name,
                        learnersCount = batchMappingCountInfo.Where(s => s.courseId == fromCourse.courseInfo.Course_Id).Count(),
                        lessonsCount = fromCourse.courseInfo.Lessons_Count,
                        canEnrolUsers = fromCourse.canEnrolUsers
                    };
                    coursesToReturn.Add(courseInfo);
                }
            }

            foreach (var fromBatch in fromBatchMapping)
            {
                var isAlreadyAdded = coursesToReturn.FirstOrDefault(s => s.courseId == fromBatch.courseInfo.Course_Id);
                if (isAlreadyAdded == null)
                {
                    var courseDetails = batchMappingCountInfo.Where(s => s.courseId == fromBatch.courseInfo.Course_Id).ToList();
                    var batchCount = fromBatchMapping.Where(s => s.courseInfo.Course_Id == fromBatch.courseInfo.Course_Id)
                        .Select(s => s.batchId).Distinct().Count();
                    var lessonsCount = lessonCountInfo.Where(s => s.courseId == fromBatch.courseInfo.Course_Id)
                        .Select(s => s.lessonId).Distinct().Count();
                    var courseInfo = new CourseDetail
                    {
                        courseId = fromBatch.courseInfo.Course_Id,
                        name = fromBatch.courseInfo.Course_Name,
                        imageUrl = ioHelper.getAbsoluteUrl(fromBatch.courseInfo.Course_Image_URL, false),
                        batchesCount = batchCount,
                        learnersCount = courseDetails.Count,
                        lessonsCount = lessonsCount,
                        programId = fromBatch.courseInfo.Program_Id,
                        programName = fromBatch.courseInfo.Programs.Program_Name,
                        canEnrolUsers = fromBatch.canEnrolUsers
                    };
                    coursesToReturn.Add(courseInfo);
                }
            }

            return coursesToReturn;
        }

        [HttpGet, Route("api/course/getAllBatchesOfUser/{programId}")]
        public List<BatchInfo> getAllBatchesOfUser(int programId)
        {
            var batches = (from batchUserMapping in Db.Batches_User_Mapping
                           join course in Db.Courses on programId equals course.Program_Id
                           where batchUserMapping.User_Id == userId
                           select new BatchInfo
                           {
                               courseId = batchUserMapping.Batches.Course_Id,
                               batchId = batchUserMapping.Batch_Id,
                               batchName = batchUserMapping.Batches.Batch_Name
                           }).ToList();
            return batches.DistinctBy(a => a.batchId).ToList();
        }

        [HttpGet, Route("api/course/getAllBatchesAndCoursesOfUser/{programId}")]
        public List<BatchAndCourseInfo> getAllBatchesAndCoursesOfUser(int programId)
        {
            var batches = (from batchUserMapping in Db.Batches_User_Mapping
                           where batchUserMapping.User_Id == userId &&
                            batchUserMapping.Courses.Program_Id == programId &&
                            batchUserMapping.User_Context_Id == (int)UserContexts.TEACHER
                           select new BatchAndCourseInfo
                           {
                               courseId = batchUserMapping.Batches.Course_Id,
                               courseName = batchUserMapping.Courses.Course_Name,
                               batchId = batchUserMapping.Batch_Id,
                               batchName = batchUserMapping.Batches.Batch_Name
                           }).ToList();
            return batches.DistinctBy(a => a.batchId).ToList();
        }

        [HttpGet, Route("api/course/getCoursesForStudent/{programId}")]
        public List<CourseDetail> getCoursesForStudent(int programId)
        {
            var ioHelper = AppHelpers.getIoHelper();

            var coursesToReturn = new List<CourseDetail>();
            var batchCourses = (from userBatch in Db.Batches_User_Mapping
                                where userBatch.User_Id == userId &&
                                      userBatch.User_Context_Id == (int)UserContexts.STUDENT &&
                                      (userBatch.Courses.Program_Id == programId || programId == 0)
                                select new
                                {
                                    courseInfo = userBatch.Courses,
                                    batchCount = userBatch.Courses.Batches.Count,
                                    learnerCount = userBatch.Batches.Batches_User_Mapping
                                        .Count(b => b.User_Context_Id == (int)UserContexts.STUDENT),
                                    lessonCount = userBatch.Batches.Lesson_Execution.Where(l => l.Is_Launched).Select(s => s.Lesson_Plans.Lesson_Id).Distinct().Count(),
                                    batchEndDate = userBatch.Batches.Batch_End_Date,
                                    userEndDate = userBatch.Available_Until,
                                    batchName = userBatch.Batches.Batch_Name
                                }).ToList();

            batchCourses.ForEach(c => coursesToReturn.Add(new CourseDetail
            {
                courseId = c.courseInfo.Course_Id,
                name = c.courseInfo.Course_Name,
                imageUrl = ioHelper.getAbsoluteUrl(c.courseInfo.Course_Image_URL, false),
                batchesCount = c.batchCount,
                learnersCount = c.learnerCount,
                lessonsCount = c.lessonCount,
                programId = c.courseInfo.Program_Id,
                programName = c.courseInfo.Programs.Program_Name,
                batchEndDate = AppHelpers.getDateInUTCFormatForClient(c.batchEndDate),
                userEndDate = AppHelpers.getDateInUTCFormatForClient(c.userEndDate),
                batchName = c.batchName
            }));

            return coursesToReturn;
        }

        [HttpGet, Route("api/course/getCourseExplorationDataForLearner")]
        public List<CourseEnrollEntity> getCourseExplorationDataForLearner()
        {
            var ioHelper = AppHelpers.getIoHelper();

            var courseDetails = (from course in Db.Courses
                                 join program in Db.Programs on course.Program_Id equals program.Program_Id
                                 select new CourseEnrollEntity
                                 {
                                     courseId = course.Course_Id,
                                     name = course.Course_Name,
                                     programId = program.Program_Id,
                                     programName = program.Program_Name,
                                     imageUrl = course.Course_Image_URL,
                                     courseUrl = course.Course_URL,
                                     isEnrolled = course.Batches_User_Mapping.Any(batchUser => batchUser.User_Id == userId &&
                                         batchUser.User_Context_Id == (int)UserContexts.STUDENT)
                                 }).ToList();

            courseDetails.ForEach(course => course.imageUrl = ioHelper.getAbsoluteUrl(course.imageUrl, false));

            return courseDetails;
        }

        [HttpGet, Route("api/course/getCourseById/{id}")]
        public CourseEntity getCourseById(int id)
        {
            var ioHelper = AppHelpers.getIoHelper();

            var course = Db.Courses.Find(id);
            var courseDetail = new CourseEntity
            {
                courseId = course.Course_Id,
                name = course.Course_Name,
                programId = course.Program_Id,
                imageUrl = ioHelper.getAbsoluteUrl(course.Course_Image_URL, false)
            };
            return courseDetail;
        }

        [System.Web.Http.HttpPost, Route("api/course/create")]
        public int createCourse(CourseCreationRequest courseEntity)
        {
            //Saving course image to Blob
            if (!String.IsNullOrEmpty(courseEntity.imageUrl))
            {
                string imageFileName = Guid.NewGuid().ToString();
                //create a 600X450 image
                AppHelpers.saveDataUriToFile(courseEntity.imageUrl, "CoursePosters", new Size(600, 450),
                   $"{imageFileName}_Poster.png");
                //create a 300X225 image
                AppHelpers.saveDataUriToFile(courseEntity.imageUrl, "CoursePosters", new Size(300, 225),
                    $"{imageFileName}_Poster_Mobile.png");

                //create a 120X90 image
                AppHelpers.saveDataUriToFile(courseEntity.imageUrl, "CoursePosters", new Size(120, 90),
                   $"{imageFileName}_th.png");

                //Save the original file url in database
                courseEntity.imageUrl = AppHelpers.saveDataUriToFile(courseEntity.imageUrl, "CoursePosters", new Size(0, 0),
                    $"{imageFileName}.png");
            }

            var newCourse = Db.Courses.Create();
            newCourse.Course_Name = courseEntity.name;
            newCourse.Course_Image_URL = courseEntity.imageUrl;
            newCourse.Course_Created_By = userId;
            newCourse.Program_Id = courseEntity.programId;
            newCourse.Lessons_Count = 0;
            newCourse.Updated_On = DateTime.UtcNow;
            Db.Courses.Add(newCourse);
            Db.SaveChanges();

            var newCourseId = newCourse.Course_Id;
            var courseUserMapping = Db.Course_User_Mapping.Create();
            courseUserMapping.Course_ID = newCourseId;
            courseUserMapping.User_Id = userId;
            courseUserMapping.User_Context_Id = courseEntity.userContext;
            courseUserMapping.User_Role_Name = courseEntity.courseUserRoleName;
            courseUserMapping.Updated_On = DateTime.UtcNow;
            Db.Course_User_Mapping.Add(courseUserMapping);
            Db.SaveChanges();

            return newCourseId;
        }

        [HttpPost, Route("api/course/update")]
        public int updateCourse(CourseEntity courseentity)
        {
            var courseData = Db.Courses.Find(courseentity.courseId);
            if (!String.IsNullOrEmpty(courseData.Course_Image_URL))
            {

                AppHelpers.getIoHelper().deleteFilesFromBlobPath(courseData.Course_Image_URL, false, false);
                if (courseData.Course_Image_URL.EndsWith(".png"))
                {
                    AppHelpers.getIoHelper().deleteFilesFromBlobPath(courseData.Course_Image_URL.Replace(".png", "_Poster.png"), false, false);
                    AppHelpers.getIoHelper().deleteFilesFromBlobPath(courseData.Course_Image_URL.Replace(".png", "_Poster_Mobile.png"), false, false);
                    AppHelpers.getIoHelper().deleteFilesFromBlobPath(courseData.Course_Image_URL.Replace(".png", "_th.png"), false, false);
                }
                else
                {
                    AppHelpers.getIoHelper().deleteFilesFromBlobPath(courseData.Course_Image_URL.Replace(".jpg", "_Poster.jpg"), false, false);
                    AppHelpers.getIoHelper().deleteFilesFromBlobPath(courseData.Course_Image_URL.Replace(".jpg", "_Poster_Mobile.jpg"), false, false);
                    AppHelpers.getIoHelper().deleteFilesFromBlobPath(courseData.Course_Image_URL.Replace(".jpg", "_th.jpg"), false, false);
                }

                courseData.Course_Image_URL = "";
            }

            if (!String.IsNullOrEmpty(courseentity.imageUrl))
            {
                string imageFileName = Guid.NewGuid().ToString();
                //create a 600X450 image
                AppHelpers.saveDataUriToFile(courseentity.imageUrl, "CoursePosters", new Size(600, 450),
                   $"{imageFileName}_Poster.jpg");
                //create a 300X225 image
                AppHelpers.saveDataUriToFile(courseentity.imageUrl, "CoursePosters", new Size(300, 225),
                    $"{imageFileName}_Poster_Mobile.jpg");

                //create a 120X90 image
                AppHelpers.saveDataUriToFile(courseentity.imageUrl, "CoursePosters", new Size(120, 90),
                   $"{imageFileName}_th.jpg");

                //Save the original file url in database
                courseentity.imageUrl = AppHelpers.saveDataUriToFile(courseentity.imageUrl, "CoursePosters", new Size(0, 0),
                    $"{imageFileName}.jpg");

                courseData.Course_Image_URL = courseentity.imageUrl;
            }

            courseData.Course_Name = courseentity.name;
            courseData.Updated_On = DateTime.UtcNow;

            Db.SaveChanges();
            return courseentity.courseId;
        }

        /*[HttpPost, Route("api/courses/manageCourses")]
        public CourseDetail manageCourses(CourseDetail courseDetail)
        {
            Courses dbCourse;

            if (courseDetail.Id == 0)
            {
                dbCourse = Db.Courses.Create();
                Db.Courses.Add(dbCourse);
            }
            else
            {
                dbCourse = Db.Courses.Find(courseDetail.Id);
                if (dbCourse == null)
                {
                    throw new Exception("No Course Available with Course Id: " + courseDetail.Id);
                }

            }
            dbCourse.Course_Name = courseDetail.Name;
            if (!string.IsNullOrEmpty(courseDetail.ImageUrl))
            {
                if (!string.IsNullOrEmpty(dbCourse.Course_Image_URL))
                {
                    AppHelpers.getIoHelper().deleteFilesFromBlobPath(dbCourse.Course_Image_URL, false);
                }
                courseDetail.ImageUrl = AppHelpers.saveDataUriToFile(courseDetail.ImageUrl, "CoursesPosters", new Size(600, 450));
                dbCourse.Course_Image_URL = courseDetail.ImageUrl;
            }
            dbCourse.Course_Created_By = userId;
            dbCourse.Updated_On = DateTime.UtcNow;
            Db.SaveChanges();
            courseDetail.ImageUrl = dbCourse.Course_Image_URL;
            courseDetail.Id = dbCourse.Course_Id;
            if (!string.IsNullOrEmpty(courseDetail.batchName))
            {
                var dbBatch = Db.Batches.Create();
                dbBatch.Batch_Name = courseDetail.batchName;
                dbBatch.Course_Id = courseDetail.Id;
                dbBatch.Batch_Created_By = userId;
                dbBatch.Updated_On = DateTime.UtcNow;
                Db.Batches.Add(dbBatch);
                Db.SaveChanges();

                var dbBatchUserMapping = Db.Batches_User_Mapping.Create();
                dbBatchUserMapping.Batch_Id = dbBatch.Batch_ID;
                dbBatchUserMapping.User_Id = userId;
                dbBatchUserMapping.Updated_On = DateTime.UtcNow;
                dbBatchUserMapping.User_Role_Name= "Teacher";
                Db.Batches_User_Mapping.Add(dbBatchUserMapping);
                Db.SaveChanges();
                courseDetail.batchesCount += 1;
            }
            return courseDetail;
        }

        private List<CourseDetail> getCourses(int engagementType)
        {
            List<CourseDetail> courses = new List<CourseDetail>();
            var coursesForUser = (from batchmapping in Db.Batches_User_Mapping
                                  where batchmapping.User_Id == userId
                                        && batchmapping.User_Role_Name == "Learner" //TODO check this with subash later
                                  select new
                                  {
                                      batchmapping.Batches.Courses.Course_Id,
                                      batchmapping.Batches.Courses.Course_Name,
                                      batchesCount = batchmapping.Batches.Courses.Batches.Count,
                                      batchmapping.Batches.Courses.Course_Image_URL
                                  }).ToList();
            foreach (var course in coursesForUser)
            {
                if (courses.Find(c => c.Id == course.Course_Id) == null)
                {
                    courses.Add(new CourseDetail
                    {
                        Id = course.Course_Id,
                        Name = course.Course_Name,
                        ImageUrl = course.Course_Image_URL,
                        batchesCount = course.batchesCount
                    });
                }
            }
            return courses;
        }*/

        [HttpGet, Route("api/course/getCourseDetailsById/{courseId}/{userContext}/{onlyMyBatches}")]
        public CourseDetailsViewModel getCourseDetailsById(int courseId, int userContext, bool onlyMyBatches)
        {
            var ioHelper = AppHelpers.getIoHelper();
            var courseDetails = Db.Courses.Include("course_user_mapping").Include("Batches_User_Mapping")
                .Include("batches").FirstOrDefault(s => s.Course_Id == courseId);

            var course = new CourseEntity()
            {
                courseId = courseDetails.Course_Id,
                name = courseDetails.Course_Name,
                programId = courseDetails.Program_Id,
                imageUrl = ioHelper.getAbsoluteUrl(courseDetails.Course_Image_URL, false)
            };

            var allBatches = courseDetails.Batches.AsEnumerable();
            if (onlyMyBatches)
            {
                /*var myBatchIds = (from userBatchMapping in Db.Batches_User_Mapping
                                  where userBatchMapping.User_Id == userId &&
                                      userBatchMapping.User_Context_Id == (int)UserContexts.TEACHER
                                  select userBatchMapping.Batches.Batch_ID);*/

                allBatches = courseDetails.Batches_User_Mapping
                    .Where(m => m.User_Id == userId &&
                                m.User_Context_Id == (int)UserContexts.TEACHER)
                    .Select(m => m.Batches).DistinctBy(batch => batch.Batch_ID);
            }

            var batches = allBatches.Select(batch => new BatchInfo()
            {
                batchId = batch.Batch_ID,
                batchName = batch.Batch_Name,
                batchEndDate = AppHelpers.getDateInUTCFormatForClient(batch.Batch_End_Date),
                courseId = course.courseId
            }).ToList();

            var userDetails = courseDetails.Course_User_Mapping.Select(courseDetail => new UserWithMetaData()
            {
                FirstName = courseDetail.Users.First_Name,
                LastName = courseDetail.Users.Last_Name,
                ProfilePic = ioHelper.getAbsoluteUrl(courseDetail.Users.Profile_Pic, false),
                RoleName = courseDetail.User_Role_Name,
                Email = courseDetail.Users.Email,
                UserId = courseDetail.Users.User_Id,
                UserName = courseDetail.Users.User_Name,
                userProfileLinks = courseDetail.Users.User_Profile_Links,
                userMetaDataItems = courseDetail.Users.User_Meta_Data.ToList()
            }).ToList();

            var batchLevelPermissions = new List<int>() {
                (int) CourseLevelPermissionTypes.DELIVER_LESSONS,
                (int) CourseLevelPermissionTypes.VIEW_STUDENT_ANALYTICS,
                (int) CourseLevelPermissionTypes.GRADE_ASSESSMENTS,
                (int) CourseLevelPermissionTypes.UPLOAD_STUDENT_ATTENDANCE
            };

            var courseLevelPermissions = new List<int>() {
                (int)CourseLevelPermissionTypes.ENROLL_USERS,
                (int)CourseLevelPermissionTypes.VIEW_TEACHER_ANALYTICS,
                (int)CourseLevelPermissionTypes.CREATE_LESSONS_AND_LESSON_PLANS,
                (int)CourseLevelPermissionTypes.SHARE_LESSONS_AND_LESSON_PLANS
            };

            List<Dictionary<string, string>> usersList = DBEntityHelper.packageAsUserList(dbPointer, userDetails, Db);
            //!batchLevelPermissions.Contains(userRoles.User_Role_Permission_Id)
            var allCourseRoles = (from userRoles in Db.User_Roles
                                  where (userRoles.User_Role_Context_Id == (int)UserContexts.TEACHER)
                                  select new
                                  {
                                      roleName = userRoles.User_Role_Name,
                                      permissionId = userRoles.User_Role_Permission_Id,
                                      contextId = userRoles.User_Role_Context_Id
                                  }).ToList().GroupBy(s => s.roleName)
                                  .Where(s => s.FirstOrDefault(k => courseLevelPermissions.Contains(k.permissionId)) != null)
                                  .Select(s => new
                                  {
                                      roleName = s.Key,
                                      contextId = s.First().contextId
                                  }).Distinct().ToList();

            //where batchLevelPermissions.Contains(userRoles.User_Role_Permission_Id)
            var allBatchRoles = (from userRoles in Db.User_Roles
                                 select new
                                 {
                                     roleName = userRoles.User_Role_Name,
                                     contextId = userRoles.User_Role_Context_Id,
                                     permissionId = userRoles.User_Role_Permission_Id
                                 }).ToList().GroupBy(s => s.roleName)
                                  .Where(s => ((s.FirstOrDefault(k => batchLevelPermissions.Contains(k.permissionId)) != null && s.First().contextId == (int)UserContexts.TEACHER) || (s.First().contextId == (int)UserContexts.PARENT) || s.First().contextId == (int)UserContexts.STUDENT))
                                  .Select(s => new
                                  {
                                      roleName = s.Key,
                                      contextId = s.First().contextId
                                  }).Distinct().ToList();

            AppLevelRole myCourseRoleInfo = null;
            var allRolesForUserContext = DBEntityHelper.getRolesForUserContext(Db, userContext);
            var courseDesignerRecord = courseDetails.Course_User_Mapping.FirstOrDefault(c => c.User_Id == userId);
            var isCourseDesigner = courseDesignerRecord != null;
            if (isCourseDesigner)
            {
                myCourseRoleInfo =
                    allRolesForUserContext.FirstOrDefault(r => r.roleName == courseDesignerRecord.User_Role_Name);
            }
            else
            {
                var batchUserRecord = courseDetails.Batches_User_Mapping.FirstOrDefault(b => b.User_Id == userId);
                if (batchUserRecord != null)
                {
                    myCourseRoleInfo = allRolesForUserContext.FirstOrDefault(r => r.roleName == batchUserRecord.User_Role_Name);
                }
            }

            return new CourseDetailsViewModel()
            {
                course = course,
                users = usersList,
                lessonsCount = courseDetails.Lessons_Count,
                allCourseRoles = allCourseRoles,
                userCourseRoleInfo = myCourseRoleInfo,
                batches = batches,
                allBatchRoles = allBatchRoles
            };
        }

        /*[HttpGet, Route("api/course/getBatchDetailsById/{batchId}")]
        public BatchDetails getBatchDetailsById(int batchId)
        {
            var batch = Db.Batches.Include("Batches_User_Mapping").FirstOrDefault(s => s.Batch_ID == batchId);

            return new BatchDetails()
            {
                batchName = batch.Batch_Name,
                courseId = batch.Course_Id,
                batchId = batch.Batch_ID,
                userMappings = batch.Batches_User_Mapping.Select(s => new BatchUserMapping() { userId = s.User_Id, roleName = s.User_Role_Name }).ToList()
            };
        }*/

        [HttpPost, Route("api/course/getParticipantsByCourseRole/{courseId}/{courseRoleName}")]
        public List<Dictionary<string, string>> getParticipantsByCourseRole(int courseId, string courseRoleName)
        {
            var userRoleContextIds = (from userRoles in Db.User_Roles
                                      where userRoles.User_Role_Name == courseRoleName
                                      select userRoles.User_Role_Context_Id).Distinct();

            //Assuming there is only one user role context id per course role name
            string userRoleContextIdString = userRoleContextIds.First().ToString();

            var allLearners = (from learners in Db.Users
                               where learners.User_Contexts.Contains(userRoleContextIdString)
                                     && !Db.Course_User_Mapping.Any(sum => sum.Course_ID == courseId && sum.User_Id == learners.User_Id)
                               //  && !Db.Batches_User_Mapping.Any(sum => sum.Course_ID == courseId && sum.User_Id == learners.User_Id)
                               select new UserWithMetaData
                               {
                                   UserId = learners.User_Id,
                                   userMetaDataItems = learners.User_Meta_Data.ToList(),
                                   UserName = learners.User_Name,
                                   FirstName = learners.First_Name,
                                   LastName = learners.Last_Name,
                                   Email = learners.Email
                               }).ToList();
            List<Dictionary<string, string>> usersList = DBEntityHelper.packageAsUserList(dbPointer, allLearners, Db);
            return usersList;
        }

        [HttpPost, Route("api/course/getParticipantsByBatchRole/{courseId}/{batchId}/{batchRoleName}")]
        public List<Dictionary<string, string>> getParticipantsByBatchRole(int courseId, int batchId, string batchRoleName)
        {
            var userRoleContextIds = (from userRoles in Db.User_Roles
                                      where userRoles.User_Role_Name == batchRoleName
                                      select userRoles.User_Role_Context_Id).Distinct();

            //Assuming there is only one user role context id per course role name
            int roleContextId = userRoleContextIds.First();
            string userRoleContextIdString = roleContextId.ToString();

            var allLearners = (from learners in Db.Users
                               where learners.User_Contexts.Contains(userRoleContextIdString)
                                 //&& !Db.Course_User_Mapping.Any(sum => sum.Course_ID == courseId && sum.User_Id == learners.User_Id)
                                 && (roleContextId != (int)UserContexts.STUDENT || !Db.Batches_User_Mapping.Any(sum => sum.Course_ID == courseId && sum.User_Id == learners.User_Id))
                               select new UserWithMetaData
                               {
                                   UserId = learners.User_Id,
                                   userMetaDataItems = learners.User_Meta_Data.ToList(),
                                   UserName = learners.User_Name,
                                   FirstName = learners.First_Name,
                                   LastName = learners.Last_Name,
                                   Email = learners.Email
                               }).ToList();
            List<Dictionary<string, string>> usersList = DBEntityHelper.packageAsUserList(dbPointer, allLearners, Db);
            return usersList;
        }

        [HttpGet, Route("api/course/deleteBatch/{batchId}")]
        public bool deleteBatch(int batchId)
        {
            var allBatchReferences = (from batch in Db.Batches
                                      where batch.Batch_ID == batchId
                                      select new
                                      {
                                          batch,
                                          buzzPosts = batch.BuzzPost_Batches,
                                          gradeBooks = batch.GradeBook_Batches,
                                          lessonExecutions = batch.Lesson_Execution,
                                          lessonInClassExecutions = batch.Lesson_Inclass_Execution,
                                          sharedLessonMappings = batch.Lesson_Sharing,
                                          userMappings = batch.Batches_User_Mapping,
                                          personalisedTopics = batch.Personalised_Topics,
                                          personalisedBatches = batch.Personalisation_Batches
                                      }).FirstOrDefault();

            if (allBatchReferences != null)
            {
                // Removing all batch references
                if (allBatchReferences.buzzPosts.Count > 0)
                {
                    Db.BuzzPost_Batches.RemoveRange(allBatchReferences.buzzPosts);
                }
                if (allBatchReferences.gradeBooks.Count > 0)
                {
                    Db.GradeBook_Batches.RemoveRange(allBatchReferences.gradeBooks);
                }
                if (allBatchReferences.lessonExecutions.Count > 0)
                {
                    Db.Lesson_Execution.RemoveRange(allBatchReferences.lessonExecutions);
                }
                if (allBatchReferences.lessonInClassExecutions.Count > 0)
                {
                    Db.Lesson_Inclass_Execution.RemoveRange(allBatchReferences.lessonInClassExecutions);
                }
                if (allBatchReferences.sharedLessonMappings.Count > 0)
                {
                    Db.Lesson_Sharing.RemoveRange(allBatchReferences.sharedLessonMappings);
                }
                if (allBatchReferences.userMappings.Count > 0)
                {
                    Db.Batches_User_Mapping.RemoveRange(allBatchReferences.userMappings);
                }
                if (allBatchReferences.personalisedBatches.Count > 0)
                {
                    Db.Personalisation_Batches.RemoveRange(allBatchReferences.personalisedBatches);
                }
                if (allBatchReferences.personalisedTopics.Count > 0)
                {
                    Db.Personalised_Topics.RemoveRange(allBatchReferences.personalisedTopics);
                }

                // Lastly, removed the batch itself
                if (allBatchReferences.batch != null)
                {
                    Db.Batches.Remove(allBatchReferences.batch);
                }
            }

            Db.SaveChanges();

            return true;
        }

        [HttpPost, Route("api/course/mapUserstoBatch")]
        public object mapUserstoBatch(AddUsersToBatchRoleRequest request)
        {
            return DBEntityHelper.mapUserstoBatch(request, Db, dbPointer, accessTokenString);
        }

        [HttpPost, Route("api/course/mapUserstoCourse")]
        public object mapUserstoCourse(AddUsersToCourseRoleRequest request)
        {
            var ioHelper = AppHelpers.getIoHelper();
            foreach (int learnerId in request.userIds)
            {
                var courseUserMaping = Db.Course_User_Mapping.Create();
                courseUserMaping.User_Id = learnerId;
                courseUserMaping.User_Context_Id = request.userContext;
                courseUserMaping.User_Role_Name = request.userRoleName;
                courseUserMaping.Course_ID = request.courseId;
                courseUserMaping.Updated_On = DateTime.UtcNow;
                Db.Course_User_Mapping.Add(courseUserMaping);
            }
            Db.SaveChanges();

            var userDetails = (from courseDetail in Db.Course_User_Mapping
                               where courseDetail.Course_ID == request.courseId
                               select new UserWithMetaData()
                               {
                                   FirstName = courseDetail.Users.First_Name,
                                   LastName = courseDetail.Users.Last_Name,
                                   ProfilePic = courseDetail.Users.Profile_Pic,
                                   RoleName = courseDetail.User_Role_Name,
                                   Email = courseDetail.Users.Email,
                                   UserId = courseDetail.Users.User_Id,
                                   UserName = courseDetail.Users.User_Name,
                                   userMetaDataItems = courseDetail.Users.User_Meta_Data.ToList()
                               }).ToList();
            userDetails.ForEach(u => u.ProfilePic = ioHelper.getAbsoluteUrl(u.ProfilePic, false));

            List<Dictionary<string, string>> usersList = DBEntityHelper.packageAsUserList(dbPointer, userDetails, Db);
            return new
            {
                usersList
            };
        }

        [HttpPost, Route("api/course/saveBatch")]
        public int saveBatch(AddBatchRequest request)
        {
            Batches batch;
            if (request.batchId == 0)
            {
                batch = Db.Batches.Create();
                batch.Batch_Name = request.batchName;
                batch.Course_Id = request.courseId;
                batch.Batch_Created_By = userId;
                batch.Updated_On = DateTime.UtcNow;
                batch.Batch_End_Date = request.batchEndDate;
                Db.Batches.Add(batch);
            }
            else
            {
                batch = Db.Batches.Find(request.batchId);
                batch.Batch_Name = request.batchName;
                batch.Batch_End_Date = request.batchEndDate;
                batch.Updated_On = DateTime.UtcNow;
            }
            Db.SaveChanges();

            return batch.Batch_ID;
        }

        [HttpPost, Route("api/course/updateCourseEndDateForStudent")]
        public bool updateCourseEndDateForStudent(BatchUserInfo request)
        {
            var userMapping = (from mappedUser in Db.Batches_User_Mapping
                               where mappedUser.Batch_Id == request.batchId &&
                                     mappedUser.User_Id == request.userId
                               select mappedUser).First();
            userMapping.Available_Until = request.batchEndDate;
            userMapping.Updated_On = DateTime.UtcNow;
            Db.SaveChanges();
            return true;
        }


        /* THIS METHOD DOES NOT SEEM TO BE USED
         * private void MapUserToBatch(int[] userIds, string roleName, UserContexts userContext, int batchId, int courseId)
        {
            var existingUsers = Db.Batches_User_Mapping.Where(s => s.User_Role_Name == roleName && s.Batch_Id == batchId && s.Course_ID == courseId).ToList();
            var existingUserIds = existingUsers.Select(s => s.User_Id).ToList();

            var removedTeachers = existingUserIds.Except(userIds).ToArray();
            var newUserMappings = userIds.Except(existingUserIds).ToArray();
            if (removedTeachers.Length > 0)
            {
                Db.Batches_User_Mapping.RemoveRange(
                    existingUsers.Where(userRole => removedTeachers.Contains(userRole.User_Id) && userRole.User_Role_Name == roleName).ToList());
            }

            foreach (var userId in newUserMappings)
            {
                var batchUserMapping = Db.Batches_User_Mapping.Create();
                batchUserMapping.User_Id = userId;
                batchUserMapping.Batch_Id = batchId;
                batchUserMapping.Course_ID = courseId;
                batchUserMapping.Updated_On = DateTime.UtcNow;
                batchUserMapping.User_Role_Name = roleName;
                batchUserMapping.User_Context_Id = (int)userContext;
                Db.Batches_User_Mapping.Add(batchUserMapping);
            }
        }*/

        [HttpGet, Route("api/course/getAllUsersUnderBatch/{batchId}")]
        public object getAllUsersUnderBatch(int batchId)
        {

            var usersList = getBatchUserMappings(batchId);
            var courseDetails = (from batch in Db.Batches
                                 where batch.Batch_ID == batchId
                                 select new
                                 {
                                     courseId = batch.Course_Id,
                                     programId = batch.Courses.Program_Id
                                 }).FirstOrDefault();

            var allOtherCouseBatches = (from s in Db.Batches
                                        where s.Batch_ID != batchId && s.Course_Id != courseDetails.courseId &&
                                            s.Courses.Program_Id == courseDetails.programId
                                        select new
                                        {
                                            courseId = s.Course_Id,
                                            courseName = s.Courses.Course_Name,
                                            batchId = s.Batch_ID,
                                            batchName = s.Batch_Name
                                        }).ToList();

            return new
            {
                usersList,
                allOtherCouseBatches
            };
        }

        // TODO: OUTER JOIN IN Query can be removed
        private List<Dictionary<string, string>> getBatchUserMappings(int batchId)
        {
            var ioHelper = AppHelpers.getIoHelper();
            var users = (from user in Db.Users
                         join batchUserMapping in Db.Batches_User_Mapping on user.User_Id equals batchUserMapping.User_Id into
                             batchUserMappings
                         from batchUser in batchUserMappings.DefaultIfEmpty()
                         join batch in Db.Batches on batchUser.Batch_Id equals batch.Batch_ID
                         where batch.Batch_ID == batchId
                         select new UserWithMetaData
                         {
                             UserId = user.User_Id,
                             userMetaDataItems = user.User_Meta_Data.ToList(),
                             UserName = user.User_Name,
                             FirstName = user.First_Name,
                             LastName = user.Last_Name,
                             Email = user.Email,
                             RoleName = batchUser.User_Role_Name,
                             ProfilePic = user.Profile_Pic,
                             userProfileLinks = user.User_Profile_Links,
                             userCourseEndDate = batchUser.Available_Until
                         }).DistinctBy(s => new { userId = s.UserId, roleName = s.RoleName }).ToList();
            users.ForEach(s =>
            {
                s.ProfilePic = ioHelper.getAbsoluteUrl(s.ProfilePic, false);
            });

            List<Dictionary<string, string>> usersList = DBEntityHelper.packageAsUserList(dbPointer, users, Db);

            return usersList;
        }

        [HttpGet, Route("api/course/unmapParticipantFromCourse/{courseId}/{participantId}")]
        public bool unmapParticipantFromCourse(int courseId, int participantId)
        {

            var isUserPartofCourse = (from coursemapping in Db.Course_User_Mapping
                                      where coursemapping.User_Id == participantId
                                            && coursemapping.Course_ID == courseId
                                      select coursemapping.Course_ID).Any();

            if (!isUserPartofCourse)
            {
                throw new Exception("Participant not mapped to Course " + courseId);
            }

            var courseUserMapping = Db.Course_User_Mapping.FirstOrDefault(s => s.User_Id == participantId && s.Course_ID == courseId);
            if (courseUserMapping != null)
            {
                Db.Course_User_Mapping.Remove(courseUserMapping);
            }

            Db.SaveChanges();
            return true;
        }

        [HttpGet, Route("api/course/copyMappingFromBath/{batchId}/{courseId}/{copyBatchId}/{copyCourserId}/{isOverride}")]
        public object copyMappingFromBath(int batchId, int courseId, int copyBatchId, int copyCourserId, bool isOverride)
        {
            var copyFromMappings = Db.Batches_User_Mapping.Where(s => s.Batch_Id == copyBatchId && s.Course_ID == copyCourserId).ToList();
            var existingMappings =
                Db.Batches_User_Mapping.Where(s => s.Batch_Id == batchId && s.Course_ID == courseId).ToList();

            var copyFromUserIds = copyFromMappings.Where(s => s.User_Context_Id == (int)UserContexts.STUDENT).Select(s => s.User_Id).ToList();

            var conflictUsers = Db.Batches_User_Mapping.Where(s =>
                    s.Course_ID == courseId && s.User_Context_Id == (int)UserContexts.STUDENT &&
                    copyFromUserIds.Contains(s.User_Id) && s.Batch_Id != batchId)
                .Select(s => new
                {
                    userFullName = s.Users.Display_Name,
                    userId = s.User_Id
                }).ToList();

            bool isSuccess = false;
            List<Dictionary<string, string>> usersList = new List<Dictionary<string, string>>();
            if (conflictUsers.Count() == 0 || isOverride)
            {
                var conflictUserIds = conflictUsers.Select(s => s.userId).ToList();
                copyFromMappings.RemoveAll(s => conflictUserIds.Contains(s.User_Id) && s.User_Context_Id == (int)UserContexts.STUDENT);

                foreach (var existingMapping in existingMappings)
                {
                    Db.Batches_User_Mapping.Remove(existingMapping);
                }

                foreach (var copyFromMapping in copyFromMappings)
                {
                    copyFromMapping.Batch_Id = batchId;
                    copyFromMapping.Course_ID = courseId;
                    copyFromMapping.Updated_On = DateTime.UtcNow;
                    copyFromMapping.Available_Until = null;
                    Db.Batches_User_Mapping.Add(copyFromMapping);
                }
                Db.SaveChanges();
                isSuccess = true;
                usersList = getBatchUserMappings(batchId);
            }

            return new
            {
                isSuccess,
                conflictUsers,
                isConflict = conflictUsers.Count() > 0,
                usersList
            };
        }

        [HttpGet, Route("api/course/unmapParticipantFromBatch/{batchId}/{participantId}")]
        public bool unmapParticipantFromBatch(int batchId, int participantId)
        {
            DBEntityHelper.unmapParticipantFromBatch(Db, participantId, batchId);
            return true;
        }


        [HttpGet, Route("api/course/getProgramDetails/{courseId}")]
        public object getProgramDetails(int courseId)
        {
            var ioHelper = AppHelpers.getIoHelper();
            ProgramInfo program;
            CourseEntity courseData;

            var courseDetails = (from course in Db.Courses
                                 where course.Course_Id == courseId
                                 select course).FirstOrDefault();

            if (courseDetails != null)
            {
                program = new ProgramInfo
                {
                    programId = courseDetails.Programs.Program_Id,
                    name = courseDetails.Programs.Program_Name,
                    deliveryModel = courseDetails.Programs.Delivery_Model
                };
                courseData = new CourseEntity()
                {
                    courseId = courseId,
                    name = courseDetails.Course_Name,
                    imageUrl = ioHelper.getAbsoluteUrl(courseDetails.Course_Image_URL, false)
                };
                return new
                {
                    program,
                    courseData
                };
            }
            return null;

        }

        [HttpGet, Route("api/course/getUpcomingLiveClasses/{programId}")]
        public List<object> getUpcomingLiveClasses(int programId)
        {

            var batchIds = (from batchUserMapping in Db.Batches_User_Mapping
                            where
                            batchUserMapping.User_Id == userId &&
                            batchUserMapping.Batches.Courses.Program_Id == programId
                            select batchUserMapping.Batch_Id
                          ).ToList();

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
                                                  courseName = lessonExecution.Lesson_Plans.Lessons.Courses.Course_Name
                                              }).ToList();

            var plannedLiveClasses = plannedLiveClassCollection.Select(s => new
            {
                classId = s.classId,
                planItemkey = s.planItemkey,
                classDescription = s.classDescription,
                courseName = s.courseName,
                scheduleDetails = JsonConvert.DeserializeObject<LiveSession>(s.metaData)
            }).Where(s => s.scheduleDetails.sessionStartDate.HasValue && s.scheduleDetails.sessionStartDate >= DateTime.Today).OrderBy(s => s.scheduleDetails.sessionStartDate).ToList();

            var toReturn = new List<object>();
            toReturn.AddRange(plannedLiveClasses);

            return toReturn;
        }

        [HttpPost, Route("api/course/getFeedbackAnalyticsByCourse")]
        public FeedbackAnalyticsByCourse getFeedbackAnalyticsByCourse(SessionFeedbackAnalyticsRequest request)
        {
            List<LiveClassInfo> liveSessionInformation;
            liveSessionInformation = (from modules in Db.Modules
                                      join programs in Db.Programs on modules.Skills.Program_Id equals programs.Program_Id
                                      where request.objectIds.Contains(modules.Skill_ID)
                                      && modules.Module_Type == (int)ModuleTypes.LIVE
                                      && modules.Module_State == (int)ModuleStates.PUBLISHED
                                      && modules.Module_Publish_Date >= request.startDate && modules.Module_Publish_Date <= request.endDate
                                      && modules.Module_LessonId.HasValue
                                      select new LiveClassInfo()
                                      {
                                          liveClassId = modules.Module_LessonId.Value,
                                          courseId = modules.Skill_ID,
                                          courseName = modules.Skills.Skill_Name,
                                          programName = programs.Program_Name,
                                          programId = programs.Program_Id,
                                          lessonName = "",
                                          lessonId = 0,
                                          liveSessionName = modules.Module_Name
                                      }).ToList();

            var liveSessionIds = liveSessionInformation.Select(s => s.liveClassId).Distinct().ToList();
            var response = LiveMicroServiceHelper.getAllSessionFeedbacks(liveSessionIds, dbPointer, accessTokenString);
            var sessionAnalyticsResponseFromApi = LiveMicroServiceHelper.getAllSessionAnalytics(liveSessionIds, dbPointer, accessTokenString);
            var result = new FeedbackAnalyticsByCourse();
            var liveSessionGroups = liveSessionInformation.GroupBy(s => s.liveClassId);

            var questions = response.SelectMany(s => s.questions.Where(k => k.questionType == 1))
              .DistinctBy(s => s.questionId)
              .ToList();
            result.questions = questions;
            foreach (var liveSessionGroup in liveSessionGroups)
            {
                var liveSessionFeedback = response.FirstOrDefault(s => s.liveSessionId == liveSessionGroup.Key);

                LiveSessionLessonDetails currentAnalytics = new LiveSessionLessonDetails();

                var liveSessionDetail = liveSessionGroup.First();
                currentAnalytics.lessonId = liveSessionDetail.lessonId;
                currentAnalytics.lessonName = liveSessionDetail.lessonName;
                currentAnalytics.liveSessionId = liveSessionDetail.liveClassId;
                currentAnalytics.liveSessionName = liveSessionDetail.liveSessionName;
                currentAnalytics.planItemId = liveSessionDetail.planItemId;
                currentAnalytics.batchId = liveSessionDetail.batchId;
                currentAnalytics.attendancePercentage = Convert.ToInt32(getAttendancePercentage(sessionAnalyticsResponseFromApi, new List<int> { liveSessionDetail.liveClassId }));
                currentAnalytics.batchName = liveSessionDetail.batchName;
                if (liveSessionFeedback != null)
                {
                    currentAnalytics.deliveredBy = String.Join(",",
                        liveSessionFeedback.sessions.Select(s => s.deliverdBy).Distinct());
                    currentAnalytics.averageResponse = getAverageFeedbackResponse(response, questions,
                        new List<int>() { liveSessionDetail.liveClassId });
                }
                result.lessonDetails.Add(currentAnalytics);

            }

            return result;
        }

        [HttpPost, Route("api/course/getFeedbackAnalyticsByBatch")]
        public FeedbackAnalyticsByCourse getFeedbackAnalyticsByBatch(SessionFeedbackAnalyticsByBatch request)
        {
            List<LiveClassInfo> liveSessionInformation = new List<LiveClassInfo>();
            var liveSessionIds = liveSessionInformation.Select(s => s.liveClassId).Distinct().ToList();
            var response = LiveMicroServiceHelper.getAllSessionFeedbacks(liveSessionIds, dbPointer, accessTokenString);
            var sessionAnalyticsResponseFromApi = LiveMicroServiceHelper.getAllSessionAnalytics(liveSessionIds, dbPointer, accessTokenString);


            var result = new FeedbackAnalyticsByCourse();
            var liveSessionGroups = liveSessionInformation.GroupBy(s => s.liveClassId);

            var questions = response.SelectMany(s => s.questions.Where(k => k.questionType == 1))
              .DistinctBy(s => s.questionId)
              .ToList();
            result.questions = questions;
            foreach (var liveSessionGroup in liveSessionGroups)
            {
                var liveSessionFeedback = response.FirstOrDefault(s => s.liveSessionId == liveSessionGroup.Key);

                LiveSessionLessonDetails currentAnalytics = new LiveSessionLessonDetails();

                var liveSessionDetail = liveSessionGroup.First();
                currentAnalytics.lessonId = liveSessionDetail.lessonId;
                currentAnalytics.lessonName = liveSessionDetail.lessonName;
                currentAnalytics.liveSessionId = liveSessionDetail.liveClassId;
                currentAnalytics.liveSessionName = liveSessionDetail.liveSessionName;
                currentAnalytics.planItemId = liveSessionDetail.planItemId;
                currentAnalytics.batchId = liveSessionDetail.batchId;
                currentAnalytics.attendancePercentage = Convert.ToInt32(getAttendancePercentage(sessionAnalyticsResponseFromApi, new List<int> { liveSessionDetail.liveClassId }));
                currentAnalytics.batchName = liveSessionDetail.batchName;
                if (liveSessionFeedback != null)
                {
                    currentAnalytics.deliveredBy = String.Join(",",
                        liveSessionFeedback.sessions.Select(s => s.deliverdBy).Distinct());
                    currentAnalytics.averageResponse = getAverageFeedbackResponse(response, questions,
                        new List<int>() { liveSessionDetail.liveClassId });
                }
                result.lessonDetails.Add(currentAnalytics);

            }

            return result;
        }

        [HttpPost, Route("api/course/getFeedbackAnalyticsByProgram")]
        public FeedbackAnalyticsByProgram getFeedbackAnalyticsByProgram(SessionFeedbackAnalyticsRequest request)
        {
            var liveSessionInformation = new List<LiveClassInfo>();
            var fetchForAllCourses = request.objectIds == null || request.objectIds.Length == 0;

            liveSessionInformation = (from modules in Db.Modules
                                      join programs in Db.Programs on modules.Skills.Program_Id equals programs.Program_Id
                                      where (fetchForAllCourses || request.objectIds.Contains(programs.Program_Id))
                                      && modules.Module_Type == (int)ModuleTypes.LIVE
                                      && modules.Module_State == (int)ModuleStates.PUBLISHED
                                      && modules.Module_Publish_Date >= request.startDate && modules.Module_Publish_Date <= request.endDate
                                      && modules.Module_LessonId.HasValue
                                      select new LiveClassInfo()
                                      {
                                          liveClassId = modules.Module_LessonId.Value,
                                          courseId = modules.Skill_ID,
                                          courseName = modules.Skills.Skill_Name,
                                          programName = programs.Program_Name,
                                          programId = programs.Program_Id,
                                          lessonName = "",
                                          lessonId = 0
                                      }).ToList();


            var liveSessionIds = liveSessionInformation.Select(s => s.liveClassId).Distinct().ToList();
            var response = LiveMicroServiceHelper.getAllSessionFeedbacks(liveSessionIds, dbPointer, accessTokenString);
            var attendanceResponseFromApi = LiveMicroServiceHelper.getAllSessionAnalytics(liveSessionIds, dbPointer, accessTokenString);
            var result = new FeedbackAnalyticsByProgram();
            var courseGroups = liveSessionInformation.GroupBy(s => new { s.courseId, s.batchId });


            var questions = response.SelectMany(s => s.questions.Where(k => k.questionType == 1))
                .DistinctBy(s => s.questionId)
                .ToList();
            result.questions = questions;
            foreach (var courseGroup in courseGroups)
            {
                var courseLiveSessionIds = courseGroup.ToList().Select(s => s.liveClassId).Distinct().ToList();
                LiveSessionCourseDetails currentAnalytics = new LiveSessionCourseDetails();
                var courseDetails = courseGroup.First();

                var userRoleRecord = courseDetails.userRoles.Where(a => a.userId == userId).FirstOrDefault();

                currentAnalytics.programId = courseDetails.programId;
                currentAnalytics.programName = courseDetails.programName;
                currentAnalytics.courseId = courseDetails.courseId;
                currentAnalytics.batchId = courseDetails.batchId;
                currentAnalytics.batchName = courseDetails.batchName;
                currentAnalytics.courseName = courseDetails.courseName;
                currentAnalytics.isTeacher = (userRoleRecord != null) ? userRoleRecord.userRole.ToLower() == "teacher" : false;
                currentAnalytics.noOfLiveClasses = courseLiveSessionIds.Count();
                currentAnalytics.attendancePercentage = getAttendancePercentage(attendanceResponseFromApi, courseLiveSessionIds);
                currentAnalytics.averageResponse = getAverageFeedbackResponse(response, questions, courseLiveSessionIds);

                result.courseDetails.Add(currentAnalytics);
            }

            return result;
        }

        [HttpPost, Route("api/course/getLiveClassAnalyticsByCourse")]
        public List<LiveSessionAnalyticsDetail> getLiveClassAnalyticsByCourse(SessionFeedbackAnalyticsBaseRequest request)
        {
            var liveSessionInformation = (from modules in Db.Modules
                                          join programs in Db.Programs on modules.Skills.Program_Id equals programs.Program_Id
                                          where modules.Module_Type == (int)ModuleTypes.LIVE
                                          && modules.Module_State == (int)ModuleStates.PUBLISHED
                                          && modules.Module_Publish_Date >= request.startDate && modules.Module_Publish_Date <= request.endDate
                                          && modules.Module_LessonId.HasValue && modules.Module_LessonId > 0
                                          select new LiveClassInfo
                                          {
                                              liveClassId = modules.Module_LessonId.Value,
                                              courseId = modules.Skill_ID,
                                              courseName = modules.Skills.Skill_Name,
                                              programName = programs.Program_Name,
                                              programId = programs.Program_Id,
                                              lessonName = "",
                                              lessonId = 0,
                                              launchDate = modules.Module_Publish_Date.Value,
                                              liveSessionName = modules.Module_Name,
                                              moduleId = modules.Module_ID
                                          }).ToList();


            var moduleIds = liveSessionInformation.Select(s => s.moduleId).Distinct().ToList();
            var response = LiveMicroServiceHelper.getAllSessionFeedbacks(moduleIds, dbPointer, accessTokenString);
            var result = new List<LiveSessionAnalyticsDetail>();
            var courseGroups = liveSessionInformation.GroupBy(s => new { s.courseId, s.batchId });

            var liveClassStreamAnalyticsFromAPI = LiveMicroServiceHelper.getLiveSessionsStreamAnalytics(moduleIds, dbPointer, accessTokenString);

            foreach (var sessionInfo in liveSessionInformation)
            {

                var liveClassStreamAnalytics = liveClassStreamAnalyticsFromAPI.FirstOrDefault(session => session.liveSessionId == sessionInfo.liveClassId);
                LiveSessionAnalyticsDetail currentAnalytics = new LiveSessionAnalyticsDetail();
                currentAnalytics.programId = sessionInfo.programId;
                currentAnalytics.programName = sessionInfo.programName;
                currentAnalytics.courseId = sessionInfo.courseId;
                currentAnalytics.courseName = sessionInfo.courseName;
                currentAnalytics.liveClassName = sessionInfo.liveSessionName;
                currentAnalytics.launchDate = sessionInfo.launchDate;
                currentAnalytics.liveSessionId = sessionInfo.liveClassId;
                if (liveClassStreamAnalytics.isLiveClassHappened)
                {
                    var sessionInformation = liveClassStreamAnalytics.overAllSessionAnalytics.sessionInformation.FirstOrDefault();
                    currentAnalytics.streamAnalytics = getLiveSessionStreamInformation(liveClassStreamAnalytics);
                    if (sessionInformation != null)
                    {
                        currentAnalytics.deliveredBy = sessionInformation.instructorFirstName + sessionInformation.instructorLastName;
                        currentAnalytics.numberOfParticipants = currentAnalytics.streamAnalytics.numberOfParticipants;
                    }

                }
                currentAnalytics.isLiveClassHappened = liveClassStreamAnalytics.isLiveClassHappened;
                result.Add(currentAnalytics);
            }

            return result;
        }

        private SessionStreamAnalytics getLiveSessionStreamInformation(LiveSessionsStreamAnalytics sessionStreamDetails)
        {
            var liveStreamAnalytics = new SessionStreamAnalytics();
            if (sessionStreamDetails != null)
            {
                OverallSessionAnalytics sessionAnalytics = new OverallSessionAnalytics();

                sessionAnalytics.sessionInformation = sessionStreamDetails.overAllSessionAnalytics.sessionInformation;
                var participantDurationInfo = getParticipantDurationInfo(sessionAnalytics);
                var attendedParticipants = getAttendedParticipants(sessionAnalytics);
                liveStreamAnalytics = sessionStreamDetails.streamAnalytics;
                liveStreamAnalytics.numberOfParticipants = attendedParticipants.Count;
                liveStreamAnalytics.participantsReceivedDuration = participantDurationInfo.Sum(a => a.receivingDuration);
                liveStreamAnalytics.instructorVideoDuration = liveStreamAnalytics.instructorVideoDuration > liveStreamAnalytics.totalSessionDuration ? liveStreamAnalytics.totalSessionDuration : liveStreamAnalytics.instructorVideoDuration;
                var participantVideoStream = new List<ParticipantVideoStreamAnalytics>();
                foreach (var participantInfo in attendedParticipants)
                {
                    var currentParticipantDuration = liveStreamAnalytics.participantsVideoStreams.FirstOrDefault(participantDuration => participantDuration.userName == participantInfo.userName);

                    if (currentParticipantDuration != null)
                    {
                        participantInfo.publishingDuration = currentParticipantDuration.duration;
                    }
                    participantVideoStream.Add(participantInfo);
                }
                liveStreamAnalytics.participantsVideoStreams = participantVideoStream;
            }

            return liveStreamAnalytics;
        }

        private List<ParticipantVideoStreamAnalytics> getAttendedParticipants(OverallSessionAnalytics liveSessionAnalytics)
        {
            List<ParticipantVideoStreamAnalytics> participantDurationInfo = new List<ParticipantVideoStreamAnalytics>();
            if (liveSessionAnalytics.sessionInformation != null)
            {
                foreach (var sessionAnalytics in liveSessionAnalytics.sessionInformation)
                {
                    foreach (var participant in sessionAnalytics.participants)
                    {
                        if (participant.durationInfos.Count == 0)
                        {
                            continue;
                        }
                        foreach (sessionDurationInfo sessionDurationInfo in participant.durationInfos)
                        {
                            var sessionParticipant = participantDurationInfo.FirstOrDefault(p => p.userName == participant.participantUniqueName);
                            var duration = (sessionDurationInfo.endTime - sessionDurationInfo.startTime).TotalMilliseconds;
                            if (sessionParticipant == null)
                            {
                                participantDurationInfo.Add(new ParticipantVideoStreamAnalytics
                                {
                                    userName = participant.participantUniqueName, 
                                    fullName = participant.participantDisplayName
                                });
                            } 

                        }

                    }
                }

            }
            return participantDurationInfo;

        }
        private List<ParticipantVideoStreamAnalytics> getParticipantDurationInfo(OverallSessionAnalytics liveSessionAnalytics)
        {
            List<ParticipantVideoStreamAnalytics> participantDurationInfo = new List<ParticipantVideoStreamAnalytics>();
            if (liveSessionAnalytics.sessionInformation != null)
            {
                foreach (var sessionAnalytics in liveSessionAnalytics.sessionInformation)
                {
                    foreach (var participant in sessionAnalytics.participants)
                    {
                        if (participant.avDurationInfos.Count == 0)
                        {
                            continue;
                        }
                        foreach (sessionDurationInfo sessionDurationInfo in participant.avDurationInfos)
                        {
                            var sessionParticipant = participantDurationInfo.FirstOrDefault(p => p.userName == participant.participantUniqueName);
                            var duration = (sessionDurationInfo.endTime - sessionDurationInfo.startTime).TotalMilliseconds;
                            if (sessionParticipant == null)
                            {
                                participantDurationInfo.Add(new ParticipantVideoStreamAnalytics
                                {
                                    userName = participant.participantUniqueName,
                                    receivingDuration = (long)duration,
                                    fullName = participant.participantDisplayName
                                });
                            }
                            else
                            {
                                sessionParticipant.receivingDuration += (long)duration;
                            }

                        }

                    }
                }

            }
            return participantDurationInfo;

        }
        private int getNumberOfParticipants(OverallSessionAnalytics liveSessionAnalytics)
        {
            int attendeeParticipants = 0;
            List<ParticipantDurationInformation> participantDurationInfo = new List<ParticipantDurationInformation>();
            foreach (var sessionAnalytics in liveSessionAnalytics.sessionInformation)
            {
                foreach (var participant in sessionAnalytics.participants)
                {
                    if (participant.durationInfos.Count == 0)
                    {
                        continue;
                    }
                    var sessionParticipant = participantDurationInfo.FirstOrDefault(p => p.participantUserName == participant.participantUniqueName);
                    if (sessionParticipant == null)
                    {
                        participantDurationInfo.Add(new ParticipantDurationInformation
                        {
                            participantUserName = participant.participantUniqueName
                        });
                    }
                }
            }
            attendeeParticipants = participantDurationInfo.Count;
            return attendeeParticipants;
        }

        private double getAttendancePercentage(List<OverallSessionAnalytics> attendanceResponseFromApi, List<int> liveSessionIds)
        {
            double percentage = 0, overallPercentage = 0;
            Dictionary<int, int> percentageForLiveClass = new Dictionary<int, int>();
            var courseAttendanceSessionAnalytics = attendanceResponseFromApi.Where(session => liveSessionIds.Contains(session.sessionId)).ToList();

            foreach (var overallAnalytics in courseAttendanceSessionAnalytics)
            {
                double attendeeParticipants = 0, totalCourseLiveClassParticipants = 0;
                List<ParticipantDurationInformation> participantDurationInfo = new List<ParticipantDurationInformation>();
                foreach (var sessionAnalytics in overallAnalytics.sessionInformation)
                {
                    foreach (var participant in sessionAnalytics.participants)
                    {
                        if (participant.durationInfos.Count == 0)
                        {
                            continue;
                        }
                        var sessionParticipant = participantDurationInfo.FirstOrDefault(p => p.participantUserName == participant.participantUniqueName);
                        if (sessionParticipant == null)
                        {
                            participantDurationInfo.Add(new ParticipantDurationInformation
                            {
                                participantUserName = participant.participantUniqueName
                            });
                        }
                    }
                    totalCourseLiveClassParticipants = sessionAnalytics.participants.Count;
                    attendeeParticipants = participantDurationInfo.Count;
                }
                if (totalCourseLiveClassParticipants > 0)
                {
                    percentage = attendeeParticipants / totalCourseLiveClassParticipants * 100;
                }
                percentageForLiveClass.Add(overallAnalytics.sessionId, Convert.ToInt32(percentage));
            }
            if (percentageForLiveClass.Count > 0)
            {
                overallPercentage = percentageForLiveClass.Average(q => q.Value);
            }
            return overallPercentage;
        }


        [HttpPost, Route("api/course/getFeedbackAnalyticsByTeacher")]
        public FeedbackAnalyticsByTeachers getFeedbackAnalyticsByTeacher(SessionFeedbackAnalyticsBaseRequest request)
        {
            var liveSessionInformation = (from modules in Db.Modules
                                          join programs in Db.Programs on modules.Skills.Program_Id equals programs.Program_Id
                                          where modules.Module_Type == (int)ModuleTypes.LIVE
                                               && modules.Module_State == (int)ModuleStates.PUBLISHED
                                               && modules.Module_Publish_Date >= request.startDate && modules.Module_Publish_Date <= request.endDate
                                               && modules.Module_LessonId.HasValue
                                          select new LiveClassInfo()
                                          {
                                              liveClassId = modules.Module_LessonId.Value,
                                              courseId = modules.Skill_ID,
                                              courseName = modules.Skills.Skill_Name,
                                              programName = programs.Program_Name,
                                              programId = programs.Program_Id,
                                              lessonName = "",
                                              lessonId = 0
                                          }).ToList();

            var liveSessionIds = liveSessionInformation.Select(s => s.liveClassId).Distinct().ToList();
            var response = LiveMicroServiceHelper.getAllSessionFeedbacks(liveSessionIds, dbPointer, accessTokenString);
            var sessionAnalyticsFromApi = LiveMicroServiceHelper.getAllSessionAnalytics(liveSessionIds, dbPointer, accessTokenString);
            var result = new FeedbackAnalyticsByTeachers();
            var sessionInfo = response.SelectMany(s => s.sessions.Select(k => new
            {
                k.ParticipantFeedBacks,
                k.deliverdBy,
                k.sessionNo,
                s.liveSessionId,
                k.deliverdById
            })).GroupBy(s => s.deliverdById);


            var questions = response.SelectMany(s => s.questions.Where(k => k.questionType == 1))
                .DistinctBy(s => s.questionId)
                .ToList();
            result.questions = questions;
            foreach (var sessionDetail in sessionInfo)
            {
                var teacherLiveSessionIds = sessionDetail.ToList().Select(s => s.liveSessionId).Distinct().ToList();
                TeacherLiveClassDetails currentAnalytics = new TeacherLiveClassDetails();
                var sessionDeliveryDetail = sessionDetail.First();
                currentAnalytics.userId = sessionDeliveryDetail.deliverdById;
                currentAnalytics.teacherName = sessionDeliveryDetail.deliverdBy;
                currentAnalytics.noOfLiveClasses = teacherLiveSessionIds.Count();
                currentAnalytics.attendancePercentage = Convert.ToInt32(getAttendancePercentage(sessionAnalyticsFromApi, teacherLiveSessionIds));
                currentAnalytics.averageResponse = getAverageFeedbackResponse(response, questions, teacherLiveSessionIds, sessionDeliveryDetail.deliverdById);
                result.teacherInfo.Add(currentAnalytics);
            }

            return result;
        }



        [HttpPost, Route("api/course/getFeedbackAnalyticsByTeacherId")]
        public FeedbackAnalyticsWithTeacherDetailedInfo getFeedbackAnalyticsByTeacherId(SessionFeedbackAnalyticsById request)
        {
            var liveSessionInformation = (from modules in Db.Modules
                                          join programs in Db.Programs on modules.Skills.Program_Id equals programs.Program_Id
                                          where modules.Module_Type == (int)ModuleTypes.LIVE
                                               && modules.Module_State == (int)ModuleStates.PUBLISHED
                                               && modules.Module_Publish_Date >= request.startDate && modules.Module_Publish_Date <= request.endDate
                                               && modules.Module_LessonId.HasValue
                                          select new LiveClassInfo()
                                          {
                                              liveClassId = modules.Module_LessonId.Value,
                                              courseId = modules.Skill_ID,
                                              courseName = modules.Skills.Skill_Name,
                                              programName = programs.Program_Name,
                                              programId = programs.Program_Id,
                                              lessonName = "",
                                              lessonId = 0,
                                              liveSessionName = modules.Module_Name
                                          }).ToList();


            var liveSessionIds = liveSessionInformation.Select(s => s.liveClassId).Distinct().ToList();
            var response = LiveMicroServiceHelper.getAllSessionFeedbacks(liveSessionIds, dbPointer, accessTokenString);
            var sessionAnalyticsFromApi = LiveMicroServiceHelper.getAllSessionAnalytics(liveSessionIds, dbPointer, accessTokenString);
            var result = new FeedbackAnalyticsWithTeacherDetailedInfo();
            var sessionInfo =
                response.SelectMany(
                    s => s.sessions.Where(session => session.deliverdById == request.objectId).Select(k => new
                    {
                        k.ParticipantFeedBacks,
                        k.deliverdBy,
                        k.sessionNo,
                        s.liveSessionId,
                        k.deliverdById
                    })).Select(s => s.liveSessionId).Distinct().ToList();

            var questions = response.Where(s => sessionInfo.Contains(s.liveSessionId)).SelectMany(s => s.questions.Where(k => k.questionType == 1))
                .DistinctBy(s => s.questionId)
                .ToList();
            result.questions = questions;

            var sessionGroupInfo = liveSessionInformation.Where(s => sessionInfo.Contains(s.liveClassId)).GroupBy(s => s.liveClassId).ToList();

            foreach (var sessionGroup in sessionGroupInfo)
            {
                TeacherLiveClassDetailedInfo currentAnalytics = new TeacherLiveClassDetailedInfo();
                var sessionDetail = sessionGroup.First();
                currentAnalytics.programName = sessionDetail.programName;
                currentAnalytics.courseName = sessionDetail.courseName;
                currentAnalytics.lessonName = sessionDetail.lessonName;
                currentAnalytics.liveSessionName = sessionDetail.liveSessionName;
                currentAnalytics.planItemId = sessionDetail.planItemId;
                currentAnalytics.batchId = sessionDetail.batchId;
                currentAnalytics.attendancePercentage = Convert.ToInt32(getAttendancePercentage(sessionAnalyticsFromApi, new List<int> { sessionDetail.liveClassId }));
                currentAnalytics.averageResponse = getAverageFeedbackResponse(response, questions, new List<int>() { sessionDetail.liveClassId }, request.objectId);
                result.teacherInfo.Add(currentAnalytics);
            }

            return result;
        }
        [DoesUserHasAdminContext]
        [HttpPost, Route("api/course/getFeedbackAnalyticsTrend")]
        public FeedbackAnalyticsAverageTrendInfo getFeedbackAnalyticsTrend(SessionFeedbackAnalyticsRequest request)
        {


            var fetchForAllCourses = request.objectIds == null || request.objectIds.Length == 0;

            List<LiveClassInfo> liveSessionInformation = (from modules in Db.Modules
                                                          join programs in Db.Programs on modules.Skills.Program_Id equals programs.Program_Id
                                                          where
                                                          (fetchForAllCourses || request.objectIds.Contains(programs.Program_Id)) &&
                                                            modules.Module_Type == (int)ModuleTypes.LIVE
                                                               && modules.Module_State == (int)ModuleStates.PUBLISHED
                                                               && modules.Module_Publish_Date >= request.startDate && modules.Module_Publish_Date <= request.endDate
                                                               && modules.Module_LessonId.HasValue
                                                          select new LiveClassInfo()
                                                          {
                                                              liveClassId = modules.Module_LessonId.Value,
                                                              courseId = modules.Skill_ID,
                                                              courseName = modules.Skills.Skill_Name,
                                                              programName = programs.Program_Name,
                                                              programId = programs.Program_Id,
                                                              lessonName = "",
                                                              lessonId = 0,
                                                              liveSessionName = modules.Module_Name,
                                                              launchDate = modules.Module_Publish_Date.Value
                                                          }).ToList();


            var liveSessionIds = liveSessionInformation.Select(s => s.liveClassId).Distinct().ToList();
            var response = LiveMicroServiceHelper.getAllSessionFeedbacks(liveSessionIds, dbPointer, accessTokenString);
            var sessionAnalyticsResponse = LiveMicroServiceHelper.getAllSessionAnalytics(liveSessionIds, dbPointer, accessTokenString);
            var result = new FeedbackAnalyticsAverageTrendInfo();

            var questions = response.SelectMany(s => s.questions.Where(k => k.questionType == 1))
                .DistinctBy(s => s.questionId)
                .ToList();
            result.questions = questions;

            //  var sessionGroupInfo = liveSessionInformation.GroupBy(s => s.launchDate.Date).ToList();


            var dates = new List<DateTime>();
            var startDate = request.startDate;
            while (startDate < request.endDate)
            {
                dates.Add(startDate);
                startDate = startDate.AddDays(1);
            }
            foreach (var date in dates)
            {
                var endTime = date.AddDays(1).AddMinutes(-1);
                FeedbackAnalyticsTrendInfo currentAnalytics = new FeedbackAnalyticsTrendInfo();
                AttendanceAnalyticsTrendInfo attendanceAnalytics = new AttendanceAnalyticsTrendInfo();
                var liveClassIds = liveSessionInformation.Where(s => s.launchDate >= date && s.launchDate < endTime).Select(s => s.liveClassId).ToList();
                currentAnalytics.averageResponse = getAverageFeedbackResponse(response, questions, liveClassIds);
                attendanceAnalytics.attendancePercentage = Convert.ToInt32(getAttendancePercentage(sessionAnalyticsResponse, liveClassIds));
                result.attendanceTrendInfo.Add(attendanceAnalytics);
                result.trendInfo.Add(currentAnalytics);
            }

            return result;
        }


        private Dictionary<int, double> getAverageFeedbackResponse(List<SessionFeedback> feedbacks, List<SurveyQuestion> questions, List<int> liveSessionIds, int deliveredById = 0)
        {
            var response = new Dictionary<int, double>();
            var feedbackResponses = feedbacks.Where(s => liveSessionIds.Contains(s.liveSessionId))
                 .SelectMany(s => s.sessions.Where(session => session.deliverdById == deliveredById || deliveredById == 0)).SelectMany(k => k.ParticipantFeedBacks).SelectMany(feedback => feedback.feedbacks)
                 .ToList();

            //var test = feedbacks.Where(s => liveSessionIds.Contains(s.liveSessionId))
            //    .SelectMany(
            //        s => s.sessions.Where(session => session.deliverdById == deliveredById || deliveredById == 0))
            //    .ToList();


            foreach (var question in questions)
            {
                var questionResponses =
                    feedbackResponses.Where(s => s.questionId == question.questionId && !string.IsNullOrEmpty(s.answer)).ToList();
                var totalFeedbackRating = questionResponses.Sum(s => Convert.ToDouble(s.answer));
                response.Add(question.questionId, questionResponses.Count() > 0 ? (totalFeedbackRating / questionResponses.Count()) : 0);
            }
            return response;
        }

        #region Education Certificates

        [HttpGet, Route("api/course/getAllCourses")]
        public List<CourseDetail> getAllCourses()
        {
            var courses = (from course in Db.Courses
                           select new CourseDetail
                           {
                               courseId = course.Course_Id,
                               name = course.Course_Name
                           }).OrderBy(a => a.name).ToList();
            return courses;
        }
        #endregion
    }

}