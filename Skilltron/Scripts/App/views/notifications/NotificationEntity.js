Utils.namespace("Skilltron.model.notification");

Skilltron.model.notification.NotificationEntity = (function () {
    var NotificationEntityClass = function (notificationData) {
        notificationData = notificationData || {};
        this.notificationId = notificationData.id || 0;
        this.eventType = typeof notificationData.eventType === "string" ?
            parseInt(notificationData.eventType) : notificationData.eventType;
        this.eventData = typeof notificationData.eventData === "string" ?
            JSON.parse(notificationData.eventData) : (notificationData.eventData || {});
        this.entityId = typeof (notificationData.entityId) === "string" ?
            parseInt(notificationData.entityId) : (notificationData.entityId || 0);
        this.skillImageUrl =  typeof notificationData.eventData === "string" ?
        JSON.parse(notificationData.eventData).skillImageUrl : ((notificationData.eventData || {}).skillImageUrl || null);
        this.updatedOn = notificationData.updatedOn;

        this.createdTimeDisplay = "";
        this.actionUrl = notificationData.actionUrl;
        this.title = notificationData.notificationText;
        this.desiredUserContext = notificationData.expectedUsercontext;
        this.init();
    };

    Utils.extend(NotificationEntityClass.prototype, {
        init: function () {
            var updatedOn = moment.utc(this.updatedOn).toDate();
            this.createdTimeDisplay = moment(updatedOn).fromNow();
        },

        checkAndCurateAssignmentNotification: function (user,userContext) {
            if (this.eventType === NotificationEntityClass.EventTypes.ASSIGNMENT_SUBMITTED ||
                this.eventType === NotificationEntityClass.EventTypes.INTERACTIVE_PPT_TO_HTML_CONVERSION_COMPLETED) {
                if (this.eventData.moduleType) {
                    var param = {
                        skillId: this.eventData.courseId,
                        skillName: this.eventData.skillName,
                        programId: this.eventData.programId,
                        programName: this.eventData.programName,
                        skillPermissions: user.skillPermissions,
                    };
                    var meta = Skilltron.model.skill.SkillModule.getEncodedMetaForModuleUrl(param);
                    switch (this.eventData.moduleType) {
                        case  Skilltron.model.skill.SkillModule.ModuleTypes.SELFPACED:
                            this.actionUrl = (this.getRevelantUserContextToEvaluate(userContext) === Skilltron.app.AppHelper.UserContexts.SKILLMASTER) ? "/selfpaced/create/{0}/{1}/1/{2}".format(this.eventData.courseId, this.eventData.lessonId, meta) : "/l/landingpage";
                            break;
                        case Skilltron.model.skill.SkillModule.ModuleTypes.CLASSROOM:
                            this.actionUrl = (this.getRevelantUserContextToEvaluate(userContext) === Skilltron.app.AppHelper.UserContexts.SKILLMASTER) ? "/classroom/create/{0}/{1}/1/{2}".format(this.eventData.courseId, this.eventData.lessonId, meta) : "/l/landingpage";
                            break;
                    }
                }
                this.desiredUserContext = this.getRevelantUserContextToEvaluate(userContext);
            } else if (this.eventType === NotificationEntityClass.EventTypes.CLASSROOM_INSTRUCTOR_BATCH_DETAIL_CHANGED ||
                this.eventType === NotificationEntityClass.EventTypes.CLASSROOM_INSTRUCTOR_INVITED) {
                param = {
                    skillId: this.eventData.skillId,
                    skillName: this.eventData.skillName,
                    programId: this.eventData.programId,
                    programName: this.eventData.programName,
                    skillPermissions: user.skillPermissions
                };
                meta = Skilltron.model.skill.SkillModule.getEncodedMetaForModuleUrl(param);
                this.actionUrl = "/classroom/create/{0}/{1}/1/{2}".format(this.eventData.skillId, this.eventData.moduleId, meta);
            }
        },

        getRevelantUserContextToEvaluate: function (userContext) {
            const { contextType } = this.eventData;
            const { SKILLMASTER, LEARNER } = Skilltron.app.AppHelper.UserContexts;
            return ((contextType === 0 || contextType === SKILLMASTER) && userContext === SKILLMASTER) ? SKILLMASTER : LEARNER;
        },

        getActionUrl: function () {
            return this.actionUrl;
        },

        isConfirmed: function () {
            return (this.eventData.status && this.eventData.status.toLowerCase() === "confirmed");
        },

        getTitle: function () {
            return this.title;
        },

        getCreatedTimeDisplay: function () {
            return this.createdTimeDisplay;
        },

        getDesiredUserContext: function () {
            return this.desiredUserContext;
        },

        isLiveModuleStartedNotification: function () {
            return this.eventType === NotificationEntityClass.EventTypes.LIVE_MODULE_STARTED;
        },

        recordLiveModuleAttendance: function () {
            var joinLiveModuleOperation = new Heuristix.AjaxCaller({
                serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/joinLiveModule/{0}"
                    .format(this.eventData.moduleId)),
                callType: Heuristix.AjaxCaller.MethodTypes.GET,
                callback: function (data) {
                    var result = JSON.parse(data);
                }
            });
            joinLiveModuleOperation.submitRequest();
        },

        joinLiveModule: function (user) {
            if(this.eventData.moduleCourseType === Skilltron.model.MOOCPartners.Partners.DISPRZ_LIVE_V2){
                Skilltron.app.AppHelper.navigateToUrl("/module/disprzlive/join/{0}".format(this.eventData.moduleId), true);
            }
            else{
                var liveClassConfig = {
                    clientShortName: user.dbPointer,
                    webBaseUrl: this.eventData.joinSessionBaseUrl
                };
                Skilltron.ui.skilldetail.LiveModuleOperationsHelper.joinLiveClass(this.eventData.moduleId, user, liveClassConfig);
            }
        }
    });


    //// ENUMs

    NotificationEntityClass.EventTypes = {
        LEARNER_ADDED_TO_SKILL: 1,
        SELF_PACED_MODULE_PUBLISHED: 2,
        LIVE_MODULE_SCHEDULED: 3,
        BUZZ_POST_CREATED: 4,
        BUZZ_POST_COMMENT_RECEIVED: 5,
        BUZZ_POST_REPLY_RECEIVED: 6,
        LESSON_SHARED: 7,
        HOME_ACTIVITY_LAUNCHED: 8,
        CHAT: 9,
        CLASSROOM_INVITED: 10,
        CLASSROOM_BATCH_COMPLETED: 11,
        CLASSROOM_INSTRUCTOR_BATCH_DETAIL_CHANGED: 13,
        CLASSROOM_LEARNER_BATCH_DETAIL_CHANGED: 14,
        CLASSROOM_INSTRUCTOR_INVITED: 15,
        CLASSROOM_ENROLLMENT_CHANGED: 16,
        CLASSROOM_INSTRUCTOR_BATCH_DELETED: 17,
        CLASSROOM_LEARNER_BATCH_DELETED: 18,
        CLASSROOM_BATCH_SPACE_AVAILABLE: 19,

        INVITED_TO_TEAM: 20,
        REQUESTED_TO_JOIN_TEAM: 21,
        MEMBER_ACCEPTED_TO_TEAM: 22,
        MEMBER_REJECTED_TO_TEAM: 23,
        JOURNEY_SUBMITTED: 24,
        JOURNEY_STATUS_UPDATED: 25,
        JOURNEY_ASSIGNED: 26,
        CLASSROOM_PUBLISHED_IN_SKILL: 27,
        IDAP_SUBMITTED: 28,
        IDAP_APPROVED: 29,
        IDAP_JOURNEY_STATUS_UPDATED: 30,
        CLASSROOM_NOMINATION_PUBLISHED: 31,
        MODULE_PROGRESS_RESET: 32,
        MODULE_DUEDATE_CHANGE: 33,
        MODULE_UNENROLL: 34,
        MODULE_REMINDER: 35,
        MOOC_MODULE_PUBLISHED: 36,
        ASSIGNMENT_SUBMITTED: 12,
        JOURNEY_UNASSIGNED: 37,
        JOURNEY_UPDATED: 38,
        ASSIGNMENT_REOPENED: 39,
        ASSIGN_MANAGER_LEVEL_EVALUATION:44,
        ASSIGN_PEER_LEVEL_EVALUATION: 45,
        ASSIGN_REPORTEE_EVALUATION: 46,
        ASSIGN_SELF_EVALUATION: 47,
        ASSIGN_SURVEY: 48,
        LIVEMODULE_RECORDED_INVITE: 49,
        REMINDER_MANAGER_LEVEL_EVALUATION: 50,
        REMINDER_PEER_LEVEL_EVALUATION: 51,
        REMINDER_REPORTEE_EVALUATION: 52,
        REMINDER_SELF_EVALUATION: 53,
        REMINDER_STANDALONE_SURVEY: 54,
        ASSIGNMENT_GRADED: 55,
        MOOC_MODULE_REMINDER: 56,
        RANK_BASED_BADGES_EARNED: 58,
        RANK_BASED_BADGES_LOST: 59,
        EVENT_BASED_BADGES_EARNED: 60,
        QUIZ_RESULT_UPDATED: 61,
        PROCTORED_IDENTITY_VERIFICATION_STATUS_PENDING_CAPTURE: 62,
        PROCTORED_IDENTITY_VERIFICATION_STATUS_REJECTED: 63,
        PROCTORED_IDENTITY_VERIFICATION_STATUS_UPDATE_REQUESTED: 64,
        PROCTORED_IDENTITY_VERIFICATION_STATUS_APPROVED: 65,
        COACHING_CREATED: 66,
        COACHING_UPDATED: 67,
        KPI_METRIC_CREATED: 68,
        OJT_STARTED: 70,
        OJT_CONCLUDED: 71,
        OJT_COMPLETE: 72,
        OJT_MENTOR_ALLOCATION: 73,
        JOURNEY_COMPLETED: 74,
        REVOKE_JOURNEY_COMPLETION_POINTS: 75,
        REPORTEE_ENROLLED_UNDER_MANAGER: 76,
        ILT_BULK_UPLOAD_ERROR: 77,
        ILT_BULK_UPLOAD_SUCCESS: 78,
        CAREER_PROGRESSION_REQUEST : 79,
        CAREER_PROGRESSION_APPROVAL : 80,
        CAREER_PROGRESSION_REJECTION : 81,
        ILT_BULK_USER_MAP_ERROR: 82,
        ILT_BULK_USER_MAP_SUCCESS: 83,
        // Manager Assessment
        MANAGER_ASSESSMENT_REQUEST: 84,
        MANAGER_ASSESSMENT_COMPLETED: 85,

        //Approval workflow
        APPROVER_REQUEST_NOTIFY: 87,
        LEARNER_REQUEST_DENIED: 88,
        INTERACTIVE_PPT_TO_HTML_CONVERSION_COMPLETED: 89,
        LEARNER_REPORT_NSFWCONTENT:90,

        LEARNER_CONTENT_RETIREMENT_ALERT: 91,
        ADMIN_CONTENT_RETIREMENT_ALERT: 92,

        //Creator Economy
        FOLLOW_CREATOR: 93,
        CREATOR_CONTENT_PUBLISHED: 94,
        FOLLOWED_CREATOR_CONTENT_PUBLISHED: 95,
        //OJT Assignment
        OJT_ASSIGNMENT_EVALUATEE: 96,
        OJT_ASSIGNMENT_EVALUATOR: 97,
        OJT_READY_REATTEMPT_EVALUATEE: 98,
        OJT_READY_REATTEMPT_EVALUATOR: 99,

        LIVE_MODULE_STARTED: 100, // Only PUSH notification

        REPORT_HUB_EXPORT_READY_FOR_DOWNLOAD: 101,
        REPORT_HUB_EXPORT_FAILED: 102
    };

    return NotificationEntityClass;
})();

module.exports = Skilltron.model.notification.NotificationEntity;
