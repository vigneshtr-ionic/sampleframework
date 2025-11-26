using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;

namespace WebApiService.AppClasses.Enums
{
    public enum SkillLevelPermissionTypes
    {
        ADD_SELFPACED_MODULES = 2,
        LEARN_A_SKILL = 3,
        SELFENROLL_TO_A_SKILL = 4,
        SCHEDULE_LIVE_MODULES = 13,
        DELIVER_LIVE_MODULES = 14,
        MODERATE_LIVE_MODULES = 15,
        ADD_MOOC_MODULES = 16,
        VIEW_SKILL_ANALYTICS = 17,
        DELIVER_LIVE_MODULES_LEARNER = 19,
        MANAGE_USERS_UNDER_A_SKILL = 20,
        MAKE_BUZZ_POSTS = 21,
        MAKE_BUZZ_POSTS_LEARNER = 22,
        ADD_CLASSROOM_MODULES = 25,
        DELIVER_CLASSROOM_MODULES = 26,
        VIEW_SELFPACED_MODULES = 27,
        VIEW_MOOC_MODULES = 28,
        VIEW_LIVE_MODULES = 29,
        VIEW_CLASSROOM_MODULES = 30,
        PUBLISH_SELFPACED_MODULES = 31,
        ADD_CLASSROOM_BATCHES = 32
    }
}