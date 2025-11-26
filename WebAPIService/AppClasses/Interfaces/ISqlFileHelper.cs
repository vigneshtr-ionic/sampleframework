using DisprzCommonLibrary.Models.Enums;
using System;
using System.Collections.Generic;
using WebApiService.Utils;

namespace WebApiService.AppClasses
{
    public interface ISqlFileHelper
    {
        /// <summary>
        /// For execute query
        /// </summary>
        /// <typeparam name="T"></typeparam>
        /// <param name="resourceNames"></param>
        /// <param name="func"></param>
        /// <returns></returns>
        T ExecuteQuery<T>(Dictionary<DatabaseConnectionType, string> resourceNames, Func<SqlQueries, T> func);
        /// <summary>
        /// To get sql files
        /// </summary>
        /// <returns></returns>
        Func<string, Dictionary<DatabaseConnectionType, string>> GetSqlFile();
    }
}