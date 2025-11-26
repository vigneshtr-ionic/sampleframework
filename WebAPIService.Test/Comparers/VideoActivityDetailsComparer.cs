using System;
using System.Collections.Generic;
using System.Linq;
using System.Security.AccessControl;
using System.Text;
using System.Threading.Tasks;
using WebApiService.DTOs.Common;

namespace WebAPIService.Test.Comparers
{
    public class VideoActivityDetailsComparer : VideoActivityDetails, IComparable
    {
        public VideoActivityDetailsComparer(DocumentActivityDetails documentActivityDetails) : base(documentActivityDetails)
        {
        }

        public int CompareTo(object obj)
        {
            VideoActivityDetails expectedObject = obj as VideoActivityDetails;
            int result = this.activityId.CompareTo(expectedObject.activityId);
            if (result == 0)
                result = this.activityName.CompareTo(expectedObject.activityName);
            if (result == 0)
                result = this.isScrom.CompareTo(expectedObject.isScrom);
            if (result == 0)
                result = this.isValid.CompareTo(expectedObject.isValid);
            if (result == 0)
                result = this.isAnimatedPpt.CompareTo(expectedObject.isAnimatedPpt);
            if (result == 0)
                result = this.isXAPI.CompareTo(expectedObject.isXAPI);
            if (result == 0)
                result = this.activityType.CompareTo(expectedObject.activityType);
            return result;
        }
    }
}
