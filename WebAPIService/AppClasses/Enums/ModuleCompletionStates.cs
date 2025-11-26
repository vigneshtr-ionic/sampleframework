using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;

namespace WebApiService.AppClasses.Enums
{
    public enum ModuleCompletionStates
    {
        ALL         = -1,
        NOT_STARTED = 0,
        INPROGRESS  = 1,
        COMPLETED   = 2
    }
}