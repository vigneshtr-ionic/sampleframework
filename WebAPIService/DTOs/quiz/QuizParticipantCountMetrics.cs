using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;

namespace WebApiService.DTOs.quiz
{
    public class QuizParticipantCountMetrics
    {
        public int completedParticipantCount { get; set; }

        public int totalParticipantCount { get; set; }
    }
}