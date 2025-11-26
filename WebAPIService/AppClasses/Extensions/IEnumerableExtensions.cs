using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;

namespace WebApiService.AppClasses.Extensions
{
    public static class IEnumerableExtensions
    {
        public static List<T> ToDistinctList<T>(this IEnumerable<T> values)
        {
            return values.Distinct().ToList();
        }
    }
}