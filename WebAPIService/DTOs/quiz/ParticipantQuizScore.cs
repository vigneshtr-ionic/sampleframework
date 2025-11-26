using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;

namespace WebApiService.DTOs.quiz
{
    public class ParticipantQuizScore
    {
        public string userName { get; set; }
        public string firstName { get; set; }
        public string lastName { get; set; }
        public string userImage { get; set; }
        public double score { get; set; }
        public int rank { get; set; }
        public double accuracy { get; set; }
        public int aheadParticipants { get; set; }
        public int behindParticipants { get; set; }
        public int attemptedQuestions { get; set; }
        public int unattemptedQuestions { get; set; }
    }
}