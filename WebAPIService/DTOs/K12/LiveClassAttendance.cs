using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;

namespace WebApiService.DTOs.K12
{
    public class LiveClassAttendanceReponse : UserDetail
    {
        public bool hasJoined { get; set; }
        public bool hasImported { get; set; }
        public string errorMessage { get; set; }
    }

    public class UserDetail
    {
        public int userId { get; set; }
        public string userName { get; set; }
    }

}