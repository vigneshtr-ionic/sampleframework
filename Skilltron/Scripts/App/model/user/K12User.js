Utils.namespace("Skilltron.model");

Skilltron.model.K12User = (function (parentClass) {

    var K12UserClass = function (config) {
        config = config || {};
        config.clientSegment = Skilltron.model.User.ClientSegments.K12;
        parentClass.call(this, config);

        this.parents = (config.parents || []).map(function (parentConfig) {
            return new Skilltron.model.K12User(parentConfig);
        });
        this.permissions = null;
        this.permissionsWithMeta = null;
        this.studentUserName = config.studentUserName || '';

        this.reportees = config.reportees || [];
    };

    Utils.extendClass(parentClass, K12UserClass);

    Utils.extend(K12UserClass.prototype, {
        // Inherited methods

        determineUserContext: function (preference) {
            var baseUserContext;
            if (preference.lastLoggedInMode == 0) {
                if (this.allowedContexts.length === 0) {
                    throw "Authenticated user {0} has NO allowed contexts!".format(this.userName);
                }
                baseUserContext = this.allowedContexts[0];
            } else {
                baseUserContext = preference.lastLoggedInMode;
            }

            return baseUserContext;
        },

        // TODO: Can be moved to super-class and hence removed from CorpUser class
        getStartPageForUser: function (userContext, fromLogin) {
            var startPageRoute, userContext = userContext || this.baseUserContext;
            switch (userContext) {
                case Skilltron.app.AppHelper.UserContexts.TEACHER:
                    // startPageRoute = "{0}/s/welcome".format(isMobile ? "/mobile" : "");
                    startPageRoute = "/tr/programspage/{0}".format(fromLogin === true ? 1 : 0);
                    break;
                case Skilltron.app.AppHelper.UserContexts.STUDENT:
                    // startPageRoute = "{0}/l/welcome".format(isMobile ? "/mobile" : "");
                    startPageRoute = "/st/programspage/{0}".format(fromLogin === true ? 1 : 0);
                    break;
                case Skilltron.app.AppHelper.UserContexts.PARENT:
                    startPageRoute = "/parent/welcome";
                    break;
                case Skilltron.app.AppHelper.UserContexts.K12ADMINISTRATOR:
                    startPageRoute = "/admin";
                    break;
            }

            return startPageRoute;
        },

        getProgramLandingPageUrl: function (programId) {
            var url = "/programs/{0}".format(programId);
            if (Heuristix.support.isMobilePhone()) {
                url = "/mobile/{0}/skills".format(programId);
            }
            return url;
        },

        // TODO: Can be moved to super-class and hence removed from CorpUser class
        getPermittedUserContexts: function () {
            return this.allowedContexts;
        },

        setSubjectLevelPermissions: function (subjectLevelPermissions) {
            this.permissions = subjectLevelPermissions;
        },

        setSubjectLevelPermissionsWithMeta: function (subjectLevelPermissionsWithMeta) {
            this.permissionsWithMeta = subjectLevelPermissionsWithMeta;
        },

        getSubjectsMethodName: function (userContext) {
            var apiMethod = "api/course/";
            if (userContext == Skilltron.app.AppHelper.UserContexts.TEACHER) {
                apiMethod += "getCoursesForTeacher";
            } else if (userContext == Skilltron.app.AppHelper.UserContexts.STUDENT) {
                apiMethod += "getCoursesForStudent";
            }
            return apiMethod;
        },

        getSubjectInfoMethodName: function () {
            return "api/course/getCourseById";
        },

        getSubjectModelClass: function () {
            return Skilltron.model.Course;
        },

        canAddPrograms: function () {
            return this.productPermissions.contains(Skilltron.model.User.ProductPermissions.ADDING_K12_PROGRAMS);
        },

        canAddSubjects: function () {
            return this.productPermissions.contains(Skilltron.model.User.ProductPermissions.ADDING_COURSES_AND_BATCHES);
        },

        canEditActivity: function (activityObject) {
            return this.canCreateLessonsAndPlans() || activityObject.isPersonalized;
        },

        canEditActivitySettings: function () {
            return this.canCreateLessonsAndPlans();
        },

        // Sub-class methods

        getClientSegmentCls: function () {
            return "k12";
        },

        canCreateLessonsAndPlans: function () {
            return this.hasPermissions() && (this.permissions.contains(K12UserClass.CourseLevelPermissions.CREATE_LESSONS_AND_PLANS) ||
                this.permissions.contains(K12UserClass.CourseLevelPermissions.CREATE_MASTER_LESSONS_AND_PLANS));
        },

        canCreateMasterLessonsAndPlans: function () {
            return this.hasPermissions() && this.permissions.contains(K12UserClass.CourseLevelPermissions.CREATE_MASTER_LESSONS_AND_PLANS);
        },

        canDeliverLessons: function () {
            return this.hasPermissions() && this.permissions.contains(K12UserClass.CourseLevelPermissions.DELIVER_LESSONS);
        },

        canGradeAssessmetts: function () {
            return this.hasPermissions() && this.permissions.contains(K12UserClass.CourseLevelPermissions.GRADE_ASSESSMENTS);
        },

        canLearnLessons: function () {
            return this.hasPermissions() && this.permissions.contains(K12UserClass.CourseLevelPermissions.LEARN_LESSONS);
        },

        canAttendLiveClasses: function () {
            return this.hasPermissions() && this.permissions.contains(K12UserClass.CourseLevelPermissions.ATTEND_LIVE_CLASSES);
        },

        canViewTeacherAnalytics: function () {
            return this.hasPermissions() && this.permissions.contains(K12UserClass.CourseLevelPermissions.VIEW_TEACHER_ANALYTICS);
        },

        canViewStudentAnalytics: function () {
            return this.hasPermissions() && this.permissions.contains(K12UserClass.CourseLevelPermissions.VIEW_STUDENT_ANALYTICS);
        },

        canPerformK12Administration: function () {
            return this.productPermissions.contains(Skilltron.model.User.ProductPermissions.PERFORM_SYSTEM_ADMINISTRATION);
        },

        canPerformAdministration: function () {
            return this.productPermissions.contains(Skilltron.model.User.ProductPermissions.PERFORM_SYSTEM_ADMINISTRATION);
        },

        canShareLessonPlans: function () {
            return this.hasPermissions() && this.permissions.contains(K12UserClass.CourseLevelPermissions.SHARE_LESSON_PLANS);
        },

        canPersonalizeLessonPlans: function () {
            return this.hasPermissions() && this.permissions.contains(K12UserClass.CourseLevelPermissions.PERSONALIZE_LESSON_PLANS);
        },

        canEnrolUsersToCourse: function () {
            return this.hasPermissions() && this.permissions.contains(K12UserClass.CourseLevelPermissions.ENROL_USERS);
        },

        canViewWardAnalytics: function () {
            return this.hasPermissions() && this.permissions.contains(K12UserClass.CourseLevelPermissions.VIEW_WARD_ANALYTICS);
        },

        canUploadStudentAttendance: function () {
            return this.hasPermissions() && this.permissions.contains(K12UserClass.CourseLevelPermissions.UPLOAD_STUDENT_ATTENDANCE);
        },

        hasPermissions: function () {
            return typeof this.permissions !== "undefined" && this.permissions !== null;
        },

        canAddBuzz: function () {
            if (this.hasPermissions()) {
                return (this.permissions.contains(K12UserClass.CourseLevelPermissions.MAKE_FORUM_POSTS_TEACHER) ||
                    this.permissions.contains(K12UserClass.CourseLevelPermissions.MAKE_FORUM_POSTS_STUDENT));
            } else {
                return false;
            }
        },

        canRespondToBuzz: function () {
            if (this.hasPermissions()) {
                return (this.permissions.contains(K12UserClass.CourseLevelPermissions.REPLY_TO_FORUM_POSTS_TEACHER) ||
                    this.permissions.contains(K12UserClass.CourseLevelPermissions.REPLY_TO_FORUM_POSTS_STUDENT));
            } else {
                return false;
            }
        },

        getBuzzPermissionMetaData: function () {
            var permissionData = this.permissionsWithMeta.find(function (coursePermission) {
                return coursePermission.permissionId === K12UserClass.CourseLevelPermissions.MAKE_FORUM_POSTS_TEACHER
                    || coursePermission.permissionId === K12UserClass.CourseLevelPermissions.MAKE_FORUM_POSTS_STUDENT;
            });
            return (permissionData != "") ? JSON.parse(permissionData.permissionMetaData) : {};
        }
    });

    // The Permissions ENUM mirrors values in the Constants_Role_Permissions table. MANIPULATE WITH CARE!
    K12UserClass.CourseLevelPermissions = {
        // K12
        ENROL_USERS: 110,
        VIEW_TEACHER_ANALYTICS: 111,
        CREATE_MASTER_LESSONS_AND_PLANS: 120,
        SHARE_LESSON_PLANS: 121,
        DELIVER_LESSONS: 122,
        VIEW_STUDENT_ANALYTICS: 123,
        GRADE_ASSESSMENTS: 124,
        MAKE_FORUM_POSTS_TEACHER: 125,
        PERSONALIZE_LESSON_PLANS: 126,
        CREATE_LESSONS_AND_PLANS: 127,
        REPLY_TO_FORUM_POSTS_TEACHER: 128,
        UPLOAD_STUDENT_ATTENDANCE: 129,

        LEARN_LESSONS: 130,
        MAKE_FORUM_POSTS_STUDENT: 131,
        REPLY_TO_FORUM_POSTS_STUDENT: 132,
        ATTEND_LIVE_CLASSES: 133,
        VIEW_WARD_ANALYTICS: 140
    };

    return K12UserClass;
})(Skilltron.model.User);

module.exports = Skilltron.model.K12User;
