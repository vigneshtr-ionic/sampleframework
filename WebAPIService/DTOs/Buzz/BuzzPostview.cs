using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;

namespace WebApiService.DTOs.Buzz
{
    public class BuzzPostView
    {
        public int buzzPostId { get; set; }
        public int userId { get; set; }
        public int viewId { get; set; }
        public DateTime viewedOn { get; set; }
        public string sessionIdentifier { get; set; }
        public DateTime updatedOn { get; set; }
        public string viewedUserImage { get; set; }
        public string viewedUserName { get; set; }

        public IList<BuzzPostComment> buzzPostComments;

        public BuzzPostView()
        {
            buzzPostComments = new List<BuzzPostComment>();
        }
    }
}