using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;

namespace WebApiService.DTOs.K12
{
    public class LessonCloningRequestModel
    {

        public int fromCourseId { get; set; }
        public int fromLessonId { get; set; }
        public int toCourseId { get; set; }
        public string userName { get; set; }
    }

}