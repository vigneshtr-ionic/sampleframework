using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;

namespace WebApiService.DTOs.quiz
{
    public class QuizParticipantOverallMetric
    {

        public double participantMetric { get; set; }
        public double averageMetric { get; set; }
        public double topperMetric { get; set; }
    }
}