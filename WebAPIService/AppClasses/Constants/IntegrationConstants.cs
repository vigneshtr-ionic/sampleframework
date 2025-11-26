using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;

namespace WebApiService.AppClasses.Constants
{
    public static class IntegrationEventNames
    {
        public const string ON_SELF_MODULE_COMPLETED = "selfPacedModuleCompleted";
        public const string ON_USER_CREATED = "userCreated";
        public const string ON_USER_ATTRIBUTE_CHANGED = "userAttributeChange";
        public const string ON_CLASSROOM_MODULE_COMPLETED = "classroomModuleCompleted";
        public const string ON_JOURNEY_COMPLETED = "userJourneyCompleted";
    }
}