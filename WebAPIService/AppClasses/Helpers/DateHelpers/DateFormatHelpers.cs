using System;
using System.Collections.Generic;
using System.Globalization;
using System.Linq;
using System.Threading;
using System.Web;

namespace WebApiService.AppClasses.Helpers.DateHelpers
{
    /// <summary>
    /// Helper class to define Date string formating methods
    /// </summary>
    public static class DateFormatHelpers
    {
        /// <summary>
        /// Method to get the Date as string in desired format based on user preferred language
        /// </summary>
        /// <param name="date"></param>
        /// <param name="userLanguage"></param>
        /// <param name="includeDate"></param>
        /// <param name="includeTime"></param>
        /// <param name="timeZoneKey"></param>
        /// <param name="dateFormat"></param>
        /// <returns></returns>
        public static string FormatDateForEmailBodyBasedOnUserLanguage(DateTime date, string userLanguage, bool includeDate = true, bool includeTime = false, string timeZoneKey = null, string dateFormat = null)
        {
            try
            {
                if (string.IsNullOrEmpty(dateFormat) || isArabicUser(userLanguage))
                {
                    dateFormat = GetDateFormatForUserLanguage(userLanguage);
                }
                if (!string.IsNullOrEmpty(timeZoneKey))
                {
                    date = TimeZoneInfo.ConvertTimeBySystemTimeZoneId(DateTime.SpecifyKind(date, DateTimeKind.Utc), timeZoneKey);
                }
                string timeFormat = GetTimeFormatForUserLanguage(userLanguage);
                string cultureInfoString = GetCultureInfoForUserLanguage(userLanguage);
                CultureInfo culture = new CultureInfo(cultureInfoString);

                string convertedDate = string.Empty;
                string convertedTime = string.Empty;
                string timeSeparator = string.Empty;

                if (includeDate)
                {
                    convertedDate = date.ToString(dateFormat, culture);
                }

                if (includeTime)
                {
                    convertedTime = date.ToString(timeFormat, culture);                    
                }

                if(includeDate && includeTime)
                {
                    timeSeparator = GetDateTimeSeparator(userLanguage);
                }

                string convertedDateTimeString = $"{convertedDate} {timeSeparator} {convertedTime}";
                string resultDateString = ConvertNumerals(convertedDateTimeString, cultureInfoString);
                return resultDateString;
            }
            catch (Exception ex)
            {
                LogHelper.logError("Error on Date conversion", ex);
                return null;
            }
        }

        /// <summary>
        /// Method to get the arabic text for arab standard time
        /// </summary>
        /// <param name="userLanguage"></param>
        /// <param name="timeZoneString"></param>
        /// <returns></returns>
        public static string GetTimeZoneString(string userLanguage, string timeZoneString)
        {
            if (isArabicUser(userLanguage) && (timeZoneString != null && timeZoneString.ToLower() == "arab standard time"))
            {
                timeZoneString = "بتوقيت العربي";
            }
            return timeZoneString;
        }

        /// <summary>
        /// To convert English numbers to Arabic
        /// </summary>
        /// <param name="input"></param>
        /// <param name="cultureInfoString"></param>
        /// <returns></returns>
        public static string ConvertNumerals(string input, string cultureInfoString)
        {
            if (new string[] { "ar-lb", "ar-SA", "ar-AE" }
                  .Contains(cultureInfoString))
            {
                return input.Replace('0', '٠')
                        .Replace('1', '١')
                        .Replace('2', '٢')
                        .Replace('3', '٣')
                        .Replace('4', '٤')
                        .Replace('5', '٥')
                        .Replace('6', '٦')
                        .Replace('7', '٧')
                        .Replace('8', '٨')
                        .Replace('9', '٩');
            }
            else return input;
        }

        private static bool isArabicUser(string userLanguage)
        {
            return !string.IsNullOrEmpty(userLanguage) && userLanguage.ToLower() == "ar";
        }

        private static string GetDateTimeSeparator(string userLanguage)
        {
            string separator = "";
            if (isArabicUser(userLanguage))
            {
                separator = "الساعة";
            }
            return separator;
        }

        private static string GetDateFormatForUserLanguage(string userLanguage)
        {
            string dateFormat = "dd MMM,yyyy";
            switch (userLanguage)
            {
                case "ar":
                    dateFormat = "yyyy/MM/dd";
                    break;
                default:
                    dateFormat = "dd MMM,yyyy";
                    break;
            }
            return dateFormat;
        }

        private static string GetTimeFormatForUserLanguage(string userLanguage)
        {
            string timeFormat = "hh:mm tt";
            switch (userLanguage)
            {
                case "ar":
                    timeFormat = "HH:mm";
                    break;
                default:
                    timeFormat = "hh:mm tt";
                    break;
            }
            return timeFormat;
        }

        /// <summary>
        /// To get culture info string based on language
        /// Hardcoded for arabic now since only with ar-AE, the date numbers are kept as it is 
        /// other regions are converting the date to arabic calendar
        /// </summary>
        /// <param name="userLanguage"></param>
        /// <returns></returns>
        public static string GetCultureInfoForUserLanguage(string userLanguage)
        {
            string cultureInfo = "en";
            switch (userLanguage)
            {
                case "ar":
                    cultureInfo = "ar-AE";
                    break;
                default:
                    cultureInfo = "en";
                    break;
            }
            return cultureInfo;
        }
    }
}