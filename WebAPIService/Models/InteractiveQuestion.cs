using System;
using System.Collections.Generic;
using System.Drawing;
using System.Linq;
using System.Web;
using WebApiService.DbModels;
using WebApiService.Models.UserSession;

namespace WebApiService.Models
{
    public class QuestionItem
    {
        public int questionContextType { set; get; }
        public int questionContextID { set; get; }
        public int questionId { set; get; }
        public string questionObject { set; get; }

    }

    /*    class InteractiveQuestionComparer: IEqualityComparer<InteractiveQuestion>
        {
            public bool Equals(InteractiveQuestion x, InteractiveQuestion y)
            {
                if (x.questionId == y.questionId)
                {
                    return true;
                }
                return false;
            }

            public int GetHashCode(InteractiveQuestion obj)
            {
                return obj.questionId.GetHashCode();
            }
        }*/


    public class InteractiveVideoResponse
    {
        public int userId { get; set; }
        public int interactiveVideoId { set; get; }

        public string userResponseMetadata { get; set; }

        public int questionId { set; get; }

        public string correctOption { set; get; }
    }
}