using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;

namespace WebApiService.DTOs.K12
{

    [Serializable]
    public class LiveClassReminderConfiguration
    {
        public float reminderDuration { get; set; }
    }

}