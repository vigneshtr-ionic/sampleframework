using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace WebAPIService.Test.Modal
{
    public class ModuleUnEnrollmentLog
    {
        public int UserId { get; set; }
        public int ModuleId { get; set; }
        public int UnEnrolledBy { get; set; }
        public int UnenrolmentContext { get; set; }
    }
}
