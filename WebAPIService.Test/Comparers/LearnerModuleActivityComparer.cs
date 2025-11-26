using System;
using System.Collections.Generic;
using System.Linq;
using System.Security.AccessControl;
using System.Text;
using System.Threading.Tasks;
using WebApiService.DTOs.Common;
using WebApiService.DTOs.Corporate;

namespace WebAPIService.Test.Comparers
{
    public class LearnerModuleActivityComparer : LearnerModuleActivity, IComparable
    {
        public int CompareTo(object obj)
        {
            LearnerModuleActivity expectedObject = obj as LearnerModuleActivity;
            int result = this.activityId.CompareTo(expectedObject.activityId); 
            if (result == 0)
                result = this.isValid.CompareTo(expectedObject.isValid); 
            if (result == 0)
                result = this.activityType.CompareTo(expectedObject.activityType);
            return result;
        }
    }
}
