using DisprzCommonLibrary.Helpers.Interfaces;
using DisprzCommonLibrary.Models.Enums;
using System;
using System.Collections.Generic;
using System.Text;
using System.Threading.Tasks;

namespace WebApiService.Utils
{
    /// <inheritdoc /> 
    public class SqlFileQueryHelper : ISqlFileQueryHelper
    {
        readonly IAssemblyHelper _assemblyHelper;
        readonly IConfigHelper _configHelper;


        /// <summary>
        /// Constructor that inject dependencies
        /// </summary>
        /// <param name="assemblyHelper"></param>
        /// <param name="configHelper"></param>
        public SqlFileQueryHelper(IAssemblyHelper assemblyHelper,
            IConfigHelper configHelper)
        {
            _assemblyHelper = assemblyHelper;
            _configHelper = configHelper;
        }

        /// <inheritdoc /> 
        public async Task<T> Execute<T>(string resourceName, Func<string, Task<T>> func)
        {
            string query = await _assemblyHelper.GetContentFromManifestAsync<SqlFileQueryHelper>(resourceName);
            return await func.Invoke(query);
        }
        /// <inheritdoc /> 
        public async Task<T> Execute<T>(string resourceName, Dictionary<string, string> includedResources, Func<string, Task<T>> func)
        {
            StringBuilder query = new StringBuilder(await _assemblyHelper.GetContentFromManifestAsync<SqlFileQueryHelper>(resourceName));
            foreach (var keyValuePair in includedResources)
            {
                query.Replace($"{{{keyValuePair.Key}}}", await _assemblyHelper.GetContentFromManifestAsync<SqlFileQueryHelper>(keyValuePair.Value));
            }
            return await func.Invoke(query.ToString());
        }

        /// <inheritdoc /> 
        public async Task Execute(string resourceName, Func<string, Task> func)
        {
            string query = await _assemblyHelper.GetContentFromManifestAsync<SqlFileQueryHelper>(resourceName);
            await func.Invoke(query);
        }
        /// <inheritdoc /> 
        public async Task Execute(string resourceName, Dictionary<string, string> includedResources, Func<string, Task> func)
        {
            StringBuilder query = new StringBuilder(await _assemblyHelper.GetContentFromManifestAsync<SqlFileQueryHelper>(resourceName));
            foreach (var keyValuePair in includedResources)
            {
                query.Replace($"{{{keyValuePair.Key}}}", await _assemblyHelper.GetContentFromManifestAsync<SqlFileQueryHelper>(keyValuePair.Value));
            }
            await func.Invoke(query.ToString());
        }

        /// <inheritdoc /> 
        public Func<string, Dictionary<DatabaseConnectionType, string>> GetSqlFolderLocation(string resourceLocation)
        {
            return (string fileName) =>
            {
               return _configHelper.GetSqlQueries(resourceLocation, fileName);
            };
        }
        /// <inheritdoc /> 
        public T ExecuteQuery<T>(Dictionary<DatabaseConnectionType, string> resourceNames, Func<SqlQueries, T> func)
        {
            SqlQueries queries = new SqlQueries();
            foreach (var resourceName in resourceNames)
            {
                if (resourceName.Key == DatabaseConnectionType.POSTGRESQL)
                {
                    queries.PostgreSqlQueryString = _assemblyHelper.GetContentFromManifestAsync<SqlFileQueryHelper>(resourceName.Value).Result;
                }
                else
                {
                    queries.SqlQueryString = _assemblyHelper.GetContentFromManifestAsync<SqlFileQueryHelper>(resourceName.Value).Result;
                }
            }
            return func.Invoke(queries);
        }
    }
}