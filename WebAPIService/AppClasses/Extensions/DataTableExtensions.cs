using System;
using System.Collections.Generic;
using System.Data;
using System.Linq;
using System.Web;

namespace WebApiService.AppClasses.Extensions
{
    public static class DataTableExtensions
    {
        public static IEnumerable<T> GetColumnValues<T>(this DataTable dt, string columnName, Func<T, bool> condtion)
        {
            var result = dt.AsEnumerable()
                    .Select(row => row.Field<T>(columnName))
                    .Where(condtion);
            return result;
        }
    }
} 