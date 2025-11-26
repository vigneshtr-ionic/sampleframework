using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;

namespace WebApiService.AppClasses.Enums
{
    public enum ActivityParsingStatus
    {
        NOT_PARSED,
        IN_PARSING_QUEUE,
        PARSING_IN_PROGRESS,
        PARSING_COMPLETED,
        PARSING_FAILED
    }
}