using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;

namespace WebApiService.AppClasses.Enums
{
    public enum CourseLevelPermissionTypes
    {
        ENROLL_USERS = 110,
        VIEW_TEACHER_ANALYTICS = 111,
        CREATE_LESSONS_AND_LESSON_PLANS = 120,
        SHARE_LESSONS_AND_LESSON_PLANS = 121,
        DELIVER_LESSONS = 122,
        VIEW_STUDENT_ANALYTICS = 123,
        GRADE_ASSESSMENTS = 124,
        MAKE_FORUM_POSTS = 125,
        UPLOAD_STUDENT_ATTENDANCE = 129,
        LEARN_LESSONS = 130,
        MAKE_LEARNER_FORUM_POSTS = 131,
        VIEW_WARD_ANALYTICS = 140
    }
}