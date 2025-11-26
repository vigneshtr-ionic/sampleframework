using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;

namespace WebApiService.DTOs.quiz
{
    public class QuizParticipantAnswerDetail : QuizParticipantDetail
    {
        public int participantAnswer { get; set; }
        public string userImage { get; set; }
    }
}