using DisprzCommonLibrary.Models.Enums;
using System;
using System.Collections.Generic;
using System.Threading.Tasks;
using WebApiService.AppClasses.Enums;
using WebApiService.Models;

namespace WebApiService.Utils
{
    /// <summary>
    /// Interface for sql query helper functions
    /// </summary>
    public interface ISqlFileQueryHelper
    {
        /// <summary>
        /// Read the sql file and invoke the function as task to execute dapper queries
        /// </summary>
        /// <param name="resourceName"></param>
        /// <param name="func"></param>
        /// <returns></returns>
        Task<T> Execute<T>(string resourceName, Func<string, Task<T>> func);
        /// <summary>
        /// Read the sql file and invoke the function as task to execute dapper queries
        /// </summary>
        /// <param name="resourceName"></param>
        /// <param name="replacementResources"></param>
        /// <param name="func"></param>
        /// <returns></returns>
        Task<T> Execute<T>(string resourceName, Dictionary<string, string> replacementResources, Func<string, Task<T>> func);

        /// <summary>
        /// Read the sql file and invoke the function as void task to execute dapper queries
        /// </summary>
        /// <param name="resourceName"></param>
        /// <param name="func"></param>
        /// <returns></returns>
        Task Execute(string resourceName, Func<string, Task> func);
        /// <summary>
        /// Read the sql file and invoke the function as void task to execute dapper queries
        /// </summary>
        /// <param name="resourceName"></param>
        /// <param name="replacementResources"></param>
        /// <param name="func"></param>
        /// <returns></returns>
        Task Execute(string resourceName, Dictionary<string, string> replacementResources, Func<string, Task> func);

        /// <summary>
        /// Helper method to get the file location from assembly
        /// </summary>
        /// <param name="resourceLocation"></param> 
        /// <returns></returns>
        Func<string, Dictionary<DatabaseConnectionType, string>> GetSqlFolderLocation(string resourceLocation);
        /// <summary>
        /// Helper method to execute sql queries
        /// </summary>
        /// <typeparam name="T"></typeparam>
        /// <param name="resourceNames"></param>
        /// <param name="func"></param>
        /// <returns></returns>
        T ExecuteQuery<T>(Dictionary<DatabaseConnectionType, string> resourceNames, Func<SqlQueries, T> func);
    }
}
