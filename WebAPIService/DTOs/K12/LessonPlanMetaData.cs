using System.Collections.Generic;
using WebApiService.Models;

namespace WebApiService.DTOs.K12
{
    public class LessonPlanMetaData
    {
        public string lessonName { set; get; }
        public string programName { set; get; }
        public string courseName { set; get; }
        public List<LessonTopic> topicCollection{ set; get; }
    }

 
}