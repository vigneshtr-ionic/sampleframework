using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;

namespace WebApiService.AppClasses.Enums
{
    public enum ModuleAccessabilityErrors
    {
        NOT_ENROLLED = 1,
        NOT_ACCESSIBLE = 2,
        PRE_REQUISITES_PENDING = 3,
        WAIT_LISTED_ENROLLMENT = 4,
        OVER_DUE_ERROR = 5,
        APPROVAL_MANAGER_EMAIL_UNAVAILABLE = 6,
        NO_LEARNER_PERMISSION = 7,
        EVALUATORS_NOT_ALLOWED_TO_SELFENROLL=8,
        SELF_ENROLLMENT_NOT_ALLOWED=9
    }
}