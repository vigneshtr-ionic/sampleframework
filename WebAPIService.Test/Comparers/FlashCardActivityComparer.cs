using System;
using System.Collections.Generic;
using System.Linq;
using System.Security.AccessControl;
using System.Text;
using System.Threading.Tasks;
using WebApiService.DTOs.Activity;
using WebApiService.DTOs.Common;

namespace WebAPIService.Test.Comparers
{
    public class FlashCardActivityComparer : FlashCardActivity, IComparable
    {
        public int CompareTo(object obj)
        {
            FlashCardActivity expectedObject = obj as FlashCardActivity;
            int result = this.activityId.CompareTo(expectedObject.activityId);
            if (result == 0)
                result = this.isMandatory.CompareTo(expectedObject.isMandatory); 
            if (result == 0)
                result = this.isValid.CompareTo(expectedObject.isValid);
            if (result == 0)
                result = this.isPublished.CompareTo(expectedObject.isPublished); 
            return result;
        }
    }
}
