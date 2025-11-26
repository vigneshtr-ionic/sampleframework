using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;
using WebApiService.DTOs.Admin.EmailSettings;

namespace WebApiService.AppClasses.Notification
{
    public interface IEmailTemplateHandler
    {
        Object getSampleDataForPreviewGeneration();

    }
}