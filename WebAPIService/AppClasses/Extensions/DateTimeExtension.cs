using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;

namespace WebApiService.AppClasses.Extensions
{
    public static class DateTimeExtension
    {
        public static string ToDisprzDateFormat(this DateTime date)
        {
            return date.ToString($"ddx MMM yyyy").Replace("x", GetDayOrdinalIndicator(date.Day));
        }
        private static string GetDayOrdinalIndicator(int day)
        {
            switch (day)
            {
                case 1:
                case 21:
                case 31:
                    return "st";
                case 2:
                case 22:
                    return "nd";
                case 3:
                case 23:
                    return "rd";
                default:
                    return "th";
            }
        }
    }
}