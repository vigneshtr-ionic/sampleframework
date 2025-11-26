using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;

namespace WebApiService.DTOs.Buzz
{
    public class BuzzPostAudience
    {
        public int buzzPostId { get; set; }
        public int userId { get; set; }
        public DateTime updatedOn { get; set; }

    }
}