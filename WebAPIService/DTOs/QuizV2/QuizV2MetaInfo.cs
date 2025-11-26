using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;

namespace WebApiService.DTOs.QuizV2
{
    /// <summary>
    /// Meta data for quiz v2
    /// </summary>
    public class QuizV2MetaInfo
    {
        /// <summary>
        /// quiz id which maintains in postgres DB
        /// </summary>
        public Guid quizId { get; set; }
        /// <summary>
        /// time duration
        /// </summary>
        public int allowedDuration { get; set; }
        /// <summary>
        /// content language of quiz
        /// </summary>
        public new List<string> contentLanguages { get; set; }
    }
}