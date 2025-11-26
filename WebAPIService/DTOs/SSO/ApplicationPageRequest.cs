using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;

namespace WebApiService.DTOs.SSO
{
    public class ApplicationPageReqest : SafeHttpStringParameterWrapper
    {
        public int pageType { get; set; }

        public const string LEARNER_LANDING_URL = "/l/landingpage";
        public const string LEARNER_BUZZ_URL = "/l/landingpage/mybuzz";
        public const string TRAINING_CALENDAR_URL = "/trainingcalendar";
    }

    public enum ApplicationPageTypes
    {
        LEARNER_LANDING_PAGE = 1,
        LEARNER_BUZZ_PAGE = 2,
        LEARNER_TRAINING_CALENDAR_PAGE = 3
    };
}