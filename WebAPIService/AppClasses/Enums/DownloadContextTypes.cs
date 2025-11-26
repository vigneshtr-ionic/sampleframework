using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;

namespace WebApiService.AppClasses.Enums
{
    public enum DownloadContextTypes
    {
        SELF_PACED_MODULE = 1,
        LESSON = 2,
        DOCUMENT = 3,
        VIDEO = 4,
        ASSIGNMENT = 5,
        BUZZ = 6
    }
}