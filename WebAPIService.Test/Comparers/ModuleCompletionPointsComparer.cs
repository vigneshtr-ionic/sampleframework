using System;
using System.Collections;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;
using WebApiService.DTOs.Common;
using WebApiService.DTOs.Corporate;

namespace WebAPIService.Test.Comparers
{
    public class ModuleCompletionPointsComparer : ModuleCompletionPoints, IComparable
    {
        public int CompareTo(object obj)
        {
            int result = 1;
            ModuleCompletionPoints expectedObject = obj as ModuleCompletionPoints;
            if(expectedObject == null) {
                return result;
            }
            result = this.modulePoints.CompareTo(expectedObject.modulePoints);
            if (result == 0)
                result = this.earlyCompletionPoints.CompareTo(expectedObject.earlyCompletionPoints);
            if (result == 0)
                result = this.assessmentPoints.CompareTo(expectedObject.assessmentPoints);
            return result;
        }
    }
}
